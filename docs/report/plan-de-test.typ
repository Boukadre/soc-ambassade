// Rendu Plan de test : partie tests du rapport PoC (5.3 à 5.6, annexe A) + synthèse par évènement redouté.
// Génération : python3 scripts/rendus-build.py
#import "rendus-commun.typ": *

#garde("Plan de test", "Tests et résultats", "SOC & Surveillance · Scénario 3", champs-garde,
  "Détection et réaction sur les évènements redoutés")
#show: rapport.with(titre-court: "Plan de test", version: "maquette " + maquette, date: "décembre 2026")

#outline(title: "Table des matières", depth: 2)

#let verdict(id) = {
  let s = test(id).verdict
  if s.starts-with("PASS : ") { s.slice(7) } else if s.starts-with("PASS ") { s.slice(5) } else { s }
}

= Synthèse : détection et réaction par évènement redouté <ch-synthese-test>

Ce document présente l'ensemble des tests réalisés et leurs résultats. Ils valident, pour chacun des sept évènements redoutés issus de l'étude de risque, la détection et la réaction du SOC ; l'architecture testée est décrite dans le dossier *HLD/LLD*. Le passage de régression de référence #raw(run.run) compte *#run.pass tests réussis, #run.fail échec, #run.skip sauté*. Chaque résultat ci-dessous est le verdict écrit par le script de test lui-même, repris sans retouche.

#figure(caption: [Évènements redoutés : test, détection, réaction et résultat mesuré.], table(
  columns: (1.3fr, 1fr, 1.6fr, 1.5fr, 2.6fr, auto),
  table.header([Évènement], [Test], [Détection], [Réaction], [Résultat (verdict du test)], [Preuves]),
  [Brute force], [`bruteforce`], [Wazuh 100101], [Blocage de l'IP], [#verdict("bruteforce")], [@a-bf],
  [Dépôt de fichier frauduleux], [`webshell`], [Proxy 100102 puis intégrité 100200], [Blocage de l'uploadeur, isolation], [#verdict("webshell")], [@a-webshell],
  [XSS], [`xss`], [CrowdSec], [Blocage de l'IP], [#verdict("xss")], [@a-xss],
  [Injection SQL], [`sqli`, `sqli-https`], [CrowdSec (évasions d'encodage)], [Blocage de l'IP], [#verdict("sqli") ; en HTTPS : #verdict("sqli-https")], [@a-inj],
  [Injection de commande], [`cmdi`], [CrowdSec], [Blocage de l'IP], [#verdict("cmdi")], [@a-inj],
  [Logiciel malveillant], [`malware`], [ClamAV, Wazuh 100203], [Blocage de l'IP, isolation], [#verdict("malware")], [@a-malware],
  [Déni de service], [`flood`, `dos-5xx`], [CrowdSec ; Wazuh 100204], [Blocage ; isolation si impact], [#verdict("flood") ; avec impact : #verdict("dos-5xx")], [@a-dos],
  [Slowloris], [`slowloris`], [Wazuh 100205], [Blocage de l'IP], [#verdict("slowloris")], [@a-slow],
  [Commande système], [`outbound`], [Wazuh 100201], [Isolation], [#verdict("outbound")], [@a-cmd],
  [Corrélation critique], [`waf-impact`], [n8n (WAF puis impact < 3 min)], [Gravité critique], [#verdict("waf-impact")], [@a-cmd],
)) <tab-synthese-er>

La méthode, le procès-verbal complet des 22 tests et ce que chaque test simule sont au @ch-plan ; l'évaluation de l'IA au @ch-eval-ia ; les limites au @ch-limites. Le passage du 03/12/2026, affiché par la console lors de la soutenance, compte aussi 22 tests réussis sur 22.

#include "rendus/test-suivi.typ"

#counter(heading).update(0)
#set heading(numbering: "A.1", supplement: [Annexe])
#include "rendus/test-annexe-dossier.typ"
#{
  show outline.entry: set text(weight: "regular", fill: encre)
  heading(level: 1, numbering: none)[Index des figures]
  outline(title: none, target: figure.where(kind: image))
  heading(level: 1, numbering: none)[Index des tableaux]
  outline(title: none, target: figure.where(kind: table))
}
