# Kontrak host ↔ inti (`kuro_core.wasm`)

Skema **v1**. Kontrak ini yang diuji gate M0 (T01–T10 memakainya lewat host).

## Artefak

- Dibangun CI di `macos-15`: `blood build kuro_core --target wasm32-unknown-unknown --emit cdylib`, `BLOOD_CPU=-mno-simd128`.
- Publikasi: branch `built` (`kuro_core.wasm`, `kuro_core.wasm.sha256`). Diambil host dengan `scripts/fetch_core.sh`.
- **Nol impor.** Modul tidak boleh punya impor WASI/syscall. Host menolak modul yang punya impor.
- Satu thread (`Tasks.width() == 1`): host memanggil berurutan, tidak paralel.

## Ekspor v1

| Ekspor | Tanda tangan | Arti |
| --- | --- | --- |
| `kuro_schema_version` | `() -> u32` | Versi skema; host menolak bila ≠ yang dikenal |
| `kuro_digest` | `([u8]) -> u64` | FNV-1a 64 atas byte permintaan; gerbang determinisme M0 |
| `kuro_decide` | `([u8], mut [u8]) -> u64` | Tulis balasan JSON ke buffer host, kembalikan panjang penuh |
| `blood_alloc` / `blood_free` | disediakan runtime | Host memakai ini untuk buffer sementara |

Pola buffer: **host yang memasok buffer** (seperti `words_tidy`), modul tidak mengembalikan pointer. Bila panjang penuh > kapasitas buffer, host mengalokasikan ulang dan memanggil lagi.

## Permintaan (JSON UTF-8, ≤ 64 KiB)

```json
{
  "schema_version": 1,
  "request_id": "uuid-v4",
  "now_utc": "2027-01-01T02:05:00Z",
  "tz": "Asia/Jakarta",
  "policy_version": 7,
  "kind": "policy_check",
  "payload": {}
}
```

`kind` yang direncanakan: `policy_check`, `session_edge`, `classify_intent`, `build_query`, `rank_evidence`, `validate_action`, `retention_due`. M0 hanya memakai `policy_check`.

## Balasan (JSON UTF-8, ≤ 64 KiB)

```json
{
  "schema_version": 1,
  "request_id": "uuid-v4",
  "decision": "allow",
  "data": {},
  "reasons": [],
  "expires_at": "2027-01-01T02:06:00Z"
}
```

`decision` ∈ `reject` · `allow` · `store_session` · `needs_confirm` · `consume`.

## Aturan host

- Tolak balasan dengan `schema_version` asing, `request_id` tidak cocok, atau `expires_at` sudah lewat.
- Setelah trap: buang instance, muat ulang modul, pencatatan masuk keadaan dijeda (PRD §12).
- Modul gagal dimuat atau gagal menjawab → operasi ditolak; host tidak punya jalur cadangan untuk keputusan.
- Semua kueri basis data berparameter; tidak ada string dari model atau modul yang dirangkai ke SQL.

## Payload yang boleh dikirim ke `api.zrouter.dev` (izin D4)

Hanya ini, tidak lebih:

- pertanyaan pengguna,
- rentang waktu yang dihitung inti,
- **maksimal 8 potongan**, tiap potongan **maksimal 400 karakter** tersaring, berisi `id_lokal`, `waktu`, `label_app`, `teks`.

Tidak pernah: teks dari aplikasi yang dikecualikan, isi arsip di luar potongan terpilih, kunci API, atau data pengguna lain. Tidak ada permintaan saat panel tertutup, layar terkunci, atau **Jeda kirim AI** aktif.
