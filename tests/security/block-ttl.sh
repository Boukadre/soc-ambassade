#!/usr/bin/env bash
# TTL des blocages : une IP bloquée expire, une IP plus récente reste. IP de documentation, aucun trafic. Exige une blocklist vide.
set -u
A=203.0.113.20; B=203.0.113.21; fail=0
TOKEN=$(grep '^BLOCK_API_TOKEN=' infra/.env | cut -d= -f2-)
api() { docker exec kali curl -s -m 5 -o /dev/null -w '%{http_code}' -X POST http://proxy:9000/ -H 'Content-Type: application/json' -H "X-SOC-Token: $TOKEN" -d "$1"; }
has() { docker exec proxy grep -cxF "$1 1;" /etc/nginx/blocklist.conf; }
purge() { docker exec -e BLOCK_TTL_S="$1" proxy sh /usr/local/bin/purge-blocklist.sh 2>&1 | sed 's/^/    purge : /'; }
chk() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1 (obtenu $2, attendu $3)"; fail=1; fi; }
[ "$(docker exec proxy sh -c 'grep -c . /etc/nginx/blocklist.conf || true')" = 0 ] || { echo "FAIL blocklist non vide au départ"; exit 1; }
chk "API : blocage de A (HTTP)" "$(api "{\"ip\":\"$A\"}")" 200
purge 900
chk "A bloquée, TTL 900 : conservée" "$(has $A)" 1
sleep 4
chk "API : blocage de B (HTTP)" "$(api "{\"ip\":\"$B\"}")" 200
purge 3
chk "A plus vieille que le TTL : expirée" "$(has $A)" 0
chk "B récente : conservée" "$(has $B)" 1
api "{\"ip\":\"$B\",\"action\":\"unblock\"}" >/dev/null; api "{\"ip\":\"$A\",\"action\":\"unblock\"}" >/dev/null
chk "nginx valide après purge" "$(docker exec proxy nginx -t >/dev/null 2>&1 && echo 1 || echo 0)" 1
chk "blocklist vide à la fin" "$(docker exec proxy sh -c 'grep -c . /etc/nginx/blocklist.conf || true')" 0
[ "$fail" = 0 ] && echo "PASS : TTL des blocages (expiration, conservation, nginx valide)"
exit $fail
