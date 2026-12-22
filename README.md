# sigmath

Aplikasi Flutter dan FastAPI untuk membantu guru menyiapkan video penjelasan grafik fungsi kuadrat. MVP mendukung y = x² + c dengan c bilangan bulat −9 sampai 9.

## Mulai

1. Ikuti [panduan backend](backend/README.md) untuk memasang dependensi dan mengisi kunci API sendiri di `backend/.env`.
2. Jalankan server FastAPI dari folder `backend`.
3. Dari folder utama, jalankan Flutter.

```bash
flutter pub get
flutter run -d chrome --dart-define=SIGMATH_BASE_URL=http://127.0.0.1:8000
```

Untuk Android, gunakan alamat server yang dapat dijangkau perangkat. Tanpa `SIGMATH_BASE_URL`, aplikasi memakai simulasi. Simulasi belum menghasilkan MP4 dan tidak membaca foto dengan AI.

## Alur

Beranda → Masukkan Soal → Periksa Soal → Tinjau Penjelasan → Membuat Video → Video Siap.

Guru mengonfirmasi rumus, meninjau narasi, lalu menyetujui revisi. Backend menghitung grafik, tabel, puncak, dan jawaban. Hasil render berupa MP4 16:9 dengan narasi dan subtitle.

## Dokumen dan kode

- [SRS](docs/SRS-Sigmath-1.1.md)
- [Kontrak API](docs/Kontrak-API-Sigmath-1.1.md)
- [Desain](docs/DESIGN-Sigmath.md)
- `lib/screens/` untuk layar Flutter
- `lib/services/` untuk sesi, simulasi, dan klien HTTP
- `backend/app/` untuk API, validasi, penyimpanan, dan render

## Pemeriksaan

```bash
flutter analyze
flutter test
```

Untuk pengujian backend, lihat panduan backend. Pengujian perangkat dan layanan AI berbayar tetap perlu dilakukan dengan konfigurasi milikmu.
