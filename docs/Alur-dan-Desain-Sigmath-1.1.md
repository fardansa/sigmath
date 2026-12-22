# Alur dan Desain Sigmath

Versi 1.1 · Acuan Flutter Android

## Identitas visual

Gunakan spesifikasi desain terbaru sebagai rujukan visual. Latar `#F8F5EF`, kartu `#FFFFFF`, permukaan grafik `#F1ECE2`, navy `#17324D`, teks pendukung `#536171`, marun `#8E241C`, sorotan `#F8E9E7`, dan amber `#E9AD42`. Gunakan `#DFD8CA` untuk batas halus dan `#8492A3` untuk batas input. Warna berhasil `#1E6B43` dengan latar `#E6F3EC`. Warna gagal `#BA1A1A` dengan latar `#F8E9E7`.

Gunakan Plus Jakarta Sans untuk antarmuka dan Red Hat Mono untuk rumus bila tersedia. Margin horizontal 20 dp, jarak dasar 8 dp, area sentuh minimal 48 dp. Gunakan ikon Sigma dan ilustrasi parabola secara ringan. Dukung pembesaran teks serta area aman perangkat.

## Alur enam layar

| Layar | Isi dan aksi |
|---|---|
| Beranda | Identitas sigmath, kartu grafik fungsi kuadrat untuk pengayaan dan transisi, tombol Buat Video. |
| Masukkan Soal | Pilihan Unggah Foto, Ketik Soal, Gunakan Contoh. Kamera atau galeri menyediakan pratinjau. Tampilkan batas JPG/PNG 5 MB dan pola `y = x² + c`, c dari −9 sampai 9. Contoh memakai c = −4, 2, atau −9. |
| Periksa Soal | Tampilkan foto sumber jika ada, rumus yang dapat diedit, Kembali dan Konfirmasi Soal. Jika foto tidak terbaca, tampilkan Unggah Ulang dan Ketik Soal. |
| Tinjau Penjelasan | Tujuan, rumus, tabel dan grafik dari data server. Lima kartu membuka editor narasi dan teks layar. Simpan Perubahan menyimpan revisi. Setujui dan Buat Video menyimpan suntingan lalu mengajukan revisi terbaru. |
| Membuat Video | Tampilkan status aktual dari server. Jika gagal, tampilkan Coba Lagi dan Kembali ke Penjelasan. |
| Video Siap | Pemutar 16:9, judul berdasarkan rumus aktif, Unduh MP4, dan Buat Video Baru. Hanya tampilkan hasil pekerjaan yang selesai. |

Grafik memakai `math.points`, `math.vertex`, dan `math.c` dari API. Sesuaikan rentang sumbu agar titik dan puncak terlihat untuk seluruh c. Kurva merupakan parabola halus. Jawaban jeda berasal dari `math.quiz.answer` dan muncul setelah tiga detik pada video.

Lima kartu memakai urutan `substitute`, `table`, `plot`, `curve`, dan `quiz`. Tabel, rumus dan koordinat hanya dibaca. Simpan input serta suntingan selama sesi Flutter. Saat rumus berubah, minta konfirmasi jika ada suntingan yang belum disimpan, lalu buat blueprint baru.

Tombol uji gagal pada prototipe HTML digunakan untuk simulasi pengembangan. Antarmuka pengguna menampilkan kegagalan aktual. Video cadangan harus diberi label “Video sampel, bukan hasil blueprint ini” dan terpisah dari hasil pekerjaan aktif.
