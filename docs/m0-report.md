# Laporan M0 - Kelayakan

Mesin: macOS 11.7.10, i5-4258U (2 core/4 thread), 4 GB RAM, Intel Iris, layar 2560x1600 Retina.
Skrip: `scripts/probe_capture.sh`, sumber `scripts/probes/capture.swift`, dokumen uji `tests/synthetic/ocr-sample.txt` (20 baris, Indonesia + Inggris, penanda `MARKER-ID-nn`).

## Gate 2 - Capture + OCR

### Izin dan pengambilan

| Ukuran | Hasil |
| --- | --- |
| `CGPreflightScreenCaptureAccess()` | `true` (izin layar sudah ada untuk aplikasi terminal) |
| Jendela target | TextEdit pid 61713, jendela 1413, luas 285.076 pt2 |
| `CGWindowListCreateImage` satu jendela | 1364x836 px dalam **145 ms**, tidak kosong |
| Terdepan tanpa jendela layer-0 (Finder) | perlu fallback ke jendela terbesar milik aplikasi lain |

### Bahasa OCR (Vision `VNRecognizeTextRequestRevision2`, macOS 11)

`en-US, fr-FR, it-IT, de-DE, es-ES, pt-BR, zh-Hans, zh-Hant` - **tidak ada `id-ID`**. Teks Indonesia dikenali lewat skrip Latin `en-US`. Metode instance `supportedRecognitionLanguages()` butuh macOS 12; di Big Sur hanya metode kelas `supportedRecognitionLanguages(for:revision:)`.

### Matriks setelan

| Setelan | Wall OCR | Baris | Keyakinan | Akurasi |
| --- | --- | --- | --- | --- |
| accurate, skala 1.0, koreksi on | **40.064 ms** | 21 | 0,55 | "masih" jadi "mash", "hapus" jadi "haps", "Nila. rtf" |
| accurate, skala 0.5, koreksi off | 4.350 ms | 23 | 0,93 | "Nila.rtf" dan "uji coba" benar; baris 09 terpecah dua |
| fast, skala 1.0, koreksi off | **352-755 ms** | 22 | 0,49 | "uji coba" jadi "uji cob4"; "masih" dan "hapus" benar |
| fast, skala 0.5, koreksi off | 1.519 ms | 22 | 0,45 | "masih" jadi "mash", "hapus" jadi "haps" |
| fast, skala 0.5, koreksi on | 1.964 ms | 22 | 0,57 | "masih" hilang |

Penanda `MARKER-ID-nn`: 10 dari 10 terbaca di semua setelan.

### Biaya CPU dan anggaran PRD bagian 12

`/usr/bin/time -l`, fast skala 1.0: real 1,19 s, **user 0,23 + sys 0,13 = 0,36 CPU-detik**, RSS 28 MB.

- Sampel tiap 30 s: 1,2% satu inti. Sampel tiap 60 s (baterai): 0,6%. Masuk anggaran di bawah 2%.
- `accurate` skala 1.0 pada cadence 30 s kira-kira 40 s kerja per sampel: mustahil.

### Usul setelan (lihat D7)

- Latar: **fast, skala 1.0, tanpa koreksi bahasa** - 0,36 CPU-detik per sampel.
- Saat pengguna membuka bukti atau menyematkan: baca ulang **accurate, skala 0.5** (4,35 s, keyakinan 0,93).
- Jangan turunkan skala di bawah 1.0 untuk latar: "masih" dan "hapus" hilang.

### Belum selesai di Gate 2

- Uji 50 dokumen Indonesia + Inggris untuk target minimal 90% kata kunci. Baru 1 dokumen (20 baris).
- Uji nol kebocoran lintas jendela (T03, 100 siklus ganti jendela) - butuh mesin capture, bukan probe.
- Uji OCR saat mesin dibebani (efek swap 4 GB).

## Gate 1 - Blood ke WASM di wasm3

### Yang sudah terbukti (2 Jan 2027)

- `host/ThirdParty/wasm3` v0.5.0 (SHA-256 tarball `b778dd72ee2251f4fe9e2666ee3fe1c26f06f517c3ffce572416db067546536c`) dikompilasi dengan clang 13 jadi `build/libwasm3.a` (216 KB, 242 simbol teks). `scripts/build_c.sh` membangunnya; `m3_emit.c` wajib ikut.
- Batas keras dipasang saat kompilasi: `-Dd_m3MaxLinearMemoryPages=1024` = 64 MiB memori linear per instance.
- Uji sambungan host ke modul WASM memakai modul Rust sementara (`wasm32-unknown-unknown`, cdylib) karena Blood belum bisa dibangun: `m3_ParseModule` -> `m3_LoadModule` -> `m3_FindFunction` -> `m3_CallV` -> `m3_GetResultsV`, lalu tulis 4 byte ke `m3_GetMemory` dan panggil fungsi yang membacanya.
  Hasil: `kuro_schema_version = 1`, memori linear 1.048.576 byte, `kuro_sum = 449` (benar). Modul tanpa impor WASI dimuat dan dipanggil tanpa impor yang dibutuhkan host.

### Harness Gate 1 (siap, sudah diuji dengan stub)

- `tests/core_harness.c` + `scripts/probe_core.sh`: memuat modul, menolak modul yang butuh impor, memanggil `kuro_schema_version` (harus 1), `kuro_digest`, `kuro_decide` untuk 1000 kejadian sintetis, lalu mencetak `gate1_golden=<hex> kasus=1000`.
- Diuji 2 Jan 2027 memakai stub Rust `wasm32-unknown-unknown` di `/tmp` (bukan bagian repo): `kuro_schema_version = 1`, memori linear 1.114.112 byte, `contoh balasan[0]: {"schema_version":1,"decision":"allow"}`, `gate1_golden=6a9c38fd68607c54`. Angka stub ini bukan angka Blood; dipakai hanya untuk membuktikan harness bekerja.

### Yang belum

- Artefak `kuro_core.wasm` dari Blood: butuh auth GitHub untuk push repo dan menjalankan CI `.github/workflows/core.yml`.
- Uji determinisme: hash `golden.json` dari runner harus sama dengan hasil harness wasm3 di Big Sur.

## Gate 3 - zrouter.dev

Belum jalan: butuh kunci `zr_...` dari workspace zrouter.

