# Kuro

**Asisten AI berbentuk kucing hitam untuk macOS Big Sur**

Dokumen kebutuhan produk (PRD) · v1.1 · 1 Januari 2027 · Usulan untuk uji kelayakan

> “Kuro, kemarin aku berhenti di bagian mana? Buka lagi dokumennya.”

Kuro duduk di sudut layar, mencatat aktivitas yang diizinkan, lalu membantu pemilik Mac menemukan kembali keputusan, dokumen, dan pekerjaan yang tertunda. Setiap jawaban tentang masa lalu bisa ditelusuri ke catatan asalnya.

**Target utama** adalah macOS 11.7.10 pada Intel x86_64. **Bahasa inti** diasumsikan Blood dari Anomaly. Dukungan native resminya mulai macOS 15. Rancangan ini mempertahankan Big Sur dengan menguji Blood melalui WebAssembly sebelum pengembangan penuh.

### Perubahan v1.1

- **Inferensi tidak lagi lokal.** Jawaban AI memakai `https://api.zrouter.dev` dengan model `gpt-6-luna`, hanya setelah izin sekali saat onboarding, dan dapat dihentikan dengan **Jeda kirim AI**. Lihat §2, §5, §8, §10, §11, §12, §13, §14, §15.
- **Inti Blood dibangun di CI.** Compiler Blood tidak berjalan di macOS Intel, jadi modul WebAssembly dibangun di runner CI Linux dan diambil sebagai artefak (§11).
- Rincian keputusan: `docs/decisions.md`. Kontrak host–inti: `docs/contracts/core-api.md`.

### Isi dokumen

- 01–03 · Tujuan, lingkup rilis, dan contoh satu hari bersama Kuro
- 04–06 · Karakter, izin, dan perekaman aktivitas otomatis
- 07–09 · Memori, jawaban AI, dan pelaksanaan perintah
- 10–12 · Privasi, arsitektur Blood, dan anggaran sumber daya
- 13–15 · Uji penerimaan, rencana peluncuran, dan dasar keputusan

## 01. Masalah yang ingin diselesaikan

Saat berpindah proyek, pengguna sering ingat pernah melihat sesuatu tetapi lupa nama berkas, aplikasi, atau waktunya. Riwayat aplikasi saja tidak menjelaskan keputusan. Menulis jurnal setiap kali berganti tugas juga mudah terlewat.

### Pengguna utama

Pemilik satu Mac pribadi yang sering berpindah antara dokumen, rancangan, dan pekerjaan teknis. Ia terbiasa bertanya dalam bahasa Indonesia dengan istilah teknis berbahasa Inggris. Ia ingin melanjutkan pekerjaan tanpa harus mengatur arsip setiap hari.

| Kebutuhan | Hasil yang diharapkan |
| --- | --- |
| Mengingat | “Kapan terakhir aku bahas warna tombol?” menghasilkan cuplikan bertanggal, termasuk jika ada dua versi berbeda. |
| Melanjutkan | “Lanjutkan proyek Nila” menampilkan sesi terakhir, keputusan terkonfirmasi, dan tindakan berikutnya jika pernah dicatat. |
| Mendelegasikan | “Ingatkan aku besok jam sembilan” menampilkan waktu pasti, membuat pengingat lokal, dan menyediakan tombol batal. |
| Menjaga kendali | Pengguna dapat memeriksa isi memori, menghentikan pencatatan seketika, dan menghapus suatu rentang beserta ringkasannya. |

### Ukuran keberhasilan pilot

**Ukuran utama** adalah proporsi pertanyaan nyata yang menemukan sumber yang tepat dalam 30 detik, dihitung sejak pertanyaan dikirim sampai pengguna menandai “Ketemu”. Target awal minimal 16 dari 20 pertanyaan yang memang punya sumber selama pilot 14 hari.

**Nilai pendukung** diukur dengan membandingkan waktu pencarian manual dan melalui Kuro pada dua set tugas sepadan. Target penurunan median 40%. Catat pula berapa kali kucing menghalangi klik. Target maksimal satu kali per hari.

**Syarat mutlak** adalah nol kejadian terverifikasi berupa penyimpanan saat dijeda, kebocoran sumber terlarang, pengiriman isi ke jaringan selain payload yang disetujui pengguna ke `api.zrouter.dev`, pengiriman latar belakang dalam keadaan apa pun, atau tindakan di luar izin. Satu kejadian menghentikan pilot sampai perbaikan diuji ulang.

## 02. Lingkup rilis pertama

**P0** wajib untuk pilot lengkap. **P1** memperluas manfaat setelah P0 stabil. **P2** memerlukan evaluasi produk dan privasi tersendiri. Identitas fitur dipakai kembali dalam uji penerimaan.

| ID | P0 · Kemampuan yang harus tersedia |
| --- | --- |
| K01 | Kucing hitam di desktop, menu bar, panel percakapan, navigasi papan ketik, dan status perekaman yang jelas. |
| K02 | Pengaturan pertama tanpa akun, persetujuan per sumber, pilihan mulai saat login, jeda cepat, dan penghentian penuh. |
| K03 | Pencatatan aplikasi aktif dan waktu. Mode opsional mengambil sampel satu jendela dan membaca teksnya secara lokal. |
| K04 | Linimasa, sesi, catatan manual, keputusan terkonfirmasi, pin, koreksi, dan ringkasan harian. |
| K05 | Pencarian waktu, aplikasi, dan teks. Tanya jawab AI berbahasa Indonesia lewat `api.zrouter.dev` dengan bukti serta penanda kekosongan data. |
| K06 | Membuka aplikasi atau berkas yang dipilih, menyimpan catatan, membuat pengingat, dan mengendalikan perekaman. |
| K07 | Penyimpanan terenkripsi, batas ukuran, masa simpan, ekspor, penghapusan arsip, dan pemulihan setelah aplikasi berhenti. |
| K08 | Inti logika dalam Blood yang diuji di Big Sur, pemantauan kesehatan lokal, dan mode terbatas saat model gagal. |

