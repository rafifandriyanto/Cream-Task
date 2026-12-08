# CreamTask

Aplikasi to-do offline-first dengan input bahasa alami (AI), reminder, dan
weekly review. Dibangun dengan Flutter untuk Android.

Proyek ini dikembangkan dengan pendekatan **vibe coding**: arah produk,
keputusan desain, dan verifikasi di perangkat dilakukan oleh manusia, sedangkan
sebagian besar penulisan kode dibantu AI. Setiap perubahan tetap diuji dengan
`flutter analyze`, `flutter test`, dan build APK.

Versi rilis terbaru: **1.0.1**. APK tersedia di halaman
[Releases](https://github.com/rafifandriyanto/Cream-Task/releases).

> Untuk AI/model berikutnya: baca [`HANDOFF.md`](HANDOFF.md) lebih dulu.
> File itu berisi prompt lanjutan, daftar tugas berikutnya, konvensi wajib, dan
> jebakan teknis yang sudah pernah menggagalkan build.

---

## Status

Terakhir diverifikasi: **2026-12-08**

| Fase | Isi | Status |
|---|---|---|
| 1 | Fondasi, design system, auth, profil | Selesai |
| 2 | Database Drift, repository, parser offline | Selesai |
| 3 | Layar inti: Home, Add Task, Task Detail | Selesai |
| 4 | Notifikasi dan background task | Selesai dan terverifikasi di HP 2026-12-05 |
| 5 | Weekly review, Settings, Gemini API Key, logo, polish | Selesai di kode, test, dan verifikasi di HP |
| Firebase Android | Google Sign-In | Terverifikasi di HP 2026-12-05 |

Bukti verifikasi terakhir:

- `flutter analyze` menghasilkan `No issues found!`.
- `flutter test -j 1` menghasilkan **146 tests passed**.
- `flutter build apk --debug` berhasil pada 2026-12-08.
- `flutter build apk --release --split-per-abi` berhasil: arm64-v8a 25,3 MB,
  armeabi-v7a 23,4 MB, x86_64 26,5 MB.
- APK rilis ditandatangani debug keystore dengan SHA-1 yang terdaftar di
  Firebase. Untuk Play Store, release keystore dan akun developer masih
  diperlukan.
- Google Sign-In terverifikasi di HP: dialog consent muncul, aplikasi masuk
  Home dengan profil akun, dan sesi Firebase bertahan setelah force-stop.
- Notifikasi nyata terverifikasi: heads-up, aksi Mark done, dan Snooze
  (+10 menit). Bug `ActionBroadcastReceiver` sudah diperbaiki.
- Bilingual Indonesia/Inggris (default Indonesia, toggle di Settings) mencakup
  seluruh layar, error auth, toast, notifikasi, dan pratinjau heads-up.
- Startup langsung ke Home tanpa overlay splash Flutter; launch screen native
  hanya warna solid.
- Kontras token semua pasangan minimal 4.5:1.

---

## Tampilan Aplikasi

Screenshot berikut diambil langsung dari aplikasi versi 1.0.1 di perangkat
Android (mode gelap).

| Home | Tugas baru | Detail tugas |
|---|---|---|
| ![Home](docs/screenshots/home_v1.0.1.png) | ![Tugas baru](docs/screenshots/add_task_v1.0.1.png) | ![Detail tugas](docs/screenshots/task_detail_v1.0.1.png) |

| Tinjauan mingguan | Matriks prioritas | Notifikasi |
|---|---|---|
| ![Tinjauan mingguan](docs/screenshots/weekly_review_v1.0.1.png) | ![Matriks prioritas](docs/screenshots/matrix_v1.0.1.png) | ![Notifikasi](docs/screenshots/notification_settings_v1.0.1.png) |

| Pengaturan | Ikon aplikasi | |
|---|---|---|
| ![Pengaturan](docs/screenshots/settings_v1.0.1.png) | ![Ikon aplikasi](docs/screenshots/app_icon_v1.0.1.png) | |

---

## Fitur yang sudah selesai

### Fondasi dan design system

- [x] Token warna light dan dark (`AppColors`, `AppPalette` ThemeExtension)
- [x] Tipografi: Red Hat Display, Instrument Sans, Spline Sans Mono
- [x] Radius, spacing, durasi, dan component theme (`AppTheme`)
- [x] Tidak ada warna hardcoded; semua lewat `AppColors` / `context.palette`
- [x] Ikon memakai `material_symbols_icons` (`Symbols.*`)
- [x] Bilingual Indonesia/Inggris lewat `context.tr(en, id)`, default Indonesia
      dan toggle English di Settings

### Autentikasi dan profil

- [x] Google Sign-In v7 dan Firebase Auth
- [x] Firebase project `creamtask-e1a9e` pada Spark/no-cost; provider Google
      Enabled
- [x] SHA debug terdaftar dan `google-services.json` terbaru untuk package
      `app.creamtask.app`
- [x] Auth email/password lokal sebagai fallback tanpa Firebase
- [x] Login screen dengan logo vektor CreamTask dan tombol Google memakai logo
      Google 4 warna resmi
- [x] Profil: avatar (file/URL/inisial), edit nama, ganti foto, logout
- [x] Foto profil lokal tersimpan di `AppSettings.localProfileImagePath` dan
      sinkron ke avatar Home
- [x] Suara notifikasi custom: pilih file audio, preview, tersimpan di
      `AppSettings.customNotificationSoundPath`
- [x] `GoRouter` dengan auth guard

### Data dan domain

- [x] Tabel Drift: `Tasks`, `Subtasks`, `Categories`, `UserStats`, `DailyStats`
- [x] Seed 5 kategori: Design, Meeting, Errands, Personal, Development
- [x] `TaskRepository`: CRUD, complete/undo, pencatatan completion sekali per
      task, clone recurrence, subtask
- [x] `StatsRepository`: total completion dan streak (tanpa XP/level)
- [x] `LocalAiParser` offline (Indonesia dan Inggris): tanggal, jam, prioritas,
      kategori, recurrence, reminder
- [x] 146 unit/widget test: repository, stats, parser, warna, `ProgressRing`,
      `TaskCard`, `EmptyState`, `HomeScreen`, `ReviewScreen`, reminder schedule,
      notification actions, manifest receiver, touch targets, add-task layout,
      header overflow, widget snapshot dan launch action, label parser, calendar
      grid, Eisenhower matrix, habit repository/streak, recurring advanced,
      widget countdown/focus, logout dialog, dan bilingual login

### Layar inti

- [x] Provider Riverpod: database, repository, tanggal terpilih, tasks, stats,
      kategori, subtask
- [x] Widget: `ProgressRing`, `DateStrip`, `TaskCard`, `AiInputBar`,
      `EmptyState`
- [x] Home: sapaan, pill streak, AI bar dengan ikon mic, kartu pintasan Weekly
      review, date strip, daftar task, kartu Up next, milestones per kategori
- [x] Home header: avatar kiri, pill streak kanan, pill jumlah task pending,
      mini-pill Pomodoro global
- [x] Kartu Weekly review menampilkan jumlah task selesai minggu ini dan streak
- [x] Add Task: form, AI prefill, date/time, priority, kategori, repeat,
      reminder, create dan edit
- [x] Task Detail: header dan ring, mode Focus, checklist subtask, Mark as
      Done/Undo, Edit
- [x] Router `/home`, `/task/new`, `/task/:id` dengan mode offline

### Notifikasi

- [x] `NotificationService`: init channel, jadwal `dueDate - reminder`, cancel,
      snooze, `rescheduleAll`, launch deep link
- [x] ID notifikasi stabil dari UUID task (FNV-1a)
- [x] Aksi Mark done dan Snooze di foreground dan background isolate
- [x] Repository menyinkronkan jadwal saat create/edit/complete/undo/delete dan
      task berulang
- [x] Android 13+ `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`,
      `RECEIVE_BOOT_COMPLETED`, receiver jadwal dan boot
- [x] Dialog rationale sebelum prompt izin OS
- [x] Reschedule semua reminder saat aplikasi start

### Widget home screen Android

- [x] `TaskWidgetProvider` menampilkan maksimal 5 task hari ini dan sisa task
      sebagai `+N more`
- [x] Tombol `+` membuka Add Task, baik saat cold start maupun saat app sudah
      berjalan
- [x] Snapshot JSON ditulis `HomeWidgetService` setiap `allTasksProvider`
      berubah; widget tidak menyentuh Drift/network
- [x] Warna light/dark mengikuti `AppColors`, touch target 48dp, redraw tiap 30
      menit dan saat task berubah
- [x] `CountdownWidgetProvider`: hitung mundur ke deadline terdekat
- [x] `FocusWidgetProvider`: total menit fokus hari ini dan minggu berjalan

### Roadmap fitur yang selesai

- [x] Smart reschedule overdue, search dan filter, focus session per task,
      quick add share-sheet
- [x] Label/tag NLP (`#kerja`, `@email`) tersimpan di kolom `labels`
- [x] Calendar view `/calendar`
- [x] Eisenhower Matrix `/matrix`
- [x] Habit tracker `/habits`
- [x] Recurring advanced: `weeklyDays` dan `monthly`, Drift schema v5

### Review, Settings, AI, dan polish

- [x] `ReviewScreen` `/review`: completion minggu ini, grafik 7 hari, breakdown
      kategori, carry-over/overdue, streak, dan timer Pomodoro 25:00
- [x] `SettingsScreen` `/settings`: profil, toggle Dark Mode, pilihan bahasa,
      Notifications, Sync Data, Export JSON, Log Out / Sign In
- [x] `NotificationSettingsScreen`: banner izin ditolak, Heads-up, Sound picker,
      Vibration, Snooze, Play Preview, link ke `/preview/notification`
- [x] `HeadsUpPreviewScreen`: demo banner heads-up interaktif
- [x] Export data JSON lewat share sheet
- [x] Gemini task parser dengan API key dari Settings atau `firebase_ai`, plus
      fallback otomatis ke `LocalAiParser`
- [x] Logo dan ikon: `assets/images/logo.jpg`, adaptive icon dan mipmap Android,
      AppIcon iOS, ikon notifikasi monokrom
- [x] Bundle 3 font sebagai asset lokal

---

## Fitur yang belum selesai atau belum diverifikasi

- [ ] Verifikasi interaksi di HP untuk timer Pomodoro, Export JSON, login,
      dialog bahasa, dan aksi toggle Dark Mode pada build 1.0.1. Screenshot
      Home, Tugas baru, Detail tugas, Tinjauan mingguan, Matriks prioritas,
      Notifikasi, dan Pengaturan sudah diambil pada 2026-12-08.
- [ ] Verifikasi visual widget countdown dan focus di HP
- [ ] Firebase AI Logic belum di-onboard; Console masih di tombol Get started.
      Jika dilanjutkan, tetap di Spark tanpa billing.
- [ ] App Check debug dan production attestation belum disiapkan
- [ ] `GoogleService-Info.plist` iOS belum dipasang; iOS menunggu Mac/Xcode
- [ ] Release Play Store membutuhkan akun developer dan release keystore; APK
      saat ini ditandatangani debug keystore

---

## Performa

Audit lengkap ada di [`PERFORMANCE.md`](PERFORMANCE.md). Ringkasnya:

- APK debug berukuran sekitar 230 MB karena `kernel_blob.bin` dan 3 ABI. Debug
  memakai JIT dan lebih lambat dari release.
- Release arm64 sekitar 25,3 MB dan disarankan untuk pemakaian sehari-hari.
- Hotspot performa utama sudah diperbaiki: stream subtask digabung, stats
  memakai satu stream `watchAllTasks`, Home memakai `CustomScrollView` dan
  `SliverList`, `Opacity` whole-card diganti alpha, startup menunda init
  notifikasi, dan `ProgressRing` di `TaskCard` tidak dianimasikan.
- Motion yang ada: entrance Weekly review, bottom nav 120 ms, check task
  scale/fade, dan `RepaintBoundary` untuk `ProgressRing`. Semua menghormati
  Reduce Motion.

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

Lingkungan: Flutter 3.50.1 / Dart 3.14.0, Android SDK di `D:\Android\Sdk`,
`compileSdk = 37` dengan core library desugaring.

---

## Struktur

```
aplikasi-CreamTask/
├─ app/                      # project Flutter (package app.creamtask)
│  ├─ lib/
│  │  ├─ core/               # theme, router, utils
│  │  ├─ data/               # database (Drift), repositories
│  │  ├─ domain/             # entities
│  │  └─ presentation/       # providers, screens
│  └─ test/
├─ docs/superpowers/specs/   # design spec (sumber kebenaran perilaku)
├─ docs/screenshots/         # screenshot runtime
├─ PROGRESS.md               # log progres
├─ PERFORMANCE.md            # audit performa
├─ HANDOFF.md                # prompt lanjutan untuk AI berikutnya
├─ NEXT_AI_PROMPT.md         # prompt siap tempel untuk AI berikutnya
└─ README.md
```

Folder referensi dan proses seperti `.md/` dan `.superpowers/` disimpan lokal
dan tidak diikutkan ke repositori.

---

## Konvensi wajib

1. Jangan pakai warna hardcoded. Tidak ada `Colors.*` atau literal hex di
   widget. Pakai `AppColors` atau `context.palette`.
2. Jangan pakai `Icons.*`. Pakai `Symbols.*` dari `material_symbols_icons`.
3. Import Material lewat `package:material_ui/material_ui.dart`.
4. Ikuti struktur Clean Architecture.
5. Jangan edit file `*.g.dart`. Jalankan `build_runner`.
6. `flutter analyze` harus bersih sebelum menyatakan selesai.
7. Verifikasi dulu, baru klaim. Jalankan command dan tunjukkan output.
8. Hormati Reduce Motion dan target sentuh minimal 48dp.

---

## Dokumen penting

| File | Isi |
|---|---|
| `HANDOFF.md` | Mulai di sini untuk AI berikutnya |
| `PROGRESS.md` | Log progres dan keputusan teknis |
| `PERFORMANCE.md` | Audit performa, hotspot, dan protokol ukur |
| `NEXT_AI_PROMPT.md` | Prompt siap tempel untuk melanjutkan proyek |
| `docs/superpowers/specs/2026-12-02-creamtask-design.md` | Spec perilaku dan data model |
