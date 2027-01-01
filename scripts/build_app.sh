#!/bin/sh
# Rakit Kuro.app dengan swiftc langsung. Tanpa Xcode dan tanpa SwiftPM:
# SwiftPM 5.5 gagal di Command Line Tools saja karena mencari xctest yang tidak ada.
set -eu
cd "$(dirname "$0")/.."

APP=build/Kuro.app
SDK=$(xcrun --sdk macosx --show-sdk-path)

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

SRC=$(find host/Sources -name '*.swift' | sort)
LIBS=""
for lib in build/libwasm3.a build/libsqlcipher.a; do
  if [ -f "$lib" ]; then LIBS="$LIBS $lib"; fi
done

# shellcheck disable=SC2086
swiftc "${OPT:--O}" -target x86_64-apple-macosx11.0 -sdk "$SDK" -framework AppKit $LIBS $SRC \
  -o "$APP/Contents/MacOS/Kuro"

cp host/Resources/Info.plist "$APP/Contents/Info.plist"
if [ -f host/Resources/kuro_core.wasm ]; then
  cp host/Resources/kuro_core.wasm "$APP/Contents/Resources/kuro_core.wasm"
else
  echo "peringatan: host/Resources/kuro_core.wasm belum ada (jalankan scripts/fetch_core.sh)" >&2
fi

codesign --force --sign "${CODESIGN_IDENTITY:--}" "$APP"
echo "ok: $APP"
