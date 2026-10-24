# Triage IA des alertes (Gemini + garde-fous déterministes)

> Principe : **bloquer d'abord, l'IA ensuite.** Une règle statique bloque l'IP immédiatement (réversible).
> L'IA confirme, escalade ou classe en faux positif ; elle ne peut jamais, seule, déclencher une action lourde.

## 1. Flux

```mermaid
flowchart LR
  W[Wazuh<br/>Active Response] -->|/webhook/wazuh-alert| B[n8n: SOC - Blacklist IP]
  C[CrowdSec<br/>notification HTTP] -->|/webhook/crowdsec-alert| B
  B -->|1. blocage statique| P[proxy:9000<br/>blocklist nginx]
  B -->|2. alerte brute| T[n8n: soc-ai-triage<br/>/webhook/ai-triage]
  T --> N[Normaliser l'alerte<br/>faits F1..Fn + dédup 10 min]
  N --> A[Anonymiser<br/>ATTACKER_IP / HOST_n]
  A --> R{Plafond<br/>30 appels/h ?}
  R -->|non| G[Gemini 3.8 Flash<br/>JSON schema]
  R -->|oui| F[Garde-fous]
  G --> F
  F --> S{Décision}
  S --> D1[block_ip]
  S --> D2[escalate_human]
  S --> D3[dismiss_false_positive]
  S --> D4[isolate_server<br/>quarantaine réelle via isolator]
  D1 & D2 & D3 & D4 --> J[Journal des décisions<br/>/webhook/ai-decisions]
```

Le blocage statique est exécuté **avant** l'appel IA ; si Gemini ou `ai-triage` tombe, l'IP est déjà bloquée.

## 2. Garde-fous (nœud « Garde-fous », déterministes)

| Garde-fou | Effet |
|---|---|
| Sortie validée contre un schéma (enums, types) | sinon repli `block_ip` (`schema_invalid`, `bad_json`) |
| Impact système prouvé par une **règle Wazuh** (ids réservés `100200`, `100201`), jamais par le modèle | force `isolate_server` |
| `isolate_server` proposé par le modèle sans preuve | rétrogradé en `block_ip` |
| `dismiss_false_positive` sans source connue à l'inventaire | transformé en `escalate_human` |
| Plafond 30 appels/heure | repli `block_ip` (`rate_cap`) |
| Erreur API / fin anormale (`finish_*`) | repli `block_ip` (`api_error`) |
| Anonymisation des IP avant l'appel externe | attaquant → `ATTACKER_IP`, autres → `HOST_n` |
| Données non fiables (User-Agent, URI) | prompt d'injection traité comme preuve d'attaque |

Chaque entrée du journal contient `facts_sent` (texte exact envoyé au modèle, anonymisé), la décision du modèle, la décision finale, la liste des garde-fous déclenchés, les tokens et le coût.

## 3. Résultats mesurés

- Jeu de 15 cas (`tests/ai/cases.json`) : Gemini 3.8 Flash **15/15** après passage à `thinkingLevel: low` et `maxOutputTokens: 4096`. Coût ≈ 0,014 $ pour les 15 cas ; ≈ 0,0007 à 0,0035 $ par alerte.
- phi4-mini (local) : jugé non fiable (classe des attaques réelles en faux positif, suit l'injection de prompt). Foundation-Sec-8B : trop lent.
- Injection de prompt dans le User-Agent (`tests/ai/payloads/crowdsec-injection-ua.json`) : ignorée, décision `block_ip`.
- Tests de bout en bout depuis Kali (captures 66b / 66c) :
  - Hydra → Wazuh → IP bloquée, puis décision `block_ip`, `T1110.001`.
  - sqlmap → CrowdSec → IP bloquée (`403` en cours d'attaque), puis décision `block_ip`, `T1190`.

## 4. Limites connues

- L'isolement du serveur est **réel** depuis la v0.4.0 : le nœud « Appel isolator » met dvwa en quarantaine réseau (`soc-quarantine-net`, seul Wazuh joignable) ; restauration par l'action `release`. Il n'est autorisé que sur impact prouvé par les règles Wazuh `100200` / `100201` (règles FIM encore à écrire, phase A2).
- Gemini 3.8 Flash : la réflexion ne peut pas être désactivée ; les tokens de réflexion sont facturés comme sortie.
- Dédup : une même attaque (source + IP + règle) dans les 10 minutes ne déclenche pas de nouvel appel IA.
- Le journal vit dans les *static data* n8n (200 entrées, production uniquement) ; l'endpoint `/webhook/ai-decisions` n'est **pas authentifié** : ne pas l'exposer hors du réseau du labo.
- `KNOWN_BENIGN` (inventaire des sources légitimes) est codé en dur dans le nœud « Préparer et anonymiser ».

## 5. Restauration

1. Archiver les anciens workflows, importer `response/n8n/soc-ai-triage.json` et `response/n8n/soc-blacklist-ip.json` **par fichier** (menu `⋯` → Import from file).
2. Dans « Appel Gemini », **re-sélectionner le credential Gemini** (il n'est jamais exporté).
3. Publier les deux workflows.
4. Script Wazuh : `docker cp infra/wazuh/active-response-n8n.sh wazuh-wazuh.manager-1:/var/ossec/active-response/bin/n8n-webhook.sh`, puis `chmod 750` et `chown root:wazuh`.
5. Test : `curl -X POST http://127.0.0.1:5678/webhook/ai-triage -H "Content-Type: application/json" -H "X-SOC-Token: $(grep ^N8N_WEBHOOK_TOKEN= infra/.env | cut -d= -f2-)" -d @tests/ai/payloads/wazuh-bruteforce.json`, puis `curl http://127.0.0.1:5678/webhook/ai-decisions`.

## 6. Références MITRE ATT&CK

| Détection | Technique |
|---|---|
| Brute force web (Wazuh, règle 100101) | T1110.001 |
| Sondage SQLi (CrowdSec `soc/http-sqli-probing`) | T1190 |
