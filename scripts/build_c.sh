#!/bin/sh
# Bangun pustaka C vendored: wasm3 (runtime WebAssembly). SQLCipher menyusul di M2.
set -eu
cd "$(dirname "$0")/.."

mkdir -p build/obj
W3=host/ThirdParty/wasm3
CORE="m3_bind m3_code m3_compile m3_core m3_env m3_exec m3_function m3_info m3_module m3_optimize m3_parse"

# Batas keras runtime: 1024 halaman = 64 MiB memori linear per instance.
for f in $CORE; do
  clang -O2 -I "$W3" -Dd_m3MaxLinearMemoryPages=1024 -c "$W3/$f.c" -o "build/obj/$f.o"
done

ar rcs build/libwasm3.a build/obj/m3_bind.o build/obj/m3_code.o build/obj/m3_compile.o build/obj/m3_core.o build/obj/m3_env.o build/obj/m3_exec.o build/obj/m3_function.o build/obj/m3_info.o build/obj/m3_module.o build/obj/m3_optimize.o build/obj/m3_parse.o
echo "ok: build/libwasm3.a"

