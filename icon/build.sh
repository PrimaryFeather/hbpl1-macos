#!/bin/bash
# Regenerates printer.icns from printer.svg (needs Inkscape).

set -euo pipefail
cd "$(dirname "$0")"

iconset=$(mktemp -d)/printer.iconset
mkdir "$iconset"
trap 'rm -rf "$(dirname "$iconset")"' EXIT

for size in 16 32 128 256 512; do
    inkscape printer.svg --export-type=png -w $size -h $size \
        --export-filename="$iconset/icon_${size}x${size}.png"
    inkscape printer.svg --export-type=png -w $((size * 2)) -h $((size * 2)) \
        --export-filename="$iconset/icon_${size}x${size}@2x.png"
done

iconutil --convert icns --output printer.icns "$iconset"
