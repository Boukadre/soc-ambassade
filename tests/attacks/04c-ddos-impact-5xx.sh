#!/usr/bin/env bash
# Impact système d'un DoS : le serveur applicatif ne répond plus (502) aux requêtes d'une même IP
# -> règle 100204 -> blocage de l'IP + isolation du serveur. MITRE ATT&CK : T1499 (Endpoint Denial of Service).
# PANNE SIMULÉE : Apache est arrêté dans dvwa puis redémarré (un flood réel est bloqué en 2 s, avant tout impact : voir 04b).
# Labo isolé uniquement : bloque RÉELLEMENT l'IP de Kali et isole dvwa, puis restaure. À lancer depuis la racine du dépôt (hôte).
set -u
. "$(dirname "$0")/../lib/soc-lab.sh"
require_kali
cleanup() { release_dvwa; sleep 3; docker exec dvwa apache2ctl -k start >/dev/null 2>&1; unblock_kali; }
trap cleanup EXIT
cleanup
wait_agent_reconnect || exit 1

docker exec dvwa apache2ctl -k stop >/dev/null 2>&1; sleep 2
echo "[*] Apache arrêté dans dvwa (panne simulée) ; 8 requêtes depuis $KALI_IP, codes reçus :"
T0=$(date +%s)
for i in $(seq 1 8); do
  printf '%s ' "$(docker exec kali curl -s -o /dev/null -m 5 -w '%{http_code}' http://proxy/login.php)"; sleep 1
done; echo

for i in $(seq 1 60); do
  nets=$(docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}' dvwa)
  blocked=$(docker exec proxy grep -cxF "$KALI_IP 1;" /etc/nginx/blocklist.conf 2>/dev/null)
  if echo "$nets" | grep -q quarantine && ! echo "$nets" | grep -q app-net && [ "${blocked:-0}" -ge 1 ]; then
    echo "PASS : dégradation de service détectée (5xx), IP $KALI_IP bloquée et dvwa isolé en $(( $(date +%s) - T0 )) s"; exit 0
  fi
  sleep 1
done
echo "FAIL : blocage et isolation non constatés après 60 s"; exit 1
