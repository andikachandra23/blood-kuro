#!/bin/sh
# M0 Gate 2: kompilasi dan jalankan probe capture + OCR. Butuh izin Screen Recording untuk aplikasi terminal.
set -eu
cd "$(dirname "$0")/.."

BIN=build/capture-probe
mkdir -p build
swiftc -Onone -target x86_64-apple-macosx11.0 -sdk "$(xcrun --sdk macosx --show-sdk-path)" \
  -framework AppKit -framework Vision scripts/probes/capture.swift -o "$BIN"
"$BIN" "$@"
