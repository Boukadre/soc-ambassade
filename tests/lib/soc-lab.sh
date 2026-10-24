# Fonctions communes aux tests qui pilotent le labo depuis l'hôte (à sourcer : . tests/lib/soc-lab.sh).
require_kali() {
  [ "$(docker inspect -f '{{.State.Running}}' kali 2>/dev/null)" = "true" ] || { echo "kali non démarré : docker compose -f infra/docker-compose.yml --profile attack up -d kali"; exit 2; }
  KALI_IP=$(docker inspect -f '{{(index .NetworkSettings.Networks "soc-edge-net").IPAddress}}' kali)
}
release_dvwa() {
  docker exec -e B='{"target":"dvwa","action":"release"}' isolator sh -c \
    'curl -s -m 20 -X POST -H "X-SOC-Token: $ISOLATOR_API_TOKEN" -H "Content-Type: application/json" --data "$B" http://127.0.0.1:9100/' >/dev/null
}
unblock_kali() {
  docker exec proxy sh -c "grep -vxF '$KALI_IP 1;' /etc/nginx/blocklist.conf > /tmp/bl.new; cat /tmp/bl.new > /etc/nginx/blocklist.conf; nginx -s reload" >/dev/null 2>&1
  docker exec crowdsec cscli decisions delete --ip "$KALI_IP" >/dev/null 2>&1
}
# Après un changement de réseau de dvwa, l'agent met jusqu'à ~60 s à se reconnecter : on attend un keepalive postérieur.
wait_agent_reconnect() {
  local aid t_ref ka
  aid=$(docker exec wazuh-wazuh.manager-1 /var/ossec/bin/agent_control -l | sed -n 's/.*ID: \([0-9]*\), Name: dvwa.*/\1/p')
  t_ref=$(date +%s)
  for i in $(seq 1 90); do
    ka=$(docker exec wazuh-wazuh.manager-1 /var/ossec/bin/agent_control -i "$aid" 2>/dev/null | awk '/Last keep alive/ {print $NF}')
    [ "${ka:-0}" -gt "$t_ref" ] && return 0
    sleep 1
  done
  echo "[!] agent dvwa non reconnecté après 90 s"; return 1
}
# Nettoyage final : des blocages asynchrones (CrowdSec/Wazuh -> n8n -> API du proxy) peuvent arriver après un déblocage.
# On débloque tant que la blocklist se remplit et on attend 10 s consécutives à 0 (60 s max).
settle_unblock() {
  local quiet=0 n
  for _ in $(seq 1 60); do
    n=$(docker exec proxy sh -c 'grep -c . /etc/nginx/blocklist.conf || true')
    if [ "${n:-0}" = 0 ]; then quiet=$((quiet+1)); else unblock_kali; quiet=0; fi
    [ "$quiet" -ge 10 ] && return 0
    sleep 1
  done
  echo "[!] blocklist non vide après 60 s"; return 1
}
