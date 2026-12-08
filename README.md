# CreamTask

To-do list offline-first untuk Android. Tulis tugas dengan kalimat sehari-hari,
CreamTask mengurai tanggal, jam, prioritas, kategori, dan pengingatnya. Data
tersimpan di perangkat, jadi aplikasi tetap berfungsi tanpa internet.

Versi rilis terbaru: **1.0.1**

---

## Apa fungsi aplikasi ini

CreamTask membantu merencanakan hari tanpa mengisi formulir panjang.

- **Mencatat cepat.** Tulis "Kontrol dokter besok jam 3 sore #Kesehatan" di kolom
  AI, lalu tekan Isi otomatis. Parser offline langsung mengisi judul, tanggal,
  jam, prioritas, kategori, dan label.
- **Mengatur hari.** Home menampilkan tugas hari ini, agenda berikutnya, streak,
  dan progres kategori.
- **Mengingatkan.** Setiap tugas bisa punya reminder yang muncul sebagai
  notifikasi heads-up dengan aksi Tandai selesai dan Tunda.
- **Meninjau pekan.** Tinjauan mingguan merangkum tugas selesai, grafik 7 hari,
  kategori, tugas tertunda, dan timer fokus Pomodoro.
- **Melihat dari sudut lain.** Tersedia kalender bulanan, matriks prioritas
  Eisenhower, dan habit tracker.
- **Memantau dari home screen.** Widget Android menampilkan tugas hari ini,
  hitung mundur deadline, dan total menit fokus.

Tidak ada XP, level, atau trophy. Fokus aplikasi adalah menyelesaikan tugas,
bukan memberi hadiah.

---

## Fitur

### Mencatat dan mengelola tugas

- Input bahasa alami offline untuk bahasa Indonesia dan Inggris: tanggal, jam,
  prioritas, kategori, pengulangan, reminder, dan label (`#kerja`, `@email`).
- Parsing online opsional lewat Gemini API key pribadi, dengan fallback otomatis
  ke parser offline.
- Form lengkap: judul, catatan, tanggal, jam, prioritas, kategori, pola
  pengulangan (harian, mingguan, hari tertentu, bulanan), dan reminder.
- Subtugas dengan checklist, mode fokus per tugas, tandai selesai, undo, edit,
  hapus, dan reschedule otomatis untuk tugas terlambat.
- Pencarian dan filter tugas.
- Tanggal dan jam mengikuti format Indonesia.

### Tampilan harian

- Home dengan sapaan, avatar, streak, jumlah tugas menunggu, dan pintasan
  tinjauan mingguan.
- Date strip tujuh hari untuk berpindah tanggal.
- Agenda hari terpilih, kartu "Berikutnya", dan pencapaian per kategori.
- Kalender bulanan dengan agenda per hari.
- Matriks prioritas: Kerjakan dulu, Jadwalkan, Delegasikan, Hapus.
- Habit tracker dengan check-in tujuh hari dan streak.

### Pengingat dan notifikasi

- Notifikasi lokal terjadwal tepat waktu, termasuk setelah reboot.
- Heads-up notification dengan aksi Tandai selesai dan Tunda.
- Suara notifikasi custom, getar, durasi tampil, dan pratinjau banner.
- Izin notifikasi Android 13+ dengan dialog penjelasan.

### Fokus dan tinjauan

- Timer Pomodoro global dan sesi fokus per tugas.
- Tinjauan mingguan: persentase selesai, grafik 7 hari, breakdown kategori,
  carry-over, dan streak.

### Widget home screen

- Daftar maksimal lima tugas hari ini dengan tombol tambah tugas.
- Hitung mundur ke deadline terdekat.
- Total menit fokus hari ini dan pekan ini.

### Data, akun, dan tampilan

- Database lokal Drift; tidak perlu server.
- Login Google lewat Firebase Auth, atau email/password lokal sebagai fallback.
- Profil dengan nama dan foto dari galeri.
- Export seluruh data ke JSON lewat share sheet.
- Mode terang dan gelap.
- Bahasa Indonesia dan Inggris, default Indonesia.
- Target sentuh minimal 48dp dan menghormati pengaturan Reduce Motion.

---

## Tampilan aplikasi

Screenshot diambil langsung dari build 1.0.1 di perangkat Android, mode gelap.

| Home | Tugas baru | Detail tugas |
|---|---|---|
| ![Home](docs/screenshots/home_v1.0.1.png) | ![Tugas baru](docs/screenshots/add_task_v1.0.1.png) | ![Detail tugas](docs/screenshots/task_detail_v1.0.1.png) |

| Tinjauan mingguan | Matriks prioritas | Notifikasi |
|---|---|---|
| ![Tinjauan mingguan](docs/screenshots/weekly_review_v1.0.1.png) | ![Matriks prioritas](docs/screenshots/matrix_v1.0.1.png) | ![Notifikasi](docs/screenshots/notification_settings_v1.0.1.png) |

| Pengaturan | Ikon aplikasi |
|---|---|
| ![Pengaturan](docs/screenshots/settings_v1.0.1.png) | ![Ikon aplikasi](docs/screenshots/app_icon_v1.0.1.png) |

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
│  └─ test/              # 146 unit dan widget test
├─ docs/screenshots/     # screenshot runtime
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
- Warna, ikon, dan motion mengikuti design system aplikasi.
- Jangan mengedit file `*.g.dart`; jalankan `build_runner`.
