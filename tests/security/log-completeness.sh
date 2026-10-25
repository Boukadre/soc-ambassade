#!/usr/bin/env bash
# Complétude des journaux (slide 15, « 100 % des évènements ») : N requêtes marquées -> N lignes nginx -> N alertes Wazuh (règle témoin 100300).
# Mesure nginx -> agent -> manager -> moteur de règles. Cadence ~4 req/s, sous le seuil de soc/http-flood (10/s).
set -u
. "$(dirname "$0")/../lib/soc-lab.sh"
require_kali
M=wazuh-wazuh.manager-1; N=${1:-100}; ID=$(date +%s)
trap 'unblock_kali' EXIT
unblock_kali; sleep 3
c_nginx() { grep -c "logcount=$ID-" data/nginx-logs/access.json 2>/dev/null || true; }
c_siem()  { docker exec $M grep -c "logcount=$ID-" /var/ossec/logs/alerts/alerts.json 2>/dev/null || true; }
docker exec kali curl -s -o /dev/null -m 5 "http://proxy/login.php?logcount=$ID-0"
for i in $(seq 1 12); do sleep 2; [ "$(c_siem)" -ge 1 ] && break; done
[ "$(c_siem)" -ge 1 ] || { echo "FAIL : règle témoin 100300 non chargée ou non déclenchée (la mesure n'est pas valide)"; exit 1; }
docker exec kali sh -c "i=1; while [ \$i -le $N ]; do curl -s -o /dev/null -m 5 'http://proxy/login.php?logcount=$ID-'\$i; sleep 0.25; i=\$((i+1)); done"
S=$((N+1))
for i in $(seq 1 20); do sleep 2; [ "$(c_siem)" -ge "$S" ] && break; done
A=$(c_nginx); B=$(c_siem); BL=$(docker exec proxy grep -cxF "$KALI_IP 1;" /etc/nginx/blocklist.conf 2>/dev/null || true)
echo "METRIC logs_sent=$S"; echo "METRIC logs_nginx=$A"; echo "METRIC logs_siem=$B"
echo "[*] envoyées : $S | lignes nginx : $A | alertes Wazuh : $B | IP bloquée pendant le test : ${BL:-0}"
[ "${BL:-0}" = 0 ] || { echo "FAIL : une détection a bloqué l'IP pendant la mesure (mesure faussée)"; exit 1; }
if [ "$A" = "$S" ] && [ "$B" = "$S" ]; then echo "PASS : $S/$S événements arrivés au SIEM (100 %)"; exit 0; fi
echo "FAIL : perte ou doublon : nginx $A/$S, SIEM $B/$S"; exit 1