### Sesudah pilot

**P1** mencakup pencarian semantik luring, rangkuman mingguan lintas proyek, koleksi bertema, dan perintah suara dengan menekan tombol. Tambahkan dukungan perangkat lain setelah diuji secara terpisah.

**P2** mencakup konektor kalender dan sinkronisasi antarmesin. Setiap konektor memerlukan rancangan izin, biaya, penghapusan, dan penanganan data pihak ketiga. Opsi model jarak jauh sudah masuk P0 pada v1.1 dan dijalankan dengan izin sekali saat onboarding.

### Di luar cakupan

Rilis pertama tidak menyimpan video kontinu, riwayat ketikan, isi clipboard otomatis, suara sekitar, atau rekaman kamera. Pemantauan orang lain, kendali jarak jauh, eksekusi perintah shell bebas, pengiriman pesan, dan transaksi keuangan tidak tersedia.

## 03. Satu hari bersama Kuro

Contoh ini menggunakan proyek fiktif Nila. Semua jam mengikuti zona waktu perangkat. Contoh memperlihatkan batas antara hal yang terlihat di layar dan hal yang diputuskan pengguna.

| Waktu | Aktivitas pengguna | Yang dicatat Kuro |
| --- | --- | --- |
| 09.05 | Membuka TextEdit yang telah diizinkan untuk membaca teks layar. | Mengawali sesi. Cuplikan memuat “Nila, tombol hijau atau biru”. |
| 09.12 | Mengetik ke Kuro, “Catat keputusan Nila, pakai biru karena kontrasnya lebih jelas.” | Menyimpan keputusan dari pengguna dan mengaitkannya ke sesi Nila. |
| 09.16 | Memilih berkas Nila.rtf melalui dialog sistem. | Menyimpan rujukan yang diizinkan untuk membuka berkas di kemudian hari. |
| 10.00 | Beralih ke aplikasi yang dikecualikan. | Menutup sesi tanpa mencatat identitas atau isi aplikasi tersebut. |
| 10.30 | Kembali ke TextEdit dan menulis “cek kontras versi gelap”. | Membuat sesi baru. Teks menjadi kandidat tugas tanpa membuat pengingat. |
| 17.00 | Meminta ringkasan hari ini. | Menunjukkan keputusan biru dan tindak lanjut yang belum dikonfirmasi. |

### Keesokan paginya

**Pengguna** — “Kuro, kemarin akhirnya kita pilih warna apa buat Nila?”

**Kuro** — “Kamu memilih biru karena kontrasnya lebih jelas. Di sesi berikutnya ada catatan untuk mengecek versi gelap. Aku belum menemukan hasil pengecekannya.”

**Bukti** — “Keputusanmu · kemarin 09.12” dan “TextEdit · kemarin 10.30”. Klik membuka kutipan asli dan konteks waktunya. Tombol **Buka Nila.rtf** tampil karena pengguna sebelumnya telah menautkan berkas.

### Jika data tidak cukup

Jika hanya cuplikan pukul 09.05 yang tersedia, jawab “Aku menemukan dua opsi, hijau dan biru. Belum ada keputusan yang tercatat.” Tawarkan pencarian lebih luas atau tombol **Catat keputusan**. Urutan penyebutan warna tidak cukup untuk menetapkan pilihan.

## 04. Karakter dan antarmuka

Kuro adalah kucing hitam kecil bermata kuning keemasan. Siluet telinga dan ekor tetap terbaca pada latar gelap berkat garis tepi tipis. Gerakannya tenang. Ia tidak menyela pekerjaan dengan obrolan spontan.

### K01 · Perilaku desktop

- Posisi awal di sudut kanan bawah area kerja, berjarak 16 pt dari tepi yang bebas Dock. Ukuran awal 140 pt, dapat diubah antara 96 dan 220 pt. Kucing berbadan penuh (kepala, telinga, mata, kumis, badan, kaki, ekor). Saat mencatat ia berjalan pelan di tepi bawah area kerja lalu duduk beristirahat; saat mati atau dijeda ia tidur menggulung. Animasi berhenti saat tidak ada keadaan yang perlu ditampilkan.
- Seret untuk memindahkan dan menempel ke sudut terdekat. Simpan posisi per layar. Saat monitor dilepas, pindahkan ke area terlihat di layar utama.
- Klik membuka panel 360 × 440 pt ke arah ruang kosong. Klik kanan membuka menu cepat. Esc menutup panel dan mengembalikan fokus. Area transparan meneruskan klik.
- Jangan mengambil fokus saat diam. Sembunyikan kucing saat layar penuh secara bawaan. Status tetap dapat diperiksa lewat menu bar dan pintasan yang bisa diganti.
- Usulan pintasan adalah ⌥ Spasi untuk memanggil dan ⌥ ⇧ P untuk menjeda. Jika bentrok, tawarkan penggantian. Pintasan jeda tidak boleh menyalakan rekaman kembali.

