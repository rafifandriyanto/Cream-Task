# CreamTask

Catat rencanamu pakai bahasa sehari-hari, biar CreamTask yang mengurus sisanya.

CreamTask adalah to-do list offline-first untuk Android. Kamu cukup menulis hal
yang mau dikerjakan seperti ngobrol — misalnya *"Kontrol dokter besok jam 3 sore
#Kesehatan"* — lalu CreamTask membaca tanggal, jam, prioritas, kategori, dan
pengingatnya untuk kamu. Semua tersimpan di HP, jadi aplikasi tetap jalan tanpa
internet.

Versi rilis terbaru: **1.1.0** · Cerita pengembangan dan catatan handoff ada di
[PROGRESS.md](PROGRESS.md).

---

## Sekilas tampilan

Screenshot diambil langsung dari build rilis di HP Android, mode gelap.

| Hari ini & Center Dock | Tugas baru & tips kategori | Pilih kategori |
|---|---|---|
| ![Home dengan tombol tambah besar di tengah navbar bawah](docs/screenshots/home_v1.1.0.png) | ![Form tugas baru dengan tips kategori dan tombol Baru](docs/screenshots/add_task_v1.1.0.png) | ![Bottom sheet pilihan kategori dengan tombol Kategori baru](docs/screenshots/category_picker_v1.1.0.png) |

| Fitur Baru | Tur singkat | Fokus Pomodoro |
|---|---|---|
| ![Sheet Fitur Baru berisi empat shortcut utama](docs/screenshots/whats_new_v1.1.0.png) | ![Langkah pertama tur dengan spotlight dan panah ke kolom AI](docs/screenshots/tour_v1.1.0.png) | ![Dial fokus interaktif dengan preset durasi dan tombol Mulai fokus](docs/screenshots/focus_v1.1.0.png) |

| Tinjauan mingguan | Kalender | Pengaturan |
|---|---|---|
| ![Halaman Tinjauan mingguan dengan grafik tujuh hari dan Pomodoro](docs/screenshots/weekly_review_v1.1.0.png) | ![Kalender bulanan dengan tanggal terpilih dan tugas hari itu](docs/screenshots/calendar_v1.1.0.png) | ![Pengaturan dengan kartu profil ber-ring dan menu Panduan & Fitur Baru](docs/screenshots/settings_v1.1.0.png) |

---

## Yang bisa kamu lakukan

- **Catat cepat tanpa ribet.** Tulis kalimat biasa di kolom AI, tekan
  `Isi otomatis`, dan biarkan parser offline mengisi judul, tanggal, jam,
  prioritas, kategori, pengulangan, pengingat, serta label (`#kerja`, `@email`).
- **Lihat harimu dalam sekali lirik.** Home menampilkan sapaan, streak, strip
  cepat (`Fokus`, `Energi`, `Matriks`), date strip tujuh hari, dan tugas hari
  terpilih. Geser kartu untuk selesai/hapus, atau tahan untuk aksi cepat.
- **Fokus tanpa distraksi.** Timer Pomodoro punya preset 15/25/45 menit plus
  jeda 5 menit, dial interaktif, dan tombol berlabel jelas. Menit fokus otomatis
  masuk ke Tinjauan mingguan.
- **Belajar sambil jalan.** Saat pertama membuka form Tugas Baru, kamu langsung
  dapat tips soal pemilih kategori dan tombol `Baru`. Di Pengaturan ada menu
  `Panduan & Fitur Baru` untuk memutar ulang tur kapan saja.
- **Datamu tetap di tanganmu.** Database lokal Drift, tanpa server. Bisa login
  Google (Firebase) atau pakai akun lokal, dan seluruh data bisa diekspor ke
  JSON lewat share sheet.

Tidak ada XP, level, atau trophy di sini. Yang dihitung cuma hal yang membantu:
tugas selesai, kebiasaan kecil yang konsisten, dan menit fokus yang kamu
investasikan.

---

## Fitur lengkap

### Mencatat dan mengelola tugas

- Input bahasa alami offline untuk bahasa Indonesia dan Inggris: tanggal, jam,
  prioritas, kategori, pengulangan, pengingat, dan label (`#kerja`, `@email`).
