#!/usr/bin/env bash
# Génère le rapport PDF depuis docs/report/ (Typst, polices embarquées dans le dépôt).
# Usage : ./scripts/report-build.sh [fichier.typ]   (défaut : docs/report/rapport-soc-ambassade.typ)
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
command -v typst >/dev/null || { echo "typst introuvable (voir ~/.local/bin)" >&2; exit 1; }
src="${1:-docs/report/rapport-soc-ambassade.typ}"
out="${src%.typ}.pdf"
python3 scripts/report-check.py
typst compile --root . --font-path docs/report/fonts --ignore-system-fonts "$src" "$out"
echo "OK : $out ($(pdfinfo "$out" 2>/dev/null | awk '/^Pages/{print $2}') pages)"
