#!/bin/sh
# API d'isolation réseau d'un serveur (quarantaine Docker), servie par socat.
# stdin = requête HTTP ; stdout = réponse ; stderr = journal (docker logs isolator).
# Ordre garanti : on connecte à la quarantaine AVANT de quitter le réseau applicatif (collecte Wazuh continue).
set -u
TOKEN_EXPECTED="${ISOLATOR_API_TOKEN:-}"
ALLOWED="${ALLOWED_TARGETS:-}"
APP_NET="${APP_NET:-soc-app-net}"
Q_NET="${QUARANTINE_NET:-soc-quarantine-net}"
API="${DOCKER_API:-http://socket-proxy:2375}"
LOCK=/tmp/isolator.lock
MAX_BODY=1024

respond() { # $1=code $2=raison $3=json
  printf 'HTTP/1.1 %s %s\r\nContent-Type: application/json\r\nContent-Length: %s\r\nConnection: close\r\n\r\n%s' "$1" "$2" "${#3}" "$3"
  printf '%s isolator code=%s %s\n' "$(date -u +%FT%TZ)" "$1" "$3" >&2
  exit 0
}

in_net() { # $1=réseau $2=conteneur → 0 si attaché
  curl -sf -m 5 "$API/networks/$1" | jq -e --arg c "$2" '[.Containers[]?.Name] | index($c) != null' >/dev/null
}

net_op() { # $1=connect|disconnect $2=réseau $3=conteneur → 0 si HTTP 200
  code=$(curl -s -o /dev/null -w '%{http_code}' -m 10 -X POST -H 'Content-Type: application/json' \
    -d "{\"Container\":\"$3\"}" "$API/networks/$2/$1")
  printf '%s isolator docker %s %s %s → %s\n' "$(date -u +%FT%TZ)" "$1" "$2" "$3" "$code" >&2
  [ "$code" = 200 ]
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
[ "$CONTENT_LENGTH" -le "$MAX_BODY" ] || respond 413 "Payload Too Large" '{"status":"error","message":"body too large"}'
[ "$CONTENT_LENGTH" -gt 0 ] || respond 400 "Bad Request" '{"status":"error","message":"empty body"}'
BODY=$(dd bs=1 count="$CONTENT_LENGTH" 2>/dev/null)

TARGET=$(printf '%s' "$BODY" | jq -r '.target // empty' 2>/dev/null)
ACTION=$(printf '%s' "$BODY" | jq -r '.action // empty' 2>/dev/null)
case "$TARGET" in ''|*[!a-z0-9_-]*) respond 400 "Bad Request" '{"status":"error","message":"invalid target"}' ;; esac
case "$ACTION" in isolate|release|status) ;; *) respond 400 "Bad Request" '{"status":"error","message":"unknown action"}' ;; esac
case " $ALLOWED " in *" $TARGET "*) ;; *) respond 403 "Forbidden" "{\"status\":\"refused\",\"reason\":\"target_not_allowed\",\"target\":\"$TARGET\"}" ;; esac

exec 9>"$LOCK"
# flock de BusyBox : pas de -w, donc essais non bloquants (-n) pendant 10 s maximum
i=0
until flock -n 9; do
  i=$((i + 1)); [ "$i" -ge 20 ] && respond 503 "Service Unavailable" '{"status":"error","message":"busy"}'
  sleep 0.5
done
curl -sf -m 5 "$API/networks/$Q_NET" >/dev/null || respond 502 "Bad Gateway" '{"status":"error","message":"docker api or quarantine network unavailable"}'

IN_Q=0; IN_A=0
in_net "$Q_NET" "$TARGET" && IN_Q=1
in_net "$APP_NET" "$TARGET" && IN_A=1
STATE=inconsistent
[ $IN_Q = 1 ] && [ $IN_A = 0 ] && STATE=isolated
[ $IN_Q = 0 ] && [ $IN_A = 1 ] && STATE=normal

case "$ACTION" in
  status)
    respond 200 OK "{\"status\":\"$STATE\",\"target\":\"$TARGET\"}" ;;
  isolate)
    [ "$STATE" = isolated ] && respond 200 OK "{\"status\":\"already_isolated\",\"target\":\"$TARGET\"}"
    if [ $IN_Q = 0 ]; then
      net_op connect "$Q_NET" "$TARGET" || respond 502 "Bad Gateway" "{\"status\":\"error\",\"message\":\"connect quarantine failed\",\"target\":\"$TARGET\"}"
    fi
    if [ $IN_A = 1 ] && ! net_op disconnect "$APP_NET" "$TARGET"; then
      [ $IN_Q = 0 ] && net_op disconnect "$Q_NET" "$TARGET"
      respond 502 "Bad Gateway" "{\"status\":\"error\",\"message\":\"disconnect app failed, rolled back\",\"target\":\"$TARGET\"}"
    fi
    respond 200 OK "{\"status\":\"isolated\",\"target\":\"$TARGET\"}" ;;
  release)
    [ "$STATE" = normal ] && respond 200 OK "{\"status\":\"not_isolated\",\"target\":\"$TARGET\"}"
    if [ $IN_A = 0 ]; then
      net_op connect "$APP_NET" "$TARGET" || respond 502 "Bad Gateway" "{\"status\":\"error\",\"message\":\"reconnect app failed\",\"target\":\"$TARGET\"}"
    fi
    if [ $IN_Q = 1 ] && ! net_op disconnect "$Q_NET" "$TARGET"; then
      respond 500 "Internal Server Error" "{\"status\":\"partial\",\"message\":\"service restored but still on quarantine\",\"target\":\"$TARGET\"}"
    fi
    respond 200 OK "{\"status\":\"released\",\"target\":\"$TARGET\"}" ;;
esac
