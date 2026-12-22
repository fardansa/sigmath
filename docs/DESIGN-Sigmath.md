# sigmath — Complete Design & Screens Specification

**Target Platform:** Flutter Android (Mobile Portrait, 390px base viewport)  
**Language:** Indonesian (`id`)  
**Audience:** Indonesian Mathematics Teachers (SMP / SMA)  
**Core Job:** Turn quadratic function problems (`y = x² + c`, integer `c ∈ [−9, 9]`) into narrated educational MP4 videos, with teacher review and script editing before rendering.

---

## 1. Visual Direction & Mathematical Identity

- **Tone:** Warm, modern academic—welcoming, intelligent, and calm.
- **Mathematical Personality:** Subtle Cartesian coordinate grids, smooth parabola curves, plotted points, and a crisp geometric Sigma (`Σ`) app mark.
- **Restraint:** Light warm-cream surfaces dominate; Burgundy (`#8E241C`) is reserved for primary actions and active selections; Amber (`#E9AD42`) is used strictly for small mathematical accents and plotted graph points. No login, payment, student accounts, generic dashboards, or heavy gradients.

---

## 2. Design Tokens (from `DESIGN.md`)

### Colors

| Token | Hex | Usage |
| :--- | :--- | :--- |
| `surface` | `#F8F5EF` | Main warm cream background |
| `surface-card` | `#FFFFFF` | Elevated cards, forms, and value tables |
| `surface-subtle` | `#F1ECE2` | Graph canvas, table header, info banners |
| `navy` / `on-surface` | `#17324D` | Primary text, headings, icons, axes, Sigma logo badge |
| `on-surface-variant` | `#536171` | Supporting text, subtitles, secondary labels |
| `primary` | `#8E241C` | Primary buttons, selected borders, parabola curve |
| `on-primary` | `#FFFFFF` | Text and icons on primary buttons |
| `soft-rose` | `#F8E9E7` | Selected option fills, highlighted vertex row, error containers |
| `amber` | `#E9AD42` | Plotted parabola points and small mathematical accents |
| `outline` | `#DFD8CA` | Subtle 1px card and divider borders |
| `outline-strong` | `#8492A3` | Input field borders and secondary button outlines |
| `success` / `success-container` | `#1E6B43` / `#E6F3EC` | Verified photo, completed steps, save/download confirmations |
| `error` / `error-container` | `#BA1A1A` / `#F8E9E7` | Unreadable photo and video failure states |

### Typography

- **Interface & Headings:** `Plus Jakarta Sans` (Weights: 400, 600, 700)
- **Formulas & Coordinates:** `Red Hat Mono` (Weights: 500, 600, `tabular-nums`)

| Token | Font | Size / Line Height | Weight |
| :--- | :--- | :--- | :--- |
| `headline-lg` | Plus Jakarta Sans | 24px / 32px | 700 |
| `headline-md` | Plus Jakarta Sans | 20px / 28px | 700 |
| `title-md` | Plus Jakarta Sans | 16px / 24px | 600 |
| `body-lg` | Plus Jakarta Sans | 16px / 24px | 400 |
| `body-md` | Plus Jakarta Sans | 14px / 22px | 400 |
| `label-lg` | Plus Jakarta Sans | 15px / 20px | 600 |
| `label-sm` | Plus Jakarta Sans | 12px / 16px | 600 |
| `math-lg` | Red Hat Mono | 20px / 28px | 600 |
| `math-md` | Red Hat Mono | 15px / 22px | 500 |

### Spacing, Shapes & Touch Targets

- **Grid & Margin:** 20px horizontal page margin, 8px base rhythm (`xs: 4px`, `sm: 8px`, `md: 12px`, `lg: 16px`, `xl: 20px`, `2xl: 24px`, `3xl: 32px`).
- **Corner Radii:** `sm: 8px`, `DEFAULT: 12px` (buttons, inputs), `md: 16px` (interactive cards, accordions), `lg: 20px` (feature cards), `full: 9999px` (icon buttons, pills).
- **Accessibility:** Minimum `48px` height on all interactive buttons, inputs, and tap targets.

