#!/bin/sh
# Compte les connexions établies vers le port 80 par IP source (lecture de /proc/net/tcp : ni ss ni netstat dans l'image).
# N'affiche que les IP au-dessus du seuil : "src=<ip> conns=<n>". Lancé toutes les 5 s par l'agent Wazuh du proxy.
THRESHOLD="${THRESHOLD:-30}"
awk -v thr="$THRESHOLD" '
function hex(s,   i, n) { n = 0; for (i = 1; i <= length(s); i++) n = n * 16 + index("0123456789ABCDEF", substr(s, i, 1)) - 1; return n }
NR > 1 && $4 == "01" {
  split($2, l, ":"); split($3, r, ":")
  if (l[2] != "0050") next
  ip = hex(substr(r[1], 7, 2)) "." hex(substr(r[1], 5, 2)) "." hex(substr(r[1], 3, 2)) "." hex(substr(r[1], 1, 2))
  n[ip]++
}
END { for (ip in n) if (n[ip] >= thr) print "src=" ip " conns=" n[ip] }
' /proc/net/tcp
