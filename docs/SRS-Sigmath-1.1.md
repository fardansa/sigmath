# SRS Sigmath

Versi 1.1 · Spesifikasi MVP Flutter Android dan FastAPI

## 1. Tujuan dan pengguna

Sigmath membantu guru matematika menyiapkan video penjelasan visual grafik fungsi kuadrat dalam bahasa Indonesia. Guru memasukkan soal, mengonfirmasi rumus, meninjau dan mengedit penjelasan, lalu menyetujui pembuatan video. Hasil berupa MP4 yang dapat diputar di ponsel atau dipindahkan ke laptop untuk proyektor.

Pengguna utama adalah guru matematika SMP yang memakai materi ini untuk pengayaan atau transisi. Siswa menerima manfaat melalui video. Integrasi capaian kurikulum per fase belum tersedia. Penghematan waktu dan peningkatan pemahaman masih perlu diuji bersama guru dan siswa.

## 2. Lingkup MVP

- Flutter Android dengan antarmuka potret berbahasa Indonesia. FastAPI berjalan terpisah dan dapat diakses dari perangkat melalui jaringan yang tersedia.
- Materi terbatas pada `y = x² + c`, dengan c bilangan bulat −9 sampai 9. Bentuk `y = x²` berarti c = 0. Masukan `x² − 4` dinormalisasi menjadi `y = x² − 4`.
- Input berupa foto rumus cetak JPG/PNG maksimal 5 MB, teks maksimal 100 karakter, atau contoh bawaan. Foto berasal dari kamera atau galeri dan berisi satu rumus yang jelas.
- Tulisan tangan, soal cerita, diagram, PDF, dan fungsi di luar pola belum didukung.
- Guru dapat mengedit narasi dan teks layar pada lima adegan. Rumus, tabel, koordinat, dan jawaban jeda hanya dibaca. Perubahan rumus memerlukan blueprint baru.
- Video MP4 landscape 16:9, 1280 × 720, dengan narasi bahasa Indonesia dan subtitle tertanam. Aplikasi menyediakan pemutar dan unduhan ke perangkat.

MVP tidak mencakup akun, pengelolaan siswa, pembayaran, materi lain, grafik interaktif, atau kode Manim bebas dari model.

## 3. Alur dan layar

| Layar | Perilaku utama |
|---|---|
| Beranda | Menampilkan identitas sigmath, materi tersedia, dan tombol Buat Video. Kartu materi membuka input dengan contoh bawaan. |
| Masukkan Soal | Memilih Unggah Foto, Ketik Soal, atau Gunakan Contoh. Menampilkan pratinjau foto dan batas input. |
| Periksa Soal | Menampilkan foto jika ada dan rumus yang dapat dikoreksi. Konfirmasi membuat blueprint. Foto gagal baca menawarkan Unggah Ulang atau Ketik Soal. |
| Tinjau Penjelasan | Menampilkan tujuan, rumus, tabel, grafik, serta lima kartu adegan. Guru mengedit narasi dan teks layar, menyimpan revisi, lalu menyetujui. |
| Membuat Video | Menampilkan status antre atau proses aktual. Ketika gagal, guru dapat mencoba lagi atau kembali ke penjelasan. |
| Video Siap | Memutar hasil pekerjaan yang selesai dan mengunduh MP4. Buat Video Baru membuka alur baru. |

Navigasi kembali mempertahankan input dan suntingan selama sesi aplikasi. Saat rumus berubah, blueprint lama tidak lagi digunakan. Jika terdapat suntingan yang belum disimpan, beri kesempatan membatalkan perubahan rumus. Pengajuan video menggunakan revisi terakhir yang disetujui.

## 4. Kebutuhan fungsional