---

## 3. Reusable Component Kit (`components/`)

- **Button (`components/button.html`):** `button-primary` (Burgundy fill), `button-secondary` (Navy outline), `button-icon` (48×48 circular back button), `button-with-icon` (leading Material Symbols Outlined icon).
- **Card (`components/card.html`):** `card-elevated`, `card-action`, `card-interactive` (selectable with Soft Rose fill + 2px Burgundy border).
- **Input Field (`components/input-field.html`):** `input-field-text`, `input-field-error`, `input-field-icon`.
- **Accordion (`components/accordion.html`):** `accordion-single`, `accordion-group` (expandable `<details>` cards for the 5 explanation steps).
- **Table (`components/table.html`):** `table-standard` (read-only coordinate value table with highlighted vertex row).

---

## 4. Connected Screen Specifications (6 Screens)

### Screen 1: Beranda (`screens/beranda/Beranda.html`)
- **Header:** Navy square badge with crisp geometric Sigma (`Σ`) symbol + wordmark **"sigmath"** + subtitle **"Asisten Video Pembelajaran Matematika"**.
- **Welcome Card:**
  - Coordinate grid illustration with Navy axes, Burgundy upward parabola, Amber plotted points, and an understated geometric character motif in the top-right corner.
  - Headline: **"Siapkan video matematika dengan lebih mudah"**
  - Description: Explains that teachers can upload a photo or type a formula, then review and edit the explanation before generating an MP4 video.
  - Primary CTA: **"Buat Video"** → navigates to `Masukkan Soal`.
- **Available Material Section ("Materi Tersedia"):**
  - Interactive card: **"Grafik Fungsi Kuadrat"** with supporting label **"Pengayaan dan transisi"** → navigates to `Masukkan Soal` (`mode=contoh`).

### Screen 2: Masukkan Soal (`screens/masukkan-soal/MasukkanSoal.html`)
- **Header:** Back button (`Beranda`) + **"Masukkan Soal"** + **"Langkah 1 dari 3 • Grafik Fungsi Kuadrat"**.
- **Three Input Options (Selectable Cards):**
  1. **"Unggah Foto"** *(default)* — Shows photo preview (`printed_math_problem.jpg`) + **"Kamera"** and **"Galeri"** action buttons.
  2. **"Ketik Soal"** — Formula input field (`y = x² − 4` example), quick math symbol chips (`x²`, `−`, `+`), and live validation.
  3. **"Gunakan Contoh"** — Ready-to-use examples (`y = x² − 4`, `y = x² + 2`, `y = x² − 9`).
- **Scope Note:** *"Versi saat ini mendukung bentuk y = x² + c, di mana c adalah bilangan bulat dari −9 sampai 9."*
- **Sticky Footer:** Primary button **"Lanjut"** (disabled when typed formula is invalid) → navigates to `Periksa Soal`.

### Screen 3: Periksa Soal (`screens/periksa-soal/PeriksaSoal.html`)
- **Header:** Back button (`Masukkan Soal`) + **"Periksa Soal"** + **"Langkah 2 dari 3 • Verifikasi Rumus"** + prototype toggle **"Uji Gagal Baca"**.
- **Normal State:**
  - Heading: **"Periksa Hasil Pembacaan"**
  - Instruction: **"Pastikan rumus sesuai dengan soal sebelum melanjutkan."**
  - Uploaded photo card (when source is photo) + editable formula input field (`y = x² − 4`).
  - Sticky Footer: **"Kembali"** (`Masukkan Soal`) and primary **"Konfirmasi Soal"** → navigates to `Tinjau Penjelasan`.
- **Error State (Unreadable Photo):**
  - Calm Soft Rose / Error-bordered card explaining the photo is blurry/unclear, with **"Unggah Ulang"** and **"Ketik Soal"** actions.

