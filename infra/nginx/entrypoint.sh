#!/bin/sh
/var/ossec/bin/wazuh-control start
socat -T5 TCP-LISTEN:9000,fork,reuseaddr,max-children=10 SYSTEM:/usr/local/bin/block-ip.sh &
exec nginx -g 'daemon off;'
