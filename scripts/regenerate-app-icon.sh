#!/usr/bin/env bash
# Regenerate app icons: white ev.charger.fill on orange #F3920B.
# Writes iPhone/iPad/App Store sizes required by the asset catalog (plus site copy).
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
MASTER="${ICONSET}/_master1024.png"

swift "${ROOT}/scripts/render-app-icon-template.swift" "${TMP}"

"${MAGICK}" "${TMP}" -depth 8 \
  -channel RGB -evaluate set 100% +channel \
  "${WHITE}"

"${MAGICK}" -size 1024x1024 "xc:${ORANGE}" \
  \( "${WHITE}" -gravity center \) \
  -gravity center -compose Over -composite \
  -depth 8 "PNG32:${MASTER}"

# App Store–friendly RGB only (no alpha plane).
"${MAGICK}" "${MASTER}" -strip -alpha off -type TrueColor "PNG24:${MASTER}"

emit_scaled() {
  local px="$1"
  local dest="$2"
  "${MAGICK}" "${MASTER}" -resize "${px}x${px}" -strip -alpha off -type TrueColor "PNG24:${dest}"
}

# Drop legacy names so Xcode never sees extra PNGs ("unassigned child").
rm -f "${ICONSET}/AppIcon.png" \
  "${ICONSET}/AppIcon-60-2x.png" \
  "${ICONSET}/AppIcon-76-2x.png" \
  "${ICONSET}/AppIcon-83.5-2x.png"

emit_scaled 120 "${ICONSET}/AppIcon-60@2x.png"
emit_scaled 152 "${ICONSET}/AppIcon-76@2x.png"
emit_scaled 167 "${ICONSET}/AppIcon-83.5@2x.png"
cp "${MASTER}" "${ICONSET}/AppIcon-1024.png"

cp "${ICONSET}/AppIcon-1024.png" "${ROOT}/peblarcontrol.com/AppIcon.png"

rm -f "${TMP}" "${WHITE}" "${MASTER}"

echo "Wrote ${ICONSET}/AppIcon-{60@2x,76@2x,83.5@2x,1024}.png and ${ROOT}/peblarcontrol.com/AppIcon.png"
