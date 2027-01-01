# Keputusan implementasi

Keputusan yang mengubah PRD dicatat di sini beserta alasannya. Perubahan yang menyentuh PRD diterapkan ke `PRD-Kuro.md` (v1.1).

## D1 · Inti Blood dibangun di CI, bukan di Mac ini

- **Keputusan (2 Jan 2027):** modul `kuro_core.wasm` dibangun GitHub Actions **`ubuntu-24.04`** (x86_64) dengan binary Blood `linux-x86_64`; artefak diambil lewat branch `built`.
- **Alasan:** `docs/targets.md` Blood menyatakan `macos-x64` hanya *cross-compile* dengan floor macOS 15, dan tidak ada binary compiler untuk macOS Intel. Runner `macos-15` (arm64) ditolak untuk repo privat (`startup_failure` pada run pertama), sedangkan binary Blood `linux-x86_64` tersedia dan menit runner Linux ditagih 1x, bukan 10x. Target `wasm32` tidak peduli OS host.
- **Sekat (2 Jan 2027):** repo `andikachandra23/blood-kuro` dipublikkan atas keputusan pemilik, tetapi run #3 gagal sebelum langkah pertama dalam 3 detik dengan `steps: []`. Anotasi check-run: "The job was not started because your account is locked due to a billing issue." Jadi penghalangnya ada di akun GitHub (penagihan), bukan YAML atau runner. Perbaikan: selesaikan di https://github.com/settings/billing. Setelah akun pulih, cukup `workflow_dispatch`.
- **Implikasi publik:** kode dan PRD kini publik di GitHub; arsip pribadi tetap lokal dan terenkripsi. Rilis aplikasi tetap seperti PRD bagian 15 (penggunaan pribadi, tanpa penandatanganan/notarisasi).
- **Konsekuensi:** push/fetch GitHub wajib jalan; `blood check`/`blood test` hanya bisa dijalankan di CI.

## D2 · Runtime WASM: wasm3

- **Keputusan:** wasm3 divendor sebagai target C di SwiftPM.
- **Alasan:** interpreter MIT, kompilasi dalam hitungan detik dengan clang 13, jalan di macOS 11 Intel, sandbox tanpa syscall.
- **Konsekuensi:** tanpa SIMD128 (`BLOOD_CPU=-mno-simd128`), satu thread, batas memori/waktu diatur konfigurasi wasm3.

## D3 · AI memakai zrouter.dev, model `gpt-6-luna`, bukan lokal

- **Keputusan (1 Jan 2027):** inferensi lewat `https://api.zrouter.dev/v1/chat/completions` (SSE), model `gpt-6-luna`; modul `llama.cpp`/GGUF dibatalkan.
- **Alasan:** mesin acuan hanya 2 core Haswell dengan 4 GB RAM dan disk 6,8 GB bebas; inferensi lokal 1–3B akan menembus target PRD §12 dan menghabiskan RAM/disk.
- **Konsekuensi:** PRD §1 syarat mutlak berubah; T09/T10 ditulis ulang; T11 ditambahkan; biaya ~$0,000018 per pertanyaan.
- **Terbuka:** kebijakan retensi prompt zrouter.dev belum dibaca — wajib sebelum pilot.

## D4 · Izin AI: sekali di onboarding, lalu otomatis

- **Keputusan (1 Jan 2027):** onboarding menampilkan bentuk payload, satu centang memberi izin; sesudahnya pengiriman otomatis; ada indikator jaringan dan tombol **Jeda kirim AI** yang menghentikan egress tanpa menyalakan pencatatan kembali.
- **Alasan:** memenuhi kendali pengguna PRD §5 tanpa menggeser tanggung jawab ke setiap pertanyaan.
- **Konsekuensi:** state `ai_consent` + `ai_enabled` persisten; permintaan saat dijeda ditolak lokal dan tidak diantrekan; payload dibatasi 8 potongan × 400 karakter.

## D5 · Tanpa Xcode, tanpa SwiftPM