### Screen 4: Tinjau Penjelasan (`screens/tinjau-penjelasan/TinjauPenjelasan.html`)
- **Header:** Back button (`Periksa Soal`) + **"Tinjau Penjelasan"** + **"Langkah 3 dari 3 • Rancangan Video"**.
- **Learning Objective & Formula Badge:** Displays `y = x² − 4` and lesson objective.
- **Accurate Parabola Preview:** SVG coordinate grid (`x ∈ [−4, 4]`, `y ∈ [−5, 5]`), Navy axes, Burgundy parabola opening upward with vertex `(0, −4)`, and Amber points at `(−2, 0)`, `(−1, −3)`, `(0, −4)`, `(1, −3)`, `(2, 0)`.
- **Read-Only Value Table:** Columns `x`, `y = x² − 4`, `Titik (x, y)` with `x = −2, −1, 0, 1, 2` and `y = 0, −3, −4, −3, 0` (vertex row highlighted in Soft Rose).
- **Five Expandable Explanation Cards:**
  1. **Substitusi nilai x**
  2. **Menyusun tabel**
  3. **Menempatkan titik**
  4. **Menggambar kurva**
  5. **Pertanyaan jeda** — Displays *"Jika x = 3, di mana titiknya?"* with answer **(3, 5)** after the pause.
  - Each card has editable **Teks di Layar** and **Narasi Suara**, while mathematical values remain locked/read-only.
- **Sticky Footer:** Primary **"Setujui dan Buat Video"** (`Membuat Video`) and secondary **"Simpan Perubahan"** (shows confirmation banner).

### Screen 5: Membuat Video (`screens/membuat-video/MembuatVideo.html`)
- **Header:** Back button (`Tinjau Penjelasan`) + **"Membuat Video"** + prototype toggle **"Uji Gagal"**.
- **Processing State:**
  - Calm animated coordinate illustration (gentle opacity/scale pulse on plotted points, no invented progress percentages).
  - Real status list: **"Dalam Antrean"**, **"Menyiapkan Visual"**, **"Membuat Narasi"**, **"Menggabungkan Video"**.
  - Action: **"Lihat Hasil Video"** → navigates to `Video Siap`.
- **Failure State:**
  - Clear failure message with **"Coba Lagi"** and **"Kembali ke Penjelasan"** (`Tinjau Penjelasan`).

### Screen 6: Video Siap (`screens/video-siap/VideoSiap.html`)
- **Header:** Back button (`Tinjau Penjelasan`) + **"Video Siap"** + subtle check-circle badge.
- **16:9 Landscape Video Player:** Embedded inside portrait mobile layout with play/pause toggle, time indicator, and animated parabola preview frame.
- **Metadata & Sample Notice:** Video title (*"Grafik Fungsi Kuadrat: y = x² − 4"*), formula, and clear notice **"Video sampel, bukan hasil blueprint ini"**.
- **Sticky Footer:** Primary **"Unduh MP4"** (shows download confirmation toast) and secondary **"Buat Video Baru"** (`Beranda`).

---

## 5. Navigation & State Flow

```text
Beranda ──(Buat Video / Materi Tersedia)──▶ Masukkan Soal
                                                  │
                                              (Lanjut)
                                                  ▼
Tinjau Penjelasan ◀──(Konfirmasi Soal)── Periksa Soal
       │                                     │ (Error: Uji Gagal Baca)
       │                                     ▼
       │                              Unggah Ulang / Ketik Soal
       ▼ (Setujui dan Buat Video)
Membuat Video ──(Lihat Hasil Video)──▶ Video Siap
       │                                     │
       ▼ (Error: Uji Gagal)                  ▼ (Buat Video Baru)
Coba Lagi / Kembali ke Penjelasan         Beranda
```

Entered formula and input mode are preserved in `sessionStorage` (`sigmath_state`) across screens so teachers can navigate back without losing their work.
