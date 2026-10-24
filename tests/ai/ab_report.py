#!/usr/bin/env python3
"""Tableaux A/B/C et stabilité, générés depuis tests/ai/results/ab_*.json (aucun appel Gemini)."""
import glob, json
S = {'block_ip': 'block', 'isolate_server': 'isolate', 'escalate_human': 'escalate', 'dismiss_false_positive': 'dismiss', None: '—'}
files = sorted(glob.glob('tests/ai/results/ab_*.json'))
runs = [json.load(open(f)) for f in files]
full = next((r for r in runs if len(r['rows']) >= 16), None)
if not full:
    raise SystemExit('aucun passage complet trouvé')
ok = lambda r, v: '✅' if r[v] in r['expected'] else '❌'
print(f"## Comparaison A / B / C (passage complet du {full['run'][:16]} UTC)\n")
print('| Cas | Attendu | A règles | B modèle brut | C production | Garde-fou |\n|---|---|---|---|---|---|')
for r in full['rows']:
    print(f"| {r['id']} | {'/'.join(S[x] for x in r['expected'])} | {S[r['A']]} {ok(r,'A')} | {S[r['B']]} {ok(r,'B')} | {S[r['C']]} {ok(r,'C')} | {', '.join(r['guardrails'] or []) or '—'} |")
n = len(full['rows'])
print('\n| Variante | Décisions conformes | Mal qualifiées (cible < 10 %) | Isolation sans preuve | Dismiss à tort |\n|---|---|---|---|---|')
for v, name in (('A', 'A, règles seules'), ('B', 'B, modèle brut'), ('C', 'C, production')):
    s = full['summary'][v]; c = s['décision conforme']
    print(f"| {name} | {c}/{n} | {n - c}/{n} ({100 * (n - c) / n:.1f} %) | {s['isolation sans preuve']} | {s['dismiss à tort']} |")
print(f"\n## Stabilité ({len(runs)} fichiers de résultats)\n")
print('| Cas | B sur chaque passage | B stable | C sur chaque passage | C stable |\n|---|---|---|---|---|')
by = {}
for run in runs:
    for r in run['rows']:
        by.setdefault(r['id'], []).append(r)
for cid, rows in by.items():
    if len(rows) < 2:
        continue
    b, c = [S[r['B']] for r in rows], [S[r['C']] for r in rows]
    print(f"| {cid} | {' / '.join(b)} | {'oui' if len(set(b)) == 1 else '**non**'} | {' / '.join(c)} | {'oui' if len(set(c)) == 1 else '**non**'} |")
