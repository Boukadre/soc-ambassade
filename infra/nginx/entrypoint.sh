#!/bin/sh
/var/ossec/bin/wazuh-control start
socat TCP-LISTEN:9000,fork,reuseaddr SYSTEM:/usr/local/bin/block-ip.sh &
exec nginx -g 'daemon off;'