| ID | Kebutuhan |
|---|---|
| FR-01 | Menampilkan beranda, materi tersedia, dan tombol mulai. |
| FR-02 | Menerima foto kamera/galeri, teks, dan contoh bawaan. Menolak berkas di luar format atau ukuran yang ditentukan. |
| FR-03 | Membaca foto melalui Gemini dan menampilkan kandidat rumus untuk dikonfirmasi. Jika pembacaan gagal, menyediakan jalur unggah ulang atau teks. |
| FR-04 | Memvalidasi rumus yang dikonfirmasi. Rumus di luar pola atau rentang tidak diteruskan ke blueprint. |
| FR-05 | Menghitung tabel, koordinat, puncak, sumbu simetri, dan jawaban jeda secara deterministik. |
| FR-06 | Meminta Gemini menyusun narasi dan teks layar terstruktur dalam bahasa Indonesia untuk lima adegan. |
| FR-07 | Menampilkan grafik dan tabel dari data hitung serta menyediakan editor narasi dan teks layar per adegan. |
| FR-08 | Menyimpan revisi blueprint. Persetujuan mengacu pada revisi terbaru. Perubahan sesudah persetujuan memerlukan revisi dan persetujuan baru. |
| FR-09 | Merender template Manim dari data terstruktur, membuat audio TTS, serta menggabungkan visual, audio, dan subtitle menjadi MP4 dengan FFmpeg. |
| FR-10 | Menampilkan status pekerjaan dari server. Mencegah hasil gagal atau belum selesai ditampilkan sebagai video siap. |
| FR-11 | Memutar dan mengunduh MP4 yang selesai. Jika unduhan gagal, menyediakan percobaan ulang. |
| FR-12 | Mempertahankan input dan suntingan saat navigasi kembali. Memungkinkan status pekerjaan dibaca lagi selama ID belum kedaluwarsa. |

## 5. Aturan matematika dan adegan

Untuk `y = x² + c`, gunakan x = −2, −1, 0, 1, 2. Nilai y adalah `x*x + c`. Puncak berada di `(0, c)`, sumbu simetri `x = 0`, dan kurva terbuka ke atas. Pertanyaan memakai x = 3 dengan jawaban `(3, 9 + c)`.

Untuk c = −4, nilai y adalah 0, −3, −4, −3, 0 dan jawaban jeda `(3, 5)`. Untuk c = 3, nilai y adalah 7, 4, 3, 4, 7 dan jawaban `(3, 12)`.

Lima adegan berurutan mencakup substitusi, penyusunan tabel, penempatan titik, kurva parabola, dan pertanyaan jeda. Jawaban muncul setelah jeda tiga detik. Grafik memakai rentang sumbu yang mencakup titik dan puncak untuk setiap c yang didukung. Jangan menghubungkan titik dengan segmen garis lurus sebagai kurva.

Tabel, grafik, dan jawaban berasal dari perhitungan yang sama. Narasi bebas tetap perlu diperiksa guru karena ketepatan bahasa dan pedagogi belum dijamin oleh perhitungan.

## 6. Arsitektur

| Komponen | Tanggung jawab |
|---|---|
| Flutter | Enam layar, input, konfirmasi, editor, pratinjau grafik, status, pemutar, dan unduhan. |
| FastAPI | Validasi, pembacaan foto, blueprint, revisi, pekerjaan render, status, dan berkas. |
| Penyedia AI | Netra membaca foto dan menyusun narasi serta teks layar dalam struktur yang ditentukan. Penyedia dapat diganti melalui adaptor backend. Kunci API berada pada server. |
| Python atau SymPy | Menghitung data matematika dari pola yang didukung. |
| Manim | Merender template adegan menggunakan data matematika. |
| TTS dan FFmpeg | Membuat audio bahasa Indonesia dan menggabungkan video, audio, serta subtitle. |
| SQLite dan berkas sementara | Menyimpan metadata blueprint dan pekerjaan, serta MP4 selama 24 jam. |

Gunakan satu pekerja render untuk MVP lokal. Simpan salinan revisi yang disetujui saat pekerjaan dibuat. Jika server berhenti, pekerjaan yang sedang berjalan ditandai gagal saat server kembali aktif. Hasil ditandai selesai setelah MP4 tersedia dan dapat dibaca.

Foto diproses untuk pembacaan lalu berkas sementara dihapus. Guru diminta menghindari data pribadi siswa. Pemrosesan melalui penyedia AI mengikuti ketentuan layanan penyedia. TTS menggunakan Gemini secara default. Piper dapat dipilih secara eksplisit untuk uji lokal dengan model yang sesuai lisensinya. Tidak ada pergantian penyedia otomatis.

## 7. Desain dan perilaku antarmuka

Ikuti spesifikasi desain Sigmath dengan latar krem `#F8F5EF`, kartu putih, navy `#17324D`, marun `#8E241C`, dan amber `#E9AD42` untuk aksen kecil. Teks utama memakai Plus Jakarta Sans dan rumus memakai Red Hat Mono bila tersedia. Gunakan area sentuh minimal 48 dp dan dukung pembesaran teks.

