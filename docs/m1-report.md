# Laporan M1 - Desktop (potongan pertama, 2 Jan 2027)

## Yang sudah ada di aplikasi

- `KuroState`: keadaan `off` / `active` / `paused` (dengan `pausedUntil`), izin per aplikasi (daftar awal kosong), izin AI (`aiConsent`, `aiSendEnabled`), ukuran kucing 48-120 pt, posisi kucing per layar. Disimpan di UserDefaults; basis data terenkripsi menyusul di M2.
- `CatWindow` + `CatView`: NSPanel borderless non-activating, siluet kucing hitam bergaris tepi tipis, mata kuning (terbuka saat aktif, terpejam saat mati/jeda), label status di kaki kucing, `hitTest` memakai bentuk siluet (area transparan mengembalikan nil), seret bebas, tempel ke sudut terdekat, posisi dikembalikan ke layar utama bila monitor dilepas.
- `HotKeys`: Carbon `RegisterEventHotKey` - Alt-Spasi buka/tutup panel, Alt-Shift-P hanya menjeda (tidak pernah menyalakan pencatatan). Konflik dideteksi dari status pendaftaran dan dicatat ke log.
- `KuroPanel`: 360x440, header status + tombol Jeda/Lanjutkan, tab Tanya / Linimasa / Memori, Esc menutup panel, dibuka ke arah ruang kosong di sekitar kucing.
- Menu bar: status, Mulai mencatat, Jeda 15 menit / 1 jam / sampai dilanjutkan, Lanjutkan, Hentikan, Buka panel, Keluar. Jeda berjangka diakhiri oleh timer 5 detik.

## Bukti jalan di Mac acuan

| Uji | Hasil |
| --- | --- |
| Build `OPT=-Onone sh scripts/build_app.sh` | lolos, 0 error (1 peringatan deprecation `statusItem.toolTip`, sudah diperbaiki) |
| Aplikasi jalan | `lsappinfo`: bundle `id.kuro.desktop`, `type="UIElement"`, pid tercatat |
| Jendela kucing | 144x144 px (72 pt @2x), tidak kosong, diambil dalam 70-206 ms |
| OCR label keadaan `off` | "Mati", keyakinan 1,00 |
| OCR label keadaan `active` | "Aktivitas", keyakinan 1,00 (lewat `defaults write id.kuro.desktop recording active`) |
| Jendela `.floating` | layer CG bukan 0, jadi probe perlu mode `TARGET=<nama app>`; filter layer 0 tetap dipakai untuk capture biasa |

## Belum (M1 berikutnya)

- Onboarding 5 langkah + langkah izin AI (D4) dan layar izin per aplikasi.
- Konten panel yang nyata: pencarian Tanya, Linimasa, Memori.
- Catatan manual.
- T01 (seret, cabut monitor, layar penuh, panggil lewat papan ketik, area transparan tidak menghalangi) dan T02 (lewati semua izin lalu mulai ulang) belum dijalankan.
- Area transparan meneruskan klik ke aplikasi lain baru terbukti lewat `hitTest`; verifikasi nyata ada di T01.
