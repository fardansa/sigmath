# Backend Sigmath

FastAPI menjalankan alur foto atau teks, blueprint yang ditinjau guru, serta render Manim dan suara menjadi MP4. Cakupan MVP tetap y = x² + c, dengan c bilangan bulat −9 sampai 9.

## Menjalankan di Mac

Dari folder utama proyek, jalankan perintah berikut.

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements-dev.txt
cp -n .env.example .env
```

Manim membutuhkan dependensi sistem seperti Cairo dan Pango. Jika instalasi belum berhasil, ikuti panduan instalasi Manim Community untuk macOS. Lingkungan eksperimen yang sudah ada juga dapat dipakai dengan mengaktifkan `experiments/quadratic_demo/.venv` dari folder backend dan memasang requirements di lingkungan tersebut.

Buka `backend/.env` di VS Code. Isi `NETRA_API_KEY` dengan key Netra milikmu. Untuk suara Gemini, isi `GEMINI_API_KEY` dengan key Gemini yang mendukung TTS. Netra tidak dipakai sebagai key Gemini. Jangan unggah file `.env`.

```bash
python -m uvicorn app.main:app --host 127.0.0.1 --port 8000
```

Buka `http://127.0.0.1:8000/health` untuk melihat status. Dokumentasi endpoint tersedia di `http://127.0.0.1:8000/docs`.

Dari terminal kedua di folder utama proyek, jalankan Flutter dengan server nyata.

```bash
flutter run -d chrome --dart-define=SIGMATH_BASE_URL=http://127.0.0.1:8000
```

Untuk Android fisik, jalankan backend dengan alamat dengar jaringan yang sesuai dan gunakan alamat IP Mac yang dapat dijangkau ponsel. `127.0.0.1` pada ponsel menunjuk ke ponsel sendiri. Untuk emulator Android, alamat host biasanya `10.0.2.2`. Pastikan pengaturan jaringan pengembangan aplikasi mengizinkan alamat yang dipakai.

Tanpa `SIGMATH_BASE_URL`, Flutter memakai simulasi. Simulasi tidak membaca foto dengan AI atau menghasilkan MP4.

## Alur dan penyedia

1. Netra membaca satu rumus cetak dari foto. Guru mengonfirmasi kandidatnya.
2. Backend memvalidasi rumus dan menghitung tabel, puncak, serta jawaban dengan Python.
3. Netra menyusun teks lima adegan dalam JSON. Backend memeriksa bentuk dan urutannya. Guru meninjau narasi dan teks layar.
4. Persetujuan mengunci salinan revisi. Pekerja membuat audio, merender template Manim, lalu menggabungkannya dengan subtitle melalui FFmpeg.
5. Flutter membaca status dan mengambil MP4 ketika selesai.

Kontrak endpoint ada di `../docs/Kontrak-API-Sigmath-1.1.md`. Penggantian model Netra yang kompatibel dapat dilakukan melalui `NETRA_MODEL`. Penyedia baru yang berbeda memerlukan adaptor dengan operasi `read_photo` dan `draft` di `app/providers.py`. Prompt, validasi, perhitungan, dan alur render tetap berada di backend.

Jumlah token yang dilaporkan Netra dan karakter masukan TTS Gemini dicatat di SQLite selama 24 jam untuk membantu estimasi penggunaan. Angka ini bukan tagihan aktual.

Validasi struktur tidak menjamin setiap kalimat AI benar. Guru perlu memeriksa isi narasi sebelum menyetujui. Subtitle dibagi menurut panjang kalimat dalam durasi audio tiap adegan, sehingga sinkronisasi kata belum presisi.

## Suara lokal opsional

Untuk pengujian tanpa biaya TTS, pasang `requirements-piper.txt`, atur `TTS_PROVIDER=piper` dan `PIPER_MODEL_PATH` ke lokasi model ONNX beserta konfigurasi yang cocok. Periksa lisensi model sebelum memakai hasilnya. Mode ini tetap memerlukan Netra untuk membuat blueprint baru.

## Pengujian

```bash
cd backend
python -m pytest -q
```

Tes memakai penyedia dan render tiruan untuk memeriksa kontrak tanpa panggilan berbayar. Render nyata terpisah memerlukan Manim, FFmpeg, dan suara. Metadata dan hasil disimpan di `backend/data/` hingga 24 jam sejak pembaruan terakhir. Jalankan satu proses server untuk MVP ini. Pekerjaan aktif yang terputus saat server berhenti ditandai gagal ketika server dimulai lagi.

Kunci dan hasil uji API berbayar belum diverifikasi otomatis. Uji foto, blueprint, serta suara dengan key milikmu sebelum demo.