Tombol uji gagal pada prototipe HTML hanya untuk simulasi pengembangan. Aplikasi menampilkan kegagalan dari respons nyata. Tombol melihat hasil tersedia setelah status selesai. Video cadangan diberi label “Video sampel, bukan hasil blueprint ini” dan ditampilkan terpisah dari hasil pekerjaan aktif.

## 8. Kebutuhan nonfungsional

- Target konfirmasi soal sampai blueprint siap di bawah 30 detik pada jaringan pengembangan yang memadai. Target perlu diukur saat implementasi.
- Render berjalan terpisah dari permintaan awal. Tampilkan tahap yang dilaporkan server tanpa persentase perkiraan.
- Antarmuka tetap terbaca dengan pembesaran teks sistem. Pesan kegagalan menyebut tindakan pemulihan.
- Durasi adegan mengikuti audio yang disetujui. Subtitle diselaraskan dengan audio tiap adegan. Perubahan narasi memicu pembuatan audio dan subtitle baru.
- Biaya panggilan AI dan TTS dicatat untuk memperkirakan biaya per video.

## 9. Kriteria penerimaan

1. Foto cetak yang jelas dapat dibaca dan dikoreksi sebelum konfirmasi. Foto tidak terbaca menawarkan jalur pemulihan.
2. Teks dan contoh untuk c = −4, 0, dan 3 menghasilkan tabel, grafik, puncak, serta jawaban jeda yang sesuai.
3. `y = 2x² + 1`, `y = x² + x`, dan c di luar rentang ditolak dengan pesan yang jelas.
4. Guru dapat menyimpan perubahan narasi dan teks layar. Render hanya dimulai setelah revisi disetujui.
5. Audio dan subtitle mengikuti revisi yang disetujui. MP4 selesai dapat diputar dan diunduh di Android dalam 16:9, 1280 × 720.
6. Kegagalan AI, render, atau unduhan menampilkan pilihan pemulihan. Sampel cadangan diberi label dan tidak diklaim sebagai hasil aktif.

## 10. Evaluasi dan risiko

Lakukan sesi dengan 1–3 guru jika memungkinkan. Catat waktu persiapan untuk tugas yang sama, koreksi pada blueprint, dan kesediaan memakai video. Laporkan jumlah peserta serta keterbatasan hasil.

Risiko utama meliputi salah baca foto, narasi yang perlu dikoreksi, waktu render, biaya API, dan koneksi perangkat. Gunakan konfirmasi guru, status pekerjaan, percobaan ulang, serta sampel berlabel untuk demonstrasi. Hasil studi siswa saja belum memvalidasi kebutuhan guru.

## 11. Acuan pendamping

Gunakan `Kontrak-API-Sigmath-1.1.md` untuk format komunikasi dan `Alur-dan-Desain-Sigmath-1.1.md` untuk perilaku layar. Dokumen ini memperbarui versi 1.0 agar selaras dengan spesifikasi desain terbaru.


## 10. Pratinjau dan sinkronisasi narasi

Teks narasi hasil suntingan menjadi sumber untuk subtitle dan konversi teks suara. Guru dapat meminta pratinjau teks suara per adegan. Perubahan narasi membatalkan pratinjau sebelumnya. Koordinat bilangan bulat diperiksa terhadap fungsi yang dipilih sebelum revisi disimpan dan saat render. Jawaban kuis dihitung dari data matematika yang sama dengan grafik.

Pratinjau menampilkan teks yang dikirim ke TTS. Pelafalan aktual tetap bergantung pada model suara. Visual memakai template per adegan, sehingga kesesuaian makna narasi bebas dan visual perlu ditinjau guru.


## 11. Penyelarasan adegan

Guru dapat memilih nilai substitusi −2, −1, 0, 1, atau 2. Pilihan mengubah contoh visual dan narasi substitusi setelah guru mengonfirmasi penggantian. Guru tetap dapat menyunting narasi. Nilai kuis tetap x = 3 dan jawaban dihitung dari fungsi. Setelah jeda, visual dan suara menjelaskan perhitungan sebelum koordinat ditampilkan.

Bidang grafik memiliki label sumbu dan ruang di bawahnya untuk subtitle. Kemunculan elemen mengikuti bagian durasi adegan. Sinkronisasi per kata belum tersedia. Validasi mengenali koordinat, penyebutan nilai x tertentu, dan istilah sumbu yang ambigu. Makna seluruh kalimat bebas tetap perlu diperiksa guru.
