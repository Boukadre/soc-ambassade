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
