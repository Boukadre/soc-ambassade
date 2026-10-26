#!/usr/bin/env python3
"""Parcours du projet pour les diagrammes -> claude/sources-parcours.md (versions, commits entre versions, historique des régressions)."""
import datetime, glob, json, os, re, subprocess
from pathlib import Path
os.chdir(Path(__file__).resolve().parent.parent)
sh = lambda *c: subprocess.run(c, capture_output=True, text=True).stdout.strip()
tags = [l.split('|') for l in sh('git', 'for-each-ref', '--sort=creatordate', '--format=%(refname:short)|%(creatordate:short)', 'refs/tags').splitlines() if l.startswith('v')]
out = [f"# Parcours du projet, généré le {datetime.datetime.now(datetime.timezone.utc):%Y-%m-%d %H:%M} UTC par scripts/journey-sources.py\n\nSource : historique Git (tags annotés et commits), rapports de régression. Tout récit reste à valider par l'utilisateur.\n\n## Versions et commits\n"]
prev = None
for t, d in tags:
    log = sh('git', 'log', '--format=%h %ad %s', '--date=short', f'{prev}..{t}' if prev else t).splitlines()
    msg = sh('git', 'tag', '-l', '--format=%(contents:subject)', t)
    out.append(f"\n### {t} ({d}) : {msg} ({len(log)} commit(s))\n")
    out += [f"- {l}\n" for l in log]
    prev = t
tail = sh('git', 'log', '--format=%h %ad %s', '--date=short', f'{prev}..HEAD').splitlines() if prev else []
if tail:
    out.append(f"\n### Après {prev} (non taggé)\n"); out += [f"- {l}\n" for l in tail]
out.append("\n## Historique des passages de régression (docs/test-runs)\n\n| passage | PASS | FAIL | SKIP |\n|---|---|---|---|\n")
for f in sorted(glob.glob('docs/test-runs/run-*.json')):
    d = json.load(open(f, encoding='utf-8')); r = d.get('results', []); c = lambda s: sum(1 for x in r if x.get('status') == s)
    out.append(f"| {d.get('run')} | {c('PASS')} | {c('FAIL')} | {c('SKIP')} |\n")
text = ''.join(out)
assert not re.search(r'sk-ant|Bearer ', text), 'secret probable'
open('claude/sources-parcours.md', 'w', encoding='utf-8').write(text)
print('écrit : claude/sources-parcours.md |', len(text), 'octets | versions :', len(tags))
