#!/bin/bash
# Installs the rastertohbpl1 CUPS filter and the Dell C1660w PPD.
# Run with sudo.

set -euo pipefail
cd "$(dirname "$0")"

FILTER_DIR=/Library/Printers/HBPL
PPD_DIR=/Library/Printers/PPDs/Contents/Resources

if [ "$(id -u)" -ne 0 ]; then
    echo "Please run with sudo." >&2
    exit 1
fi
if ! xcode-select -p >/dev/null 2>&1; then
    echo "Please install the Xcode Command Line Tools first: xcode-select --install" >&2
    exit 1
fi

build_dir=$(mktemp -d)
trap 'rm -rf "$build_dir"' EXIT
cc -O2 -o "$build_dir/rastertohbpl1" src/rastertohbpl1.c -lcups
gzip -c ppd/dell-c1660w-hbpl1.ppd > "$build_dir/ppd.gz"

# cupsd refuses filters that are not owned by root or are group/world-writable.
install -d -o root -g wheel -m 755 "$FILTER_DIR"
mkdir -p "$PPD_DIR"
install -o root -g wheel -m 755 "$build_dir/rastertohbpl1" "$FILTER_DIR/rastertohbpl1"
install -o root -g wheel -m 644 icon/printer.icns "$FILTER_DIR/printer.icns"
install -o root -g wheel -m 644 "$build_dir/ppd.gz" "$PPD_DIR/Dell C1660w HBPLv1.gz"

echo "Installed. Now add the printer in System Settings > Printers & Scanners."
