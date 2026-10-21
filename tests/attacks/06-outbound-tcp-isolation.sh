#!/usr/bin/env bash
# Règle Wazuh 100201 : connexion TCP sortante inattendue depuis dvwa -> isolation du serveur
# MITRE ATT&CK : T1059.004 (Unix Shell, reverse shell probable)
# Labo isolé uniquement : isole RÉELLEMENT dvwa puis le restaure. À lancer depuis la racine du dépôt (hôte).
set -u
release() {
  docker exec -e B='{"target":"dvwa","action":"release"}' isolator sh -c \
    'curl -s -m 20 -X POST -H "X-SOC-Token: $ISOLATOR_API_TOKEN" -H "Content-Type: application/json" --data "$B" http://127.0.0.1:9100/' >/dev/null
}
cleanup() { release; docker network disconnect soc-app-net kali 2>/dev/null; }
trap cleanup EXIT

docker network connect soc-app-net kali 2>/dev/null || true
KALI_IP=$(docker inspect -f '{{(index .NetworkSettings.Networks "soc-app-net").IPAddress}}' kali)
docker exec -d kali python3 -c "import socket,time; s=socket.socket(); s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1); s.bind(('0.0.0.0',4444)); s.listen(1); c,_=s.accept(); time.sleep(90)"
sleep 1
T0=$(date +%s)
docker exec -d dvwa python3 -c "import socket,time; s=socket.create_connection(('$KALI_IP',4444)); time.sleep(25)"
echo "[*] connexion sortante dvwa -> $KALI_IP:4444 ouverte à $(date -u +%T) UTC"

for i in $(seq 1 40); do
  nets=$(docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}' dvwa)
  if echo "$nets" | grep -q quarantine && ! echo "$nets" | grep -q app-net; then
    echo "PASS : dvwa isolé en $(( $(date +%s) - T0 )) s"; exit 0
  fi
  sleep 1
done
echo "FAIL : dvwa non isolé après 40 s"; exit 1
