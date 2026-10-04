# Restauration du labo SOC sous Ubuntu natif

Procédure pour relancer le projet depuis le dépôt Git et la sauvegarde faite sur D:.
Elle a été écrite à partir d'un test de clone réel : seuls les fichiers listés en section 3 manquent dans un clone.

## 0. Contenu de la sauvegarde

Dossier `backup-soc-ubuntu` (sur D:) :

| Élément | Rôle |
|---|---|
| `images.tar.gz` | Images Docker (Wazuh x3, certs-generator, CrowdSec, n8n, nginx, DVWA, images `soc-ambassade-*`) |
| `backup-soc/volumes/*.tar.gz` | 17 volumes (règles Wazuh, `ossec.conf`, base n8n, CrowdSec, indexer) |
| `backup-soc/files/` | `.env`, `dvwa-cache`, `nginx-cache`, `wazuh-certs.tar.gz`, `wazuh.yml` |
| `SHA256SUMS` | Empreintes de tous les fichiers |

Ces éléments contiennent des secrets : ils ne vont **jamais** dans Git.

## 1. Prérequis Ubuntu

```bash
sudo apt update && sudo apt install -y git curl
# Docker Engine depuis le dépôt officiel Docker (plutôt que le snap), avec le plugin Compose
sudo usermod -aG docker $USER      # puis se déconnecter / reconnecter
# Prérequis de l'indexer Wazuh, rendu permanent
echo 'vm.max_map_count=262144' | sudo tee /etc/sysctl.d/99-wazuh.conf
sudo sysctl --system
docker --version && docker compose version
```

## 2. Récupérer le dépôt

```bash
mkdir -p ~/dev && cd ~/dev
git clone https://github.com/Boukadre/soc-ambassade.git
cd soc-ambassade
```

Le dépôt est privé : utiliser un Personal Access Token comme mot de passe.

## 3. Vérifier et recopier la sauvegarde

Monter la partition D: (NTFS), puis adapter `BK` :

```bash
BK=/media/$USER/<NOM_DU_DISQUE>/backup-soc-ubuntu
cd "$BK" && sha256sum -c --quiet SHA256SUMS && echo "checksums OK"
cd ~/dev/soc-ambassade

cp "$BK/backup-soc/files/.env" .env
cp -r "$BK/backup-soc/files/dvwa-cache" infra/dvwa/cache
cp -r "$BK/backup-soc/files/nginx-cache" infra/nginx/cache
cp "$BK/backup-soc/files/wazuh.yml" infra/wazuh/config/wazuh_dashboard/wazuh.yml
sudo tar xzpf "$BK/backup-soc/files/wazuh-certs.tar.gz" -C infra/wazuh/config
mkdir -p data/nginx-logs
```

Résultat attendu d'un clone sans ces fichiers : `wazuh.yml`, les 10 `.pem` et `data/nginx-logs` manquent. Rien d'autre.

## 4. Charger les images

```bash
gunzip -c "$BK/images.tar.gz" | docker load
docker images | grep -E "wazuh|soc-ambassade|crowdsec|n8n"
```

Évite environ 40 minutes de téléchargement des images Wazuh.

## 5. Restaurer les volumes (avant le premier démarrage)

```bash
cd "$BK/backup-soc/volumes"
for f in *.tar.gz; do
  v="${f%.tar.gz}"
  docker volume create "$v" > /dev/null
  docker run --rm -v "$v":/data -v "$PWD":/backup nginx:1.27-alpine tar xzf "/backup/$f" -C /data
  echo "restauré : $v"
done
cd ~/dev/soc-ambassade
docker volume ls
```