- **Keputusan:** `swiftc` langsung dari `scripts/build_app.sh`; `.app` dirakit manual; ditandatangani ad-hoc (`CODESIGN_IDENTITY` dapat diisi identitas self-signed `"Kuro Local"`).
- **Alasan:** SwiftPM 5.5 gagal di mesin ini — `swift build` berhenti di `xcrun: error: unable to find utility "xctest"`, karena Command Line Tools saja tidak menyertakan `xctest`. Xcode 13.x tidak bisa dipasang: disk hanya 6,8 GB bebas.
- **Konsekuensi:** `host/Sources` dikompilasi sebagai satu modul Swift (folder `KuroCapture`, `KuroStore`, dst. menjadi bagian modul yang sama); modul C vendored ditautkan sebagai `.a` di `build/`; tidak ada XCTest (uji host memakai skrip di `tests/`); tidak ada Instruments — ukur dengan `top`, `sample`, `powermetrics`, `lsof`. Identitas self-signed tetap dibutuhkan M2 agar ACL Keychain tidak berubah tiap build.

## D6 · Lingkup pilot pertama

- **Keputusan:** hanya TextEdit yang boleh dibaca teksnya; data uji sampai M4 selesai.
- **Alasan:** PRD §15 "Batas rekaman".

## D7 · Setelan OCR: fast untuk latar, accurate saat buka bukti

- **Keputusan (2 Jan 2027):** pencatatan latar memakai `VNRecognizeTextRequest` level `.fast`, skala 1.0, tanpa koreksi bahasa, bahasa `en-US` (Vision revisi 2 di Big Sur tidak punya `id-ID`). Saat pengguna membuka bukti atau menyematkan cuplikan, baca ulang dengan `.accurate` skala 0.5.
- **Alasan:** `.accurate` skala 1.0 butuh 40 s per jendela Retina di i5-4258U; `.fast` skala 1.0 butuh 0,36 CPU-detik (1,2% satu inti pada cadence 30 s, masuk anggaran <2% PRD bagian 12). Menurunkan skala ke 0.5 merusak kata "masih" dan "hapus".
- **Konsekuensi:** cuplikan latar berkeyakinan ~0,49 dan bisa salah huruf ("uji cob4"); bukti yang ditampilkan ke pengguna memakai hasil baca ulang `.accurate`. Angka: `docs/m0-report.md`.

## D8 · Kucing badan penuh, lebih besar, berjalan sendiri

- **Keputusan (2 Jan 2027, permintaan pemilik):** ukuran awal 140 pt, rentang 96-220 pt (PRD bagian 4 ikut diubah dari 48-120 / 72). Kucing digambar badan penuh dan punya tiga pose: `sit`, `walk`, `sleep`.
- **Alasan:** pemilik meminta bentuk lebih besar, badan penuh, dan animasi yang bagus.
- **Perilaku:** saat `active` kucing berjalan pelan 24 pt/detik di tepi bawah area kerja, berhenti duduk 2,5-7 detik, lalu jalan lagi ke titik acak; saat `off`/`paused` tidur menggulung dengan "z" pelan. Animasi 20 fps saat berjalan, 5 fps saat tidur (hemat CPU, PRD bagian 12). Seret pengguna memindahkan kucing lalu menempel ke sudut terdekat dan menunda jalan 8 detik.
- **Konsekuensi:** area transparan di luar kotak 82%x86% tengah tetap meneruskan klik (hitTest).

## Terbuka

| Item | Pemilik | Kapan |
| --- | --- | --- |
| Auth GitHub di Mac acuan (PAT di `osxkeychain` atau token MCP) | pemilik | sebelum M0 |
| Kebijakan retensi zrouter.dev | pemilik | sebelum pilot |
| Kunci `zr_…` untuk workspace zrouter | pemilik | sebelum M3 |
| Ruang disk ≥ 4 GB | pemilik | sebelum pilot |
| Kunci versi (Blood, wasm3, SQLCipher, LLVM) | pengembang | setelah M0 |
