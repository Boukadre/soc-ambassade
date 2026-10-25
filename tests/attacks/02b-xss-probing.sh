#!/bin/sh
# Détection XSS : scénario CrowdSec hub http-xss-probbing (seuil : 5 payloads distincts)
# MITRE ATT&CK : T1190 (Exploit Public-Facing Application), technique visée T1059.007
# Usage (labo isolé uniquement) : docker exec -i kali sh -s < tests/attacks/02b-xss-probing.sh
TARGET="${TARGET:-proxy}"
WAIT="${WAIT:-8}"

echo "[*] 6 payloads XSS distincts vers http://$TARGET/vulnerabilities/xss_r/"
for p in '<script>alert(1)</script>' '<img src=x onerror=alert(1)>' '<svg onload=alert(1)>' \
         'javascript:alert(1)' '<iframe src=javascript:alert(1)>' '<body onload=alert(1)>'; do
  ( code=$(curl -s -o /dev/null -w '%{http_code}' -G "http://$TARGET/vulnerabilities/xss_r/" --data-urlencode "name=$p"); echo "    $code  $p" ) &
done
wait   # envoi simultané : le seau du scénario hub fuit à 1 événement/s (capacité 5), un envoi séquentiel lent ne le remplit pas

sleep "$WAIT"
code=$(curl -s -o /dev/null -w '%{http_code}' "http://$TARGET/")
if [ "$code" = "403" ]; then echo "PASS : IP bloquée par le proxy (403)"; else echo "FAIL : code $code (attendu 403)"; exit 1; fi
