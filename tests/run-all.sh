#!/usr/bin/env bash
# Régression de bout en bout du labo SOC : tests à verdict dans l'ordre, nettoyage entre chaque, rapport JSON + Markdown.
# Labo isolé uniquement : bloque réellement Kali et isole dvwa, puis restaure. À lancer depuis la racine du dépôt (hôte).
# Usage : tests/run-all.sh [--list] [--dry-run] [--only id1,id2]
set -u
cd "$(dirname "$0")/.." || exit 2
. tests/lib/soc-lab.sh

# id | où (host|kali) | script | MITRE | scénario
TESTS=(
  "block-api|host|tests/security/block-api.sh|-|API de blocage"
  "isolator-api|host|tests/security/isolator-api.sh|-|API d'isolation"
  "paths|host|dashboard/verify_paths.py|-|Trajets de l'architecture animée (cohérence avec les configurations)"
  "block-ttl|host|tests/security/block-ttl.sh|T1562|Expiration automatique des blocages (TTL)"
  "log-completeness|host|tests/security/log-completeness.sh|-|Complétude des journaux (règle témoin 100300)"
  "benign-traffic|host|tests/security/benign-traffic.sh|-|Trafic légitime : aucun faux positif"
  "webhook-auth|host|tests/security/webhook-auth.sh|T1190|Authentification des webhooks n8n"
  "https-proxy|host|tests/security/https-proxy.sh|T1040|Proxy TLS et en-têtes de sécurité"
  "crowdsec-link|host|tests/security/crowdsec-wazuh-link.sh|T1190|Lien WAF (CrowdSec) vers SIEM (Wazuh)"
  "bruteforce|host|tests/attacks/01b-bruteforce.sh|T1110.001|Brute force"
  "xss|kali|tests/attacks/02b-xss-probing.sh|T1190|XSS"
  "sqli|host|tests/attacks/03c-sqli-probing.sh|T1190|Injection SQL (évasions d'encodage)"
  "sqli-https|host|tests/attacks/03d-sqli-https.sh|T1190|Injection SQL via HTTPS (terminaison TLS au proxy)"
  "cmdi|kali|tests/attacks/03b-cmdi-probing.sh|T1190|Injection de commande"
  "webshell|host|tests/attacks/07-upload-webshell-correlation.sh|T1190,T1505.003|Upload frauduleux + webshell"
  "malware|host|tests/attacks/08-upload-malware-eicar.sh|T1105,T1505.003|Malware (EICAR)"
  "outbound|host|tests/attacks/06-outbound-tcp-isolation.sh|T1059.004|Commande système (connexion sortante)"
  "flood|host|tests/attacks/04b-ddos-flood.sh|T1499.002|DDoS (flood HTTP)"
  "dos-5xx|host|tests/attacks/04c-ddos-impact-5xx.sh|T1499|DDoS avec impact (5xx)"
  "slowloris|host|tests/attacks/05b-slowloris.sh|T1499.002|Slowloris"
  "waf-impact|host|tests/attacks/09-waf-impact-correlation.sh|T1190,T1059.004|Corrélation critique : détection WAF puis impact système en moins de 3 minutes"
  "notify-delay|host|tests/security/notify-delay.py|-|Délai de notification (détection vers alerte TheHive)"
)

DRY=0; LIST=0; ONLY=""
while [ $# -gt 0 ]; do case "$1" in
  --dry-run) DRY=1 ;; --list) LIST=1 ;; --only) ONLY="${2:-}"; shift ;;
  *) echo "option inconnue : $1"; exit 2 ;; esac; shift; done

if [ "$LIST" = 1 ]; then
  for t in "${TESTS[@]}"; do IFS='|' read -r id w s m d <<<"$t"
    printf '%-14s %-5s %-17s %-40s %s\n' "$id" "$w" "$m" "$d" "$([ -f "$s" ] && echo ok || echo 'À CRÉER')"; done
  exit 0
fi

TS=$(date +%Y%m%d-%H%M%S); OUT=tests/results/$TS; LAST=tests/results/.last-run
mkdir -p "$OUT" docs/test-runs
PRE_FAIL=0
ok() { printf '  [ok] %s\n' "$*"; }
ko() { printf '  [KO] %s\n' "$*"; PRE_FAIL=1; }

echo "== Pré-vérifications"
for c in proxy dvwa crowdsec clamav n8n isolator socket-proxy thehive wazuh-wazuh.manager-1 wazuh-wazuh.indexer-1; do
  [ "$(docker inspect -f '{{.State.Running}}' "$c" 2>/dev/null)" = true ] && ok "$c" || ko "$c arrêté"; done
require_kali; ok "kali ($KALI_IP)"
n=$(docker exec wazuh-wazuh.manager-1 /var/ossec/bin/agent_control -l | grep -c 'Active')
[ "$n" -ge 3 ] && ok "$n agents actifs" || ko "$n agents actifs (attendu 3)"
docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{end}}' dvwa | grep -q soc-app-net && ok "dvwa sur soc-app-net" || ko "dvwa hors de soc-app-net"
nb=$(docker exec proxy sh -c 'grep -c . /etc/nginx/blocklist.conf || true')
[ "$nb" = 0 ] && ok "blocklist vide" || ko "blocklist non vide ($nb ligne(s)) : la vider avant de lancer"
if [ -f "$LAST" ]; then age=$(( $(date +%s) - $(cat "$LAST") ))
  [ "$age" -ge 600 ] && ok "dernière exécution il y a $((age/60)) min" || ko "dernière exécution il y a $((age/60)) min : attendre 10 min (anti-doublon n8n)"; fi