- Parsing online opsional lewat Gemini API key pribadi, dengan fallback otomatis
  ke parser offline kalau tidak ada koneksi atau API key.
- Form Tugas Baru: judul, catatan, tanggal, jam, prioritas, kategori, label,
  pola pengulangan (harian, mingguan, hari tertentu, bulanan), pengingat preset
  plus dial kustom 5–240 menit, dan tombol `Buat tugas` yang selalu kelihatan.
- **Kategori kustom yang gampang ditemukan:** satu baris pemilih kategori
  (label + swatch warna + chevron) dengan tombol `Baru` yang selalu tampil di
  kanannya. Mengetuk pemilih membuka bottom sheet `Pilih kategori` berisi
  `Tanpa kategori`, semua kategori dalam `Wrap` yang bisa di-scroll, dan tombol
  `Kategori baru`. Kategori baru otomatis terpilih dan dikonfirmasi lewat toast.
- Banner tips kontekstual (`add_task_category`) muncul sekali di atas pemilih
  kategori: *"Tips: ketuk Kategori untuk memilih atau menghapus, atau ketuk Baru
  untuk membuat kategori sendiri."* Bisa ditutup dan tidak muncul lagi.
- Subtugas dengan checklist, mode fokus per tugas, tandai selesai, undo, edit,
  hapus, dan reschedule.
- Pencarian dan filter tugas dengan segmented toggle bergeser mulus, kategori,
  rentang tanggal, dan geser kanan untuk selesai/batal.

### Tampilan harian

- Home ringkas: sapaan, avatar, pencarian, pengaturan, streak, strip cepat tiga
  tombol (`Fokus`, `Energi`, `Matriks`), dan gestur tarik ke bawah untuk tambah
  tugas cepat (*pull-down quick add*).
- Date strip tujuh hari dan label bulan yang bisa diketuk langsung ke Kalender.
- Agenda hari terpilih dengan animasi reorder tugas selesai, kartu "Berikutnya",
  dan pencapaian per kategori dalam accordion lipat-buka.
- Kalender bulanan dan mingguan (swipe atau toggle skala) dengan agenda per hari
  dan geser kanan untuk selesai/batal.
- Matriks prioritas Eisenhower: Kerjakan dulu, Jadwalkan, Delegasikan, Hapus —
  lengkap dengan accordion kuadran dan aksi cepat ubah prioritas/jadwal.
- Habit tracker dengan banner progres harian, check-in tujuh hari, bar
  konsistensi mingguan, streak, dan empty state yang ramah.

### Pengingat dan notifikasi

- Notifikasi lokal terjadwal tepat waktu, termasuk setelah reboot.
- Heads-up notification dengan aksi `Tandai selesai` dan `Tunda`.
- Suara notifikasi custom, getar, durasi tampil, dan pratinjau banner.
- Izin notifikasi Android 13+ dengan dialog penjelasan.

### Fokus dan tinjauan

- Timer Pomodoro global dan sesi fokus per tugas (preset 15/25/45 menit + jeda
  5 menit, dial fokus interaktif dengan gestur putar, tombol `Mulai fokus`,
  `Jeda`/`Lanjut`, `Selesai` hijau, dan `Tahan batal` netral untuk berhenti).
- Tinjauan mingguan: persentase selesai, grafik 7 hari, breakdown kategori,
  carry-over, streak, menit fokus, dan kartu rekap yang bisa disalin.
- Banner penyelesaian harian saat semua tugas di hari terpilih sudah tuntas.

### Tampilan, navbar, dan guided discovery

- **Navigasi bawah Center Dock:** empat tab inti mengapit tombol `+` bulat besar
  (72dp + ring 4dp, ikon 34dp) yang terangkat di tengah. Bayangan lembut digambar
  di luar permukaan Material, ada transisi Hero ke sheet Tugas Baru, mode ringkas
  saat scroll, dan aksi cepat saat tombol `+` ditahan (`Tugas`, `Kebiasaan`,
  `Fokus`).
