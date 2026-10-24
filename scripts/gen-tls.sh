#!/usr/bin/env bash
# Certificat auto-signé du proxy (labo). Idempotent : ne régénère rien d'existant. La clé reste hors de Git.
set -euo pipefail
cd "$(dirname "$0")/.."
D=infra/nginx/tls
[ -f "$D/proxy.crt" ] && [ -f "$D/proxy.key" ] && { echo "TLS : certificat déjà présent"; exit 0; }
mkdir -p "$D"; umask 077
openssl req -x509 -newkey rsa:2048 -nodes -days 365 -subj "/CN=soc-proxy" \
  -addext "subjectAltName=DNS:localhost,DNS:proxy,IP:127.0.0.1" \
  -keyout "$D/proxy.key" -out "$D/proxy.crt" 2>/dev/null
echo "TLS : certificat créé (365 jours)"
