#!/usr/bin/env bash
# Brute force : rafale de POST /login.php (0,5 s d'écart, 40 max) -> 100100 puis 100101 -> blocage de l'IP par n8n (403).
# MITRE ATT&CK : T1110.001 (Password Guessing). Pas d'isolation : aucun impact système.
# Labo isolé uniquement : bloque RÉELLEMENT l'IP de Kali. À lancer depuis la racine du dépôt (hôte).
set -u
. "$(dirname "$0")/../lib/soc-lab.sh"
require_kali
M=wazuh-wazuh.manager-1
cnt() { docker exec $M grep -c "\"id\":\"$1\"" /var/ossec/logs/alerts/alerts.json 2>/dev/null; }
trap 'unblock_kali' EXIT
unblock_kali; sleep 3

AR_BEFORE=$(docker exec $M grep -c "rule 100101" /var/ossec/logs/active-responses.log 2>/dev/null)
A100=$(cnt 100100); A101=$(cnt 100101)
T0=$(date +%s); N=0; BLOCK_N=""
for i in $(seq 1 40); do
  code=$(docker exec kali curl -s -o /dev/null -m 5 -w '%{http_code}' -X POST http://proxy/login.php -d "username=admin&password=essai$i&Login=Login")
  N=$i
  [ "$code" = "403" ] && { BLOCK_N=$i; break; }
  sleep 0.5
done
BLOCK_S=$(( $(date +%s) - T0 ))
sleep 2
D100=$(( $(cnt 100100) - A100 )); D101=$(( $(cnt 100101) - A101 ))
echo "[*] $N tentatives depuis $KALI_IP ; alertes 100100 : +$D100, 100101 : +$D101"
if [ -z "$BLOCK_N" ]; then
  [ "$D101" -gt 0 ] && echo "FAIL : 100101 générée mais aucun 403 après $N tentatives (déduplication n8n ou chaîne AR)" \
                    || echo "FAIL : aucune alerte 100101 après $N tentatives (défaut de détection)"
  exit 1
fi
AR_AFTER=$(docker exec $M grep -c "rule 100101" /var/ossec/logs/active-responses.log 2>/dev/null)
[ "${AR_AFTER:-0}" -gt "${AR_BEFORE:-0}" ] || { echo "FAIL : 403 constaté mais aucune Active Response 100101 journalisée"; exit 1; }
echo "PASS : brute force détecté (100101), IP bloquée au bout de $BLOCK_N tentatives ($BLOCK_S s)"