- **Sheet Fitur Baru:** tampil otomatis sekali per versi, lalu bisa dibuka lagi
  dari `Panduan & Fitur Baru` di Pengaturan.
- **Tur coach-mark 4 langkah:** spotlight cutout, bubble berpanah, ikon per
  langkah, indikator progres titik, tombol `Lewati`/`Lanjut`/`Selesai` selebar
  48dp, tombol kembali ke langkah sebelumnya, dan aman untuk layar kecil maupun
  teks besar.
- **Hotspot berdenyut & tips kontekstual:** titik penanda kecil di fitur yang
  belum dicoba, plus banner tips satu baris yang bisa ditutup dan tersimpan per
  fitur (`home_gestures`, `add_task_category`, `add_task_dial`, `focus_dial`).
- **Kontrol fokus yang jelas:** label tombol menjelaskan akibatnya, bukan cuma
  ikon. Semua animasi menghormati Reduce Motion dan tetap mulus di layar 90Hz/120Hz.
- Mode terang dan gelap, bahasa Indonesia dan Inggris (default Indonesia).
- Database lokal Drift, login Google lewat Firebase Auth atau email/password
  lokal, profil dengan foto dari galeri plus frame ring avatar, dan export data
  JSON lewat share sheet.

### Widget home screen

- Daftar maksimal lima tugas hari ini dengan tombol tambah tugas.
- Hitung mundur ke deadline terdekat.
- Total menit fokus hari ini dan pekan ini.

---

## Teknologi

- Flutter 3.50.1 / Dart 3.14.0
- Drift untuk database lokal
- Riverpod untuk state management
- go_router untuk navigasi
- Firebase Auth dan Google Sign-In
- flutter_local_notifications dan AlarmManager Android untuk pengingat
- Gemini API opsional untuk parsing online
- AppWidgetProvider native untuk widget home screen

---

## Menjalankan

```powershell
$env:GRADLE_USER_HOME='D:\gradle'
$env:PUB_CACHE='D:\pub-cache'

cd "D:\Coding\MOBILE (Android)\aplikasi-CreamTask\app"

& 'D:\flutter\bin\flutter.bat' pub get
& 'D:\flutter\bin\flutter.bat' analyze
& 'D:\flutter\bin\flutter.bat' test -j 1
& 'D:\flutter\bin\flutter.bat' run
```

Build APK:

```powershell
& 'D:\flutter\bin\flutter.bat' build apk --debug
& 'D:\flutter\bin\flutter.bat' build apk --release --split-per-abi
```

Setelah mengubah tabel Drift:

```powershell
& 'D:\flutter\bin\dart.bat' run build_runner build --delete-conflicting-outputs
```

Build release saat ini memakai debug keystore. Untuk Play Store, siapkan release
keystore dan akun developer.

---

## Struktur proyek

```
aplikasi-CreamTask/
├─ app/                  # project Flutter (package app.creamtask)
│  ├─ lib/
│  │  ├─ core/           # theme, router, utils
│  │  ├─ data/           # Drift, repository
│  │  ├─ domain/         # entity
│  │  └─ presentation/   # provider, screen, widget
│  └─ test/              # 185 unit dan widget test
├─ docs/screenshots/     # screenshot runtime
├─ PROGRESS.md           # catatan progres & handoff pengembangan
└─ README.md
```

---

## Catatan pengembangan

Proyek ini dikembangkan dengan pendekatan **vibe coding**: arah produk,
keputusan desain, dan verifikasi di perangkat dilakukan oleh manusia, sedangkan
sebagian besar penulisan kode dibantu AI. Setiap perubahan tetap melewati
`flutter analyze`, `flutter test -j 1`, dan build APK.

Prinsip yang dipegang:

- Offline-first; fitur inti tidak bergantung pada jaringan.
- Firebase dan Gemini memakai paket gratis tanpa billing.
- Tidak ada XP, level, atau trophy.
- Warna, ikon, dan motion mengikuti design system warm cream aplikasi: tanpa
  glassmorphism, tanpa warna hardcoded di widget.
- Jangan mengedit file `*.g.dart`; jalankan `build_runner`.
