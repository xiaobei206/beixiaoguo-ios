#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ASSET="$ROOT/Kaixinguo/Resources/Assets.xcassets/AppIcon.appiconset"
SOURCE="$ROOT/resources/beixiaoguo-icon.svg"
mkdir -p "$ASSET"
command -v rsvg-convert >/dev/null 2>&1 || { echo "rsvg-convert is required (brew install librsvg)" >&2; exit 1; }
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
rsvg-convert -w 1024 -h 1024 "$SOURCE" > "$TMP/icon.png"
# Round-trip through JPEG to ensure the App Store icon has no alpha channel.
sips -s format jpeg -s formatOptions 96 "$TMP/icon.png" --out "$TMP/icon.jpg" >/dev/null
sips -s format png "$TMP/icon.jpg" --out "$ASSET/AppIcon.png" >/dev/null
file "$ASSET/AppIcon.png"
