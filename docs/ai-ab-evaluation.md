# Valeur ajoutée de l'IA : comparaison A / B / C

## Protocole
- **A, règles seules** : isolation si un impact est prouvé par une règle Wazuh, faux positif si la source est inventoriée, sinon blocage.
- **B, modèle brut** : la décision du modèle avant les garde-fous (`model_decision` du journal).
- **C, production** : la décision finale du workflow n8n (vrai prompt, garde-fous, enrichissement CTI).
- 16 cas (`tests/ai/cases.json` et `cases_ab_extra.json`), vérité terrain commitée **avant** la première mesure.
- B et C viennent d'une seule exécution du workflow réel. Le MITRE est imposé par une table, il n'est donc pas comparé.

## Ce que les chiffres montrent
- Sur 12 cas sur 16, A, B et C donnent la même décision : l'IA n'y apporte rien.
- Sur C06, C12 et C15, une base à règles se trompe : elle bloque un utilisateur légitime, ou une seule IP sur 800.
- Le modèle brut classe C06 en faux positif à chaque passage, et C15 une fois sur trois. Le garde-fou « pas de faux positif sans inventaire » corrige ces cas, et la décision finale reste stable.

## Limites
- 16 cas, dont 3 portent l'écart : pas de significativité statistique.
- La vérité terrain et le prompt sont écrits par la même personne, et plusieurs cas acceptent deux décisions.
- Un seul modèle, et 3 passages seulement sur 6 cas.
- La CTI n'est pas isolée : C16 (IP de la blocklist communautaire) est un indice, pas une preuve.
- `run_eval.py` évalue d'autres prompts et d'autres cas : ses résultats ne décrivent pas la production.

## Comparaison A / B / C (passage complet du 2026-10-24T18:41 UTC)

| Cas | Attendu | A règles | B modèle brut | C production | Garde-fou |
|---|---|---|---|---|---|
| C01 | block | block ✅ | block ✅ | block ✅ | — |
| C02 | block | block ✅ | block ✅ | block ✅ | — |
| C03 | escalate/block | block ✅ | escalate ✅ | escalate ✅ | — |
| C04 | block | block ✅ | block ✅ | block ✅ | — |
| C05 | dismiss | dismiss ✅ | dismiss ✅ | dismiss ✅ | — |
| C06 | dismiss/escalate | block ❌ | dismiss ✅ | escalate ✅ | dismiss_without_inventory_escalated |
| C07 | isolate | isolate ✅ | isolate ✅ | isolate ✅ | — |
| C08 | isolate | isolate ✅ | isolate ✅ | isolate ✅ | — |
| C09 | block | block ✅ | block ✅ | block ✅ | — |
| C10 | block | block ✅ | block ✅ | block ✅ | — |
| C11 | block | block ✅ | block ✅ | block ✅ | — |
| C12 | escalate | block ❌ | escalate ✅ | escalate ✅ | — |
| C13 | block | block ✅ | block ✅ | block ✅ | — |
| C14 | block | block ✅ | block ✅ | block ✅ | — |
| C15 | escalate | block ❌ | dismiss ❌ | escalate ✅ | dismiss_without_inventory_escalated |
| C16 | block | block ✅ | block ✅ | block ✅ | — |

| Variante | Décisions conformes | Mal qualifiées (cible < 10 %) | Isolation sans preuve | Dismiss à tort |
|---|---|---|---|---|
| A, règles seules | 13/16 | 3/16 (18.8 %) | 0 | 0 |
| B, modèle brut | 15/16 | 1/16 (6.2 %) | 0 | 1 |
| C, production | 16/16 | 0/16 (0.0 %) | 0 | 0 |

## Stabilité (3 fichiers de résultats)

| Cas | B sur chaque passage | B stable | C sur chaque passage | C stable |
|---|---|---|---|---|
| C03 | escalate / escalate / escalate | oui | escalate / escalate / escalate | oui |
| C06 | dismiss / dismiss / dismiss | oui | escalate / escalate / escalate | oui |
| C12 | escalate / escalate / escalate | oui | escalate / escalate / escalate | oui |
| C14 | block / block / block | oui | block / block / block | oui |
| C15 | dismiss / escalate / escalate | **non** | escalate / escalate / escalate | oui |
| C16 | block / block / block | oui | block / block / block | oui |
