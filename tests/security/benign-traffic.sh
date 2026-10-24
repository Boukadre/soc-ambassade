#!/usr/bin/env bash
# Trafic légitime : aucune IP bloquée, aucune alerte de blocage. Mesure des faux positifs sur la vraie chaîne.
# Navigation normale depuis Kali (~1 requête/s, sous le seuil de http-flood). Aucun appel Gemini si le test réussit.
set -u
. "$(dirname "$0")/../lib/soc-lab.sh"
require_kali
M=wazuh-wazuh.manager-1
cnt() { docker exec $M grep -c "\"id\":\"$1\"" /var/ossec/logs/alerts/alerts.json 2>/dev/null; }
unblock_kali; sleep 3
A110=$(cnt 100110); A111=$(cnt 100111); A112=$(cnt 100112); A101=$(cnt 100101)
PAGES=(/ /login.php /about.php /instructions.php /index.php /login.php /security.php /vulnerabilities/sqli/ /vulnerabilities/xss_r/ /)
N=0
for p in "${PAGES[@]}" "${PAGES[@]}"; do
  docker exec kali curl -s -o /dev/null -m 5 -A 'Mozilla/5.0 (X11; Linux x86_64) Firefox/120.0' "http://proxy$p"; N=$((N+1)); sleep 1
done
docker exec kali curl -s -o /dev/null -m 5 -X POST http://proxy/login.php -d 'username=admin&password=password&Login=Login'; N=$((N+1))
docker exec kali curl -s -o /dev/null -m 5 -G http://proxy/vulnerabilities/xss_r/ --data-urlencode 'name=Marie'; N=$((N+1))
sleep 15
B=$(docker exec proxy grep -cxF "$KALI_IP 1;" /etc/nginx/blocklist.conf 2>/dev/null)
D=$(( $(cnt 100110)-A110 + $(cnt 100111)-A111 + $(cnt 100112)-A112 + $(cnt 100101)-A101 ))
CODE=$(docker exec kali curl -s -o /dev/null -m 5 -w '%{http_code}' http://proxy/login.php)
echo "[*] $N requêtes légitimes depuis $KALI_IP ; alertes de détection : $D ; IP bloquée : ${B:-0}"
echo "METRIC requests=$N"; echo "METRIC fp_alerts=$D"; echo "METRIC fp_blocked=${B:-0}"
unblock_kali
if [ "${B:-0}" = 0 ] && [ "$D" = 0 ] && [ "$CODE" != 403 ]; then echo "PASS : $N requêtes légitimes, 0 alerte, 0 blocage (faux positifs : 0/$N)"; exit 0; fi
echo "FAIL : faux positif ($D alerte(s), blocage=${B:-0}, code final $CODE)"; exit 1
