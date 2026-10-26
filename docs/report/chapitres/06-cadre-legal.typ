// Chapitre : cadre législatif, réglementaire et normatif (critère 5 de la grille, avec la qualité de rédaction).
// Sources consultées le 26/10/2026 : textes officiels (EUR-Lex, CNIL, cyber.gouv.fr) et, quand indiqué, sources secondaires.
#import "../lib/charte.typ": *
#import "../lib/faits.typ": *

= Cadre législatif, réglementaire et normatif <ch-legal>

Un SOC collecte des journaux, prend des décisions automatiques et, ici, confie une partie de l'analyse à des services d'IA externes. Ce chapitre identifie les textes qui encadrent ces activités pour une ambassade, ce que la maquette fait déjà pour s'y conformer et ce qui resterait à faire. Les références ont été vérifiées le 26/10/2026 ; ce rapport n'est pas un avis juridique.

== Données personnelles : le RGPD

Le règlement (UE) 2016/679 (RGPD) s'applique dès qu'un traitement porte sur des données se rapportant à une personne#footnote[Règlement (UE) 2016/679 : #link("https://eur-lex.europa.eu/eli/reg/2016/679/oj")[eur-lex.europa.eu/eli/reg/2016/679/oj].]. Les journaux du SOC contiennent des adresses IP, des agents utilisateurs et des chemins de requêtes qui peuvent se rattacher à une personne : ils sont traités ici comme des données personnelles, par prudence.

=== Sécurité du traitement (article 32)

L'article 32 cite parmi les mesures appropriées « la pseudonymisation et le chiffrement des données à caractère personnel » et « une procédure visant à tester, à analyser et à évaluer régulièrement l'efficacité des mesures techniques et organisationnelles »#footnote[Article 32, paragraphe 1, points a) et d), texte français consulté sur #link("https://gdpr-text.com/fr/read/article-32")[gdpr-text.com/fr/read/article-32].]. La maquette y répond de trois façons :
- *pseudonymisation* : avant tout envoi à un modèle externe, les adresses sont remplacées par des marqueurs (`ATTACKER_IP`, `HOST_n`). Ce n'est *pas* une anonymisation au sens du règlement : les autres faits (chemin, agent utilisateur) partent tels quels ;
- *chiffrement* : TLS 1.2 et 1.3 au proxy ; en revanche, les échanges entre conteneurs restent en HTTP ;
- *tests réguliers* : la suite de régression rejoue #run.results.len() tests et versionne leurs résultats.

=== Notification des violations (article 33)

En cas de violation de données personnelles, le responsable du traitement la notifie à l'autorité de contrôle « dans les meilleurs délais et, si possible, 72 heures au plus tard après en avoir pris connaissance »#footnote[Article 33, paragraphe 1, consulté sur #link("https://www.legislation.gov.uk/eur/2016/679/article/33/adopted")[legislation.gov.uk/eur/2016/679/article/33] (version anglaise : « not later than 72 hours after having become aware of it »).]. Le SOC est la source de cette prise de connaissance : l'alerte TheHive, créée quelques secondes après la détection, en fixe l'heure. Il n'existe en revanche aucune notification sortante vers le RSSI ou le délégué à la protection des données : c'est un écart à combler.

=== Transferts hors de l'Union (chapitre V)

Les deux fournisseurs d'IA utilisés sont des services externes. Le chapitre V du RGPD n'autorise un transfert vers un pays tiers que sur une base prévue par le texte, notamment une décision d'adéquation (article 45) ou des garanties appropriées (article 46)#footnote[Chapitre V du RGPD, présenté par la CNIL : #link("https://cnil.fr/fr/reglement-europeen-protection-donnees/chapitre5")[cnil.fr/fr/reglement-europeen-protection-donnees/chapitre5].]. La base applicable aux deux fournisseurs n'a pas été vérifiée dans ce projet ; pour un déploiement réel, elle serait à établir avec le délégué à la protection des données, avec un contrat de sous-traitance.

=== Durée de conservation des journaux

La CNIL recommande de conserver les journaux de traçabilité « entre six mois et un an », une durée plus longue devant être justifiée (délibération n° 2021-122 du 14 octobre 2021)#footnote[CNIL, recommandation relative aux mesures de journalisation : #link("https://cnil.fr/la-cnil-publie-une-recommandation-relative-aux-mesures-de-journalisation")[cnil.fr].]. La durée de conservation de l'indexeur Wazuh n'a pas été configurée explicitement dans la maquette : à fixer avant toute mise en production.

== Directive NIS 2

La directive (UE) 2022/2555 (NIS 2) impose aux entités qu'elle vise des mesures de gestion des risques (article 21, dont la gestion des incidents) et un schéma de notification des incidents importants en plusieurs temps (article 23)#footnote[Directive (UE) 2022/2555 : #link("https://eur-lex.europa.eu/eli/dir/2022/2555/oj")[eur-lex.europa.eu/eli/dir/2022/2555/oj].]. Elle couvre notamment des entités de l'administration publique.

Sa transposition en droit français passe par le projet de loi « relatif à la résilience des infrastructures critiques et au renforcement de la cybersécurité », déposé au Sénat sous le numéro 33 (2024-2025)#footnote[Dossier du Sénat : #link("https://www.senat.fr/leg/pjl24-033.html")[senat.fr/leg/pjl24-033.html].]. D'après une source secondaire consultée le 26/10/2026, le texte n'était pas encore promulgué au 11/10/2026#footnote[Myra Security, « NIS2 en France : où en est la loi Résilience en octobre 2026 » : #link("https://www.myrasecurity.com/fr/savoir/nis2-loi-resilience/")[myrasecurity.com] (source non officielle).] ; son état est à vérifier à la date du rendu. Pour le SOC, l'enjeu pratique est le même que pour l'article 33 du RGPD : disposer d'une heure de détection fiable et d'un circuit de notification, ce que la maquette fournit pour le premier point seulement.

