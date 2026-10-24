#!/usr/bin/env bash
# Lance le collecteur (lecture seule) et sert le dashboard sur 127.0.0.1:8090. Ctrl+C arrête les deux.
cd "$(dirname "$0")/.." || exit 1
python3 dashboard/collect.py & C=$!
trap 'kill $C 2>/dev/null' EXIT INT TERM
echo "Dashboard : http://127.0.0.1:8090"
python3 -m http.server 8090 --bind 127.0.0.1 -d dashboard