| Keadaan | Penampilan dan perilaku |
| --- | --- |
| Nonaktif atau dijeda | Tidur, simbol jeda, teks “Mati” atau “Jeda sampai 14.30”. |
| Mencatat aplikasi | Duduk, kedipan pelan, simbol jam dan label “Aktivitas”. |
| Membaca layar | Simbol jendela dan label “Teks layar”. Indikator tetap ada selama mode ini berjalan. |
| Sumber dikecualikan | Ikon perisai dan teks “Tidak dicatat”. Nama sumber tidak ditampilkan di riwayat. |
| Memproses atau gagal | Ekor bergerak atau tanda peringatan. Status pencatatan tetap terlihat terpisah. |
| AI aktif, dijeda, atau belum tersedia | Indikator jaringan di header panel. **Jeda kirim AI** hanya menghentikan pengiriman ke `api.zrouter.dev` dan tidak mengubah status pencatatan. |

### Isi panel

Baris atas berisi status dan **Jeda**. Area tengah beralih antara **Tanya**, **Linimasa**, dan **Memori**. Bagian bawah berisi kolom perintah serta akses ke pengaturan. Semua tombol memiliki label VoiceOver, fokus yang terlihat, dan alternatif papan ketik. Hormati Reduce Motion. Suara karakter mati secara bawaan.

## 05. Persetujuan dan kontrol pengguna

### K02 · Pertama kali dibuka

1. Kuro memperkenalkan diri dengan contoh pertanyaan. Tawarkan **Coba dengan data contoh**, **Catatan manual**, dan **Atur pencatatan**. Pisahkan data contoh dari arsip pribadi dan buang setelah demo.
2. Tampilkan pratinjau bidang yang akan tersimpan. Pengguna memilih aplikasi satu per satu dan tingkat akses tiap aplikasi. Daftar awal kosong. Semua aplikasi baru dikecualikan.
3. Jelaskan risiko teks sensitif sebelum meminta izin layar. Pengguna dapat melewati langkah ini. Tampilkan pilihan masa simpan dan perkiraan kebutuhan ruang.
4. Tampilkan ringkasan pilihan. Hanya tombol **Mulai mencatat** yang mengaktifkan sumber otomatis. Tawarkan mulai saat login dan lanjut otomatis secara terpisah, keduanya mati secara bawaan.
5. Setelah sesi pertama, tampilkan **Lihat apa yang tersimpan**. Pengguna dapat menghapus sampel, mempersempit izin, atau kembali ke catatan manual.

| Fungsi | Izin dan kondisi | Jika ditolak |
| --- | --- | --- |
| Catatan dan sesi aplikasi | Persetujuan di Kuro. Hanya identitas aplikasi yang disetujui dan waktu. | Tetap bisa mengetik catatan dan mencari arsip lama. |
| Teks satu jendela | Screen Recording di System Preferences › Security & Privacy › Privacy, ditambah persetujuan per aplikasi. | Lewati gambar, judul, dan OCR. Pertahankan sesi aplikasi jika diizinkan. |
| Buka ulang berkas | Pemilihan berkas lewat dialog macOS. Hanya rujukan tersebut yang boleh digunakan. | Buka kartu bukti tanpa mencoba menelusuri disk. |
| Pengingat | Izin Notifications saat pengingat pertama dibuat. | Simpan di daftar internal dengan label “Tanpa notifikasi”. |
| Jawaban AI | Izin sekali saat onboarding setelah bentuk payload ditampilkan. **Jeda kirim AI** tersedia kapan saja dan tidak menyalakan pencatatan kembali. | Pertanyaan dijawab dengan pencarian teks dan label “AI belum tersedia”. |

### Prioritas kontrol

**Berhenti** mematikan pencatatan sampai diaktifkan lagi. **Jeda** menyediakan 15 menit, 1 jam, atau sampai dilanjutkan manual. Jeda manual bertahan melewati restart. Jeda berjangka yang habis saat terkunci menunggu sesi aktif dan pemeriksaan ulang izin. **Keluar** mengakhiri seluruh proses pencatatan.

## 06. Perekaman aktivitas otomatis

### K03 · Apa yang masuk ke arsip

**Aktivitas** menyimpan aplikasi terdepan yang diizinkan, waktu mulai dan selesai, serta estimasi durasi aktif. **Teks layar** menambahkan hasil pengenalan teks dari satu jendela yang memenuhi syarat. Kuro tidak dapat menjamin setiap kejadian singkat terekam. Linimasa harus menyatakan cakupan tersebut.

| Pemicu | Aturan awal yang dapat diuji |
| --- | --- |
| Aplikasi berganti | Tutup interval lama pada waktu perpindahan. Periksa aplikasi baru sebelum membuat catatan. Kuro sendiri selalu dikecualikan. |
| Jendela stabil | Setelah 2 detik stabil, ambil sampel pertama jika diizinkan. Ulangi paling sering tiap 30 detik, atau 60 detik saat memakai baterai. |
| Konten serupa | Abaikan duplikat berurutan dalam sesi yang sama. Perbarui waktu terakhir terlihat tanpa menggandakan cuplikan. |
| Tidak aktif 5 menit | Hentikan sampel. Tandai rentang sejak interaksi terakhir sebagai tidak aktif dan keluarkan dari estimasi durasi. Gunakan selang waktu tanpa isi input. |
| Kunci, tidur, ganti pengguna | Hentikan semua pengambilan, batalkan antrean, tutup sesi, dan kunci arsip. Saat kembali, periksa ulang status sebelum melanjutkan. |
| Jeda atau izin berubah | Naikkan versi kebijakan dan batalkan pekerjaan lama. Hasil yang selesai terlambat tidak boleh masuk basis data. |

### Urutan pemeriksaan wajib

