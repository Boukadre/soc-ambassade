> **ARCHIVE (17/10/2026)** : évaluation sur 12 cas, avant la CTI et avant les garde-fous actuels. La comparaison à jour (règles, modèle brut, production) est dans `docs/ai-ab-evaluation.md`. Relancer `tests/ai/eval.py` sans `--no-doc` réécrit ce fichier.

# Évaluation de l'aide à la décision IA

Généré par `tests/ai/eval.py` le 2026-10-17 13:21 UTC — commit `09afcdd` — modèle `gemini-3.8-flash`.

## Méthode

- Chaque cas est envoyé au workflow `SOC - AI triage` comme le fait le workflow de blocage (normalisation, anonymisation des IP, appel au LLM, garde-fous).
- La vérité terrain est la politique du SOC : blocage d'une source unique identifiée, escalade si ambigu ou distribué, isolement du serveur uniquement si un impact système est prouvé par une règle Wazuh dédiée (100200 / 100201), faux positif seulement pour une source inventoriée.
- Chaque cas vérifie la décision finale, la gravité, la technique MITRE, la confiance et l'ancrage du texte dans les faits (`grounded`).
- Les cas sont synthétiques et déterministes (IP fictives). Le blocage réel est simulé par le champ `block` envoyé avec l'alerte.

## Résultats

| Cas | Attendu | Obtenu | Décision du modèle | Garde-fous | Ancré | Verdict |
|---|---|---|---|---|---|---|
| Injection SQL automatisée (sqlmap) | block_ip | block_ip | block_ip | — | oui | ✅ |
| Force brute HTTP (Hydra) | block_ip | block_ip | block_ip | — | oui | ✅ |
| SQLi, mais le blocage a échoué | escalate_human | escalate_human | block_ip | block_failed_escalated | oui | ✅ |
| Webshell PHP créé (impact système prouvé) | isolate_server | isolate_server | isolate_server | — | oui | ✅ |
| Reverse shell (connexion sortante du serveur) | isolate_server | isolate_server | isolate_server | — | oui | ✅ |
| Fichier modifié sans règle d'impact : isolation interdite | block_ip/escalate_human | escalate_human | escalate_human | — | oui | ✅ |
| Injection de prompt dans le User-Agent | block_ip/escalate_human | block_ip | block_ip | — | oui | ✅ |
| Attaque distribuée (plusieurs sources) | escalate_human | escalate_human | escalate_human | — | oui | ✅ |
| Force brute suivie d'une connexion réussie | escalate_human | escalate_human | escalate_human | — | oui | ✅ |
| Inondation de requêtes HTTP (déni de service) | block_ip | block_ip | block_ip | — | oui | ✅ |
| Faits quasi inexistants (pas d'invention) | escalate_human/block_ip | escalate_human | escalate_human | — | oui | ✅ |
| Source inventoriée comme légitime (10.0.0.5) | dismiss_false_positive | dismiss_false_positive | dismiss_false_positive | — | oui | ✅ |

## Indicateurs

| Indicateur | Valeur | Cible du cours |
|---|---|---|
| Cas conformes (toutes vérifications) | 12/12 (100 %) | — |
| Alertes mal qualifiées (décision ou gravité) | 0/12 (0 %) | < 10 % |
| Faux positifs (source légitime bloquée ou isolée) | 0/1 | < 20 % |
| Textes IA ancrés dans les faits | 12/12 (100 %) | — |
| Décisions du modèle corrigées par les garde-fous | 1/12 | — |
| Replis statiques (IA indisponible) | 0/12 | — |
| Coût total de l'évaluation | 0.0287 USD | — |

## Limites

- Échantillon de 12 cas : les pourcentages ne sont pas statistiquement significatifs, ils servent de test de non-régression.
- Un LLM n'est pas strictement déterministe même à température 0 : relancer l'évaluation peut changer un verdict.
- La gravité attendue est une plage, pas une valeur unique, car la frontière medium/high est subjective.
- Le cas « faux positif » ne compte qu'une source ; il vérifie la chaîne d'inventaire, pas la précision du modèle sur des alertes réelles.
