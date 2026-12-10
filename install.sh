#!/bin/bash
# Installs the HBPLv1 driver and sets up a CUPS queue for the Dell C1660w.
# Run with sudo.

set -euo pipefail
cd "$(dirname "$0")"

PREFIX=/Library/Printers/HBPL
QUEUE=Dell_C1660w_HBPL
DEVICE_URI=socket://DELL38A43D.local:9100

if [ "$(id -u)" -ne 0 ]; then
    echo "Please run with sudo." >&2
    exit 1
fi
if [ ! -x /opt/homebrew/bin/gs ]; then
    echo "Ghostscript not found; install it with: brew install ghostscript" >&2
    exit 1
fi

build_dir=$(mktemp -d)
trap 'rm -rf "$build_dir"' EXIT
cc -O2 -o "$build_dir/foo2hbpl1" upstream/foo2hbpl1.c

# cupsd refuses filters that are not owned by root or are group/world-writable.
install -d -o root -g wheel -m 755 "$PREFIX" "$PREFIX/bin" "$PREFIX/filter"
install -o root -g wheel -m 755 "$build_dir/foo2hbpl1" "$PREFIX/bin/foo2hbpl1"
install -o root -g wheel -m 755 filter/pdftohbpl1 "$PREFIX/filter/pdftohbpl1"
install -o root -g wheel -m 644 ppd/dell-c1660w-hbpl1.ppd "$PREFIX/dell-c1660w-hbpl1.ppd"

lpadmin -p "$QUEUE" -E \
        -v "$DEVICE_URI" \
        -P "$PREFIX/dell-c1660w-hbpl1.ppd" \
        -D "Dell C1660w (HBPL)" \
        -L "Gamua Office"

echo "Installed. Printer queue: $QUEUE"