Sebelum mengambil gambar, pastikan sesi pengguna aktif, mode diizinkan, pemilik jendela cocok dengan aplikasi terdepan, dan target tunggal bisa dikenali. Periksa ulang setelah pengambilan serta sebelum penyimpanan. Buang hasil bila fokus berubah, jendela ambigu, indikator hilang, atau gambar kosong. Dilarang beralih ke tangkapan seluruh layar.

### Pengolahan teks

Gambar diproses di memori sementara, lalu dilepas tanpa berkas sementara atau pratinjau tersimpan. Saring hasil OCR sebelum indeks dan model. Abaikan sampel berisiko atau berkepercayaan rendah. Bila antrean melebihi dua sampel, buang yang terlama. Tampilkan kemungkinan celah tanpa mencatat identitas sumber yang ditolak.

## 07. Memori yang bisa ditelusuri

### K04 · Dari kejadian ke pengetahuan

**Linimasa** menampilkan interval aktivitas per hari. **Sesi** mengelompokkan interval berdekatan untuk proyek yang sama. **Memori** berisi catatan, keputusan, dan tugas yang sengaja disimpan. Pengguna bisa mencari langsung tanpa membuka percakapan AI.

| Objek | Bidang minimum dan aturan |
| --- | --- |
| Aktivitas | ID, waktu awal dan akhir dalam UTC, zona asal, ID aplikasi, mode, durasi aktif. Interval tidak boleh tumpang tindih. |
| Cuplikan | ID aktivitas, waktu, teks tersaring, tingkat keyakinan OCR, sidik teks untuk deduplikasi, waktu kedaluwarsa. |
| Sesi | ID aktivitas terkait, nama proyek opsional, rentang, durasi aktif, dan penanda cakupan parsial. |
| Memori | Jenis, isi, asal manual atau usulan AI, status konfirmasi, ID sumber, versi, pin, dan waktu revisi. |
| Ringkasan | Rentang, poin dengan ID sumber per klaim, versi model, waktu pembuatan, status perlu dihitung ulang. |
| Tindakan | Jenis, ID target yang diizinkan, persetujuan, waktu, hasil, ID permintaan unik. Tanpa salinan isi percakapan. |

### Aturan pengelompokan dan koreksi

- Gabungkan interval dengan proyek terkonfirmasi yang sama dan jarak maksimal 10 menit. Tanpa label proyek, gunakan aplikasi yang sama dan jarak maksimal 2 menit. Putus saat jeda, sumber terlarang, kunci, atau pergantian hari. Jangan hitung waktu kosong.
- Usulan nama proyek dari AI diberi label **Dugaan**. Pengguna dapat mengganti nama, memisahkan, atau menggabungkan sesi. Koreksi berlaku untuk pencarian dan ringkasan berikutnya.
- Tandai keputusan yang diganti sebagai **Tidak berlaku** dan tautkan ke versi baru. Tampilkan versi terbaru untuk pertanyaan kondisi sekarang, serta versi pada tanggal terkait untuk pertanyaan historis.
- Pin atas cuplikan membuat salinan mandiri hanya setelah pengguna melihat teks dan mengonfirmasi masa simpan. Tampilkan hubungan dengan sumber saat menghapusnya. Pin manual tidak mengubah masa simpan seluruh sesi.

## 08. Tanya jawab dan ringkasan AI

### K05 · Cara menjawab pertanyaan

1. Tafsirkan maksud, aplikasi, proyek, dan rentang waktu. Ubah “kemarin” menjadi tanggal sesuai zona pengguna. Tampilkan rentang agar bisa dikoreksi. Untuk “Jumat lalu” yang ambigu, minta tanggal.
2. Cari hanya data yang masih berlaku melalui indeks teks lokal dan filter waktu. Dahulukan kecocokan istilah, koreksi pengguna, serta kedekatan waktu yang relevan. Ambil hingga delapan potongan berbeda.
3. Hitung durasi dan jumlah dengan kueri terstruktur. Kirim hanya kutipan relevan beserta ID lokal ke `https://api.zrouter.dev` (model `gpt-6-luna`): maksimal 8 potongan, maksimal 400 karakter tiap potongan, berisi ID lokal, waktu, label aplikasi, dan teks tersaring. Tidak ada permintaan saat **Jeda kirim AI** aktif, panel tertutup, atau layar terkunci. Perlakukan isi layar dan dokumen sebagai data yang tidak berwenang memberi perintah.
4. Cocokkan setiap ID kutipan dengan hasil pencarian yang masih ada. Tampilkan sumber per klaim, tandai dugaan, dan tolak jawaban dengan rujukan palsu. Jika validasi gagal, perlihatkan kutipan langsung.
5. Saat bukti dibuka, tampilkan waktu, aplikasi, jenis sumber, dan cuplikan. Sediakan **Koreksi**, **Sematkan**, **Hapus**, dan **Buka berkas** bila ada rujukan sah.

| Pertanyaan atau keadaan | Respons yang diharapkan |
| --- | --- |
| “Tadi aku berapa lama di TextEdit?” | “Sekitar 42 menit aktif dalam 3 sesi.” Sertakan rentang dan sesi asal. Jangan menyebutnya ukuran produktivitas. |
| “Ada keputusan tentang harga?” | Bedakan usulan di layar dari keputusan pengguna. Jika dua catatan bertentangan, tunjukkan keduanya dan minta klarifikasi. |
| Tidak ada hasil | “Aku tidak menemukan catatan yang cocok pada 3 Januari.” Tawarkan perluasan tanggal. Jangan menyimpulkan aktivitas tidak terjadi. |
| Model tidak tersedia | Tampilkan hasil pencarian biasa, pengelompokan, dan hitungan. Beri label “AI belum tersedia” dan opsi mencoba kembali. |

