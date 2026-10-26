// Accès aux faits du dépôt : aucun chiffre n'est recopié à la main dans le texte.
// Source : docs/report/facts.json, généré par scripts/report-facts.py.

#let facts = json("/docs/report/facts.json")
#let run = facts.regression.last_green
#let maquette = facts.git.tags.last().tag

// Résultat d'un test du dernier passage vert (échoue à la compilation si l'id n'existe pas)
#let test(id) = {
  let r = run.results.find(r => r.id == id)
  assert(r != none, message: "test inconnu dans facts.json : " + id)
  r
}
#let mitre-de(id) = test(id).mitre.split(",").map(t => t.trim())

// Référentiel MITRE ATT&CK : noms et tactiques relevés sur attack.mitre.org (Enterprise v20), le 26/10/2026.
#let attck = (
  "T1110.001": (nom: "Brute Force : Password Guessing", tactique: "Credential Access"),
  "T1190": (nom: "Exploit Public-Facing Application", tactique: "Initial Access"),
  "T1505.003": (nom: "Server Software Component : Web Shell", tactique: "Persistence"),
  "T1105": (nom: "Ingress Tool Transfer", tactique: "Command and Control"),
  "T1059.004": (nom: "Command and Scripting Interpreter : Unix Shell", tactique: "Execution"),
  "T1499": (nom: "Endpoint Denial of Service", tactique: "Impact"),
  "T1499.002": (nom: "Endpoint Denial of Service : Service Exhaustion Flood", tactique: "Impact"),
)
#let technique(t) = {
  assert(t in attck, message: "technique absente du référentiel : " + t)
  attck.at(t)
}