[ "$PRE_FAIL" = 0 ] || [ "$DRY" = 1 ] || { echo "Pré-vérifications en échec : arrêt"; exit 2; }

between() {   # remet le labo dans un état neutre
  docker exec kali sh -c 'pkill -f slowhttptest; true' >/dev/null 2>&1
  unblock_kali; release_dvwa
  wait_agent_reconnect >/dev/null || echo "  [!] agent dvwa lent à se reconnecter"
}
trap 'echo; echo "interrompu : nettoyage"; between; exit 130' INT TERM

printf 'id\tstatus\tcode\tduration\tmitre\tscenario\tverdict\tmetrics\n' > "$OUT/summary.tsv"
FAILS=0
for t in "${TESTS[@]}"; do
  IFS='|' read -r id where script mitre desc <<<"$t"
  if [ -n "$ONLY" ]; then case " ${ONLY//,/ } " in *" $id "*) ;; *) continue ;; esac; fi
  echo; echo "== [$id] $desc ($mitre)"
  if [ ! -f "$script" ]; then
    echo "  SKIP : $script absent (à créer)"
    printf '%s\tSKIP\t-\t0\t%s\t%s\t%s\n' "$id" "$mitre" "$desc" "script à créer" >> "$OUT/summary.tsv"; continue
  fi
  [ "$DRY" = 1 ] && { echo "  (dry-run) $where : $script"; continue; }
  if [ "$id" = cmdi ] && [ -n "${LINK_END:-}" ]; then   # blackhole CrowdSec de 60 s : même scénario que crowdsec-link
    w=$(( 65 - ($(date +%s) - LINK_END) ))
    [ "$w" -gt 0 ] && { echo "  attente ${w}s (blackhole du scénario cmdi)"; sleep "$w"; }
  fi
  between; T0=$(date +%s)
  if [ "$where" = kali ]; then timeout 600 docker exec kali sh "/attacks/$(basename "$script")" > "$OUT/$id.log" 2>&1; rc=$?
  else case "$script" in *.py) runner=python3;; *) runner=bash;; esac; timeout 600 $runner "$script" > "$OUT/$id.log" 2>&1; rc=$?; fi
  dur=$(( $(date +%s) - T0 ))
  [ "$id" = crowdsec-link ] && LINK_END=$(date +%s)
  verdict=$(grep -E '^(PASS|FAIL)' "$OUT/$id.log" | tail -1 | tr '\t|' '  ')
  metrics=$(grep -E '^METRIC ' "$OUT/$id.log" | sed 's/^METRIC //' | tr '\n' ';')
  resp=$(printf '%s' "$verdict" | grep -oE 'en [0-9]+ s' | head -1 | grep -oE '[0-9]+')
  [ -n "$resp" ] && metrics="${metrics}resp_s=$resp;"
  if [ "$rc" = 0 ] && grep -q '^PASS' "$OUT/$id.log" && ! grep -q '^FAIL' "$OUT/$id.log"; then st=PASS; else st=FAIL; FAILS=$((FAILS+1)); fi
  printf '  %s (code %s, %s s) %s\n' "$st" "$rc" "$dur" "$verdict"
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$id" "$st" "$rc" "$dur" "$mitre" "$desc" "$verdict" "$metrics" >> "$OUT/summary.tsv"
done

[ "$DRY" = 1 ] && { echo; echo "dry-run terminé (aucune attaque lancée)"; exit 0; }
between; settle_unblock || echo "  [!] blocklist non vide en fin de passage"
date +%s > "$LAST"
python3 - "$OUT/summary.tsv" "$TS" <<'PY'
import csv, json, sys
rows = list(csv.DictReader(open(sys.argv[1]), delimiter='\t')); ts = sys.argv[2]
for r in rows:
    r['duration'] = int(r['duration'])
    m = {}
    for kv in (r.get('metrics') or '').split(';'):
        if '=' in kv:
            k, v = kv.split('=', 1)
            try:
                m[k] = float(v) if '.' in v else int(v)
            except ValueError:
                m[k] = v
    r['metrics'] = m
json.dump({'run': ts, 'results': rows}, open(f'docs/test-runs/run-{ts}.json', 'w'), ensure_ascii=False, indent=2)
n = {s: sum(r['status'] == s for r in rows) for s in ('PASS', 'FAIL', 'SKIP')}
md = [f'# Dernière régression : {ts}', '', f"PASS {n['PASS']} · FAIL {n['FAIL']} · SKIP {n['SKIP']}", '',
      '| Test | Scénario | MITRE | Statut | Durée (s) | Verdict |', '|---|---|---|---|---|---|']
md += [f"| {r['id']} | {r['scenario']} | {r['mitre']} | {r['status']} | {r['duration']} | {r['verdict']} |" for r in rows]
open('docs/test-runs/latest.md', 'w').write('\n'.join(md) + '\n'); print('\n'.join(md))
PY
[ "$FAILS" = 0 ]