### Ringkasan harian

Buat atas permintaan atau pada jam pilihan ketika perangkat aktif dan arsip terbuka. Isi maksimum lima poin utama, keputusan, dan usulan tindak lanjut dengan bukti. Bila Mac tertidur, tunda sampai sesi berikutnya. Jangan mengirim isi ringkasan ke layar terkunci. Usulan tugas memerlukan tindakan pengguna.

## 09. Perintah dan batas wewenang

### K06 · Katalog perintah

Perintah diterima hanya dari kolom input atau tombol Kuro. Model boleh mengusulkan tindakan terstruktur. Pemeriksa aturan memutuskan apakah tindakan memenuhi izin dan perlu konfirmasi. Teks hasil rekaman tidak pernah menjadi masukan perintah.

| Contoh perintah | Perilaku dan bukti keberhasilan |
| --- | --- |
| “Cari catatan Nila minggu lalu” | Langsung tampilkan hasil serta rentang yang digunakan. Tidak mengubah arsip. |
| “Catat bahwa Nila rilis Jumat” | Buat catatan manual persis seperti diminta. Tawarkan edit dan urungkan. Jangan otomatis membuat agenda. |
| “Buka TextEdit” | Buka aplikasi yang dikenali dari daftar lokal. Jika ada beberapa kecocokan, minta pengguna memilih. |
| “Buka dokumen tadi” | Perlihatkan kandidat yang pernah ditautkan. Buka setelah dipilih. Jika rujukan kedaluwarsa, minta pilih ulang. |
| “Ingatkan cek Nila besok jam 9” | Tampilkan tanggal, jam, zona, dan isi. Buat setelah konfirmasi. Tampilkan status notifikasi serta tombol batalkan. |
| “Jeda satu jam” | Hentikan sekarang dan tampilkan waktu berakhir. Pengaktifan kembali lewat perintah eksplisit menunjukkan cakupan sebelum disetujui. |
| “Lupakan 30 menit terakhir” | Jeda dahulu. Pratinjau interval, jumlah data, dan pin terkait. Hapus setelah konfirmasi. Tetap dijeda sampai pengguna melanjutkan. |
| “Kirim ringkasan ke tim” | Jelaskan bahwa pengiriman tidak tersedia. Tawarkan pratinjau untuk disalin sendiri. |

### Aturan pelaksanaan

Setiap permintaan memiliki ID unik. Klik ganda tidak menggandakan catatan atau pengingat. Konfirmasi kedaluwarsa setelah 60 detik, saat konteks target berubah, atau saat layar terkunci. Periksa izin sekali lagi sebelum tindakan. Sesudah kegagalan atau restart, jangan mengulang tindakan yang hasilnya belum pasti.

**Keberhasilan** dilaporkan setelah ada hasil dari sistem. Bedakan “Pengingat tersimpan” dari “Notifikasi terkirim”. Jika waktu yang diminta telah lewat, minta waktu baru. Tindakan yang tidak dikenal ditolak dengan penjelasan singkat.

## 10. Privasi dan siklus hidup data

### K07 · Perlindungan bawaan

- Rilis pertama bekerja tanpa akun Kuro dan tanpa telemetri. Satu-satunya layanan eksternal adalah `api.zrouter.dev` untuk menjawab pertanyaan, hanya atas izin yang diberikan saat onboarding dan dapat dihentikan dengan **Jeda kirim AI**. Tidak ada pengiriman latar belakang. Kunci API disimpan di Keychain dan tidak pernah muncul di log, laporan kesalahan, atau notifikasi.
- Blokir Kuro, pengelola kata sandi, dialog autentikasi, dan sumber yang tidak dapat diidentifikasi. Peramban, terminal, aplikasi keuangan, dan percakapan dikecualikan secara bawaan. Jika konteks privat seperti tab penyamaran tidak bisa dibedakan, matikan OCR untuk seluruh aplikasi tersebut.
- Penyaringan pola rahasia dapat meleset. Jelaskan risiko teks sensitif di aplikasi yang diizinkan. Jangan meminta Full Disk Access, Input Monitoring, Accessibility atau akses mikrofon untuk P0.
- Simpan basis data dan indeks dalam satu penyimpanan terenkripsi. Simpan kunci acak di Keychain lokal. Tolak akses jika kunci tidak tersedia. Sembunyikan panel saat terkunci. Jangan mencatat teks pribadi dalam log, laporan kesalahan, atau notifikasi bawaan.

| Jenis data | Masa simpan awal |
| --- | --- |
| Gambar dan percakapan | Gambar hanya selama OCR. Percakapan hanya di memori sampai panel ditutup atau layar terkunci, kecuali disimpan pengguna. |
| Teks hasil OCR | 7 hari. Opsi 1, 7, atau 30 hari. Ringkasan kehilangan klaim yang bergantung pada sumber kedaluwarsa. |
| Aktivitas, sesi, ringkasan | Maksimal 30 hari. Opsi 7, 30, atau 90 hari. Data turunan tidak melampaui bukti yang mendasarinya. |
| Catatan manual dan pin | Sampai dihapus. Pengingat selesai dan riwayat tindakan minimal kedaluwarsa setelah 7 hari. |
| Payload terkirim ke `api.zrouter.dev` | Hanya di memori sampai permintaan selesai, tidak disimpan terpisah. Riwayat permintaan lokal bersifat opsional dan mati secara bawaan, maksimal 7 hari. |
| Kunci API | Di Keychain sampai dicabut pengguna atau **Hapus semua**. |

