# Laporan M2 - Arsip (potongan pertama)

## Sudah jalan (2 Jan 2027)

- `Store.swift`: SQLite di `~/Library/Application Support/Kuro/archive.db`, mode WAL. Tabel `activities`, `snippets`, `snippets_fts` (FTS5). **Belum terenkripsi** - SQLCipher menyusul (K07).
- `ActivityCapture.swift`: pengamat `NSWorkspace.didActivateApplicationNotification` + timer 5 detik. Hanya aplikasi yang diizinkan yang dicatat; aplikasi lain menutup interval tanpa meninggalkan identitas (PRD bagian 6).
- Aturan tidak aktif: 5 menit tanpa input menutup interval. Ambang dapat ditimpa lewat `defaults write id.kuro.desktop idleLimitSeconds` untuk pengujian.
- Panel tab Linimasa membaca `todayActivities()` dan menampilkan baris `HH.mm-HH.mm  Nama  -  N mnt`.

## Bukti di Mac acuan

| Uji | Hasil |
| --- | --- |
| Izin `com.apple.TextEdit` saja, keadaan aktif, TextEdit depan 10 detik lalu Finder | Baris: `1, 01:08:31, 01:08:41, TextEdit, 10`. Tidak ada baris Finder |
| Mesin tanpa input pengguna lebih dari 5 menit (ambang bawaan) | Interval ditutup di tick berikutnya, 3 detik setelah dibuka - aturan tidak aktif bekerja |
| Skema | `activities`, `snippets`, `snippets_fts` (+ tabel bayangan FTS5), WAL aktif |

## Temuan teknis

`kCGAnyInputEventType` (0xFFFFFFFF) tidak bisa dibuat lewat `CGEventType(rawValue:)` di Swift; fallback ke `.null` membuat `secondsSinceLastEventType` mengembalikan nilai sekitar 20 jam, sehingga aturan tidak aktif menutup semua interval. Perbaikan: ambil minimum `secondsSinceLastEventType` atas daftar tipe input nyata (keyDown, keyUp, flagsChanged, mouseMoved, klik, scroll, drag).

## Belum

- SQLCipher + kunci Keychain (K07), hapus/lupakan/ekspor, retensi 7/30/90, kuota 1 GB.
- Cuplikan teks layar (potret satu jendela + OCR `.fast` skala 1.0 sesuai D7), pemeriksaan izin berlapis, antrean maks 2.
- Pengelompokan sesi (gabung 10 menit / 2 menit, putus saat jeda, kunci, ganti hari), koreksi nama proyek.
- Onboarding dan layar izin: untuk sekarang izin diisi lewat `defaults write id.kuro.desktop allowedApps -array <bundle id>`.
- Pemulihan setelah crash (`pending_deletions`) dan penguncian arsip saat layar terkunci.

