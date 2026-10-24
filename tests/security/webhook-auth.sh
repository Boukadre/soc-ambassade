#!/usr/bin/env bash
# Authentification des webhooks n8n (en-tête X-SOC-Token) : sans jeton et mauvais jeton refusés, bon jeton accepté (lecture seule).
# Aucune attaque, aucune IP bloquée. À lancer depuis la racine du dépôt (hôte).
set -u
TOKEN=$(grep '^N8N_WEBHOOK_TOKEN=' infra/.env | cut -d= -f2-)
B=http://127.0.0.1:5678/webhook
fail=0
code() { curl -s -o /dev/null -m 10 -w '%{http_code}' "$@"; }
refused() { case "$2" in 401|403) echo "PASS $1 -> $2" ;; *) echo "FAIL $1 -> $2 (attendu 401/403)"; fail=1 ;; esac; }
for e in wazuh-alert crowdsec-alert ai-triage; do
  refused "$e sans jeton"     "$(code -X POST -H 'Content-Type: application/json' -d '{}' "$B/$e")"
  refused "$e mauvais jeton"  "$(code -X POST -H 'Content-Type: application/json' -H 'X-SOC-Token: mauvais' -d '{}' "$B/$e")"
done
refused "ai-decisions sans jeton"    "$(code "$B/ai-decisions")"
refused "ai-decisions mauvais jeton" "$(code -H 'X-SOC-Token: mauvais' "$B/ai-decisions")"
c=$(code -H "X-SOC-Token: $TOKEN" "$B/ai-decisions")
if [ "$c" = 200 ]; then echo "PASS ai-decisions bon jeton -> 200"; else echo "FAIL ai-decisions bon jeton -> $c (attendu 200)"; fail=1; fi
exit $fail
