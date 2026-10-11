#!/bin/sh
# Active Response Wazuh -> n8n webhook
# Lit le JSON de l'alerte sur stdin (format standard Wazuh AR), extrait l'IP, appelle n8n.
# Le corps envoyé garde les champs historiques (rule.id, rule.level, data.remote_addr)
# utilisés par le workflow de blocage, et ajoute l'entrée AR complète dans "wazuh_ar"
# (alerte Wazuh : description de la règle, agent, champs décodés, full_log) pour le triage IA.

read -r INPUT_JSON

ATTACKER_IP=$(echo "$INPUT_JSON" | grep -oE '"srcip":"[0-9.]+"' | cut -d'"' -f4)
if [ -z "$ATTACKER_IP" ]; then
  ATTACKER_IP=$(echo "$INPUT_JSON" | grep -oE '"remote_addr":"[0-9.]+"' | cut -d'"' -f4)
fi

RULE_ID=$(echo "$INPUT_JSON" | grep -oE '"id":"[0-9]+"' | head -1 | cut -d'"' -f4)
LEVEL=$(echo "$INPUT_JSON" | grep -oE '"level":[0-9]+' | head -1 | cut -d':' -f2)

if [ -n "$ATTACKER_IP" ]; then
  PAYLOAD=$(printf '{"rule":{"id":"%s","level":%s},"data":{"remote_addr":"%s"},"wazuh_ar":%s}' \
    "$RULE_ID" "${LEVEL:-0}" "$ATTACKER_IP" "$INPUT_JSON")
  curl -s -X POST http://n8n:5678/webhook/wazuh-alert \
    -H "Content-Type: application/json" \
    -d "$PAYLOAD" \
    >> /var/ossec/logs/active-responses.log 2>&1
  echo "$(date): Called n8n webhook for IP $ATTACKER_IP (rule $RULE_ID)" >> /var/ossec/logs/active-responses.log
  echo "$(date): payload (1500 premiers caractères) $(printf '%s' "$PAYLOAD" | cut -c1-1500)" >> /var/ossec/logs/active-responses.log
else
  echo "$(date): No IP found in alert, skipping" >> /var/ossec/logs/active-responses.log
fi