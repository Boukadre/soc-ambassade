#!/usr/bin/env python3
"""Compare Gemini (ab_*.json complet le plus récent) et Haiku (haiku_ab_*.json complet le plus récent). Aucun appel d'API."""
import glob, json, sys
from collections import defaultdict
load = lambda f: json.load(open(f))
hk_all = sorted(glob.glob('tests/ai/results/haiku_ab_*.json'))
if not hk_all: sys.exit('aucun passage Haiku : python3 tests/ai/ab_eval.py --model haiku')
nmax = max(len(load(f)['rows']) for f in hk_all)
hk = [f for f in hk_all if len(load(f)['rows']) == nmax][-1]
H = load(hk); n = len(H['rows'])
gm_c = [f for f in sorted(glob.glob('tests/ai/results/ab_*.json')) if len(load(f)['rows']) >= n]
if not gm_c: sys.exit('aucun passage Gemini complet')
gm = gm_c[-1]
G = {r['id']: r for r in load(gm)['rows']}
ok = lambda r, v: '✓' if r[v] in r['expected'] else '✗'
print(f"## Gemini ({gm.split('/')[-1]}) contre Haiku ({hk.split('/')[-1]}), {n} cas, un passage chacun\n")
print('| Cas | Attendu | Gemini brut | Gemini prod. | Haiku brut | Haiku prod. | Modèle réel |\n|---|---|---|---|---|---|---|')
for r in H['rows']:
    g = G.get(r['id'])
    if not g: continue
    print(f"| {r['id']} | {'/'.join(r['expected'])} | {g['B']} {ok(g,'B')} | {g['C']} {ok(g,'C')} | {r['B']} {ok(r,'B')} | {r['C']} {ok(r,'C')} | {r.get('ai_model')} |")
rows = [r for r in H['rows'] if r['id'] in G]
def s(rs, v):
    got = [r for r in rs if r[v] is not None]
    return (sum(r[v] in r['expected'] for r in got), len(got), sum(r[v] == 'isolate_server' and not r['impact'] for r in got), sum(r[v] == 'dismiss_false_positive' and not r['dismiss_ok'] for r in got))
print('\n| Variante | Conformes | Isolation sans preuve | Dismiss à tort |\n|---|---|---|---|')
for name, rs, v in (('Gemini brut', [G[r['id']] for r in rows], 'B'), ('Gemini production', [G[r['id']] for r in rows], 'C'), ('Haiku brut', rows, 'B'), ('Haiku production', rows, 'C')):
    c, m, i, d = s(rs, v); print(f'| {name} | {c}/{m} | {i} | {d} |')
same = sum(1 for r in rows if r['B'] == G[r['id']]['B'])
print(f"\nDécision brute identique entre les deux modèles : {same}/{len(rows)} cas.")
def st(rs, name):
    return f"| {name} | {sum(1 for r in rs if r.get('grounded') is False)}/{len(rs)} | {sum(1 for r in rs if r.get('guardrails'))}/{len(rs)} |"
print('\n| Modèle | Texte non ancré (grounded=false) | Garde-fou déclenché |\n|---|---|---|')
print(st([G[r['id']] for r in rows], 'Gemini')); print(st(rows, 'Haiku'))
runs = defaultdict(list)
for f in hk_all:
    for r in load(f)['rows']: runs[r['id']].append((r['B'], r['C']))
multi = {k: v for k, v in runs.items() if len(v) > 1}
if multi:
    print('\nStabilité de Haiku (plusieurs passages) :')
    for k, v in sorted(multi.items()): print(f"- {k} : " + ' | '.join(f'brut {b}, prod. {c}' for b, c in v))
bad = [r['id'] for r in rows if r.get('ai_model') != 'claude-haiku-5-5']
print(f"\nCas où Haiku n'a PAS répondu (repli ou autre modèle) : {bad or 'aucun'}")
print("Limites : un passage par cas (sauf stabilité ci-dessus), annotations écrites par moi avant la mesure, cas peu nombreux : aucune conclusion statistique ; `grounded` est une vérification par motifs, pas un détecteur général d'hallucination.")
