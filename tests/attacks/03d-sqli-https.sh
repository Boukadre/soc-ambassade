#!/usr/bin/env bash
# Évasions SQLi envoyées en HTTPS (443 du proxy, certificat auto-signé) -> même détection que le HTTP -> blocage (403).
# MITRE ATT&CK : T1190. Attend 65 s : blackhole de 1 min du scénario soc/http-sqli-probing (même scénario que 03c).
# Labo isolé uniquement : bloque RÉELLEMENT l'IP de Kali. À lancer depuis la racine du dépôt (hôte).
set -u
. "$(dirname "$0")/../lib/soc-lab.sh"
require_kali
trap 'unblock_kali' EXIT
unblock_kali; sleep 65
PAYLOADS=('1+union+select+1,2' '1%2Bunion%2Bselect%2B1,2' '1/**/union/**/select/**/1,2' '1%2520union%2520select%25201,2' '1+union+all+select+null,null')
echo "[*] ${#PAYLOADS[@]} évasions SQLi en HTTPS depuis $KALI_IP"
for p in "${PAYLOADS[@]}"; do
  c=$(docker exec kali curl -sk -o /dev/null -m 5 -w '%{http_code}' "https://proxy/vulnerabilities/sqli/?id=$p&Submit=Submit")
  echo "    $c  $p"
done
for i in $(seq 1 30); do
  if docker exec proxy grep -qxF "$KALI_IP 1;" /etc/nginx/blocklist.conf 2>/dev/null; then
    sleep 2   # laisse le temps au reload nginx de s'appliquer
    for j in 1 2 3; do
      CODE=$(docker exec kali curl -sk -o /dev/null -m 5 -w '%{http_code}' https://proxy/)
      [ "$CODE" = 403 ] && { echo "PASS : évasions SQLi en HTTPS détectées et IP $KALI_IP bloquée (403) en $i s"; exit 0; }
      sleep 1
    done
    echo "FAIL : IP dans la blocklist mais code $CODE (attendu 403) après 3 tentatives"; exit 1
  fi
  sleep 1
done
echo "FAIL : IP $KALI_IP non bloquée après 30 s"; exit 1
