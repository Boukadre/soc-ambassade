#!/usr/bin/env bash
# Enrichissement CTI : une IP publique de la blocklist communautaire CrowdSec doit produire un fait CTI au journal du triage.
# Aucun trafic vers cette IP (payload JSON seulement). Consomme 1 appel Gemini (plafond 30/h). Crée une alerte TheHive de test.
set -u
T=$(grep '^N8N_WEBHOOK_TOKEN=' infra/.env | cut -d= -f2-)
K=$(grep '^CROWDSEC_CTI_KEY=' infra/.env | cut -d= -f2-)
IP=$(docker exec crowdsec cscli decisions list -a --limit 1 -o raw | sed -n '2p' | cut -d, -f3 | sed 's/^Ip://')
case "$IP" in *.*.*.*) ;; *) echo "FAIL aucune IP dans la blocklist communautaire"; exit 1 ;; esac
LAPI=$(docker exec -e K="$K" n8n sh -c "wget -qO- --header=\"X-Api-Key: \$K\" 'http://crowdsec:8080/v1/decisions?ip=$IP'")
case "$LAPI" in *'"origin"'*) echo "PASS LAPI renvoie une décision pour $IP" ;; *) echo "FAIL LAPI sans décision pour $IP"; exit 1 ;; esac
RID=$(date +%s)
curl -s -m 20 -o /dev/null -X POST -H "Content-Type: application/json" -H "X-SOC-Token: $T" http://127.0.0.1:5678/webhook/ai-triage \
  -d "{\"source\":\"crowdsec\",\"attacker_ip\":\"$IP\",\"rule_id\":\"cti-test-$RID\",\"facts\":[\"F1: CrowdSec scénario soc/http-sqli-probing : 5 événements en 4 s.\"]}"
for i in $(seq 1 40); do
  sleep 2
  L=$(curl -s -H "X-SOC-Token: $T" http://127.0.0.1:5678/webhook/ai-decisions | RID="$RID" python3 -c "
import json, os, sys
d = json.load(sys.stdin)
if isinstance(d, dict): d = next((v for v in d.values() if isinstance(v, list)), [d])
for e in d[:5]:
    if e.get('rule_id') == 'cti-test-' + os.environ['RID']:
        print([l for l in str(e.get('facts_sent','')).splitlines() if 'blocklist communautaire' in l][:1] and 'OK')
        break
")
  [ "$L" = "['OK']" ] || [ "$L" = "True" ] && { echo "PASS fait CTI présent au journal ($((i*2)) s)"; exit 0; }
  case "$L" in *OK*) echo "PASS fait CTI présent au journal ($((i*2)) s)"; exit 0 ;; esac
done
echo "FAIL fait CTI absent du journal après 80 s"; exit 1
