#!/usr/bin/env bash
# Slowloris (200 connexions lentes) -> règle 100205 -> blocage de l'IP -> connexions coupées par client_header_timeout.
# MITRE ATT&CK : T1499.002 (Service Exhaustion Flood). Pas d'isolation du serveur : l'attaque n'a aucun impact système (nginx bufferise les en-têtes).
# Labo isolé uniquement : bloque RÉELLEMENT l'IP de Kali. À lancer depuis la racine du dépôt (hôte).
set -u
. "$(dirname "$0")/../lib/soc-lab.sh"
require_kali
cleanup() { docker exec kali sh -c 'pkill slowhttptest' >/dev/null 2>&1; unblock_kali; }
trap cleanup EXIT
cleanup; sleep 3

AR_BEFORE=$(docker exec wazuh-wazuh.manager-1 grep -c "rule 100205" /var/ossec/logs/active-responses.log 2>/dev/null)
docker exec -d kali sh -c 'DURATION=40 sh /attacks/05-slowloris.sh >/tmp/slow.log 2>&1'
T0=$(date +%s)
echo "[*] slowloris lancé depuis $KALI_IP (200 connexions, 40 s)"

BLOCK_S=""
for i in $(seq 1 40); do
  if docker exec proxy grep -qxF "$KALI_IP 1;" /etc/nginx/blocklist.conf 2>/dev/null; then BLOCK_S=$(( $(date +%s) - T0 )); break; fi
  sleep 1
done
[ -z "$BLOCK_S" ] && { echo "FAIL : IP $KALI_IP non bloquée après 40 s"; exit 1; }
CODE=$(docker exec kali curl -s -o /dev/null -m 5 -w '%{http_code}' http://proxy/login.php)
[ "$CODE" = "403" ] || { echo "FAIL : IP présente dans la blocklist mais curl renvoie $CODE (attendu 403)"; exit 1; }
echo "[*] IP bloquée après $BLOCK_S s, nouvelle requête : $CODE"

CUT_S=""
for i in $(seq 1 40); do
  if [ "$(docker exec proxy sh /opt/soc/conn-count.sh | grep -c "src=$KALI_IP")" = "0" ]; then CUT_S=$(( $(date +%s) - T0 )); break; fi
  sleep 1
done
[ -z "$CUT_S" ] && { echo "FAIL : connexions de $KALI_IP toujours au-dessus du seuil après 40 s"; exit 1; }

AR_AFTER=$(docker exec wazuh-wazuh.manager-1 grep -c "rule 100205" /var/ossec/logs/active-responses.log 2>/dev/null)
[ "${AR_AFTER:-0}" -gt "${AR_BEFORE:-0}" ] || { echo "FAIL : aucune Active Response 100205 journalisée"; exit 1; }
echo "PASS : slowloris détecté (100205) et IP bloquée en $BLOCK_S s ; connexions sous le seuil après $CUT_S s"
