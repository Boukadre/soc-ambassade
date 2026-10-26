// Chapitre : organisation de l'équipe et parcours du projet.
// Sources : Cours (slide « L'organisation »), note technique du 02/10 (section 7), sources-parcours.md (tags et commits),
// CHANGELOG.md, docs/known-limitations.md, docs/ai-triage.md, ADR 0002, captures 50 et 109.
#import "../lib/charte.typ": *
#import "../lib/faits.typ": *

= Organisation et parcours du projet <ch-organisation>

== Répartition des rôles

Le cours propose une organisation en quatre rôles : un chef de projet, des intégrateurs, une Blue Team chargée de la détection et de la qualification, et une Red Team chargée des tests d'intrusion (slide « L'organisation »). Le travail est découpé en trois lots, chacun confié à un responsable (@tab-lots).

#let ligne-lot(nom, couleur, resp, taches, livrables) = (
  table.cell(fill: couleur.lighten(85%))[#lot(nom, couleur)],
  table.cell(fill: couleur.lighten(85%))[#resp],
  table.cell(fill: couleur.lighten(85%))[#taches],
  table.cell(fill: couleur.lighten(85%))[#livrables],
)
#figure(caption: [Lots de travail, responsables et livrables.],
  table(columns: (auto, 1fr, 1.6fr, 1.3fr),
    table.header[Lot][Responsable][Tâches][Livrables dans le dépôt],
    ..ligne-lot("Pilotage", navy3, [M. Abdelhak BOULADJERAF], [Planification, suivi des jalons, arbitrages, consolidation des livrables], [Note technique, rapport]),
    ..ligne-lot("Red Team", c-red, [M. Hassan TAHA], [Scénarios d'attaque des sept évènements, exécution depuis l'attaquant, preuves de détection], [`tests/attacks/`, captures d'attaque]),
    ..ligne-lot("Blue Team", c-blue, [M. Abdelhak BOULADJERAF], [Règles Wazuh, scénarios CrowdSec, corrélation, playbook, qualification des alertes], [`infra/wazuh/custom/`, `infra/crowdsec/scenarios/`, playbook]),
    ..ligne-lot("IA et intégration", c-ia, [M. Ayoub BOUKADRE], [Infrastructure Docker, n8n, triage IA, TheHive, CTI, isolation, tableau de bord, banc de mesure, régression], [`infra/`, `response/n8n/`, `dashboard/`, `tests/`]),
  )) <tab-lots>

Le travail est entièrement versionné dans un dépôt Git unique : l'historique des modifications, les versions et les rapports de test y sont consultables.

== Les phases du projet

Le projet a avancé par versions courtes, chacune terminée par un test et une étiquette Git. La @fig-frise les regroupe en six phases.

#capture("/docs/diagrams/07-frise-projet.jpeg",
  [Frise du projet du 01/10 au 26/10],
  detail: [Six phases, de la mise en place du socle à la preuve par la mesure, avec les versions Git correspondantes, suivies de la présentation de la maquette (01/12) et de la soutenance (04/12).]) <fig-frise>

#let tags = facts.git.tags
#figure(caption: [Versions du dépôt et leur objet (étiquettes Git annotées, lues dans `facts.json`).],
  table(columns: (auto, auto, 1fr),
    table.header[Version][Date][Objet],
    ..tags.map(t => ([#raw(t.tag)], [#t.date.slice(8, 10)/#t.date.slice(5, 7)],
      [#{
        // Message du tag annoté, sans le numéro de version ni le préfixe de commit (« feat(x): »)
        let m = t.message
        if m.starts-with(t.tag) { m = m.slice(t.tag.len()).trim(" ").trim(":").trim("-").trim(" ") }
        let pre = m.match(regex("^[a-z]+(\\([^)]*\\))?: "))
        if pre != none { m = m.slice(pre.end) }
        if m.starts-with("Phase 0: ") { m = m.slice(9) }
        // seul message de tag rédigé en anglais : traduit fidèlement
        if t.tag == "v0.3.0" { m = "intégration de TheHive et validation de bout en bout" }
        upper(m.first()) + m.slice(m.first().len()).replace(" -> ", " → ")
      }])).flatten()
  )) <tab-versions>

== Méthode : mesurer, trouver le défaut, corriger, prouver

Le fil conducteur du projet est une boucle simple : formuler une hypothèse, la mesurer sur la chaîne réelle, corriger ce qui ne tient pas et prouver la correction par un test qui reste dans la régression. La @fig-incidents en donne six exemples réels.

#capture("/docs/diagrams/08-incidents-resolus.jpeg",
  [Six incidents : symptôme, cause, correction, preuve],
  detail: [Chaque carte suit le même schéma. La preuve est toujours un test automatique ou un banc de mesure versionné dans le dépôt.]) <fig-incidents>

Deux de ces incidents ont orienté le projet plus que les autres.

*L'IA locale écartée.* Le premier choix était un modèle exécuté sur la machine, pour garder les données dans la maquette. Les essais l'ont contredit : un petit modèle a proposé d'isoler le serveur alors que les faits disaient le contraire (@fig-ia-locale), et un modèle spécialisé de 8 milliards de paramètres consommait tout son budget de réflexion sans répondre. Le projet est passé à un modèle externe, entouré de garde-fous déterministes et de faits dont les adresses sont remplacées.

#capture("/docs/screenshots/50-ai-test-phi4-mini-guardrail-needed.png",
  [Essai d'un modèle local (08/10/2026)],
  detail: [Le modèle phi4-mini répond `system_impact_proven: false` mais propose `decision: isolate_server`, avec une confiance faible, en 31,4 s à 7,0 jetons par seconde. Cette contradiction a motivé les garde-fous : une isolation ne peut venir que d'une règle d'impact.]) <fig-ia-locale>

*Le test de bout en bout plus fort que les tests unitaires.* La corrélation WAF puis impact passait ses 14 tests unitaires mais échouait dans le test complet : les impacts sans adresse arrivent marqués `force`, et la première version les excluait. Le défaut n'était visible qu'en rejouant la vraie chaîne, ce qui justifie la place centrale de la régression.

== Retour d'expérience

- *Ce qui a fonctionné* : des versions courtes, chacune prouvée par un test ; des limites écrites au moment où on les découvre ; des indicateurs calculés par script plutôt que recopiés.
- *Ce qui a coûté du temps* : les délais propres aux outils (silence de CrowdSec après une alerte, déduplication de dix minutes, reconnexion de l'agent Wazuh), qui imposent d'espacer les tests.
- *Ce qui reste à faire* : la remédiation des images, une notification sortante vers le RSSI, une mesure isolée de l'apport de la CTI, et une période de test avec les attaques de la Red Team depuis ses propres machines.
