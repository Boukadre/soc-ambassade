#!/usr/bin/env bash
# Audit des vulnérabilités des images du SOC avec Trivy. Les images sont exportées en archive : Trivy n'a pas accès au socket Docker.
# Sortie : docs/vulnerability-report.md. Nécessite Docker et, si la base est périmée, Internet.
set -euo pipefail
cd "$(dirname "$0")/.."
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
SERVICES=("proxy|soc-ambassade-nginx:wazuh-agent" "dvwa|soc-ambassade-dvwa:wazuh-agent" "isolator|soc-ambassade-isolator:1.0.0")
docker run --rm -v trivy-cache:/root/.cache aquasec/trivy:latest --version > "$T/trivy-version.txt" 2>&1 || true
: > "$T/meta.tsv"
for s in "${SERVICES[@]}"; do
  ctr=${s%%|*}; img=${s#*|}
  docker save "$img" -o "$T/$ctr.tar"
  docker run --rm -v trivy-cache:/root/.cache -v "$T":/scan aquasec/trivy:latest image --quiet --scanners vuln --severity CRITICAL,HIGH --input "/scan/$ctr.tar" -f json -o "/scan/$ctr.json"
  ports=$(docker port "$ctr" 2>/dev/null | tr '\n' ';' || true)
  printf '%s\t%s\t%s\t%s\n' "$ctr" "$ctr" "$img" "${ports:-aucun port publié}" >> "$T/meta.tsv"
done
python3 -B scripts/scan_report.py "$T" > docs/vulnerability-report.md
echo "écrit : docs/vulnerability-report.md"
