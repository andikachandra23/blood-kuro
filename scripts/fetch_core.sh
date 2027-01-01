#!/bin/sh
# Ambil kuro_core.wasm dari branch `built` hasil CI. Compiler Blood tidak dibutuhkan di sini.
set -eu
cd "$(dirname "$0")/.."

REMOTE=${REMOTE:-origin}
git fetch "$REMOTE" built
git show "$REMOTE/built:kuro_core.wasm" > host/Resources/kuro_core.wasm
git show "$REMOTE/built:kuro_core.wasm.sha256" > host/Resources/kuro_core.wasm.sha256

EXPECTED=$(awk '{print $1}' host/Resources/kuro_core.wasm.sha256)
ACTUAL=$(shasum -a 256 host/Resources/kuro_core.wasm | awk '{print $1}')
if [ "$EXPECTED" != "$ACTUAL" ]; then
  echo "sha256 tidak cocok: $EXPECTED != $ACTUAL" >&2
  rm -f host/Resources/kuro_core.wasm host/Resources/kuro_core.wasm.sha256
  exit 1
fi
echo "ok: host/Resources/kuro_core.wasm ($ACTUAL)"
