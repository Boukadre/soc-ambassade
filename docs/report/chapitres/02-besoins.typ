// Chapitre : analyse des besoins en sécurité (critère 1 de la grille, 5 points).
// Sources : Cours_Efrei_SOC_M2.pdf (slides citées par leur titre), docs/report/facts.json,
// captures 10 et 24, docs/known-limitations.md.
#import "../lib/charte.typ": *
#import "../lib/faits.typ": *

= Analyse des besoins en sécurité <ch-besoins>

Ce chapitre part du besoin de l'ambassade, tel que le pose le cours, et le traduit en exigences vérifiables. Chaque exigence porte un identifiant (B1, B2…) repris dans la suite du rapport : la stratégie dit comment on y répond, les contrôles montrent ce qui est en place, le suivi montre ce qui est mesuré.

== Contexte : une ambassade et un SOC à construire

Une ambassade française a emménagé dans de nouveaux locaux. Son RSSI veut un SOC qui remédie aux risques relevés par une analyse de risque récente (slide « Cadrage : le projet »). Ces risques sont de deux types : des risques réseau et applicatifs sur les serveurs, et des risques internes de fuite de données sur les postes. Le projet 3, objet de ce rapport, traite le premier type sous l'angle applicatif : protéger les serveurs contre des attaques web.

Le système d'information est découpé en trois VLAN (postes, serveurs, outils de sécurité) et un accès WAN, reliés par un pare-feu OPNsense. Deux traits comptent pour l'analyse (slide « Le SI de l'ambassade ») :
- les serveurs portent des systèmes *obsolètes* : l'ancienneté d'un système ne protège plus, puisque l'IA abaisse le niveau de compétence nécessaire pour exploiter une faille (slide « Le contexte : une augmentation générale du risque cyber ») ;
- tous les flux sont chiffrés ; un reverse proxy les déchiffre avant les serveurs, ce qui en fait le seul point où le contenu des requêtes est lisible.

Le RSSI manque de moyens et de ressources. Il prévoit donc de s'appuyer sur une IA pour évaluer la gravité des évènements et alimenter les diagnostics des tickets d'incident, avec un outil d'ITSM (TheHive), un SOAR (n8n) et une IA publique. Cette seconde thématique est un complément optionnel, noté en bonus.

#principe[Ce rapport décrit une *maquette* (preuve de concept) qui reproduit ce SI à échelle réduite : un serveur web volontairement vulnérable (DVWA), un reverse proxy, un attaquant, et les outils du SOC. La correspondance entre les zones du SI de l'ambassade et la maquette est donnée au chapitre « Contrôles de sécurité mis en œuvre ».]

== Les sept évènements redoutés

L'analyse de risque du scénario 3 retient sept évènements redoutés (slide « Les scénarios : l'analyse de risque et les évènements redoutés »). Le @tab-evenements les reprend tels quels.

