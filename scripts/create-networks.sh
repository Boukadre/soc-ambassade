#!/bin/sh
# Réseaux externes partagés entre les projets compose (à lancer avant tout "compose up").
set -eu
docker network inspect soc-quarantine-net >/dev/null 2>&1 || docker network create --internal soc-quarantine-net
echo "soc-quarantine-net OK"