Les noms doivent rester identiques : `soc-ambassade_*` pour la stack principale, `wazuh_*` pour Wazuh (le projet Wazuh s'appelle comme son dossier `infra/wazuh`).

## 6. Démarrer, dans cet ordre

```bash
docker compose -f infra/docker-compose.yml up -d
docker compose --env-file .env -f infra/wazuh/docker-compose.yml up -d
```

La stack principale d'abord : elle crée le réseau `soc-app-net`, que le compose Wazuh déclare en `external`.
Compose peut afficher un avertissement sur des volumes « non créés par Compose » : il est sans gravité.
Attendre 1 à 2 minutes (démarrage de l'indexer), puis ouvrir `https://127.0.0.1:8443`.

## 7. Plan B : si les volumes n'ont pas été restaurés

**Règles Wazuh et active-response**
```bash
docker cp infra/wazuh/custom/local_rules.xml wazuh-wazuh.manager-1:/var/ossec/etc/rules/local_rules.xml
docker cp infra/wazuh/active-response-n8n.sh wazuh-wazuh.manager-1:/var/ossec/active-response/bin/n8n-webhook.sh
docker exec wazuh-wazuh.manager-1 chmod 750 /var/ossec/active-response/bin/n8n-webhook.sh
docker exec wazuh-wazuh.manager-1 chown root:wazuh /var/ossec/active-response/bin/n8n-webhook.sh
```
Insérer à la main le contenu de `infra/wazuh/custom/ossec-active-response.xml` dans `/var/ossec/etc/ossec.conf`, **une seule fois**, avant le premier `</ossec_config>`. Vérifier :
```bash
docker exec wazuh-wazuh.manager-1 grep -c "n8n-webhook.sh" /var/ossec/etc/ossec.conf   # doit afficher 1
docker exec wazuh-wazuh.manager-1 /var/ossec/bin/wazuh-control restart
```

**Workflow n8n** : interface n8n → importer `response/n8n/soc-blacklist-ip.json`, puis **Publish**. L'URL de production `/webhook/...` ne répond qu'une fois le workflow publié.

**Images personnalisées** (si `docker load` échoue) :
```bash
docker build -t soc-ambassade-nginx:wazuh-agent infra/nginx/
docker build -t soc-ambassade-dvwa:wazuh-agent infra/dvwa/
docker build -t soc-ambassade-kali:latest infra/kali/
```
Elles ont besoin des dossiers `cache/` de la section 3.

## 8. Test de validation de bout en bout

```bash
docker compose -f infra/docker-compose.yml ps
curl -sI http://127.0.0.1:8080 | head -n 1                       # 302 attendu
docker exec wazuh-wazuh.manager-1 /var/ossec/bin/agent_control -l
docker compose -f infra/docker-compose.yml --profile attack up -d kali
docker exec kali sh /attacks/01-bruteforce.sh
sleep 10
docker exec proxy cat /etc/nginx/blocklist.conf                   # l'IP de Kali doit apparaître
docker exec kali curl -sI --max-time 3 http://proxy | head -n 1   # 403 attendu
```

Nettoyage après le test :
```bash
docker exec proxy truncate -s 0 /etc/nginx/blocklist.conf
docker exec proxy nginx -s reload
docker exec crowdsec cscli decisions delete --all
```

Dans le dashboard Wazuh : *API Connections* doit être « Online » (le mot de passe API vient de `wazuh.yml`).

## 9. Points d'attention

- **Windows** : désactiver le démarrage rapide avant le dual-boot, sinon la partition NTFS peut être montée en lecture seule depuis Ubuntu.
- **Agents Wazuh** : chaque conteneur recréé enregistre un nouvel agent. Les anciens apparaissent « Disconnected », c'est normal.
- **Port du proxy** : le compose publie `0.0.0.0:8080`. Sous Ubuntu, Tailscale tourne nativement : lier le port à l'IP Tailscale ou à `127.0.0.1`. Plus besoin de `netsh portproxy`, et l'IP source de l'attaquant n'est plus masquée par le NAT de WSL.
- **Mots de passe** : l'indexer garde les mots de passe par défaut (voir `docs/known-limitations.md`).
- **Mémoire** : Ubuntu natif libère la RAM que WSL limitait. À reconsidérer pour dimensionner le LLM.

## 10. Quand supprimer l'ancien environnement

Garder l'export `wsl --export` et le dossier de sauvegarde sur D: jusqu'à ce que le test de la section 8 passe entièrement sous Ubuntu. `wsl --unregister` est irréversible.
