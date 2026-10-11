#!/bin/sh
# API de blocage/déblocage d'IP pour Nginx, servie par socat (1 processus par requête).
# stdin = requête HTTP brute ; stdout = réponse HTTP ; stderr = journal (docker logs proxy).
set -u
BL=/etc/nginx/blocklist.conf
LOCK=/tmp/block-ip.lock
MAX_BODY=4096
TOKEN_EXPECTED="${BLOCK_API_TOKEN:-}"
NEVER_BLOCK="${NEVER_BLOCK:-}"

respond() { # $1=code $2=raison $3=json
  printf 'HTTP/1.1 %s %s\r\nContent-Type: application/json\r\nContent-Length: %s\r\nConnection: close\r\n\r\n%s' "$1" "$2" "${#3}" "$3"
  printf '%s block-ip code=%s %s\n' "$(date -u +%FT%TZ)" "$1" "$3" >&2
  exit 0
}

valid_ip() { # IPv4 stricte : 4 octets 0-255, sans zéro initial
  case "$1" in ''|*[!0-9.]*|*..*|.*|*.) return 1 ;; esac
  old_ifs=$IFS; IFS=.; set -- $1; IFS=$old_ifs
  [ $# -eq 4 ] || return 1
  for o in "$@"; do
    [ ${#o} -le 3 ] && [ "$o" -le 255 ] || return 1
    case "$o" in 0?*) return 1 ;; esac
  done
}

is_protected() {
  case "$1" in 0.*|127.*|255.255.255.255) return 0 ;; esac
  for p in $NEVER_BLOCK $(hostname -i 2>/dev/null) $(getent hosts n8n dvwa 2>/dev/null | awk '{print $1}'); do
    [ "$1" = "$p" ] && return 0
  done
  return 1
}

IFS= read -r REQUEST_LINE || respond 400 "Bad Request" '{"status":"error","message":"empty request"}'
case "$REQUEST_LINE" in "POST "*) ;; *) respond 405 "Method Not Allowed" '{"status":"error","message":"POST only"}' ;; esac

CONTENT_LENGTH=""; TOKEN=""
while IFS= read -r HEADER; do
  HEADER=$(printf '%s' "$HEADER" | tr -d '\r')
  [ -z "$HEADER" ] && break
  NAME=$(printf '%s' "${HEADER%%:*}" | tr 'A-Z' 'a-z')
  VALUE=$(printf '%s' "${HEADER#*:}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
  case "$NAME" in
    content-length) CONTENT_LENGTH=$VALUE ;;
    x-soc-token) TOKEN=$VALUE ;;
  esac
done

[ -n "$TOKEN_EXPECTED" ] || respond 500 "Internal Server Error" '{"status":"error","message":"server token not configured"}'
[ "$TOKEN" = "$TOKEN_EXPECTED" ] || respond 401 "Unauthorized" '{"status":"error","message":"invalid token"}'

case "$CONTENT_LENGTH" in ''|*[!0-9]*) respond 400 "Bad Request" '{"status":"error","message":"invalid content-length"}' ;; esac
[ "$CONTENT_LENGTH" -le "$MAX_BODY" ] 2>/dev/null || respond 413 "Payload Too Large" '{"status":"error","message":"body too large"}'
[ "$CONTENT_LENGTH" -gt 0 ] || respond 400 "Bad Request" '{"status":"error","message":"empty body"}'
BODY=$(dd bs=1 count="$CONTENT_LENGTH" 2>/dev/null)

IP=$(printf '%s' "$BODY" | grep -oE '"ip"[[:space:]]*:[[:space:]]*"[^"]{1,45}"' | head -n1 | sed -E 's/.*"([^"]*)"$/\1/')
ACTION=$(printf '%s' "$BODY" | grep -oE '"action"[[:space:]]*:[[:space:]]*"[a-z]{1,10}"' | head -n1 | sed -E 's/.*"([^"]*)"$/\1/')
ACTION=${ACTION:-block}
case "$ACTION" in block|unblock) ;; *) respond 400 "Bad Request" '{"status":"error","message":"unknown action"}' ;; esac
valid_ip "$IP" || respond 400 "Bad Request" '{"status":"error","message":"invalid IPv4"}'

exec 9>"$LOCK"
flock -w 5 9 || respond 503 "Service Unavailable" '{"status":"error","message":"busy"}'
LINE="$IP 1;"
if [ "$ACTION" = block ]; then
  is_protected "$IP" && respond 403 "Forbidden" "{\"status\":\"refused\",\"reason\":\"protected_ip\",\"ip\":\"$IP\"}"
  grep -qxF "$LINE" "$BL" 2>/dev/null && respond 200 OK "{\"status\":\"already_blocked\",\"ip\":\"$IP\"}"
  cp "$BL" /tmp/blocklist.bak
  printf '%s\n' "$LINE" >> "$BL"
  STATUS=blocked
else
  grep -qxF "$LINE" "$BL" 2>/dev/null || respond 200 OK "{\"status\":\"not_blocked\",\"ip\":\"$IP\"}"
  cp "$BL" /tmp/blocklist.bak
  grep -vxF "$LINE" /tmp/blocklist.bak > /tmp/blocklist.new
  cat /tmp/blocklist.new > "$BL"   # réécriture en place : garde l'inode du bind mount (jamais sed -i)
  STATUS=unblocked
fi

if nginx -t >/dev/null 2>&1 && nginx -s reload; then
  respond 200 OK "{\"status\":\"$STATUS\",\"ip\":\"$IP\"}"
else
  cat /tmp/blocklist.bak > "$BL"
  respond 500 "Internal Server Error" '{"status":"error","message":"nginx test failed, rolled back"}'
fi