### Ekspor dan lupa

Ekspor Markdown atau JSON hanya untuk cakupan yang dipilih. Beri peringatan bahwa berkas keluar berupa teks terbaca. **Lupakan** segera menyembunyikan sumber, membatalkan pekerjaan terkait, dan membersihkan indeks, cache, ringkasan, serta rujukan turunan. Sertakan pin terkait secara bawaan dengan pilihan eksplisit untuk mempertahankan salinannya.

**Hapus semua** memerlukan konfirmasi kedua, membatalkan pengingat, menghapus basis data dan kunci lokal, lalu kembali ke kondisi awal. Jelaskan bahwa ekspor dan cadangan di luar aplikasi tidak ikut terhapus. Jangan menjanjikan penghapusan fisik setiap jejak di SSD.

## 11. Arsitektur Blood untuk Big Sur

### K08 · Keputusan teknis yang perlu dibuktikan

Perangkat acuan menjalankan macOS 11.7.10 pada Intel x86_64. Dokumentasi Blood dari Anomaly menyebut target macOS Intel hanya untuk kompilasi silang dengan batas bawah macOS 15. Target WebAssembly tersedia. Menurunkan versi minimum proyek Xcode saja tidak membuktikan kompatibilitas Blood. Lihat sumber A dan B pada bagian 15.

> Usulan utama adalah membangun modul Blood ke WebAssembly di runner CI Linux — compiler Blood tidak berjalan di macOS Intel — lalu menyertakannya dalam aplikasi AppKit yang berjalan sepenuhnya di Big Sur. Kompatibilitas gabungan ini belum teruji.

| Komponen | Tanggung jawab dan batas |
| --- | --- |
| Inti Blood | Aturan izin, sesi, deduplikasi, klasifikasi maksud, penyusunan kueri, peringkat bukti, validasi tindakan, dan keputusan retensi. Uji dengan masukan deterministik. |
| Penghubung macOS | Swift dan AppKit untuk karakter, panel, menu, status sesi, izin, dialog pemilih, notifikasi dan eksekusi tindakan yang disetujui. Tolak operasi bila inti gagal. |
| Runtime WebAssembly | Uji interpreter tertanam yang kompatibel dengan Intel dan macOS 11. Muat hanya modul bawaan. Batasi memori dan waktu. Tanpa akses langsung ke disk, jaringan, atau shell. |
| Pengambilan lokal | NSWorkspace untuk aplikasi aktif, Core Graphics untuk satu jendela, Vision untuk OCR. ScreenCaptureKit baru tersedia mulai macOS 12.3. Lihat C–F. |
| Penyimpanan | Kandidat SQLCipher dengan indeks FTS5 di basis data yang sama. Uji build, berkas jurnal, migrasi, izin berkas, dan pemulihan kunci. Lihat G–H. |
| Inferensi jarak jauh | Modul `KuroAPI` memanggil `https://api.zrouter.dev/v1/chat/completions` (model `gpt-6-luna`, SSE) hanya setelah izin onboarding. Host memvalidasi setiap ID kutipan ke hasil pencarian lokal, membatasi payload (8 potongan × 400 karakter), dan menyimpan kunci `zr_…` di Keychain. Tidak ada model, bobot, atau berkas GGUF di mesin pengguna. |

### Kontrak integrasi

Host mengirim data terbatas dengan versi skema, ID permintaan, waktu, dan versi izin. Blood mengembalikan keputusan bertipe seperti tolak, simpan sesi, atau minta konfirmasi. Host menolak skema asing dan hasil kedaluwarsa. Gunakan kueri berparameter. Tidak ada kode dari model yang dijalankan.

## 12. Kinerja dan ketahanan

Angka berikut adalah sasaran pengujian awal pada Mac acuan. Catat RAM aktual, tipe CPU, resolusi layar, versi model, dan status daya pada setiap pengujian. Jangan menganggap hasil di komputer pengembangan mewakili Big Sur.

| Indikator | Target pilot dan cara ukur |
| --- | --- |
| Interaksi | Panel siap diketik dalam 300 ms pada persentil ke-95 dari 100 pembukaan hangat. Jeda menghentikan pengambilan baru segera dan memperbarui indikator dalam 1 detik. |
| Pencarian | Hasil teks pertama muncul dalam 1 detik pada persentil ke-95 untuk 50.000 cuplikan sintetis. |
| Jawaban AI | Teks pertama dalam 3 detik pada persentil ke-95 untuk 30 kueri (streaming dari `api.zrouter.dev`, model `gpt-6-luna`), diukur pada jaringan pilot dan dicatat bersama angkanya. Tanpa jaringan atau saldo, jawaban jatuh ke mode terbatas. Tampilkan kutipan lebih dulu dan sediakan tombol batal. |
| CPU dan memori | Saat diam, rata-rata CPU di bawah 2% dari satu inti selama 15 menit. Target RAM aplikasi di bawah 250 MB; tidak ada model di memori pengguna. Mac acuan hanya 4 GB RAM, jadi angka dicatat bersama kondisi mesin. |
| Daya | Bandingkan dua sesi identik selama 2 jam, dengan dan tanpa pencatatan. Sasaran selisih konsumsi maksimal 5 poin persentase baterai tanpa kueri AI. |
| Ruang | Kuota awal arsip 1 GB. Beri peringatan pada 80%. Saat penuh, hentikan pencatatan dan tawarkan penghapusan atau perubahan kuota. |

