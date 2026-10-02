#!/bin/sh
# Active Response Wazuh -> n8n webhook
# Lit le JSON de l'alerte sur stdin (format standard Wazuh AR), extrait l'IP, appelle n8n.

read -r INPUT_JSON

ATTACKER_IP=$(echo "$INPUT_JSON" | grep -oE '"srcip":"[0-9.]+"' | cut -d'"' -f4)
if [ -z "$ATTACKER_IP" ]; then
  ATTACKER_IP=$(echo "$INPUT_JSON" | grep -oE '"remote_addr":"[0-9.]+"' | cut -d'"' -f4)
fi

RULE_ID=$(echo "$INPUT_JSON" | grep -oE '"id":"[0-9]+"' | head -1 | cut -d'"' -f4)
LEVEL=$(echo "$INPUT_JSON" | grep -oE '"level":[0-9]+' | head -1 | cut -d':' -f2)

if [ -n "$ATTACKER_IP" ]; then
  curl -s -X POST http://n8n:5678/webhook/wazuh-alert \
    -H "Content-Type: application/json" \
    -d "{\"rule\":{\"id\":\"$RULE_ID\",\"level\":$LEVEL},\"data\":{\"remote_addr\":\"$ATTACKER_IP\"}}" \
    >> /var/ossec/logs/active-responses.log 2>&1
  echo "$(date): Called n8n webhook for IP $ATTACKER_IP (rule $RULE_ID)" >> /var/ossec/logs/active-responses.log
else
  echo "$(date): No IP found in alert, skipping" >> /var/ossec/logs/active-responses.log
fi
