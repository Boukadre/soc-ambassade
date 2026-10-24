#!/usr/bin/env bash
# Injection SQL avec évasions d'encodage (+, %2B, /**/, double encodage) -> soc/http-sqli-probing -> blocage de l'IP (403).
# MITRE ATT&CK : T1190. Détection uniquement (sans session DVWA). Le scénario a un blackhole de 1 min.
# Labo isolé uniquement : bloque RÉELLEMENT l'IP de Kali. À lancer depuis la racine du dépôt (hôte).
set -u
. "$(dirname "$0")/../lib/soc-lab.sh"
require_kali
trap 'unblock_kali' EXIT
unblock_kali; sleep 3

PAYLOADS=('1+union+select+1,2' '1%2Bunion%2Bselect%2B1,2' '1/**/union/**/select/**/1,2' '1%2520union%2520select%25201,2' '1+union+all+select+null,null')
echo "[*] ${#PAYLOADS[@]} variantes d'évasion SQLi depuis $KALI_IP"
for p in "${PAYLOADS[@]}"; do
  c=$(docker exec kali curl -s -o /dev/null -m 5 -w '%{http_code}' "http://proxy/vulnerabilities/sqli/?id=$p&Submit=Submit")
  echo "    $c  $p"
done
for i in $(seq 1 30); do
  if docker exec proxy grep -qxF "$KALI_IP 1;" /etc/nginx/blocklist.conf 2>/dev/null; then
    CODE=$(docker exec kali curl -s -o /dev/null -m 5 -w '%{http_code}' http://proxy/)
    [ "$CODE" = 403 ] && { echo "PASS : évasions SQLi détectées et IP $KALI_IP bloquée (403) en $i s"; exit 0; }
    echo "FAIL : IP dans la blocklist mais code $CODE (attendu 403)"; exit 1
  fi
  sleep 1
done
echo "FAIL : IP $KALI_IP non bloquée après 30 s"; exit 1