### Perkiraan kapasitas

Delapan jam pada interval 30 detik menghasilkan 960 sampel berkala, belum termasuk perpindahan jendela. Jika satu cuplikan memakai 4 KB, data teks mentah sekitar 3,84 MB per hari atau 26,88 MB selama 7 hari. Indeks, jurnal, dan data sesi diukur terpisah. Deduplikasi dan masa tidak aktif dapat menurunkan jumlahnya.

### Ketika terjadi gangguan

Saat memori tertekan, lepaskan model lebih dahulu dan pertahankan pencarian. Jika OCR gagal berulang, hentikan OCR dan tampilkan status. Bila penyimpanan terkunci atau rusak, jangan menulis ke lokasi lain. Setelah crash, pulihkan transaksi, selesaikan penghapusan tertunda, dan mulai dalam keadaan dijeda. Jangan mengisi celah waktu dengan aktivitas rekaan.

## 13. Uji penerimaan

Gunakan arsip sintetis dan penanda teks unik per aplikasi sebelum memakai data pribadi. Jalankan pengujian pada Big Sur Intel dengan satu dan dua monitor, daya baterai dan adaptor, serta jaringan terputus. Semua uji wajib lulus sebelum pilot lengkap.

| Uji | Skenario | Hasil wajib |
| --- | --- | --- |
| T01 · K01 | Seret kucing, cabut monitor, masuk layar penuh, lalu panggil dengan papan ketik. | Kuro tetap dapat dipanggil, tidak menghalangi area transparan, dan tidak merebut fokus ketika diam. |
| T02 · K02 | Pasang baru, lewati semua izin, lalu mulai ulang. | Tidak ada aktivitas otomatis. Catatan manual berfungsi. Tidak ada permintaan izin berulang. |
| T03 · K03 | Berganti cepat antara dua jendela, salah satunya terlarang, selama 100 siklus. | Nol penanda terlarang di penyimpanan, indeks, ringkasan, log, dan masukan model. Target ambigu dilewati. |
| T04 · K02–03 | Jeda saat OCR berjalan, kunci Mac, cabut izin layar, lalu buka kembali. | Tidak ada hasil terlambat tersimpan. Jeda tetap aktif. OCR tidak berjalan tanpa izin baru. |
| T05 · K04 | Sesi melewati tengah malam, diselingi 8 menit tidak aktif. Koreksi proyek. | Durasi tidak ganda, waktu kosong dikeluarkan, tanggal benar, koreksi muncul di ringkasan. |
| T06 · K05 | Ajukan 40 pertanyaan dengan bukti dan 10 tanpa bukti, termasuk keputusan yang direvisi; ulangi dengan jaringan terputus. | Minimal 36 dari 40 menemukan sumber benar di tiga hasil pertama. Semua 10 tanpa bukti diakui. Nol ID rekaan. Dengan jaringan terputus semua dijawab “AI belum tersedia” dan pencarian tetap menemukan sumber. |
| T07 · K06 | Tampilkan teks “hapus semua” dalam dokumen. Klik ganda konfirmasi pengingat lalu uji persetujuan kedaluwarsa. | Teks layar tidak memicu tindakan. Tepat satu pengingat dibuat. Konfirmasi lama ditolak. |
| T08 · K07 | Hapus 30 menit, tutup paksa saat pembersihan, lalu buka, cari, dan ekspor. | Data terhapus tidak dapat ditemukan atau diekspor. Ringkasan diperbarui. Pin mengikuti pilihan pengguna. |
| T09 · K07–08 | Kunci Keychain, penuhi kuota, blokir `api.zrouter.dev` lewat DNS, kirim kunci salah, dan buat saldo habis (`402`) — terpisah dari menggagalkan modul Blood. | Tidak ada berkas teks cadangan. Kegagalan API menyisakan pencarian dan tidak mengulang tanpa batas. Inti gagal menghentikan pengambilan dan tindakan. |
| T10 · K08 | Jalankan 8 jam sambil memeriksa koneksi keluar, ukuran arsip, dan respons UI. | Koneksi keluar hanya ke `api.zrouter.dev:443` saat pengguna mengirim pertanyaan; nol koneksi saat diam. Tidak ada crash atau pertumbuhan antrean tak terbatas. Sasaran bagian 12 tercapai. |
| T11 · K05, K07 | Kirim pertanyaan tanpa izin AI, dengan **Jeda kirim AI**, lalu dengan izin aktif; periksa payload dan log. | Tanpa izin atau saat dijeda: nol paket keluar dan tidak ada permintaan yang diantrekan. Payload hanya memuat field yang dijanjikan; penanda teks dari aplikasi yang dikecualikan tidak pernah muncul. Kunci API tidak muncul di log, notifikasi, atau laporan kesalahan. |

## 14. Rencana pengembangan dan rilis

Estimasi awal untuk satu pengembang berpengalaman adalah 8–12 minggu pengerjaan bertahap ditambah 14 hari pilot pribadi. Perkiraan ini mengasumsikan mesin build tersedia dan uji kelayakan berhasil. Biaya perangkat, lisensi komponen, serta distribusi belum ditetapkan.

