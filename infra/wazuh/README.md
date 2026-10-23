# Deploy Wazuh Docker in single node configuration

This deployment is defined in the `docker-compose.yml` file with one Wazuh manager containers, one Wazuh indexer containers, and one Wazuh dashboard container. It can be deployed by following these steps: 

1) Increase max_map_count on your host (Linux). This command must be run with root permissions:
```
$ sysctl -w vm.max_map_count=262144
```
2) Run the certificate creation script:
```
$ docker compose -f generate-indexer-certs.yml run --rm generator
```
3) Start the environment with docker compose:

- In the foregroud:
```
$ docker compose up
```
- In the background:
```
$ docker compose up -d
```

The environment takes about 1 minute to get up (depending on your Docker host) for the first time since Wazuh Indexer must be started for the first time and the indexes and index patterns must be generated.

## Changer les mots de passe de l'indexer (obligatoire après un clone)
`internal_users.yml.example` contient les hachés publics par défaut (`admin`, `kibanaserver`).
1. Générer un haché par compte :
   `docker exec -e JAVA_HOME=/usr/share/wazuh-indexer/jdk wazuh-wazuh.indexer-1 bash /usr/share/wazuh-indexer/plugins/opensearch-security/tools/hash.sh -p '<mot de passe>'`
2. Remplacer les hachés dans `internal_users.yml` (fichier monté en bind : éditer en place) et les valeurs `WAZUH_INDEXER_PASSWORD` / `WAZUH_DASHBOARD_PASSWORD` dans `.env`.
3. Appliquer la table des utilisateurs :
   `docker exec -e JAVA_HOME=/usr/share/wazuh-indexer/jdk wazuh-wazuh.indexer-1 bash -c 'D=/usr/share/wazuh-indexer; C=$D/config/certs; bash $D/plugins/opensearch-security/tools/securityadmin.sh -f $D/config/opensearch-security/internal_users.yml -t internalusers -nhnv -cacert $C/root-ca.pem -cert $C/admin.pem -key $C/admin-key.pem -p 9200 -icl'`
4. Recréer le manager et le dashboard : `docker compose --env-file .env -f infra/wazuh/docker-compose.yml up -d`.
5. Vérifier : les identifiants par défaut doivent renvoyer 401 sur `https://127.0.0.1:9200`, et `filebeat test output` doit afficher `talk to server... OK`.
