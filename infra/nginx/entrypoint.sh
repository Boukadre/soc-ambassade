#!/bin/sh
/var/ossec/bin/wazuh-control start
exec nginx -g 'daemon off;'