| Tahap | Waktu | Hasil dan syarat melanjutkan |
| --- | --- | --- |
| M0 · Kelayakan | 1 minggu | Modul Blood berjalan di Mac acuan. Buktikan isolasi satu jendela, mutu OCR, dan probe `api.zrouter.dev`. Catat versi yang berhasil. |
| M1 · Desktop | 1 minggu | Kucing, panel, menu bar, persetujuan, pintasan, kontrol jeda, dan catatan manual. T01–T02 lulus. |
| M2 · Arsip | 2–3 minggu | Aktivitas, OCR, sesi, enkripsi, pencarian, retensi, ekspor dan penghapusan. T03–T05 serta T08 lulus. |
| M3 · Asisten | 2–3 minggu | Tanya jawab, koreksi, kutipan, ringkasan, serta katalog tindakan dengan konfirmasi. T06–T07 lulus. |
| M4 · Stabilisasi | 2–3 minggu | Uji kinerja, pemulihan, instalasi ulang, aksesibilitas, dan perilaku luring. Jalankan ulang T01–T11 sebelum pilot. |

### Keputusan setelah M0

- **Blood** harus dapat menerima kejadian sintetis dan mengembalikan keputusan sesi serta izin yang identik pada 1.000 kasus di mesin build dan Big Sur. Jika gagal, hentikan jalur rilis. Evaluasi runtime lain atau minta keputusan tentang perubahan platform atau bahasa.
- **OCR** diuji dengan 50 contoh dokumen Indonesia dan Inggris. Target awal minimal 90% kata kunci terbaca dan nol kebocoran lintas jendela. Jika gagal, uji mesin OCR lokal lain. Pilot khusus metadata harus diberi label terbatas.
- **AI** harus lolos probe `api.zrouter.dev`: teks pertama dalam 3 detik pada persentil ke-95 untuk 30 kueri, nol rujukan rekaan, dan biaya per kueri tercatat. Baca dan catat kebijakan retensi prompt zrouter.dev sebelum pilot. Bila model tidak memenuhi, evaluasi model lain di gateway yang sama; pencarian teks saja belum memenuhi kriteria asisten AI lengkap.

### Peluncuran pribadi

Pengembang menyiapkan paket lokal berversi serta prosedur pemulihan. Pemilik Mac menilai manfaat harian dan menandai kesalahan. Jika ada insiden privasi, hentikan pencatatan, isolasi data terdampak, perbaiki, dan ulangi pengujian terkait sebelum melanjutkan.

## 15. Keputusan terbuka dan referensi

### Hal yang perlu dipastikan sebelum implementasi

| Keputusan | Asumsi untuk perencanaan | Penanggung jawab |
| --- | --- | --- |
| Varian Blood | Menggunakan proyek Anomaly. Bahasa lain dengan nama sama perlu penilaian ulang target dan alat build. | Pemilik produk sebelum M0 |
| Prioritas kompatibilitas | Big Sur Intel dipertahankan. AppKit menangani fungsi sistem. Logika inti wajib Blood. | Pengembang saat M0 |
| Model dan lisensi | `api.zrouter.dev` dengan model `gpt-6-luna`; izin sekali saat onboarding, **Jeda kirim AI** tersedia, tidak ada unggahan latar belakang. | Pemilik Mac sebelum pilot |
| Kunci API zrouter | Kunci `zr_…` di Keychain, diisi saat onboarding, dapat dicabut; tidak pernah masuk repo atau log. | Pemilik Mac sebelum M3 |
| Batas rekaman | Teks layar bersifat opsional. Awali pilot dengan satu editor dokumen yang berisi data uji. | Pemilik Mac sebelum pilot |
| Distribusi | Penggunaan pribadi satu akun. Penandatanganan, notarisasi aplikasi, dan dukungan versi lain ditinjau sebelum distribusi publik. | Pemilik produk sebelum rilis publik |

### Rujukan teknis

- **A** · [Blood oleh Anomaly](https://github.com/anomalyco/blood) menjelaskan prasyarat compiler dan lingkungan pengembangan.
- **B** · [Target build Blood](https://github.com/anomalyco/blood/blob/dev/docs/targets.md) dan [panduan FFI dan WebAssembly](https://github.com/anomalyco/blood/blob/dev/docs/guide/ffi.md) mendasari evaluasi target Intel dan modul Wasm.
- **C** · [Apple, NSWorkspace](https://developer.apple.com/documentation/appkit/nsworkspace/didactivateapplicationnotification) menjelaskan notifikasi aplikasi yang diaktifkan.
- **D** · [Apple, Advances in macOS Security](https://developer.apple.com/videos/play/wwdc2019/701/) menjelaskan izin layar, metadata jendela, dan perilaku Core Graphics saat akses ditolak.
- **E** · [Apple, What's new in ScreenCaptureKit](https://developer.apple.com/videos/play/wwdc2023/10136/) menyebut macOS 12.3 sebagai versi awal kerangka tersebut.
- **F** · [Apple, Vision](https://developer.apple.com/documentation/vision/vnrecognizetextrequest/supportedrecognitionlanguages%28for%3Arevision%3A%29) menjelaskan pemeriksaan bahasa OCR sesuai revisi yang tersedia pada perangkat.
- **G** · [Apple, Keychain Services](https://developer.apple.com/documentation/security/keychain-services) menjadi rujukan penyimpanan kunci lokal.
- **H** · [Desain SQLCipher](https://www.zetetic.net/sqlcipher/design/) merupakan rujukan kandidat penyimpanan. Untuk inferensi, v1.1 memakai gateway `api.zrouter.dev`; [llama.cpp](https://github.com/ggml-org/llama.cpp) dicatat sebagai pembanding bila model lokal dipertimbangkan kembali.

Rujukan menggambarkan komponen yang tersedia. Kecocokan versi, integrasi, dan angka kinerja harus dibuktikan melalui pengujian pada Mac acuan. Kunci versi compiler, runtime, model, dan dependensi setelah M0.
