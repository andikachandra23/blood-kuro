#!/bin/sh
# M0 Gate 1: muat kuro_core.wasm di wasm3, jalankan 1000 kejadian sintetis, cetak sidik golden.
# Sidik ini harus sama dengan yang dihasilkan di mesin CI.
set -eu
cd "$(dirname "$0")/.."

MODULE=${1:-host/Resources/kuro_core.wasm}
if [ ! -f "$MODULE" ]; then
  echo "modul tidak ada: $MODULE (jalankan scripts/fetch_core.sh)" >&2
  exit 1
fi

mkdir -p build
if [ ! -f build/libwasm3.a ]; then sh scripts/build_c.sh; fi

clang -O1 -I host/ThirdParty/wasm3 tests/core_harness.c build/libwasm3.a -o build/core-harness
build/core-harness "$MODULE"
