#!/bin/sh
# Expire les blocages plus vieux que BLOCK_TTL_S (défaut 900 s). L'heure d'une IP est celle de sa première observation (±30 s).
# Même verrou que block-ip.sh ; nginx rechargé seulement si une ligne change, écriture annulée si nginx -t échoue.
BL=/etc/nginx/blocklist.conf; ST=/tmp/block-times; LOCK=/tmp/block-ip.lock; TTL="${BLOCK_TTL_S:-900}"
now=$(date +%s); touch "$ST"
exec 9>"$LOCK"; flock -w 5 9 || exit 0
: > /tmp/bt.new; : > /tmp/bl.keep; changed=0
while IFS= read -r line; do
  [ -z "$line" ] && continue
  ip=${line%% *}
  t=$(awk -v i="$ip" '$1==i{print $2; exit}' "$ST"); [ -n "$t" ] || t=$now
  if [ $((now - t)) -ge "$TTL" ]; then changed=1; echo "$(date -u +%FT%TZ) purge-blocklist expire ip=$ip" >&2
  else echo "$line" >> /tmp/bl.keep; echo "$ip $t" >> /tmp/bt.new; fi
done < "$BL"
cat /tmp/bt.new > "$ST"
if [ "$changed" = 1 ]; then
  cp "$BL" /tmp/bl.bak; cat /tmp/bl.keep > "$BL"
  if nginx -t >/dev/null 2>&1; then nginx -s reload; else cat /tmp/bl.bak > "$BL"; echo "purge-blocklist: nginx -t a échoué, annulé" >&2; fi
fi
