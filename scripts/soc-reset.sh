#!/usr/bin/env bash
# Remet le labo « prêt à être attaqué » : blocklist vidée, bans locaux CrowdSec supprimés (jamais ceux de la communauté), DVWA libéré.
# Usage : ./scripts/soc-reset.sh [IP|--keep]
#   IP       libère uniquement cette IP (les autres attaquants restent bloqués)
#   (défaut) reset global + redémarrage de CrowdSec (vide les blackholes : mesuré)
#   --keep   reset global sans redémarrer CrowdSec
set -u
cd "$(dirname "$0")/.."
. tests/lib/soc-lab.sh
ONE=""; FRESH=1   # reset global : CrowdSec redémarré par défaut (blackhole mesuré : sans cela, la même attaque relancée aussitôt n'est pas bloquée)
case "${1:-}" in
  '') ;;
  --fresh) FRESH=1 ;;
  --keep) FRESH=0 ;;
  *) FRESH=0; ONE=$1; printf '%s' "$ONE" | grep -qE '^([0-9]{1,3}\.){3}[0-9]{1,3}$' || { echo "usage : soc-reset.sh [IP|--keep]"; exit 2; } ;;
esac

if [ -n "$ONE" ]; then
  docker exec -e L="$ONE 1;" proxy sh -c 'flock -w 5 /tmp/block-ip.lock sh -c "grep -vxF \"\$L\" /etc/nginx/blocklist.conf > /tmp/bl.new; cat /tmp/bl.new > /etc/nginx/blocklist.conf; nginx -s reload"' >/dev/null 2>&1
  docker exec crowdsec cscli decisions delete --ip "$ONE" >/dev/null 2>&1
else
  docker exec proxy sh -c 'flock -w 5 /tmp/block-ip.lock sh -c "cat /dev/null > /etc/nginx/blocklist.conf; nginx -s reload"' >/dev/null 2>&1
  for ip in $(docker exec crowdsec cscli decisions list -o raw 2>/dev/null | tail -n +2 | cut -d, -f3 | sed -n 's/^Ip://p' | sort -u); do
    docker exec crowdsec cscli decisions delete --ip "$ip" >/dev/null 2>&1
  done
fi
if docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}' dvwa | grep -q quarantine; then
  echo "DVWA isolé : libération"; release_dvwa; wait_agent_reconnect
fi
[ "$FRESH" = 1 ] && { docker restart crowdsec >/dev/null; sleep 10; echo "CrowdSec redémarré"; }

echo "== État"
echo "blocklist proxy      : $(docker exec proxy sh -c 'grep -c . /etc/nginx/blocklist.conf || true') ligne(s)"
echo "bans locaux CrowdSec : $(docker exec crowdsec cscli decisions list -o raw 2>/dev/null | tail -n +2 | grep -c '^[0-9]')"
echo "DVWA                 : $(docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}' dvwa)"
echo "proxy -> DVWA        : HTTP $(curl -s -o /dev/null -m 5 -w '%{http_code}' http://127.0.0.1:8080/login.php) (attendu 200)"
