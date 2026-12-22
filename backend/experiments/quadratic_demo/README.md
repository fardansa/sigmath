# Eksperimen video Sigmath

Pratinjau ini menguji alur blueprint, audio per adegan, Manim, dan penggabungan MP4. Flutter dan FastAPI belum diubah.

## Hasil yang tersedia

Buka `output/piper/preview-piper.mp4`. Suara Indonesia berasal dari Piper lokal untuk menguji alur. Kualitas suara Gemini belum diuji. Model pratinjau memakai dataset dengan lisensi CC BY NC SA 4.0, lihat `voices/MODEL_CARD`. Gunakan pratinjau ini untuk evaluasi akademik dan periksa ketentuan lisensi sebelum penggunaan lain.

## Memasukkan kunci Gemini

1. Buka file `.env` di folder ini melalui VS Code.
2. Isi `GEMINI_API_KEY=` dengan kunci Gemini milikmu.
3. Biarkan `GEMINI_TTS_MODEL=gemini-3.8-flash-tts` dan `GEMINI_TTS_VOICE=Kore` untuk percobaan pertama.
4. Jalankan perintah berikut dari folder ini.

```bash
.venv/bin/python render.py --voice gemini
```

Hasil akan ditulis ke `output/gemini/lesson-gemini.mp4`. Setiap render mengirim lima narasi dan satu jawaban kuis ke Gemini TTS. Periksa kuota akun sebelum menjalankan. Kunci tidak perlu dikirim ke chat. Akses model dan kualitas suara perlu diperiksa dengan akunmu.

## Membuat ulang pratinjau lokal

```bash
.venv/bin/python render.py --voice piper
```

Untuk render lebih ringan gunakan `--draft`. Resolusi standar 1280 × 720, 30 fps. Pratinjau lokal menggunakan model `voices/id_ID-news_tts-medium.onnx` beserta konfigurasi di sebelahnya. Model diunduh dari https://huggingface.co/rhasspy/piper-voices/tree/main/id/id_ID/news_tts/medium .

## Alur

`blueprint.json` menyimpan rumus, data matematika dan lima narasi. `render.py` memvalidasi data, membuat audio, mengukur durasi, dan menulis jadwal. `animation.py` membaca jadwal dan menggambar adegan. FFmpeg menggabungkan video, audio dan subtitle. Waktu subtitle dibagi berdasarkan panjang kalimat sehingga masih perlu diperiksa secara visual.

Untuk mengubah materi demo, perbarui blueprint beserta narasi agar sesuai rumus. MVP mendukung y = x² + c, c bulat dari −9 sampai 9.

## Menyiapkan ulang lingkungan

```bash
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
```

Manim memerlukan pustaka Cairo dan Pango. Unduh model Piper dari tautan di atas bila ingin menggunakan pratinjau lokal. File `.env`, lingkungan Python, model suara, dan hasil render dikecualikan dari pelacakan Git di folder ini.
