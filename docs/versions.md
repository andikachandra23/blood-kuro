# Versi komponen

Dikunci setelah gate M0 (PRD §15). Sampai itu, angka di bawah adalah yang sedang dipakai/diuji.

| Komponen | Versi | Status | Catatan |
| --- | --- | --- | --- |
| Mac acuan | macOS 11.7.10, i5-4258U, 4 GB RAM, Intel Iris | terpasang | Juga mesin uji T01–T10 |
| Toolchain host | Swift 5.5.2 + Command Line Tools (SDK 11.3/12), tanpa Xcode | terpasang | `swiftc` langsung; SwiftPM 5.5 tidak jalan di CLT-only (lihat D5) |
| Compiler Blood | 0.0.30 (`linux-x86_64`, dijalankan di runner `ubuntu-24.04`) | dipasang lewat CI | Tidak ada binary untuk macOS Intel; lihat D1 |
| Clang/`wasm-ld` untuk wasm | `/opt/homebrew/opt/llvm/bin/clang`, `wasm-ld` (brew, di runner) | belum dikunci | Kunci setelah build pertama lolos |
| Runtime WASM | wasm3 v0.5.0 (vendored di `host/ThirdParty/wasm3`) | terpasang, libwasm3.a jadi | Tanpa SIMD128, jadi `BLOOD_CPU=-mno-simd128`; batas 64 MiB memori linear |
| Penyimpanan | SQLCipher 4 (amalgamation) + `openssl@3` 3.6.2 | belum divendor | Sistem SQLite 3.32.3 punya FTS5 tetapi tanpa enkripsi |
| AI | `https://api.zrouter.dev`, model `gpt-6-luna` | terverifikasi | Konteks 272k token; $0,005/1M input, $0,025/1M output |
| OCR | Vision `VNRecognizeTextRequest` revisi 2 | belum diukur | Daftar bahasa Big Sur tanpa `id-ID` → uji akurasi dulu |
| Capture | `NSWorkspace` + `CGWindowListCreateImage` | belum diukur | ScreenCaptureKit butuh macOS 12.3 |
| Login item | `SMLoginItemSetEnabled` + helper | belum dibuat | `shortcut:` SMAppService butuh macOS 13 |

## Catatan build di Mac acuan

- `swiftc -Onone` satu berkas: di bawah 25 detik. `swiftc -O` (seluruh modul, AppKit) belum selesai setelah 15 menit saat mesin dibebani (load 45-70). Untuk pengembangan: `OPT=-Onone sh scripts/build_app.sh`.
- `swift build` (SwiftPM) gagal di CLT-only: `unable to find utility "xctest"`. Lihat D5.

## Prasyarat mesin yang belum beres

- **Auth GitHub** belum ada di Mac ini (MCP 401, `gh` tidak ada, `credential.helper` kosong): push dan `scripts/fetch_core.sh` belum bisa jalan.
- **Disk**: 6,8 GB bebas dari 113 GB. Sisakan ≥ 4 GB sebelum pilot.
- **Kebijakan retensi zrouter.dev** belum dibaca: wajib sebelum pilot (PRD §2, model pihak ketiga).
