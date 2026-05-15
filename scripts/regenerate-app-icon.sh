#!/usr/bin/env bash
# Regenerate the 1024×1024 app icon: white ev.charger.fill on orange #F3920B.
# Requires: macOS, Swift, ImageMagick (`magick`), SF Symbols (system).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ICONSET="${ROOT}/PeblarControl/Assets.xcassets/AppIcon.appiconset"
MAGICK="${MAGICK:-$(command -v magick || true)}"
ORANGE="${ORANGE:-#F3920B}"

if [[ -z "${MAGICK}" ]]; then
  echo "magick not found; install ImageMagick or set MAGICK to its path." >&2
  exit 1
fi

TMP="${ICONSET}/_template.png"
WHITE="${ICONSET}/_white_alpha.png"
OUT="${ICONSET}/AppIcon.png"

swift "${ROOT}/scripts/render-app-icon-template.swift" "${TMP}"

"${MAGICK}" "${TMP}" -depth 8 \
  -channel RGB -evaluate set 100% +channel \
  "${WHITE}"

"${MAGICK}" -size 1024x1024 "xc:${ORANGE}" \
  \( "${WHITE}" -gravity center \) \
  -gravity center -compose Over -composite \
  -depth 8 "PNG32:${OUT}"

# App Store–friendly RGB only (no alpha plane). Opaque icons still carried PNG alpha otherwise.
"${MAGICK}" "${OUT}" -strip -alpha off -type TrueColor "PNG24:${OUT}"

cp "${OUT}" "${ROOT}/peblarcontrol.com/AppIcon.png"

rm -f "${TMP}" "${WHITE}"

echo "Wrote ${OUT} and ${ROOT}/peblarcontrol.com/AppIcon.png"
