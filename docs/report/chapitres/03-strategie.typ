// Chapitre : stratégie de sécurité (critère 2 de la grille, 5 points).
// Sources : docs/ai-triage.md, docs/adr/0001 et 0002, docs/known-limitations.md, CHANGELOG.md,
// claude/analyse-note-technique-v1.md, Cours_Efrei_SOC_M2.pdf.
#import "../lib/charte.typ": *
#import "../lib/faits.typ": *

= Stratégie de sécurité <ch-strategie>

La stratégie répond aux exigences B1 à B13 du chapitre précédent. Elle tient en huit principes, appliqués de la même façon aux sept évènements redoutés, puis en une série de choix techniques justifiés par écrit, avec les solutions écartées.

== Huit principes

#figure(caption: [Principes de la stratégie de sécurité.],
  table(columns: (auto, 1fr, 1.2fr),
    table.header[N°][Principe][Ce qu'il change concrètement],
    [P1], [*Défense en profondeur.* Aucune source ne suffit seule.], [Le point d'entrée (proxy), le WAF, l'agent sur l'hôte et l'orchestrateur voient chacun une partie de l'attaque ; leurs signaux se rejoignent dans n8n.],
    [P2], [*Bloquer d'abord, qualifier ensuite.*], [L'adresse est bloquée dès la détection, par une règle fixe ; l'IA intervient après. Si l'IA tombe, l'adresse est déjà bloquée.],
    [P3], [*L'IA propose, les règles décident.*], [Le modèle produit une gravité, un résumé, trois étapes et une décision dans une liste fermée ; des garde-fous déterministes peuvent corriger cette décision.],
    [P4], [*Isoler seulement sur preuve.*], [L'isolation du serveur n'est déclenchée que par une règle d'impact système (fichier PHP créé, logiciel malveillant, connexion sortante, erreurs serveur en série), jamais par le seul avis du modèle.],
    [P5], [*Toute action est réversible.*], [Un blocage expire seul après 15 minutes ; un serveur isolé est restauré par l'opération inverse. Le serveur n'est jamais éteint, pour conserver les traces.],
    [P6], [*Le WAF détecte, il ne coupe pas les requêtes.*], [Le WAF lit les journaux et alerte ; la réponse est une décision séparée, ciblée sur une adresse et limitée dans le temps.],
    [P7], [*Mesurer plutôt qu'affirmer.*], [Chaque scénario est rejoué par un test automatique ; les indicateurs du rapport sont lus dans les résultats de ces tests.],
    [P8], [*Le SOC est lui-même une cible.*], [Ses actions (bloquer, isoler) exigent un jeton ; les composants qui agissent ont le minimum de droits.],
  )) <tab-principes>

La @fig-couches montre comment ces principes se traduisent en couches successives : chaque couche voit ce que la précédente ne voit pas.

#let couche(nom, quoi, exig, couleur) = (
  table.cell(fill: couleur.lighten(80%))[#text(weight: "bold", fill: navy)[#nom]],
  table.cell(fill: couleur.lighten(92%))[#quoi],
  table.cell(fill: couleur.lighten(92%))[#text(size: 8pt, fill: gris)[#exig]],
)
#figure(caption: [Défense en profondeur : les couches de la maquette et les exigences qu'elles portent.], kind: image,
  table(columns: (auto, 1fr, auto), stroke: (x, y) => (bottom: 2pt + white), inset: 7pt, align: left + horizon,
    table.header[Couche][Ce qu'elle voit ou fait][Exigences],
    ..couche([1. Point d'entrée], [Reverse proxy : déchiffrement TLS, journal JSON avec l'adresse réelle, liste de blocage], [B1, B3, B11], c-blue),
    ..couche([2. Détection applicative], [CrowdSec : comportements dans les journaux du proxy (injections, XSS, inondation)], [B2, B6], accent),
    ..couche([3. Détection sur l'hôte], [Agent Wazuh : contrôle d'intégrité, connexions sortantes, antivirus, erreurs serveur, connexions lentes], [B2, B4, B13], navy3),
    ..couche([4. Orchestration], [n8n : blocage immédiat, corrélation des trois minutes, isolation sur preuve], [B3, B4, B5], c-ia),
    ..couche([5. Qualification], [IA sous garde-fous : gravité, résumé, trois étapes, CTI, journal], [B7, B9, B10, B12], c-ia),
    ..couche([6. Suivi], [TheHive, console SOC, régression automatique et indicateurs mesurés], [B7, B8, B10], c-mesure),
  )) <fig-couches>

=== Le WAF « en détection » et le blocage de l'adresse

Le cours demande que le WAF reste en mode détection pour éviter les faux positifs qui gêneraient le trafic. La maquette respecte cette consigne au sens strict : CrowdSec n'est pas placé sur le chemin des requêtes et n'en refuse aucune (ADR 0001). Elle va cependant plus loin que la simple alerte, puisque l'adresse de l'attaquant est bloquée au proxy dès la détection, comme l'exige l'attendu « couper l'IP incriminée ».

Ce choix est un arbitrage, et il est assumé. Le risque visé par le cours, bloquer du trafic légitime, est contenu de trois façons : le blocage ne vise qu'une adresse, jamais un service ; il expire après 15 minutes ; une liste d'adresses protégées, dont celle de l'hôte, ne peut pas être bloquée. Le taux de faux positifs est mesuré au chapitre « Suivi et évaluation ».

== Choix techniques et solutions écartées

Le @tab-choix résume chaque choix. Les trois plus structurants sont consignés dans des décisions d'architecture versionnées (ADR) dans le dépôt.

#figure(caption: [Choix techniques, solutions écartées et justification.],
  table(columns: (0.8fr, 1.1fr, 1.1fr, 1.6fr),
    table.header[Besoin][Choix retenu][Écarté][Pourquoi],
    [Environnement], [Conteneurs Docker], [Machines virtuelles (OVA)], [Environnement entièrement décrit dans le dépôt Git et reconstructible à l'identique ; choix accepté par l'enseignant.],
    [Segmentation], [Réseaux Docker séparés], [Pare-feu OPNsense], [Pas de machine virtuelle de pare-feu dans un environnement en conteneurs ; la séparation se fait par appartenance aux réseaux.],
    [WAF], [Scénarios CrowdSec sur les journaux du proxy (ADR 0001)], [CrowdSec AppSec ; ModSecurity et règles OWASP CRS], [AppSec n'est pas installé ; les deux autres n'ont pas été évalués. Les scénarios n'exigent aucune modification de l'image du proxy.],
    [SIEM, SOAR, tickets], [Wazuh, n8n, TheHive], [—], [Outils imposés par le cours.],
    [Détection sur l'hôte], [Agent Wazuh : contrôle d'intégrité, commandes planifiées], [auditd], [L'agent est déjà présent ; les commandes planifiées couvrent la connexion sortante et le scan antivirus.],
    [Logiciel malveillant], [ClamAV, par signature], [—], [Le cours demande une détection « par comparaison avec signature ou IOC ».],
    [IA], [Gemini 3.8 Flash, repli Haiku 5.5], [Modèles locaux (phi4-mini, modèle de sécurité de 8 milliards de paramètres)], [Les modèles locaux testés ont classé des attaques réelles en faux positif ou n'ont pas répondu dans le budget (chapitre « Organisation et parcours »).],
    [Corrélation 3 min], [Dans n8n (ADR 0002)], [Règle composite Wazuh], [Les deux signaux viennent de deux agents différents ; n8n les reçoit déjà tous les deux et garde un état entre capteurs.],
    [CTI], [Liste de réputation communautaire de CrowdSec, interrogée en local], [AbuseIPDB, VirusTotal], [Coût nul et aucune clé externe ; les deux autres exigent un compte.],
    [Isolation], [Isolateur dédié et proxy de socket Docker restreint], [Socket Docker donné à n8n ; arrêt du conteneur], [Le premier donnerait à l'orchestrateur le contrôle total de l'hôte ; le second détruirait les traces.],
    [Slowloris], [Délais de réception du proxy et comptage des connexions], [Pare-feu dans le conteneur du proxy], [Le pare-feu exigerait d'élever les privilèges du composant exposé.],
  )) <tab-choix>

== EDR : compenser maintenant, recommander pour la suite

L'absence d'EDR (exigence B13) est traitée en deux temps.

*Dans la maquette*, trois mécanismes de l'agent Wazuh couvrent une partie de ce qu'un EDR verrait : le contrôle d'intégrité en temps réel du répertoire de dépôt (fichier PHP créé), une commande planifiée qui relève les connexions sortantes inattendues toutes les cinq secondes, et un scan antivirus des nouveaux fichiers. Ces signaux suffisent à prouver un impact et à isoler le serveur.

*Ce qui manque* est le lien avec les processus : la maquette sait qu'une connexion sortante existe, pas quel programme l'a ouverte, car l'agent n'a pas le droit de lire les processus des autres utilisateurs sur le serveur vulnérable. Elle ne voit pas non plus une commande exécutée par un webshell si celle-ci n'écrit aucun fichier et n'ouvre aucune connexion.

#principe[*Recommandation pour l'ambassade.* Déployer sur les serveurs un agent EDR qui remonte la télémétrie des processus (création, parenté, ligne de commande) et permet une action locale (arrêt d'un processus, isolement de l'hôte), puis brancher ses alertes sur le même workflow n8n. La corrélation des trois minutes gagnerait alors un lien de cause à effet, au lieu d'un simple lien de temps. Le choix du produit n'a pas été évalué dans ce projet.]

== CTI : une source gratuite, une place définie dans la chaîne

Le renseignement sur la menace (exigence B12) intervient à un seul endroit : juste avant l'appel au modèle d'IA. n8n interroge l'API locale de CrowdSec, qui contient la liste de réputation communautaire, et ajoute aux faits de l'alerte une ligne indiquant si l'adresse source y figure. Le modèle reçoit ce fait comme les autres et le cite dans son résumé ; il apparaît aussi dans l'alerte TheHive.

Deux limites sont connues dès la conception : une adresse absente de la liste n'est pas sûre pour autant, et l'attaquant du laboratoire utilise une adresse privée qu'aucune liste publique ne contient. La mesure de l'apport réel de la CTI est discutée au chapitre « Suivi et évaluation ».

== Matrice de traçabilité des exigences

Le @tab-tracabilite relie chaque exigence du chapitre « Analyse des besoins » au principe qui la porte et au contrôle qui la met en œuvre.

#figure(caption: [Traçabilité : exigence, principe, contrôle mis en œuvre.],
  table(columns: (auto, 1.3fr, auto, 1.5fr),
    table.header[Id][Exigence (résumé)][Principe][Contrôle (chapitre « Contrôles »)],
    [B1], [Journaux du point d'entrée, adresse réelle, 100 %], [P1, P7], [Journaux JSON du proxy lus par CrowdSec et par l'agent Wazuh ; règle témoin de complétude],
    [B2], [Détecter les sept évènements], [P1], [Règles Wazuh et scénarios CrowdSec par évènement],
    [B3], [Couper l'adresse, réversible], [P2, P5], [API de blocage du proxy, expiration après 15 minutes],
    [B4], [Isoler sur impact, sans éteindre], [P4, P5], [Isolateur et réseau de quarantaine],
    [B5], [Alerte critique WAF puis commande système < 3 min], [P1, P3], [Corrélation dans n8n, garde-fou de gravité],
    [B6], [WAF en détection, faux positifs < 20 %], [P6, P7], [CrowdSec hors du chemin du trafic ; test de trafic légitime],
    [B7], [Qualifier et créer le ticket], [P3], [Triage IA, garde-fous, alerte TheHive],
    [B8], [Délais de prise en charge et de notification], [P2, P7], [Réponse automatique mesurée ; délai détection-ticket mesuré],
    [B9], [Données confiées à une IA publique], [P3, P8], [Remplacement des adresses avant envoi, plafond d'appels],
    [B10], [Traçabilité des décisions], [P7], [Journal des décisions, alerte TheHive],
    [B11], [Protéger le SOC], [P8], [Jetons, TLS, proxy de socket, ports locaux],
    [B12], [CTI], [P1], [Enrichissement par l'API locale CrowdSec],
    [B13], [EDR], [P1], [Écart déclaré ; compensation par l'agent Wazuh],
  )) <tab-tracabilite>
