#!/usr/bin/env python3
"""Délai de notification (slide 15) : détection -> création de l'alerte TheHive, pour les décisions récentes du journal n8n.
Détection = premier événement de la même règle dans les 120 s précédant l'écriture au journal (alerte Wazuh ou alerte CrowdSec).
Notification = _createdAt de l'alerte TheHive, lue par son identifiant. Lecture seule. Clé : THEHIVE_API_KEY (environnement ou .env)."""
import json, os, statistics, subprocess, sys, urllib.request
from datetime import datetime, timezone

WIN = int(os.environ.get('NOTIFY_WINDOW_MIN', '25'))
SLA = {'critical': 7200, 'high': 14400, 'medium': 21600, 'low': 21600}   # slide 15, lus comme des maximums (à confirmer)
TEST = ('ab-eval', 'cti-test', 'manual', 'haiku-test', 'thehive-fix')   # règles de test injectées à la main : aucun événement de détection réel
iso = lambda s: datetime.fromisoformat(s.replace('Z', '+00:00')).timestamp()
sh = lambda *c: subprocess.run(c, capture_output=True, text=True, timeout=90).stdout

def env(name):
    if os.environ.get(name):
        return os.environ[name]
    for f in ('.env', 'infra/.env'):
        try:
            for l in open(f):
                if l.startswith(name + '='):
                    return l.split('=', 1)[1].strip()
        except OSError:
            pass
    return ''

def get(url, headers):
    return json.loads(urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=15).read())

def fail(msg):
    print('FAIL : ' + msg)
    sys.exit(1)

key, tok = env('THEHIVE_API_KEY'), env('N8N_WEBHOOK_TOKEN')
if not key: fail("THEHIVE_API_KEY absente de .env (clé de l'utilisateur TheHive utilisé par n8n)")
if not tok: fail('N8N_WEBHOOK_TOKEN absent de infra/.env')

d = get('http://127.0.0.1:5678/webhook/ai-decisions', {'X-SOC-Token': tok})
d = d.get('decisions', d) if isinstance(d, dict) else d
now = datetime.now(timezone.utc).timestamp()
ents = [e for e in d if now - iso(e['ts']) <= WIN * 60 and not str(e.get('rule_id', '')).startswith(TEST)]
if not ents: fail(f'aucune décision réelle dans les {WIN} dernières minutes (relancer run-all ou élargir NOTIFY_WINDOW_MIN)')

ev = {}
for l in sh('docker', 'exec', 'wazuh-wazuh.manager-1', 'sh', '-c', 'tail -n 8000 /var/ossec/logs/alerts/alerts.json').splitlines():
    try:
        a = json.loads(l)
        ev.setdefault(str(a['rule']['id']), []).append(iso(a['timestamp'][:23] + '+00:00'))
    except Exception:
        pass
out = sh('docker', 'exec', 'crowdsec', 'cscli', 'alerts', 'list', '-o', 'json', '--since', f'{WIN + 10}m')
try:
    for a in (json.loads(out) if out.strip().startswith('[') else []):
        ev.setdefault(a['scenario'], []).append(iso(a['created_at']))
except Exception:
    pass

H = {'Authorization': 'Bearer ' + key}
rows, skipped, bad = [], [], []
for e in sorted(ents, key=lambda x: x['ts']):
    r, th = str(e['rule_id']), e.get('thehive') or {}
    if th.get('status') != 'created' or not th.get('alert_id'):
        skipped.append(f"{r}:{th.get('status')}")
        continue
    tj = iso(e['ts'])
    cand = [t for t in ev.get(r, []) if tj - 120 <= t <= tj + 1]
    if not cand:
        bad.append(f'{r} : aucun événement de détection dans les 120 s avant le journal')
        continue
    try:
        c = get('http://127.0.0.1:9000/thehive/api/v1/alert/' + th['alert_id'], H)['_createdAt'] / 1000
    except Exception as x:
        bad.append(f'{r} : lecture TheHive impossible ({type(x).__name__} : {x})')
        continue
    rows.append((r, e.get('severity') or '?', min(cand), c))

print('| règle | gravité | détection (UTC) | délai détection → alerte TheHive |\n|---|---|---|---|')
for r, s, t, c in rows:
    print(f'| {r} | {s} | {datetime.fromtimestamp(t, timezone.utc):%H:%M:%S} | {c - t:.1f} s |')
print(f'Sans alerte TheHive créée (dédoublonnée ou erreur) : {skipped or "aucune"}')
if not rows: fail(f"aucune alerte mesurable : {len(ents)} décisions, non créées {skipped or 'aucune'}, jointures impossibles {bad or 'aucune'}")
errs = [x for x in skipped if not x.endswith(':duplicate')]
if errs: fail('création d\'alerte TheHive en échec : ' + ', '.join(errs))
dl = [c - t for _, _, t, c in rows]
print(f'METRIC notify_n={len(dl)}'); print(f'METRIC notify_median_s={statistics.median(dl):.1f}'); print(f'METRIC notify_max_s={max(dl):.1f}'); print(f'METRIC notify_skipped={len(skipped)}')
if bad: fail('jointure impossible : ' + ' ; '.join(bad))
if min(dl) < 0: fail('délai négatif : horloges incohérentes ou détection mal jointe')
late = [r for r, s, t, c in rows if c - t > SLA.get(s, 21600)]
if late: fail(f'délai supérieur à la cible de la slide 15 pour : {late}')
print(f'PASS : {len(dl)} notifications, délai médian {statistics.median(dl):.1f} s, maximum {max(dl):.1f} s (cibles : 2 h critique, 4 h élevée, 6 h sinon, lues comme des maximums)')
