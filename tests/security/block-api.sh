#!/usr/bin/env bash
# Non-régression de l'API de blocage (proxy:9000).
# À lancer depuis la racine du dépôt, avec une blocklist vide.
set -euo pipefail

TOKEN=$(grep '^BLOCK_API_TOKEN=' infra/.env | cut -d= -f2-)
GW=${GW:-172.19.0.1}
IP=203.0.113.10
fail=0

t() { # $1=code attendu  $2=libellé  $3=avec jeton (0/1)  $4=corps JSON
  local auth=()
  [ "$3" = 1 ] && auth=(-H "X-SOC-Token: $TOKEN")
  local code
  code=$(docker exec kali curl -s -o /dev/null -w '%{http_code}' -X POST http://proxy:9000/ \
    -H 'Content-Type: application/json' "${auth[@]}" -d "$4")
  if [ "$code" = "$1" ]; then
    echo "PASS $code $2"
  else
    echo "FAIL $code (attendu $1) $2"
    fail=1
  fi
}

t 401 "sans jeton"  0 "{\"ip\":\"$IP\"}"
t 400 "IP invalide" 1 '{"ip":"999.1.1.1"}'
t 400 "injection"   1 '{"ip":"1.2.3.4; include /etc/passwd"}'
t 403 "IP protégée" 1 "{\"ip\":\"$GW\"}"
t 200 "blocage"     1 "{\"ip\":\"$IP\"}"
t 200 "doublon"     1 "{\"ip\":\"$IP\"}"
t 200 "déblocage"   1 "{\"ip\":\"$IP\",\"action\":\"unblock\"}"

if docker exec proxy nginx -t >/dev/null 2>&1; then
  echo "PASS nginx -t"
else
  echo "FAIL nginx -t"; fail=1
fi

if [ "$(docker exec proxy sh -c 'grep -c . /etc/nginx/blocklist.conf || true')" = 0 ]; then
  echo "PASS blocklist vide"
else
  echo "FAIL blocklist non vide"; fail=1
fi

exit $fail
