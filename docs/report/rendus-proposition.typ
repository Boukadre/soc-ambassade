== Proposition de rapport mensuel au RSSI <sec-rapport-mensuel>

Le SOC produit déjà ses mesures sans saisie manuelle : la régression rejoue les attaques et écrit des rapports versionnés, chaque décision automatique est journalisée, et un collecteur en tire les indicateurs de la console. Nous proposons d'en faire un *rapport mensuel* destiné au RSSI, pour piloter le service et décider des actions, sur le modèle des tableaux de bord de pilotage du cours.

=== Indicateurs récurrents

#figure(caption: [Indicateurs à produire de façon récurrente : calcul, source et fréquence proposée.], table(
  columns: (1.5fr, 2.2fr, 1.7fr, 1.1fr, 1fr, 0.9fr),
  table.header([Indicateur], [Calcul], [Source dans la maquette], [Fréquence proposée], [Seuil (cours)], [Disponible]),
  [Faux positifs], [Alertes ou blocages sur du trafic légitime rejoué], [Test `benign-traffic`], [Hebdomadaire], [< 20 %], [Oui],
  [Prise en charge d'un incident critique], [Médiane du délai entre l'attaque et le blocage ou l'isolation], [Verdicts de la régression], [Hebdomadaire], [< 15 min], [Oui],
  [Alertes mal qualifiées], [Décisions non conformes sur les cas du banc de mesure], [Banc `tests/ai/`], [Mensuelle, et à chaque changement de modèle], [< 10 %], [Oui],
  [Délai de notification], [Médiane et maximum de la détection à l'alerte TheHive], [Test `notify-delay`], [Hebdomadaire], [2 h / 4 h / 6 h], [Oui, jusqu'à TheHive],
  [Traitement des journaux], [Évènements témoins reçus sur émis (règle 100300)], [Test `log-completeness`], [Hebdomadaire], [100 %], [Oui],
  [Régression], [Tests réussis sur tests exécutés], [`tests/run-all.sh`], [Hebdomadaire], [100 %], [Oui],
  [Activité], [Décisions par type (blocage, isolation, escalade), par technique MITRE, par adresse], [Journal des décisions], [Mensuelle], [—], [Oui, console],
  [Coût de l'IA], [Somme des coûts journalisés par décision], [Journal des décisions], [Mensuelle], [Budget à fixer], [Oui, console],
  [Vulnérabilités des images], [Vulnérabilités critiques et élevées par image], [`scripts/scan-images.sh` (Trivy)], [Mensuelle], [À fixer avec le RSSI], [Oui, manuel],
  [Appel au guichet], [—], [—], [—], [< 5 min], [Non : pas de guichet],
)) <tab-kpi-recurrents>

=== Structure du rapport

#figure(caption: [Plan proposé du rapport mensuel.], table(
  columns: (auto, 2fr, 2.6fr),
  table.header([N°], [Section], [Contenu]),
  [1], [Synthèse], [État du service en une page : engagements tenus ou non, incidents critiques du mois, décisions attendues du RSSI],
  [2], [Engagements de service], [Les indicateurs ci-dessus : cible, mesure du mois, mois précédent, tendance],
  [3], [Détection et réponse], [Alertes et décisions par évènement redouté et par technique MITRE ATT&CK ; adresses les plus actives ; serveurs isolés et restaurés],
  [4], [Qualité de l'IA], [Résultat du banc de mesure, garde-fous déclenchés, recours au modèle de repli, coût],
  [5], [Santé du SOC], [Dernier passage de régression, services et agents actifs, complétude des journaux],
  [6], [Vulnérabilités], [Résultat du scan des images et avancement du plan de remédiation],
  [7], [Limites et plan d'action], [Écarts ouverts, actions décidées, responsables et échéances],
))

=== Production

#principe[Les sections 2 à 5 se calculent à partir des sources qui alimentent déjà la console : aucun chiffre n'est saisi à la main. Seules la synthèse et le plan d'action sont rédigés par l'analyste.]

#limite[Deux briques restent à construire : la génération automatique du document mensuel à partir des données du collecteur, et la notification des incidents critiques au RSSI, qui n'existe pas dans la maquette. En attendant, la console tient lieu de rapport continu.]
