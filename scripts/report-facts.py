#!/usr/bin/env python3
"""Rassemble les faits du rapport depuis le dépôt (lecture seule) -> docs/report/facts.json. Aucune valeur saisie à la main."""
import datetime, glob, json, os, re, subprocess
from pathlib import Path
os.chdir(Path(__file__).resolve().parent.parent)
sh = lambda *c: subprocess.run(c, capture_output=True, text=True).stdout.strip()
load = lambda f: json.load(open(f, encoding='utf-8'))
read = lambda f: open(f, encoding='utf-8').read() if os.path.exists(f) else ''
nat = lambda p: [int(x) if x.isdigit() else x for x in re.split(r'(\d+)', os.path.basename(p))]
F = {'generated_at': datetime.datetime.now(datetime.timezone.utc).isoformat(timespec='seconds')}

tags = [l.split('|', 2) for l in sh('git', 'for-each-ref', '--sort=creatordate', '--format=%(refname:short)|%(creatordate:short)|%(subject)', 'refs/tags').splitlines()]
F['git'] = {'head': sh('git', 'rev-parse', '--short', 'HEAD'), 'commits': int(sh('git', 'rev-list', '--count', 'HEAD') or 0),
            'tags': [{'tag': t[0], 'date': t[1], 'message': t[2]} for t in tags if len(t) == 3],
            'authors': [a.strip() for a in sh('git', 'shortlog', '-sn', 'HEAD').splitlines()]}

runs = []
for f in sorted(glob.glob('docs/test-runs/run-*.json')):
    d = load(f); rs = d.get('results', [])
    n = lambda s: sum(1 for r in rs if r.get('status') == s)
    runs.append({'file': f, 'run': d.get('run'), 'pass': n('PASS'), 'fail': n('FAIL'), 'skip': n('SKIP'), 'results': rs})
green = [r for r in runs if r['fail'] == 0 and r['skip'] == 0 and r['pass'] > 0]
lg = green[-1] if green else None
F['regression'] = {'runs_in_repo': len(runs), 'last': {k: runs[-1][k] for k in ('file', 'run', 'pass', 'fail', 'skip')} if runs else None, 'last_green': lg}
F['measures'] = {'run': lg['run'] if lg else None, 'metrics_by_test': {r['id']: r['metrics'] for r in (lg['results'] if lg else []) if r.get('metrics')}}

def complete(pat, n=16):
    ok = [f for f in sorted(glob.glob(pat)) if len(load(f).get('rows', [])) >= n]
    return ok[-1] if ok else None
ab, hk = complete('tests/ai/results/ab_*.json'), complete('tests/ai/results/haiku_ab_*.json')
stab = {}
for f in sorted(glob.glob('tests/ai/results/haiku_ab_*.json')):
    for r in load(f).get('rows', []): stab.setdefault(r['id'], []).append([r.get('B'), r.get('C')])
F['ai'] = {'cases': len(load(ab)['rows']) if ab else 0, 'gemini_file': ab, 'gemini': load(ab)['summary'] if ab else None,
           'haiku_file': hk, 'haiku': load(hk)['summary'] if hk else None, 'haiku_repeated_cases': {k: v for k, v in stab.items() if len(v) > 1}}

rules = []
for m in re.finditer(r'<rule id="(\d+)" level="(\d+)"[^>]*>(.*?)</rule>', read('infra/wazuh/custom/local_rules.xml'), re.S):
    b = m.group(3); d = re.search(r'<description>(.*?)</description>', b, re.S)
    rules.append({'id': m.group(1), 'level': int(m.group(2)), 'description': d.group(1).strip() if d else '', 'mitre': re.findall(r'<id>(T[\d.]+)</id>', b)})
cs = []
for f in sorted(glob.glob('infra/crowdsec/scenarios/*.yaml')):
    t = read(f); g = lambda k: (re.search(r'^%s:\s*(.+)$' % k, t, re.M) or [None, None])[1]
    cs.append({'file': f, 'name': g('name'), 'capacity': g('capacity'), 'leakspeed': g('leakspeed'), 'blackhole': g('blackhole')})
F['detection'] = {'wazuh_rules': rules, 'crowdsec_scenarios': cs}

P = load('dashboard/paths.json'); sc = []
for cv in P['categories'].values():
    for s in cv['scenarios']:
        sc.append({'category': cv['label'], 'id': s['id'], 'label': s['label'], 'rules': s['rules'], 'edges': len(s['edges']),
                   'stages': len({e['stage'] for e in s['edges']}), 'measured': (s.get('measured') or {}).get('text')})
F['scenarios'] = sc

shots = []
for f in sorted(glob.glob('docs/screenshots/*.png'), key=nat):
    d, _, s = sh('git', 'log', '--diff-filter=A', '--format=%as|%s', '-1', '--', f).partition('|')
    shots.append({'file': f, 'bytes': os.path.getsize(f), 'added': d, 'commit': s})
nums = [int(m.group(1)) for s in shots for m in [re.match(r'(\d+)[a-z]?-', os.path.basename(s['file']))] if m]
F['screenshots'] = {'count': len(shots), 'last': max(nums) if nums else None, 'missing_numbers': [n for n in range(1, (max(nums) if nums else 0) + 1) if n not in nums], 'files': shots}

F['vulnerabilities'] = {'rows': [l for l in read('docs/vulnerability-report.md').splitlines() if re.match(r'\| (proxy|dvwa|isolator) \|', l)]}
F['changelog'] = [{'version': v, 'date': d} for v, d in re.findall(r'^## \[([\d.]+)\] - (\S+)', read('CHANGELOG.md'), re.M)]
F['adr'] = [{'file': f, 'title': (read(f).splitlines() or [''])[0]} for f in sorted(glob.glob('docs/adr/*.md'))]
F['limitations'] = {'file': 'docs/known-limitations.md', 'sections': re.findall(r'^## (.+)$', read('docs/known-limitations.md'), re.M)}
F['inventory'] = {d: sorted(x for x in os.listdir(d) if not x.startswith('.')) for d in ('docs', 'docs/adr', 'docs/diagrams', 'docs/diagrams/prompts', 'dashboard', 'tests/attacks', 'tests/security', 'tests/ai', 'response/n8n', 'scripts', 'infra') if os.path.isdir(d)}

os.makedirs('docs/report', exist_ok=True)
out = json.dumps(F, ensure_ascii=False, indent=1)
assert not re.search(r'sk-ant|[0-9a-f]{64}', out), 'secret probable dans les faits'
open('docs/report/facts.json', 'w', encoding='utf-8').write(out + '\n')
r = F['regression']
print('faits écrits : docs/report/facts.json |', len(out), 'octets')
print('git :', F['git']['commits'], 'commits,', len(F['git']['tags']), 'tags | auteurs :', F['git']['authors'])
print('régression : dernier', r['last'] and (r['last']['pass'], r['last']['fail'], r['last']['skip']), '| dernier vert', lg and (lg['run'], lg['pass']))
print('règles Wazuh :', len(rules), '| scénarios CrowdSec :', len(cs), '| scénarios animés :', len(sc), '| banc :', ab, hk)
print('captures :', F['screenshots']['count'], '| dernier numéro :', F['screenshots']['last'], '| numéros manquants :', F['screenshots']['missing_numbers'])