#figure(caption: [Évènements redoutés du scénario 3 et attendu, d'après le cours.],
  table(columns: (auto, 1fr, 1.15fr),
    table.header[Risque][Évènement redouté][Attendu],
    [Brute force], [Saisies répétées infructueuses de mot de passe], [Détecter, couper l'IP ; isoler le serveur si impact système],
    [Upload frauduleux], [Dépôt d'un fichier d'extension non autorisée (par exemple PHP)], [Idem],
    [XSS], [Code JavaScript saisi dans un champ de formulaire ou une URL], [Idem],
    [Injection], [Injection de commande SQL dans un formulaire], [Idem],
    [Malware], [Présence d'un logiciel malveillant sur le serveur], [Détecter par signature ou IOC, couper l'IP ; isoler si impact système],
    [DDoS], [Répétition de requêtes depuis une même IP], [Détecter, couper l'IP ; isoler si impact système],
    [Slowloris], [Ouverture de sessions multiples et longues par un même utilisateur], [Idem],
  )) <tab-evenements>

L'attendu est le même pour les sept risques et se lit en trois temps : *détecter* l'attaque, *couper* l'adresse IP de l'attaquant, et *isoler* le serveur seulement si l'attaque a eu un impact sur le système. Le cours ajoute quatre points d'attention (slide « Les scénarios : points d'attention ») :
+ un WAF open source « du type CrowdSec AppSec » et un reverse proxy font partie de l'architecture attendue ;
+ le reverse proxy déchiffre les flux à la volée ;
+ DVWA sert à valider la détection des vulnérabilités et leur remédiation après la réponse ;
+ pour éviter les faux positifs qui gêneraient le trafic, le WAF reste en mode détection (sans blocage), et une *alerte critique* est levée si une détection du WAF et l'exécution d'une commande système sur le serveur surviennent dans les trois minutes.

== Formalisation avec MITRE ATT&CK

Le cours recommande de formaliser les scénarios de détection avec la matrice MITRE ATT&CK (slide « Designer un SOC : exemple d'une liste des évènements redoutés »). Le @tab-mitre associe chaque évènement aux techniques que portent ses tests de régression. Les identifiants sont lus dans les résultats du dernier passage vert ; les noms et tactiques ont été vérifiés sur le site du MITRE (ATT&CK Enterprise v20, consulté le 26/10/2026).

#let evenements = (
  ("Brute force", ("bruteforce",)),
  ("Upload frauduleux", ("webshell",)),
  ("XSS", ("xss",)),
  ("Injection (SQL, commande)", ("sqli", "cmdi")),
  ("Malware", ("malware",)),
  ("DDoS", ("flood", "dos-5xx")),
  ("Slowloris", ("slowloris",)),
  ("Commande système sur le serveur", ("outbound",)),
)

#figure(caption: [Techniques MITRE ATT&CK associées à chaque évènement.],
  table(columns: (auto, auto, 1fr, auto),
    table.header[Évènement][Technique][Nom (ATT&CK v20)][Tactique],
    ..for (evt, tests) in evenements {
      let ts = tests.map(mitre-de).flatten().dedup()
      for (i, t) in ts.enumerate() {
        let x = technique(t)
        (if i == 0 { table.cell(rowspan: ts.len())[#evt] }, [#raw(t)], [#x.nom], [#x.tactique]).filter(c => c != none)
      }
    }
  )) <tab-mitre>

Trois choix de classement méritent d'être expliqués :
- *XSS → T1190.* La technique visée par la charge, l'exécution de JavaScript dans le navigateur de la victime (T1059.007), se produit hors du serveur. Ce que le SOC observe côté serveur est une tentative d'exploitation de l'application exposée : c'est cette technique qui est retenue.
- *DDoS → T1499.* Le cours décrit une « répétition de requêtes depuis une même IP », c'est-à-dire une saturation applicative (T1499.002) et non une saturation du réseau (T1498). L'impact sur le service, constaté par des erreurs serveur, relève de T1499.
- *Commande système sur le serveur → T1059.004.* Ce n'est pas un huitième évènement redouté, mais la condition qui rend une attaque critique : c'est elle que la corrélation des trois minutes doit relier à une détection du WAF.

== Ce que révèlent les premières attaques

Avant toute mesure de protection, les scripts d'attaque ont été lancés depuis le conteneur de l'attaquant. Deux constats ont orienté la suite du projet.

#capture("/docs/screenshots/10-bruteforce-success.png",
  [Brute force sans protection (01/10/2026)], detail: [Toutes les requêtes de l'outil Hydra vers `/login.php` traversent le proxy (statuts 200 et 302, aucun refus) ; le journal JSON de nginx enregistre l'adresse réelle de l'attaquant (`172.19.0.3`) et l'agent « Hydra ». Le « mot de passe trouvé » affiché est un faux succès connu de l'outil face à DVWA (voir `docs/known-limitations.md`).]) <fig-bf-sans-protection>

Le premier constat (@fig-bf-sans-protection) est attendu : sans contrôle, rien n'arrête une rafale de tentatives. Le second l'est moins.

#capture("/docs/screenshots/24-wazuh-first-detection.png",
  [Première détection native de Wazuh (02/10/2026)], detail: [Les alertes issues du journal d'erreurs d'Apache sur le serveur (règle 30318, niveau 5) donnent comme source `172.18.0.6`, l'adresse du proxy, et non celle de l'attaquant.]) <fig-ip-proxy>

Derrière un reverse proxy, le serveur ne voit que le proxy (@fig-ip-proxy). Un SOC qui ne lirait que les journaux du serveur bloquerait le proxy, donc tout le service. Le point d'entrée doit être journalisé avec l'adresse réelle du client : c'est l'exigence B1 ci-dessous.

== Besoins de sécurité retenus

Le @tab-besoins regroupe les exigences issues du cours et des premiers constats. La colonne « Origine » indique d'où vient chacune ; les chapitres suivants y répondent dans le même ordre.

#figure(caption: [Exigences de sécurité de la maquette et leur origine.],
  table(columns: (auto, 1.5fr, 1fr),
    table.header[Id][Exigence][Origine],
    [B1], [Collecter les journaux du point d'entrée avec l'adresse réelle du client, et en traiter la totalité.], [@fig-ip-proxy ; slide « Les engagements » (100 % des logs)],
    [B2], [Détecter les sept évènements redoutés.], [@tab-evenements],
    [B3], [Couper l'adresse de l'attaquant sans interrompre le service pour les autres clients ; action réversible.], [Attendu du cours],
    [B4], [Isoler le serveur quand un impact système est prouvé, sans l'éteindre, pour conserver les traces.], [Attendu du cours],
    [B5], [Lever une alerte critique si une détection du WAF et une commande système sur le serveur surviennent à moins de trois minutes d'écart.], [Points d'attention],
    [B6], [Laisser le WAF en détection et limiter les faux positifs (cible : moins de 20 %).], [Points d'attention ; slide « Les engagements »],
    [B7], [Qualifier chaque alerte (gravité, résumé, trois prochaines étapes) et la transmettre à l'outil de tickets ; moins de 10 % d'alertes mal qualifiées.], [Complément IA ; slide « Les engagements »],
    [B8], [Respecter les délais : prise en charge d'un incident critique en moins de 15 minutes ; notification sous 2, 4 ou 6 heures selon la gravité.], [Slide « Les engagements »],
    [B9], [Protéger les données confiées à une IA publique, hors du SI de l'ambassade.], [Slide « Le SI de l'ambassade » ; cadre réglementaire],
    [B10], [Tracer chaque décision automatique (qui, quoi, pourquoi) pour l'audit et le retour d'expérience.], [Slide « Les missions » (traçabilité)],
    [B11], [Protéger le SOC lui-même : ses actions (bloquer, isoler) ne doivent être déclenchables que par ses propres composants.], [Analyse de ce rapport],
    [B12], [Enrichir les alertes avec du renseignement sur la menace (CTI).], [Slides « Les missions » et « Complément de projet »],
    [B13], [Disposer d'une détection sur l'hôte capable de voir ce qu'un WAF ne voit pas (EDR).], [Slide « Le contexte »],
  )) <tab-besoins>

Les deux dernières exigences, demandées explicitement par la grille d'évaluation, sont détaillées ci-dessous.

== EDR : un besoin réel, hors du périmètre de la maquette

Le cours fait de l'EDR « une composante essentielle du SOC » pour détecter les failles inconnues (slide « Le contexte »), et le cite pour la détection de l'exécution de fichiers malveillants et de la modification de fichiers système (slide « Designer un SOC : la réponse aux incidents de sécurité »). Pour le scénario 3, un EDR apporterait ce que les journaux web ne montrent pas : quel processus a été lancé par le serveur web, quelle connexion il a ouverte, quel fichier il a écrit.

Ce besoin est fort ici pour deux raisons : les serveurs de l'ambassade tournent sur des systèmes obsolètes, et deux des sept évènements (upload frauduleux, malware) ne deviennent graves que s'ils s'exécutent sur l'hôte. Le cours rappelle aussi que Wazuh ne propose pas de module complet d'analyse comportementale.

#limite[La maquette ne déploie *aucun EDR*. L'agent Wazuh installé sur le serveur fait de la détection d'intrusion sur l'hôte (HIDS) : lecture de journaux, contrôle d'intégrité des fichiers, commandes planifiées et réponse active. Il ne suit pas les processus. Les conséquences de cet écart et la recommandation pour un déploiement réel sont traitées dans les chapitres « Stratégie » et « Suivi et évaluation ».]

== CTI : enrichir avant de décider

Le cours décrit l'analyste de niveau 1 qui perd du temps à extraire les indicateurs d'une alerte et à les vérifier « sur des bases de Threat Intelligence » avant de décider (slide « Complément de projet : la problématique »). Il fait de l'intégration de sources externes et de l'enrichissement des alertes par des indicateurs de compromission une mission du SOC (slide « Les missions »).

Pour le scénario 3, le besoin est simple : savoir, au moment de qualifier une alerte, si l'adresse source est déjà connue comme malveillante. Une adresse présente dans une liste de réputation renforce la décision de blocage ; une adresse inconnue n'est pas pour autant sûre. Deux contraintes pèsent sur ce besoin : le coût (aucun service payant) et le laboratoire lui-même, où l'attaquant utilise une adresse privée qu'aucune base publique ne référence.

== Contraintes du projet

- *Coût minimal.* L'enseignant a demandé de vérifier le tarif de chaque composant. Tous les outils du SOC sont open source ; seuls les appels aux modèles d'IA externes ont un coût, de l'ordre du millième de dollar par alerte d'après les prix publiés (détail au chapitre « Contrôles de sécurité mis en œuvre »).
- *Délais.* Planning CSC1 : note sur la solution cible le 2/10, présentation de la maquette le 1/12, remise des documents et soutenance le 4/12 (slide « Le Planning CSC1 »).
- *Environnement.* Le cours propose des machines virtuelles. La maquette est réalisée en conteneurs Docker, ce que l'enseignant a accepté : tout l'environnement est décrit dans le dépôt Git, ce qui facilite le travail à plusieurs, et chacun peut le reconstruire à l'identique.
- *Cible vulnérable.* DVWA est vulnérable par conception et repose sur un système qui n'est plus maintenu, comme les serveurs de l'ambassade. Ses failles ne sont pas corrigées : la maquette montre comment le SOC les détecte et en contient l'effet.

== Cadre réglementaire à prendre en compte

Le cours rattache le reporting du SOC aux audits ISO 27001, au RGPD et à NIS2 (slide « Les missions »). Pour une ambassade, la loi de programmation militaire (LPM) et les recommandations de l'ANSSI complètent ce cadre. Deux exigences en découlent directement : B9 (des journaux contenant des adresses IP partent vers une IA externe) et B10 (traçabilité des décisions). L'analyse détaillée, avec ses références officielles, fait l'objet du chapitre « Cadre législatif, réglementaire et normatif ».
