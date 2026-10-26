#!/usr/bin/env python3
"""Regroupe les sources textuelles du rapport en un seul fichier Markdown (claude/sources-rapport.md), sans secret."""
import datetime, glob, os, re
from pathlib import Path
os.chdir(Path(__file__).resolve().parent.parent)
FILES = (['CHANGELOG.md', 'docs/known-limitations.md', 'docs/measurements.md', 'docs/test-runs/latest.md', 'docs/ai-ab-evaluation.md', 'docs/ai-ab-tables.md',
          'docs/ai-haiku-ab-tables.md', 'docs/vulnerability-report.md', 'docs/vulnerability-remediation-plan.md'] + sorted(glob.glob('docs/adr/*.md'))
         + ['infra/wazuh/custom/local_rules.xml', 'infra/wazuh/custom/agent.conf'] + sorted(glob.glob('infra/crowdsec/scenarios/*.yaml')))
out = [f"# Sources du rapport, générées le {datetime.datetime.now(datetime.timezone.utc):%Y-%m-%d %H:%M} UTC par scripts/report-bundle.py\n\nChaque section reprend un fichier du dépôt tel quel. Aucun secret.\n"]
missing = []
for f in FILES:
    if not os.path.exists(f):
        missing.append(f); continue
    body = open(f, encoding='utf-8').read(); ext = 'xml' if f.endswith('.xml') else 'yaml' if f.endswith('.yaml') else ''
    out.append(f"\n\n---\n## Fichier : {f}\n\n" + (body if f.endswith('.md') else f"```{ext}\n{body}\n```"))
out.append("\n\n---\n## En-têtes des scripts de test (objectif, technique MITRE)\n")
for f in sorted(glob.glob('tests/attacks/*.sh') + glob.glob('tests/security/*.sh') + glob.glob('tests/security/*.py')):
    head = [l.rstrip() for l in open(f, encoding='utf-8').read().splitlines()[:7] if l.startswith('#') and not l.startswith('#!')]
    out.append(f"\n### {f}\n" + '\n'.join(head))
text = ''.join(out)
assert not re.search(r'sk-ant|[0-9a-f]{64}|Bearer ', text), 'secret probable'
open('claude/sources-rapport.md', 'w', encoding='utf-8').write(text)
print('écrit : claude/sources-rapport.md |', len(text), 'octets | fichiers :', len(FILES) - len(missing), '| absents :', missing or 'aucun')
