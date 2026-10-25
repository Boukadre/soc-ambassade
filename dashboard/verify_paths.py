#!/usr/bin/env python3
"""Vérifie dashboard/paths.json contre les configurations réelles du dépôt (lecture seule). Code de sortie 1 si un écart existe."""
import json, re, sys
P = json.load(open('dashboard/paths.json'))
rd = lambda f: open(f, encoding='utf-8').read()
ar = rd('infra/wazuh/config/wazuh_cluster/wazuh_manager.conf'); rules = rd('infra/wazuh/custom/local_rules.xml')
agent = rd('infra/wazuh/custom/agent.conf'); prof = rd('infra/crowdsec/profiles.yaml')
def wf(p):
    d = json.load(open(p)); return d[0] if isinstance(d, list) else d
BL, TR = wf('response/n8n/soc-blacklist-ip.json'), wf('response/n8n/soc-ai-triage.json')
AR = {x.strip() for m in re.findall(r'<rules_id>([^<]+)</rules_id>', ar) for x in m.split(',')}
code = next(n for n in TR['nodes'] if n['name'] == 'Préparer et anonymiser')['parameters']['jsCode']
IMPACT = set(re.findall(r"\d{6}", re.search(r"IMPACT_RULES\s*=\s*\[([^\]]*)\]", code).group(1)))
bad = []
def chk(ok, msg):
    print(('OK  ' if ok else 'KO  ') + msg); ok or bad.append(msg)
def reach(w, a, b):
    g, seen, st = w['connections'], {a}, [a]
    while st:
        for o in g.get(st.pop(), {}).get('main', []):
            for t in o:
                if t['node'] not in seen: seen.add(t['node']); st.append(t['node'])
    return b in seen
nrm = next(n for n in TR['nodes'] if n['name'] == "Normaliser l'alerte")['parameters']['jsCode']
IMPACT2 = set(re.findall(r"\d{6}", re.search(r"const IMPACT\s*=\s*\[([^\]]*)\]", nrm).group(1)))
chk(IMPACT == IMPACT2, "n8n : listes d'impact identiques dans « Préparer et anonymiser » et « Normaliser l'alerte »")
chk(sum(1 for n in TR['nodes'] if n['name']=='Garde-fous')==1, "n8n : un seul nœud « Garde-fous » (le repli Haiku passe par le même)")
print('Active Response :', sorted(AR), '| règles d\'impact :', sorted(IMPACT))
for w, a, b in [(BL,'Webhook Wazuh','Bloquer IP'),(BL,'Webhook CrowdSec','Bloquer IP'),(BL,'Bloquer IP','Résultat blocage'),(BL,'Résultat blocage','Triage IA'),
  (TR,'Webhook ai-triage','Enrichir CTI'),(TR,'Enrichir CTI','Appel Gemini'),(TR,'Appel Gemini','Garde-fous'),(TR,'Appel Gemini','Décider repli'),(TR,'Décider repli','Appel Haiku'),(TR,'Appel Haiku','Convertir Haiku'),(TR,'Convertir Haiku','Garde-fous'),(TR,'Garde-fous','Appel isolator'),(TR,'Appel isolator','Journal des décisions'),(TR,'Journal des décisions','Créer alerte TheHive'),(TR,'Garde-fous','Créer alerte TheHive')]:
    chk(reach(w, a, b), f'n8n : {a} → {b}')
chk('http_default' in prof, 'CrowdSec : la notification HTTP est dans les profils')
for c in P['categories'].values():
    for s in c['scenarios']:
        E = s['edges']; sid = s['id']
        for r in [x for x in s['rules'] if x.isdigit()]:
            chk(f'id="{r}"' in rules, f'{sid} : règle {r} définie dans local_rules.xml')
        arl = [e for e in E if e['to'] == 'ar']
        if arl:
            r = re.search(r'\d{6}', arl[0]['label']).group(0)
            chk(r in AR, f'{sid} : Active Response sur {r} configurée')
            chk((r in IMPACT) == any(e['to'] == 'quarantine' for e in E), f'{sid} : isolation affichée ⇔ règle {r} dans la liste d\'impact')
        else:
            for e in E:
                m = re.search(r'règle (\d{6})', e['label']) if e['kind'] == 'visibility' else None
                if m: chk(m.group(1) not in AR, f'{sid} : la copie SIEM {m.group(1)} ne déclenche aucune réponse (absente de l\'Active Response)')
            chk(not any(e['to'] == 'quarantine' for e in E), f'{sid} : pas d\'isolation sans règle d\'impact')
        for key, probe in [('ss toutes', 'dvwa-outbound-tcp'), ('INSTREAM', 'dvwa-clamav'), ('conn-count', 'proxy-conn-flood'), ('crowdsec_alerts', 'crowdsec_alerts.json'), ('FIM', 'syscheck')]:
            if any(key in e['label'] for e in E): chk(probe in agent, f'{sid} : « {key} » présent dans agent.conf')
print(f'\n{len(bad)} écart(s)')
print(('FAIL : %d écart(s)' % len(bad)) if bad else 'PASS : tous les contrôles de cohérence sont OK')
sys.exit(1 if bad else 0)
