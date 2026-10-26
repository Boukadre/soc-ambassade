#!/usr/bin/env python3
"""Faits d'architecture pour les diagrammes -> claude/sources-diagrammes.md (compose, réseaux Docker, trajets, connexions n8n). Secrets masqués."""
import datetime, glob, json, os, re, subprocess
from pathlib import Path
os.chdir(Path(__file__).resolve().parent.parent)
sh = lambda *c: subprocess.run(c, capture_output=True, text=True).stdout.strip()
MASK = re.compile(r'(?i)^(\s*-?\s*["\']?[\w.\-]*(password|passwd|token|secret|key|pass)[\w.\-]*["\']?\s*[:=]\s*).+$')
masked = lambda t: '\n'.join(MASK.sub(lambda m: m.group(1) + '<masqué>', l) for l in t.splitlines())
out = [f"# Sources d'architecture pour les diagrammes, générées le {datetime.datetime.now(datetime.timezone.utc):%Y-%m-%d %H:%M} UTC par scripts/diagram-sources.py\n\nSecrets masqués ; connexions n8n sans code. À croiser avec `docs/report/facts.json`.\n"]
files = sorted(set(glob.glob('infra/docker-compose*.yml') + glob.glob('infra/*/docker-compose*.yml') + glob.glob('infra/*/compose*.yml')))
for f in files:
    out.append(f"\n\n---\n## {f}\n\n```yaml\n{masked(open(f, encoding='utf-8').read())}\n```")
out.append("\n\n---\n## Conteneurs en cours d'exécution\n\n```\n" + sh('docker', 'ps', '--format', '{{.Names}}\t{{.Image}}\t{{.Ports}}') + "\n```")
out.append("\n\n---\n## Réseaux Docker et conteneurs attachés\n")
for n in sh('docker', 'network', 'ls', '--format', '{{.Name}}').splitlines():
    if n in ('bridge', 'host', 'none'):
        continue
    out.append(f"\n- `{n}` : " + sh('docker', 'network', 'inspect', '-f', 'interne={{.Internal}} | {{range $id, $c := .Containers}}{{$c.Name}} {{end}}', n))
P = json.load(open('dashboard/paths.json', encoding='utf-8')); N = P['nodes']
out.append("\n\n---\n## Trajets par scénario (dashboard/paths.json, contrôlés par dashboard/verify_paths.py)\n\nTypes de lien : traffic, detect, response, visibility. Les durées d'étape sont estimées ; seuls les délais de bout en bout sont mesurés.\n")
for cv in P['categories'].values():
    for s in cv['scenarios']:
        out.append(f"\n### {cv['label']} / {s['label']} (règles : {', '.join(s['rules']) or 'aucune'})" + (f"\nMesuré : {s['measured']['text']}" if s.get('measured') else '') + "\n")
        for e in sorted(s['edges'], key=lambda x: x['stage']):
            out.append(f"- étape {e['stage']} : {N[e['from']]['label']} → {N[e['to']]['label']} ({e['label']}) [{e['kind']}]\n")
out.append("\n---\n## Connexions des workflows n8n (noms des nœuds seulement)\n")
for f in sorted(glob.glob('response/n8n/*.json')):
    d = json.load(open(f, encoding='utf-8')); d = d[0] if isinstance(d, list) else d
    out.append(f"\n### {d.get('name')} ({f})\n")
    for s, o in d['connections'].items():
        out.append(f"- {s} → {[[t['node'] for t in b] for b in o['main']]}\n")
text = ''.join(out)
text = re.sub(r'sha256:[0-9a-f]{64}', 'sha256:<empreinte d\'image>', text)   # empreintes publiques d'images : pas des secrets
bad = False
for sec in out:
    s2 = re.sub(r'sha256:[0-9a-f]{64}', '', sec)
    for kind, pat in (('sk-ant', r'sk-ant\S*'), ('64 caractères hexadécimaux', r'[0-9a-f]{64}'), ('Bearer', r'Bearer \S+')):
        m = re.search(pat, s2)
        if m:
            bad = True
            ln = s2.splitlines()[s2[:m.start()].count('\n')]
            title = next((l for l in sec.splitlines() if l.startswith('#')), '')[:70]
            print('MATCH', kind, '|', title, '|', re.sub(pat, '<masqué>', ln)[:150])
assert not bad, 'secret probable : voir les lignes MATCH ci-dessus (valeurs masquées)'
open('claude/sources-diagrammes.md', 'w', encoding='utf-8').write(text)
print('écrit : claude/sources-diagrammes.md |', len(text), 'octets | fichiers compose :', len(files))
