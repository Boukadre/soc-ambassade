#!/bin/sh
/var/ossec/bin/wazuh-control start
socat -T5 TCP-LISTEN:9000,fork,reuseaddr,max-children=10 SYSTEM:/usr/local/bin/block-ip.sh &
( while true; do sleep 30; sh /usr/local/bin/purge-blocklist.sh; done ) &
exec nginx -g 'daemon off;'
