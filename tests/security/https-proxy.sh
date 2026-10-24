#!/usr/bin/env bash
# Proxy TLS : HTTPS répond, en-têtes de sécurité présents, version masquée, requête visible dans le log JSON.
# Depuis l'hôte, sans attaque : ne bloque aucune IP.
set -u
fail=0
chk() { if eval "$2"; then echo "PASS $1"; else echo "FAIL $1"; fail=1; fi; }
H=$(curl -skI https://127.0.0.1:8444/login.php)
chk "HTTPS répond 200"            'echo "$H" | grep -q "^HTTP/.* 200"'
chk "nosniff"                     'echo "$H" | grep -qi "^x-content-type-options: nosniff"'
chk "X-Frame-Options"             'echo "$H" | grep -qi "^x-frame-options"'
chk "Referrer-Policy"             'echo "$H" | grep -qi "^referrer-policy"'
chk "version nginx masquée"       '! echo "$H" | grep -qiE "^server: nginx/"'
chk "X-Powered-By absent"         '! echo "$H" | grep -qi "^x-powered-by"'
chk "certificat soc-proxy"        'curl -skv https://127.0.0.1:8444/ 2>&1 | grep -q "subject: CN=soc-proxy"'
U="/tls-test-$(date +%s)"; curl -sk -o /dev/null "https://127.0.0.1:8444$U"; sleep 1
chk "requête HTTPS dans le log"   'grep -q "\"uri\":\"$U\"" data/nginx-logs/access.json'
exit $fail
