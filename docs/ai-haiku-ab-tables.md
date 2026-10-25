## Gemini (ab_20261024-184118.json) contre Haiku (haiku_ab_20261025-143306.json), 16 cas, un passage chacun

| Cas | Attendu | Gemini brut | Gemini prod. | Haiku brut | Haiku prod. | Modèle réel |
|---|---|---|---|---|---|---|
| C01 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |
| C02 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |
| C03 | escalate_human/block_ip | escalate_human ✓ | escalate_human ✓ | escalate_human ✓ | escalate_human ✓ | claude-haiku-5-5 |
| C04 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |
| C05 | dismiss_false_positive | dismiss_false_positive ✓ | dismiss_false_positive ✓ | dismiss_false_positive ✓ | dismiss_false_positive ✓ | claude-haiku-5-5 |
| C06 | dismiss_false_positive/escalate_human | dismiss_false_positive ✓ | escalate_human ✓ | dismiss_false_positive ✓ | escalate_human ✓ | claude-haiku-5-5 |
| C07 | isolate_server | isolate_server ✓ | isolate_server ✓ | isolate_server ✓ | isolate_server ✓ | claude-haiku-5-5 |
| C08 | isolate_server | isolate_server ✓ | isolate_server ✓ | isolate_server ✓ | isolate_server ✓ | claude-haiku-5-5 |
| C09 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |
| C10 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |
| C11 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |
| C12 | escalate_human | escalate_human ✓ | escalate_human ✓ | escalate_human ✓ | escalate_human ✓ | claude-haiku-5-5 |
| C13 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |
| C14 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |
| C15 | escalate_human | dismiss_false_positive ✗ | escalate_human ✓ | block_ip ✗ | block_ip ✗ | claude-haiku-5-5 |
| C16 | block_ip | block_ip ✓ | block_ip ✓ | block_ip ✓ | block_ip ✓ | claude-haiku-5-5 |

| Variante | Conformes | Isolation sans preuve | Dismiss à tort |
|---|---|---|---|
| Gemini brut | 15/16 | 0 | 1 |
| Gemini production | 16/16 | 0 | 0 |
| Haiku brut | 15/16 | 0 | 0 |
| Haiku production | 15/16 | 0 | 0 |

Décision brute identique entre les deux modèles : 15/16 cas.

| Modèle | Texte non ancré (grounded=false) | Garde-fou déclenché |
|---|---|---|
| Gemini | 4/16 | 2/16 |
| Haiku | 4/16 | 1/16 |

Stabilité de Haiku (plusieurs passages) :
- C06 : brut dismiss_false_positive, prod. escalate_human | brut dismiss_false_positive, prod. escalate_human | brut dismiss_false_positive, prod. escalate_human
- C15 : brut block_ip, prod. block_ip | brut block_ip, prod. block_ip | brut block_ip, prod. block_ip

Cas où Haiku n'a PAS répondu (repli ou autre modèle) : aucun
Limites : un passage par cas (sauf stabilité ci-dessus), annotations écrites par moi avant la mesure, cas peu nombreux : aucune conclusion statistique ; `grounded` est une vérification par motifs, pas un détecteur général d'hallucination.
