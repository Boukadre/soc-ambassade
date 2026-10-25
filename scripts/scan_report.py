#!/usr/bin/env python3
"""Génère le rapport de vulnérabilités (Markdown) depuis les JSON de Trivy. Usage : scan_report.py <répertoire>"""
import collections, datetime, json, pathlib, sys
tmp = pathlib.Path(sys.argv[1])
ver = ' | '.join(l.strip() for l in (tmp / 'trivy-version.txt').read_text().splitlines() if l.strip())[:300]
meta = [l.rstrip('\n').split('\t') for l in open(tmp / 'meta.tsv')]
def load(name):
    d = json.load(open(tmp / f'{name}.json')); v = []
    for r in d.get('Results') or []:
        for x in r.get('Vulnerabilities') or []:
            v.append({'id': x['VulnerabilityID'], 'pkg': x['PkgName'], 'inst': x.get('InstalledVersion', ''), 'fix': x.get('FixedVersion', ''), 'sev': x['Severity'], 'cls': r.get('Class', '')})
    return d, v
data = {m[0]: load(m[0]) for m in meta}
print('# Rapport de vulnérabilités des images du SOC\n')
print(f"Généré le {datetime.datetime.now(datetime.timezone.utc):%Y-%m-%d %H:%M} UTC par `scripts/scan-images.sh` (Trivy, CRITICAL et HIGH, paquets système et bibliothèques). {ver}\n")
print('| Service | Image | Système | Fin de support | Critiques | Élevées | Avec correctif | Exposition |\n|---|---|---|---|---|---|---|---|')
for name, ctr, img, ports in meta:
    d, v = data[name]; o = (d.get('Metadata') or {}).get('OS') or {}
    print(f"| {name} | `{img}` | {o.get('Family')} {o.get('Name')} | {'oui' if o.get('EOSL') else 'non'} | {sum(x['sev']=='CRITICAL' for x in v)} | {sum(x['sev']=='HIGH' for x in v)} | {sum(bool(x['fix']) for x in v)} sur {len(v)} | {ports} |")
for name, ctr, img, ports in meta:
    d, v = data[name]
    print(f"\n## {name}\n")
    print('Par catégorie : ' + ', '.join(f'{k or "inconnue"} : {n}' for k, n in collections.Counter(x['cls'] for x in v).most_common()) + '.\n')
    print('Paquets les plus touchés : ' + ', '.join(f'`{k}` ({n})' for k, n in collections.Counter(x['pkg'] for x in v).most_common(8)) + '.\n')
    crit = sorted((x for x in v if x['sev'] == 'CRITICAL'), key=lambda x: (x['pkg'], x['id']))
    if crit:
        print(f'Failles critiques ({len(crit)}, {min(len(crit), 15)} affichées) :\n\n| CVE | Paquet | Installé | Corrigé en |\n|---|---|---|---|')
        for x in crit[:15]: print(f"| {x['id']} | `{x['pkg']}` | {x['inst']} | {x['fix'] or 'aucun correctif connu'} |")
print("""
## Limites
- Le résultat dépend de la date de la base de vulnérabilités de Trivy : il décrit l'état du jour, pas l'état futur.
- « Avec correctif » signifie qu'une version corrigée est connue dans la base, pas qu'une reconstruction de l'image l'installera.
- Seules les gravités CRITICAL et HIGH sont comptées ; les analyses de secrets et de configuration ne sont pas faites.
- L'image DVWA est volontairement vulnérable et repose sur un système sans support : elle est traitée par mesures compensatoires, pas par correctif.
""")
