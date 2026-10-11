## Mots de passe Wazuh indexer/dashboard

Le fichier `infra/wazuh/config/wazuh_indexer/internal_users.yml` contient des hash bcrypt
figés pour les comptes `admin` et `kibanaserver`, correspondant aux mots de passe par
défaut documentés publiquement par Wazuh (`SecretPassword`, `kibanaserver`).

Changer `WAZUH_INDEXER_PASSWORD`/`WAZUH_DASHBOARD_PASSWORD` dans `.env` ne suffit pas :
l'indexer vérifie contre ces hash, pas contre les variables d'environnement.

Pour un déploiement réel, il faudrait régénérer ces hash avec l'outil `securityadmin.sh`
fourni par Wazuh. Non fait ici par contrainte de temps : les mots de passe par défaut
sont utilisés uniquement pour `INDEXER_PASSWORD`/`DASHBOARD_PASSWORD`, le mot de passe
de l'API Wazuh (`API_PASSWORD`) reste personnalisé car il n'est pas concerné.

## Ajustement des seuils CrowdSec (scénario SQLi)

Le scénario officiel `crowdsecurity/http-sqli-probbing-detection` exige 10 payloads SQLi
distincts en moins d'1 seconde (`capacity: 10`, `leakspeed: 1s`), calibré pour un vrai
trafic de scan automatisé à haut débit. En environnement de test manuel, ce seuil est
difficile à atteindre de façon fiable.

Pour la démonstration et les tests du labo, ces seuils ont été ajustés localement
(`capacity: 3`, `leakspeed: 30s`) via un fichier de surcouche monté dans le conteneur,
sans modifier le scénario officiel du Hub CrowdSec. En production, les valeurs par
défaut seraient conservées.

## IA : réflexion non désactivable et cas ambigus

- `gemini-3.8-flash` ne permet pas de désactiver la réflexion (niveaux low/medium/high). Même en `low`, un cas ambigu consomme environ 700 tokens de réflexion (≈ 0,0035 USD par alerte contre ≈ 0,001 USD). La limite de sortie est fixée à 4096 tokens pour éviter les coupures (`MAX_TOKENS`), et le plafond est de 30 appels par heure.
- Sur un cas ambigu (requête isolée vers /setup.php, C15), le modèle choisit parfois `block_ip`, parfois `dismiss_false_positive`. Garde-fou : un classement en faux positif n'est jamais appliqué sans IP présente dans l'inventaire des sources légitimes connues.
## Identifiants par défaut
- Indexer Wazuh : hashes par défaut (internal_users.yml). Labo en écoute sur 127.0.0.1 uniquement. À changer avant tout passage du dépôt en public.
