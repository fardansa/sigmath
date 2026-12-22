# Kontrak API Sigmath

Versi 1.1 · Flutter Android dan FastAPI

## 1. Konvensi

Semua jalur menggunakan prefiks `/v1`. URL dasar diatur per lingkungan pengembangan. ID dibuat server dan diperlakukan sebagai string. JSON memakai UTF-8. Foto dikirim sebagai `multipart/form-data`. Kunci penyedia AI dan konfigurasi TTS berada di server.

Kesalahan HTTP memakai bentuk yang konsisten.

```json
{
  "error": {
    "code": "UNSUPPORTED_FORMULA",
    "message": "Gunakan y = x² + c dengan c bilangan bulat −9 sampai 9."
  }
}
```

| HTTP | Kode | Makna |
|---|---|---|
| 413 | `FILE_TOO_LARGE` | Foto melebihi 5 MB. |
| 415 | `UNSUPPORTED_FILE` | Berkas bukan JPG/PNG. |
| 422 | `INVALID_INPUT` | Format permintaan atau isian tidak valid. |
| 422 | `IMAGE_UNREADABLE` | Rumus pada foto tidak dapat dibaca. |
| 422 | `UNSUPPORTED_FORMULA` | Rumus di luar pola atau rentang MVP. |
| 404 | `NOT_FOUND` | ID tidak ditemukan atau sudah kedaluwarsa. |
| 409 | `REVISION_CONFLICT` | Revisi yang dikirim sudah berubah. |
| 409 | `VIDEO_NOT_READY` | MP4 belum tersedia. |
| 503 | `SERVICE_UNAVAILABLE` | Layanan AI atau pemrosesan tidak tersedia. |

Pesan ditampilkan dalam bahasa Indonesia. Flutter mempertahankan input dan suntingan jika permintaan gagal. Kegagalan jaringan tanpa respons HTTP ditangani di Flutter dengan pilihan mencoba lagi.

## 2. Baca foto

`POST /v1/soal/baca-foto` menerima field multipart `file` berupa JPG/PNG maksimal 5 MB. Foto berisi satu rumus cetak. Server menghapus berkas sementara setelah pembacaan. Flutter menyimpan pratinjau lokal selama sesi.

Respons 200 memberi kandidat untuk diperiksa guru.

```json
{
  "formula_candidate": "y = x^2 - 4",
  "requires_confirmation": true
}
```

Jika tidak terbaca, respons 422 memakai `IMAGE_UNREADABLE`. Guru dapat mengunggah ulang atau mengetik rumus. Kandidat yang terbaca tetapi di luar cakupan tetap dapat ditampilkan untuk koreksi. Validasi final dilakukan saat membuat blueprint.

## 3. Buat blueprint

`POST /v1/blueprints` menerima rumus yang sudah dikonfirmasi guru untuk input foto, teks, dan contoh.

```json
{
  "formula": "y = x^2 - 4"
}
```

Panjang rumus maksimal 100 karakter. Server menerima bentuk yang setara dengan `y = x² + c`, c bilangan bulat −9 sampai 9. Masukan `x²` dinormalisasi menjadi `y = x^2`. Masukan `y = 2x² + 1` ditolak dengan 422.

Respons 201 berisi blueprint lengkap. Nilai matematika dihitung server. AI menyusun narasi dan teks layar untuk lima adegan dalam urutan tetap.

```json
{
  "id": "bp_001",
  "revision": 1,
  "formula": "y = x^2 - 4",
  "objective": "Mengubah tabel nilai menjadi sketsa grafik fungsi kuadrat",
  "math": {
    "c": -4,
    "example_x": 1,
    "points": [[-2, 0], [-1, -3], [0, -4], [1, -3], [2, 0]],
    "vertex": [0, -4],
    "symmetry_x": 0,
    "quiz": {"x": 3, "answer": [3, 5]}
  },
  "scenes": [
    {"id": "substitute", "narration": "Masukkan nilai x ke dalam fungsi.", "screen_text": "Substitusi nilai x"},
    {"id": "table", "narration": "Susun hasil ke dalam tabel.", "screen_text": "Tabel nilai"},
    {"id": "plot", "narration": "Letakkan setiap pasangan pada bidang koordinat.", "screen_text": "Menempatkan titik"},
    {"id": "curve", "narration": "Gambar kurva halus melalui titik tersebut.", "screen_text": "Kurva parabola"},
    {"id": "quiz", "narration": "Jika x sama dengan tiga, di mana titiknya?", "screen_text": "Jika x = 3, di mana titiknya?"}
  ]
}
```

Jawaban jeda dihitung sebagai `(3, 9 + c)` dan tampil tiga detik setelah pertanyaan pada video. Grafik dihitung dari rumus dan data `math`. Jika layanan AI gagal, respons 503 dan rumus tetap tersedia di Flutter.

## 4. Simpan revisi

`PUT /v1/blueprints/{id}` menerima revisi saat ini dan kelima adegan dalam urutan yang sama. Contoh berikut menunjukkan bentuk permintaan lengkap.

```json
{
  "revision": 1,
  "scenes": [
    {"id": "substitute", "narration": "Masukkan nilai x satu per satu.", "screen_text": "Substitusi nilai x"},
    {"id": "table", "narration": "Susun hasil ke dalam tabel.", "screen_text": "Tabel nilai"},
    {"id": "plot", "narration": "Letakkan setiap pasangan pada bidang koordinat.", "screen_text": "Menempatkan titik"},
    {"id": "curve", "narration": "Gambar kurva halus melalui titik tersebut.", "screen_text": "Kurva parabola"},
    {"id": "quiz", "narration": "Jika x sama dengan tiga, di mana titiknya?", "screen_text": "Jika x = 3, di mana titiknya?"}
  ]
}
```

