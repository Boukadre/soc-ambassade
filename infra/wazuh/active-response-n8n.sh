#!/bin/sh
# Active Response Wazuh -> n8n.
# Avec IP (brute force...) : POST /webhook/wazuh-alert (blocage puis triage).
# Sans IP mais impact prouve (100200 webshell / 100201 reverse shell) : POST direct /webhook/ai-triage (isolation serveur).
read -r INPUT_JSON
LOG=/var/ossec/logs/active-responses.log
san() { tr -d '"\\' | tr '\n' ' '; }
ATTACKER_IP=$(echo "$INPUT_JSON" | grep -oE '"srcip":"[0-9.]+"' | cut -d'"' -f4)
[ -z "$ATTACKER_IP" ] && ATTACKER_IP=$(echo "$INPUT_JSON" | grep -oE '"remote_addr":"[0-9.]+"' | cut -d'"' -f4)
RULE_ID=$(echo "$INPUT_JSON" | grep -oE '"id":"[0-9]+"' | head -1 | cut -d'"' -f4)
LEVEL=$(echo "$INPUT_JSON" | grep -oE '"level":[0-9]+' | head -1 | cut -d':' -f2)
if [ -n "$ATTACKER_IP" ]; then
  PAYLOAD=$(printf '{"rule":{"id":"%s","level":%s},"data":{"remote_addr":"%s"},"wazuh_ar":%s}' \
    "$RULE_ID" "${LEVEL:-0}" "$ATTACKER_IP" "$INPUT_JSON")
  curl -s -X POST http://n8n:5678/webhook/wazuh-alert -H "Content-Type: application/json" -d "$PAYLOAD" >> "$LOG" 2>&1
  echo "$(date): wazuh-alert IP $ATTACKER_IP (rule $RULE_ID)" >> "$LOG"
elif [ "$RULE_ID" = "100200" ] || [ "$RULE_ID" = "100201" ]; then
  FILE=$(echo "$INPUT_JSON" | grep -oE '"path":"[^"]+"' | head -1 | cut -d'"' -f4 | san)
  AGENT=$(echo "$INPUT_JSON" | grep -oE '"name":"[^"]+"' | head -1 | cut -d'"' -f4 | san)
  DESC=$(echo "$INPUT_JSON" | grep -oE '"description":"[^"]+"' | head -1 | cut -d'"' -f4 | san)
  F1="F1: Wazuh regle $RULE_ID (niveau ${LEVEL:-0}) : ${DESC:-impact systeme}."
  F2="F2: Element concerne : ${FILE:-n/a} sur l'agent ${AGENT:-inconnu} (FIM temps reel)."
  F3="F3: Impact systeme prouve par une regle Wazuh dediee ($RULE_ID) ; aucune IP source dans l'evenement."
  PAYLOAD=$(printf '{"source":"wazuh","force":true,"rule_id":"%s","attacker_ip":"","block":null,"facts":["%s","%s","%s"]}' \
    "$RULE_ID" "$F1" "$F2" "$F3")
  curl -s -X POST http://n8n:5678/webhook/ai-triage -H "Content-Type: application/json" -d "$PAYLOAD" >> "$LOG" 2>&1
  echo "$(date): ai-triage impact rule $RULE_ID file ${FILE:-n/a}" >> "$LOG"
else
  echo "$(date): pas d'IP et pas une regle d'impact ($RULE_ID), ignore" >> "$LOG"
fi
