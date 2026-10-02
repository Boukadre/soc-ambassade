#!/bin/sh
# Lit une requête HTTP brute sur stdin, extrait l'IP depuis le JSON du corps,
# l'ajoute au blocklist Nginx, puis recharge Nginx à chaud.

read -r REQUEST_LINE
CONTENT_LENGTH=0
while read -r HEADER; do
  HEADER=$(echo "$HEADER" | tr -d '\r')
  [ -z "$HEADER" ] && break
  case "$HEADER" in
    Content-Length:*) CONTENT_LENGTH=$(echo "$HEADER" | cut -d' ' -f2) ;;
  esac
done

BODY=""
if [ "$CONTENT_LENGTH" -gt 0 ]; then
  BODY=$(dd bs=1 count="$CONTENT_LENGTH" 2>/dev/null)
fi

IP=$(echo "$BODY" | grep -oE '"ip"[[:space:]]*:[[:space:]]*"[0-9.]+"' | grep -oE '[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+')

if [ -n "$IP" ]; then
  if ! grep -q "^$IP " /etc/nginx/blocklist.conf 2>/dev/null; then
    echo "$IP 1;" >> /etc/nginx/blocklist.conf
    nginx -s reload
    RESPONSE_BODY="{\"status\":\"blocked\",\"ip\":\"$IP\"}"
  else
    RESPONSE_BODY="{\"status\":\"already_blocked\",\"ip\":\"$IP\"}"
  fi
else
  RESPONSE_BODY="{\"status\":\"error\",\"message\":\"no IP found\"}"
fi

printf 'HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: %s\r\nConnection: close\r\n\r\n%s' "${#RESPONSE_BODY}" "$RESPONSE_BODY"
