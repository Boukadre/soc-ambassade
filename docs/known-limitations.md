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
