#!/usr/bin/env bash
# Corrélation critique (cours, projet 3) : détection WAF puis impact système (reverse shell) en moins de 3 minutes -> gravité critique.
# MITRE ATT&CK : T1190 puis T1059.004. Bloque RÉELLEMENT l'IP de Kali et isole dvwa, puis restaure. Hôte, racine du dépôt, ~1,5 min.
set -u
. "$(dirname "$0")/../lib/soc-lab.sh"
require_kali
D=$(dirname "$0")
trap 'release_dvwa; unblock_kali' EXIT
TOKEN=$(grep '^N8N_WEBHOOK_TOKEN=' infra/.env | cut -d= -f2-)
unblock_kali; sleep 65   # blackhole de 1 min du scénario soc/http-cmdi-probing
T0=$(date +%s)
echo "[*] 1/2 sonde d'injection de commande (détection WAF), 2/2 connexion sortante de dvwa (impact système)"
docker exec -i kali sh -s < "$D/03b-cmdi-probing.sh" > /tmp/waf-impact-cmdi.log 2>&1 || { echo "FAIL : stimulus WAF en échec : $(tail -1 /tmp/waf-impact-cmdi.log)"; exit 1; }
T1=$(date +%s)
bash "$D/06-outbound-tcp-isolation.sh" > /tmp/waf-impact-out.log 2>&1 || { echo "FAIL : stimulus d'impact en échec : $(tail -1 /tmp/waf-impact-out.log)"; exit 1; }
python3 - "$T0" "$T1" "$TOKEN" <<'PY'
import json, sys, time, urllib.request
from datetime import datetime
t0, t1, tok = float(sys.argv[1]), float(sys.argv[2]), sys.argv[3]
def journal():
    req = urllib.request.Request('http://127.0.0.1:5678/webhook/ai-decisions', headers={'X-SOC-Token': tok})
    d = json.loads(urllib.request.urlopen(req, timeout=10).read())
    return d.get('decisions', d) if isinstance(d, dict) else d
ts = lambda e: datetime.fromisoformat(e['ts'].replace('Z', '+00:00')).timestamp()
e = None
for _ in range(40):
    e = next((x for x in journal() if str(x.get('rule_id')) == '100201' and ts(x) >= t1 - 5), None)
    if e: break
    time.sleep(2)
if not e:
    print('FAIL : aucune décision 100201 au journal après 80 s'); sys.exit(1)
w = e.get('waf_impact') or {}; g = e.get('guardrails') or []; age = w.get('age_s'); since = ts(e) - t0
print(f"[*] décision 100201 : {e.get('decision')}, gravité {e.get('severity')}, corrélation {w or 'aucune'}, garde-fous {g}")
ok = (e.get('decision') == 'isolate_server' and e.get('severity') == 'critical' and 'waf_then_impact_critical' in g
      and isinstance(age, (int, float)) and 0 <= age <= since + 2 and str(w.get('waf_rule', '')).startswith('soc/http-cmdi'))
print(f'METRIC waf_impact_age_s={age}')
print(f"PASS : détection WAF ({w.get('waf_rule')}) puis impact système (100201) à {age} s d'intervalle : gravité critique, isolation inchangée" if ok else 'FAIL : corrélation absente, tardive ou gravité non critique')
sys.exit(0 if ok else 1)
PY
