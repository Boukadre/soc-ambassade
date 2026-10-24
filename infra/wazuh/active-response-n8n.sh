#!/bin/sh
# Active Response Wazuh -> n8n.
# Avec IP (brute force...) : POST /webhook/wazuh-alert (blocage puis triage).
# 100200 sans IP : corrélation avec les uploads vus par le proxy (règle 100102, fenêtre 180 s). Si une IP est trouvée,
#   chemin « avec IP » (blocage de l'uploadeur + isolation du serveur) avec un champ "correlation".
# Impact prouvé sans IP (100200 sans uploadeur / 100201) : POST direct /webhook/ai-triage (isolation serveur).
# DRY_RUN=1 : affiche la décision de routage et sort (tests).
read -r INPUT_JSON
LOG=/var/ossec/logs/active-responses.log
ALERTS=/var/ossec/logs/alerts/alerts.json
PY=/var/ossec/framework/python/bin/python3
WINDOW=180
TOKEN=$(cat /etc/soc/n8n-token 2>/dev/null)
san() { tr -d '"\\' | tr '\n' ' '; }

# Dernier upload (règle 100102) dans la fenêtre -> "IP age_s nb_requetes nb_ip_distinctes"
find_uploader() {
  "$PY" - "$ALERTS" "$WINDOW" <<'PYEOF'
import sys, json, os
from datetime import datetime, timezone
path, window = sys.argv[1], int(sys.argv[2])
now = datetime.now(timezone.utc)
seen = []
try:
    size = os.path.getsize(path)
    with open(path, 'rb') as f:
        f.seek(max(0, size - 4 * 1024 * 1024))
        lines = f.read().decode('utf-8', 'replace').splitlines()
    for line in lines:
        if '"id":"100102"' not in line:
            continue
        try:
            a = json.loads(line)
        except Exception:
            continue
        if (a.get('rule') or {}).get('id') != '100102':
            continue
        ip = (a.get('data') or {}).get('remote_addr', '')
        try:
            t = datetime.strptime(a.get('timestamp', ''), '%Y-%m-%dT%H:%M:%S.%f%z')
        except Exception:
            continue
        age = (now - t).total_seconds()
        if -5 <= age <= window and ip.count('.') == 3 and ip.replace('.', '').isdigit():
            seen.append((age, ip))
except Exception:
    pass
if seen:
    seen.sort()
    print('%s %d %d %d' % (seen[0][1], max(0, round(seen[0][0])), len(seen), len({i for _, i in seen})))
PYEOF
}

ATTACKER_IP=$(echo "$INPUT_JSON" | grep -oE '"srcip":"[0-9.]+"' | cut -d'"' -f4)
[ -z "$ATTACKER_IP" ] && ATTACKER_IP=$(echo "$INPUT_JSON" | grep -oE '"remote_addr":"[0-9.]+"' | cut -d'"' -f4)
RULE_ID=$(echo "$INPUT_JSON" | grep -oE '"id":"[0-9]+"' | head -1 | cut -d'"' -f4)
# 100205 (slowloris) : pas de srcip, l'IP est dans le full_log sous la forme src=<ip>
if [ -z "$ATTACKER_IP" ] && [ "$RULE_ID" = "100205" ]; then
  ATTACKER_IP=$(echo "$INPUT_JSON" | grep -oE 'src=[0-9.]+' | head -1 | cut -d= -f2)
fi
LEVEL=$(echo "$INPUT_JSON" | grep -oE '"level":[0-9]+' | head -1 | cut -d':' -f2)

CORR=""
if [ -z "$ATTACKER_IP" ] && { [ "$RULE_ID" = "100200" ] || [ "$RULE_ID" = "100203" ]; }; then
  # le journal nginx est écrit après la fin de la requête : 100102 peut arriver juste après l'alerte FIM -> 3 essais
  for _ in 1 2 3; do
    CORR=$(find_uploader)
    [ -n "$CORR" ] && break
    sleep 2
  done
fi
if [ -n "$DRY_RUN" ]; then echo "RULE=$RULE_ID IP=${ATTACKER_IP:-none} CORR=${CORR:-none}"; exit 0; fi

if [ -n "$ATTACKER_IP" ]; then
  PAYLOAD=$(printf '{"rule":{"id":"%s","level":%s},"data":{"remote_addr":"%s"},"wazuh_ar":%s}' \
    "$RULE_ID" "${LEVEL:-0}" "$ATTACKER_IP" "$INPUT_JSON")
  curl -s -X POST http://n8n:5678/webhook/wazuh-alert -H "Content-Type: application/json" -H "X-SOC-Token: $TOKEN" -d "$PAYLOAD" >> "$LOG" 2>&1
  echo "$(date): wazuh-alert IP $ATTACKER_IP (rule $RULE_ID)" >> "$LOG"
elif [ -n "$CORR" ]; then
  set -- $CORR
  PAYLOAD=$(printf '{"rule":{"id":"%s","level":%s},"data":{"remote_addr":"%s"},"correlation":{"type":"upload_then_webshell","upload_ip":"%s","age_s":%s,"requests":%s,"distinct_ips":%s,"window_s":%s},"wazuh_ar":%s}' \
    "$RULE_ID" "${LEVEL:-0}" "$1" "$1" "$2" "$3" "$4" "$WINDOW" "$INPUT_JSON")
  curl -s -X POST http://n8n:5678/webhook/wazuh-alert -H "Content-Type: application/json" -H "X-SOC-Token: $TOKEN" -d "$PAYLOAD" >> "$LOG" 2>&1
  echo "$(date): wazuh-alert correlated uploader IP $1 (rule $RULE_ID, upload $2 s avant, $3 requete(s), $4 IP)" >> "$LOG"
elif [ "$RULE_ID" = "100200" ] || [ "$RULE_ID" = "100201" ] || [ "$RULE_ID" = "100203" ]; then
  FILE=$(echo "$INPUT_JSON" | grep -oE '"path":"[^"]+"' | head -1 | cut -d'"' -f4 | san)
  AGENT=$(echo "$INPUT_JSON" | grep -oE '"name":"[^"]+"' | head -1 | cut -d'"' -f4 | san)
  DESC=$(echo "$INPUT_JSON" | grep -oE '"description":"[^"]+"' | head -1 | cut -d'"' -f4 | san)
  F1="F1: Wazuh regle $RULE_ID (niveau ${LEVEL:-0}) : ${DESC:-impact systeme}."
  F2="F2: Element concerne : ${FILE:-n/a} sur l'agent ${AGENT:-inconnu} (FIM temps reel)."
  F3="F3: Impact systeme prouve par une regle Wazuh dediee ($RULE_ID) ; aucune IP source dans l'evenement."
  PAYLOAD=$(printf '{"source":"wazuh","force":true,"rule_id":"%s","attacker_ip":"","block":null,"facts":["%s","%s","%s"]}' \
    "$RULE_ID" "$F1" "$F2" "$F3")
  curl -s -X POST http://n8n:5678/webhook/ai-triage -H "Content-Type: application/json" -H "X-SOC-Token: $TOKEN" -d "$PAYLOAD" >> "$LOG" 2>&1
  echo "$(date): ai-triage impact rule $RULE_ID file ${FILE:-n/a}" >> "$LOG"
else
  echo "$(date): pas d'IP et pas une regle d'impact ($RULE_ID), ignore" >> "$LOG"
fi
