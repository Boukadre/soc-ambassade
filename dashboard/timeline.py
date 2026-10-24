#!/usr/bin/env python3
"""Timeline fusionnée de tous les composants depuis un instant donné (lecture seule). Usage : timeline.py <epoch_début> [IP]"""
import json, re, subprocess, sys, urllib.request
from datetime import datetime, timezone
T0 = float(sys.argv[1]); IP = sys.argv[2] if len(sys.argv) > 2 else '172.19.0.3'
sh = lambda *c: subprocess.run(c, capture_output=True, text=True, timeout=60).stdout
shs = lambda *c: subprocess.run(c, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=60).stdout
iso = lambda s: datetime.fromisoformat(s.replace('Z', '+00:00')).timestamp()
ev = []
def add(t, comp, txt):
    if t >= T0: ev.append((t, comp, txt[:110]))
for l in open('data/nginx-logs/access.json', errors='replace'):
    try: e = json.loads(l)
    except Exception: continue
    if e.get('remote_addr') == IP: add(iso(e['time']), 'nginx', f"{e['method']} {e['uri'][:50]} -> {e['status']}")
for l in sh('docker','exec','wazuh-wazuh.manager-1','sh','-c','tail -n 3000 /var/ossec/logs/alerts/alerts.json').splitlines():
    try: a = json.loads(l)
    except Exception: continue
    add(iso(a['timestamp'][:23] + '+00:00'), 'wazuh', f"règle {a['rule']['id']} ({a.get('agent',{}).get('name')})")
for l in sh('docker','exec','wazuh-wazuh.manager-1','sh','-c','tail -n 200 /var/ossec/logs/active-responses.log').splitlines():
    m = re.search(r'\}?([A-Z][a-z]{2} [A-Z][a-z]{2} +\d+ [\d:]+ UTC \d{4}): (.*)', l)
    if m: add(datetime.strptime(m.group(1), '%a %b %d %H:%M:%S UTC %Y').replace(tzinfo=timezone.utc).timestamp(), 'active-response', m.group(2))
for c, n in (('proxy','proxy block-ip'), ('isolator','isolateur')):
    for l in shs('docker','logs','-t','--since',str(int(T0-5)),c).splitlines():
        if (c == 'proxy' and 'block-ip' not in l) or ' ' not in l: continue
        a, b = l.split(' ', 1)
        try: add(iso(a[:19] + '+00:00'), n, b)
        except Exception: pass
out = sh('docker','exec','crowdsec','cscli','alerts','list','-o','json','--since','60m')
for a in (json.loads(out) if out.strip().startswith('[') else []): add(iso(a['created_at']), 'crowdsec', f"alerte {a['scenario']}")
tok = next(l.split('=',1)[1].strip() for l in open('infra/.env') if l.startswith('N8N_WEBHOOK_TOKEN='))
req = urllib.request.Request('http://127.0.0.1:5678/webhook/ai-decisions', headers={'X-SOC-Token': tok})
d = json.loads(urllib.request.urlopen(req, timeout=10).read()); d = d.get('decisions', d)
for e in d: add(iso(e['ts']), 'n8n-journal', f"{e.get('rule_id')} -> {e.get('decision')} (modèle : {e.get('model_decision')}) {e.get('action_status') or ''}")
rows = []
for t, c, x in sorted(ev):
    k = (int(t), c, x)
    if rows and rows[-1][0] == k: rows[-1][1] += 1
    else: rows.append([k, 1])
for (s, c, x), n in rows:
    print(f"{datetime.fromtimestamp(s,timezone.utc):%H:%M:%S}  {c:<16} {x}" + (f"  x{n}" if n > 1 else ""))
