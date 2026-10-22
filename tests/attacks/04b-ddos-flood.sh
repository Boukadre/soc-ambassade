#!/usr/bin/env bash
# DoS applicatif (HTTP flood) : trop de requêtes depuis une même IP -> scénario CrowdSec soc/http-flood -> blocage de l'IP.
# Réutilise le générateur 04-ddos.sh (monté dans kali). MITRE ATT&CK : T1499.002 (Service Exhaustion Flood).
# Labo isolé uniquement : charge bornée (300 requêtes, 10 en parallèle) de kali vers le proxy ; bloque RÉELLEMENT l'IP de Kali
# puis la débloque. À lancer depuis la racine du dépôt (hôte).
set -u
[ "$(docker inspect -f '{{.State.Running}}' kali 2>/dev/null)" = "true" ] || { echo "kali non démarré : docker compose -f infra/docker-compose.yml --profile attack up -d kali"; exit 2; }
KALI_IP=$(docker inspect -f '{{(index .NetworkSettings.Networks "soc-edge-net").IPAddress}}' kali)
unblock() {
  docker exec proxy sh -c "grep -vxF '$KALI_IP 1;' /etc/nginx/blocklist.conf > /tmp/bl.new; cat /tmp/bl.new > /etc/nginx/blocklist.conf; nginx -s reload" >/dev/null 2>&1
  docker exec crowdsec cscli decisions delete --ip "$KALI_IP" >/dev/null 2>&1
}
trap unblock EXIT
unblock
code() { docker exec kali curl -s -o /dev/null -m 5 -w '%{http_code}' http://proxy/login.php; }
docker exec crowdsec cscli scenarios list -o raw | grep -q 'soc/http-flood' || { echo "FAIL : scénario soc/http-flood non chargé"; exit 1; }

echo "[*] 1/3 trafic normal (20 requêtes à ~3/s) : aucun blocage attendu"
for i in $(seq 1 20); do
  [ "$(code)" = "403" ] && { echo "FAIL : faux positif, trafic normal bloqué"; exit 1; }
  sleep 0.3
done

echo "[*] 2/3 flood depuis $KALI_IP (générateur 04-ddos.sh)"
T0=$(date +%s)
docker exec -e REQUESTS=300 -e CONCURRENCY=10 kali sh /attacks/04-ddos.sh

echo "[*] 3/3 attente du blocage"
for i in $(seq 1 40); do
  if [ "$(code)" = "403" ]; then
    n=$(docker exec crowdsec cscli alerts list --ip "$KALI_IP" --since 10m -o json 2>/dev/null | grep -c 'soc/http-flood')
    if [ "${n:-0}" -ge 1 ]; then echo "PASS : flood détecté (soc/http-flood), IP $KALI_IP bloquée (403) en $(( $(date +%s) - T0 )) s"; exit 0; fi
    echo "FAIL : IP bloquée mais par un autre scénario que soc/http-flood"; docker exec crowdsec cscli alerts list --ip "$KALI_IP" --since 10m; exit 1
  fi
  sleep 1
done
echo "FAIL : IP non bloquée après 40 s"; exit 1
