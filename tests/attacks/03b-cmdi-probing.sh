#!/bin/sh
# Détection injection de commandes : scénario custom soc/http-cmdi-probing (3 payloads distincts)
# MITRE ATT&CK : T1190 (Exploit Public-Facing Application), T1059.004 (Unix Shell)
# Détection uniquement (sans session DVWA : aucune commande n'est exécutée).
# Usage (labo isolé uniquement) : docker exec -i kali sh -s < tests/attacks/03b-cmdi-probing.sh
TARGET="${TARGET:-proxy}"
WAIT="${WAIT:-8}"

echo "[*] 5 payloads d'injection de commandes distincts vers http://$TARGET/vulnerabilities/exec/"
for p in '127.0.0.1;id' '127.0.0.1|whoami' '127.0.0.1&&cat /etc/passwd' '127.0.0.1;uname -a' '$(id)'; do
  code=$(curl -s -o /dev/null -w '%{http_code}' -X POST -G "http://$TARGET/vulnerabilities/exec/" \
    --data-urlencode "ip=$p" --data-urlencode "Submit=Submit")
  echo "    $code  $p"
done

sleep "$WAIT"
code=$(curl -s -o /dev/null -w '%{http_code}' "http://$TARGET/")
if [ "$code" = "403" ]; then echo "PASS : IP bloquée par le proxy (403)"; else echo "FAIL : code $code (attendu 403)"; exit 1; fi