== Sécurité des systèmes d'information de l'État et LPM

Une ambassade dépend d'un ministère. La politique de sécurité des systèmes d'information de l'État (PSSIE), instituée par la circulaire du Premier ministre n° 5725/SG du 17 juillet 2014, et le cadre de gouvernance de la sécurité numérique de l'État, qui doit à terme la remplacer, s'appliquent « aux ministères et aux établissements publics d'État sous la tutelle de ces derniers »#footnote[ANSSI, cadre de gouvernance de la sécurité numérique de l'État : #link("https://cyber.gouv.fr/cadre-de-gouvernance-de-la-securite-numerique-de-letat-pssie")[cyber.gouv.fr].]. C'est le cadre le plus directement applicable au SOC d'une ambassade.

La loi de programmation militaire (LPM) de 2013, citée par le cours, a créé des obligations pour les opérateurs d'importance vitale (OIV) : un système de détection des évènements de sécurité, exploité par l'État ou par un prestataire qualifié, et la notification des incidents#footnote[Présentation du décret d'application, Next : #link("https://next.ink/18745/93636-lanssi-detaille-obligations-securite-operateurs-dinfrastructure-vitale/")[next.ink] (source secondaire).]. Le statut d'OIV de l'ambassade n'est pas établi dans ce projet ; si elle l'était, la détection devrait être confiée à un prestataire qualifié.

L'ANSSI publie aussi des recommandations pour l'architecture d'un système de journalisation, mises à jour le 28 janvier 2022#footnote[ANSSI, « Recommandations de sécurité pour l'architecture d'un système de journalisation » : #link("https://messervices.cyber.gouv.fr/guides/recommandations-de-securite-pour-larchitecture-dun-systeme-de-journalisation")[messervices.cyber.gouv.fr].], qui serviraient de référence pour durcir la collecte des journaux en production.

== Norme ISO/IEC 27001:2022

Le cours rattache le reporting du SOC aux audits ISO 27001. Le @tab-iso relie les mesures de l'annexe A de la version 2022 aux contrôles de la maquette#footnote[Intitulés des mesures de l'annexe A vérifiés sur #link("https://opensecurityarchitecture.org/frameworks/iso-27001-2022")[opensecurityarchitecture.org] (source secondaire ; la norme elle-même est payante).].

#figure(caption: [Mesures de l'annexe A d'ISO/IEC 27001:2022 et contrôles correspondants de la maquette.],
  table(columns: (auto, 1fr, 1.5fr),
    table.header[Mesure][Intitulé][Dans la maquette],
    [5.7], [Threat intelligence], [Enrichissement CTI par la liste communautaire de CrowdSec],
    [5.23], [Information security for use of cloud services], [Modèles d'IA externes : adresses remplacées, plafond d'appels ; base de transfert à établir],
    [5.24 à 5.26], [Planification, évaluation et réponse aux incidents], [Playbook, triage, blocage et isolation automatiques, alertes TheHive],
    [5.27], [Learning from information security incidents], [Limites connues, ADR, incidents analysés (chapitre « Organisation et parcours »)],
    [5.28], [Collection of evidence], [Serveur isolé sans être éteint ; journal des décisions],
    [8.7], [Protection against malware], [ClamAV, règle 100203],
    [8.8], [Management of technical vulnerabilities], [Analyse Trivy et plan de remédiation (non exécuté)],
    [8.15], [Logging], [Journaux JSON du proxy, collecte Wazuh, mesure de complétude],
    [8.16], [Monitoring activities], [Règles Wazuh, scénarios CrowdSec, tableau de bord],
    [8.20, 8.22], [Networks security ; Segregation of networks], [Réseaux Docker séparés, quarantaine interne],
    [8.24], [Use of cryptography], [TLS au proxy ; HTTP interne (écart)],
    [8.29], [Security testing in development and acceptance], [Régression de #run.results.len() tests avant chaque version],
    [8.32], [Change management], [Versions sémantiques, journal des modifications, étiquettes Git],
  )) <tab-iso>

== Recommandations réglementaires

#figure(caption: [Actions à mener avant un déploiement réel, par texte.],
  table(columns: (1.4fr, auto, auto),
    table.header[Action][Texte][Priorité],
    [Ajouter une notification sortante vers le RSSI et le délégué à la protection des données pour les incidents critiques], [RGPD art. 33 ; NIS 2 art. 23], [Haute],
    [Établir la base de transfert et le contrat de sous-traitance avec chaque fournisseur d'IA, ou passer à un modèle hébergé dans l'Union], [RGPD chapitre V], [Haute],
    [Fixer la durée de conservation des journaux (six mois à un an)], [Recommandation CNIL 2021-122], [Moyenne],
    [Chiffrer les échanges entre composants internes], [RGPD art. 32 ; ISO 27001 8.24], [Moyenne],
    [Vérifier le statut de l'ambassade au regard de NIS 2 et de la LPM, et la qualification exigée pour l'exploitant du SOC], [NIS 2 ; LPM], [Moyenne],
    [Exécuter le plan de remédiation des images], [ISO 27001 8.8], [Moyenne],
  )) <tab-reco-legal>