Narasi maksimal 300 karakter dan teks layar maksimal 60 karakter per adegan. Keduanya wajib diisi. Respons 200 berisi blueprint lengkap dengan revisi bertambah satu. Rumus dan data matematika hanya dibaca. Revisi yang sudah berubah menghasilkan 409. Flutter mempertahankan suntingan lokal untuk ditinjau sebelum pengguna mencoba lagi.

Perubahan rumus membuat blueprint baru melalui `POST /v1/blueprints`.

## 5. Setujui dan buat video

`POST /v1/videos` dipanggil setelah guru menekan Setujui dan Buat Video. Simpan dahulu suntingan lokal melalui `PUT` jika ada, lalu kirim revisi terbaru.

```json
{
  "blueprint_id": "bp_001",
  "revision": 2,
  "approved": true
}
```

Respons 202 untuk pekerjaan baru memakai bentuk berikut.

```json
{
  "id": "vid_001",
  "blueprint_id": "bp_001",
  "revision": 2,
  "status": "queued",
  "stage": null,
  "download_url": null,
  "error": null
}
```

Server menyimpan salinan revisi yang disetujui. Revisi yang tidak terbaru menghasilkan 409. Jika pekerjaan untuk revisi tersebut sudah antre, berjalan, atau selesai, server mengembalikan pekerjaan yang sama dengan HTTP 200. Jika pekerjaan sebelumnya gagal, pengiriman ulang membuat pekerjaan baru dengan HTTP 202.

## 6. Status dan unduhan

`GET /v1/videos/{id}` mengembalikan bentuk pekerjaan yang sama dengan HTTP 200.

- `status` berisi `queued`, `processing`, `completed`, atau `failed`.
- `stage` berisi `visual`, `audio`, `assemble`, atau null. Tahap dilaporkan saat benar-benar dimulai.
- `download_url` null sampai selesai, lalu berisi jalur relatif MP4.
- `error` null kecuali saat gagal, ketika nilainya berupa objek `code` dan `message`.

Contoh pekerjaan selesai

```json
{
  "id": "vid_001",
  "blueprint_id": "bp_001",
  "revision": 2,
  "status": "completed",
  "stage": null,
  "download_url": "/v1/videos/vid_001/download",
  "error": null
}
```

Flutter dapat membaca status setiap 3 detik saat layar proses terbuka. Hentikan pembacaan ketika selesai atau gagal. Setelah aplikasi kembali dari latar belakang, baca status lagi menggunakan ID yang masih tersedia. Tampilkan tombol Lihat Hasil Video hanya untuk `completed`.

`GET /v1/videos/{id}/download` mengembalikan `video/mp4` hanya untuk pekerjaan selesai. Pekerjaan yang belum selesai menghasilkan 409. Flutter menggabungkan URL relatif dengan URL dasar server dan menyimpan berkas ke perangkat. Jika unduhan gagal, tawarkan unduh ulang.

Blueprint, metadata pekerjaan, dan MP4 disimpan maksimal 24 jam. Setelah kedaluwarsa, ID menghasilkan 404. Video sampel cadangan berada terpisah dari API pekerjaan dan harus diberi label “Video sampel, bukan hasil blueprint ini”.

## 7. Integrasi Flutter

Layanan simulasi dan layanan HTTP memakai model data yang sama. Gunakan `math.points`, `math.vertex`, dan `math.c` untuk grafik pratinjau. Gunakan `scenes` untuk editor. Format contoh hanya untuk simulasi dan harus menghitung nilai sesuai rumus aktif.

Urutan panggilan untuk foto dimulai dari baca foto, konfirmasi guru, buat blueprint, simpan revisi bila berubah, setujui video, baca status, lalu unduh. Input teks dan contoh melewati langkah baca foto. Perubahan rumus membatalkan penggunaan blueprint lama.


## Pratinjau teks suara

`POST /v1/narasi/pratinjau` menerima `formula` dan `narration` dari editor, lalu mengembalikan `speech_text`. Pratinjau tidak memanggil model AI atau menghasilkan audio. Konversi yang sama digunakan saat render.

Koordinat bilangan bulat dalam tanda kurung diperiksa terhadap grafik. Contohnya, untuk y = x² − 4, (0, −4) diterima dan (0, 4) menghasilkan HTTP 422 dengan kode `INVALID_NARRATION`. Notasi yang belum didukung juga menghasilkan 422. Narasi bebas tetap perlu diperiksa guru karena validasi tidak memahami seluruh makna kalimat.


## Contoh substitusi dan penjelasan kuis

`POST /v1/substitusi/contoh` menerima `formula` dan `x` bilangan bulat dari −2 sampai 2. Respons berisi `narration` dan `y` hasil perhitungan. Endpoint ini tidak memanggil AI.

Permintaan revisi dapat menyertakan `example_x`. Jika tidak dikirim, server mempertahankan pilihan terakhir. Flutter mengirim pilihan terbaru bersama kelima adegan. Mengubah pilihan di editor mengganti judul dan narasi substitusi setelah konfirmasi guru. Render memakai nilai yang sama.

Pratinjau narasi dapat menerima `scene_id` dan `example_x` untuk memeriksa penyebutan nilai x pada adegan substitusi dan kuis. Kuis memakai x = 3. Setelah jeda tiga detik, video menunjukkan perhitungan dan kemudian koordinat jawaban. Subtitle dibagi menjadi blok pendek dengan waktu perkiraan berdasarkan durasi audio.
