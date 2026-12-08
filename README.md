# CreamTask

Aplikasi to-do offline-first dengan input bahasa alami (AI), reminder, dan
weekly review. Dibangun dengan Flutter dari 9 desain Stitch di
`stitch_task_planner_mobile_ui/`.

> **Untuk AI/model berikutnya:** baca [`HANDOFF.md`](HANDOFF.md) lebih dulu.
> File itu berisi prompt lanjutan, daftar tugas berikutnya, konvensi wajib, dan
> jebakan teknis yang sudah pernah menggagalkan build.

---

## 📍 Status

Terakhir diverifikasi: **2026-12-08**

| Fase | Isi | Status |
|---|---|---|
| 1 | Fondasi, design system, auth, profil | ✅ Selesai |
| 2 | Database Drift, repository, parser offline | ✅ Selesai |
| 3 | Layar inti: Home, Add Task, Task Detail | ✅ Selesai |
| 4 | Notifikasi & background task | ✅ Selesai; notifikasi nyata (heads-up, Mark done, Snooze) terverifikasi di HP 2026-12-05 |
| 5 | Weekly review, Settings, Gemini API Key, logo & polish | ✅ Selesai di kode, test, dan verifikasi di HP |
| Firebase Android | Google Sign-In | ✅ Terverifikasi di HP 2026-12-05 (consent Google → Home, sesi bertahan setelah relaunch) |

**Bukti verifikasi terakhir**
- `flutter analyze` → `No issues found!`
- `flutter test -j 1` → `146 tests passed`
- `flutter build apk --debug` → **berhasil** (2026-12-08) menghasilkan `app/build/app/outputs/flutter-apk/app-debug.apk` (debug memang besar karena `kernel_blob.bin` + 3 ABI).
- `flutter build apk --release --split-per-abi` → **berhasil**: arm64-v8a **25,2 MB**, armeabi-v7a **23,4 MB**, x86_64 **26,5 MB**. Gunakan build release per-ABI untuk pemakaian sehari-hari. APK memuat `google_app_id` dan `default_web_client_id`, dan ditandatangani debug keystore dengan SHA-1 yang terdaftar di Firebase.
- Uji Google Sign-In di HP **berhasil** (2026-12-05): dialog consent Google muncul, setelah disetujui aplikasi masuk Home dengan profil akun, dan sesi Firebase tetap aktif setelah aplikasi di-force-stop lalu dibuka lagi.
- Uji notifikasi nyata di HP **berhasil**: heads-up, aksi `Mark done` (task selesai + UI refresh saat resume tanpa restart), dan `Snooze` (+10 menit); bug `ActionBroadcastReceiver` (aksi tidak berefek) sudah diperbaiki. **Send Test Notification** juga diverifikasi ulang di HP: notifikasi muncul dan `dumpsys notification` membaca sound custom `content://media/...`.
- Uji UI/UX: pill shrink-wrap, ripple konsisten (`TapRipple`), bottom nav label teks Material 3, cap lebar konten 640dp, Reduce Motion (`AppDurations.resolve`), DateStrip menyesuaikan text scaler (clamp 1–1.8), TaskCard tanpa `IntrinsicHeight`.
- Bilingual Indonesia/Inggris (default Indonesia, toggle di Settings) untuk seluruh layar, error auth, toast, notifikasi, dan pratinjau heads-up; widget Android memakai `values-in` (mengikuti locale sistem, bukan toggle in-app).
- Startup langsung ke Home tanpa animasi splash overlay (hanya launch screen native solid), login editorial warm, entrance Home, press-scale quick add, dan fade ikon empty state.
- Kontras token semua pasangan ≥4.5:1; profile cold start 1751–2142 ms; hot start 118 ms (build release sebelumnya; build 2026-12-08 belum diukur ulang karena perangkat tidak tersambung).
- Screenshot runtime tersimpan di `docs/screenshots/*_real.png` (mode gelap).

**Overall progress: ±98%** (detail di [`PROGRESS.md`](PROGRESS.md))

---

## 📸 Tampilan Aplikasi

Screenshot di bawah diambil langsung dari aplikasi yang berjalan di perangkat
Android (mode gelap dan terang). Render desain Stitch tetap tersedia di
`stitch_task_planner_mobile_ui/`.

| Home | Add Task | Task Detail |
|---|---|---|
| ![Home](docs/screenshots/home_real.png) | ![Add Task](docs/screenshots/add_task_real.png) | ![Task Detail](docs/screenshots/task_detail_real.png) |

| Settings | Weekly review | Notification Settings |
|---|---|---|
| ![Settings](docs/screenshots/settings_real.png) | ![Weekly review](docs/screenshots/review_light.png) | ![Notification Settings](docs/screenshots/notification_settings_real.png) |

![Heads-up Notification](docs/screenshots/heads_up.png)

---

## ✅ Fitur yang sudah selesai

### Fondasi & Design System
- [x] Token warna light + dark (`AppColors`, `AppPalette` ThemeExtension)
- [x] Tipografi: Red Hat Display, Instrument Sans, Spline Sans Mono
- [x] Radius, spacing, durasi, dan component theme (`AppTheme`)
- [x] Tidak ada warna hardcoded — semua lewat `AppColors` / `context.palette`
- [x] Ikon memakai `material_symbols_icons` (`Symbols.*`)
- [x] Bilingual Indonesia/Inggris lewat `context.tr(en, id)`, default Indonesia + toggle English di Settings

### Autentikasi & Profil
- [x] Google Sign-In v7 + Firebase Auth
- [x] Firebase project `creamtask-e1a9e` pada Spark/no-cost; provider Google Enabled
- [x] SHA debug terdaftar dan `app/android/app/google-services.json` terbaru untuk package `app.creamtask.app`
- [x] Auth email/password lokal sebagai fallback tanpa Firebase
- [x] Login screen (offline-safe saat Firebase belum dikonfigurasi)
- [x] Profil: avatar (file/URL/inisial), edit nama, ganti foto, logout
- [x] Profil picture lokal: upload dari Settings (image_picker) dan tersimpan di `AppSettings.localProfileImagePath`; sinkron ke avatar Home
- [x] Suara notifikasi custom: pilih file audio (file_picker), preview (audioplayers), tersimpan di `AppSettings.customNotificationSoundPath`, dipakai di channel/details notifikasi Android (`UriAndroidNotificationSound`)
- [x] `GoRouter` dengan auth guard

### Data & Domain
- [x] Tabel Drift: `Tasks`, `Subtasks`, `Categories`, `UserStats`, `DailyStats`
- [x] Seed 5 kategori (Design, Meeting, Errands, Personal, Development)
- [x] `TaskRepository`: CRUD, complete/undo, pencatatan completion sekali per task, clone recurrence, subtask
- [x] `StatsRepository`: total completion + streak (tanpa XP/level)
- [x] `LocalAiParser` offline (Indonesia + Inggris): tanggal, jam, prioritas, kategori, recurrence, reminder
- [x] 146 unit/widget test: repository, stats, parser, warna, `ProgressRing`, `TaskCard`, `EmptyState`, `HomeScreen`, `ReviewScreen`, reminder schedule, notification actions, manifest receiver, touch targets, add-task layout, header overflow, home-screen widget snapshot + launch action, label parser, calendar grid, Eisenhower matrix, habit repository/streak, recurring advanced (`weeklyDays`/`monthly`), widget countdown/focus snapshot (termasuk sesi fokus berjalan), logout dialog, dan bilingual login

### Layar Inti (Fase 3)
- [x] Provider Riverpod: database, repository, tanggal terpilih, tasks, stats, kategori, subtask
- [x] Widget: `ProgressRing`, `DateStrip`, `TaskCard`, `AiInputBar`, `EmptyState`
- [x] Home: sapaan, pill streak, AI bar + ikon mic, kartu pintasan **Weekly review**, date strip, daftar task, kartu "Up next", milestones per kategori
- [x] Home header refresh: avatar kiri, pill streak kanan, pill jumlah task pending, mini-pill Pomodoro global (`focusTimerProvider`)
- [x] Kartu Weekly review di Home menampilkan jumlah task selesai minggu ini + streak dan membuka `/review`
- [x] Add Task (bottom sheet): form, AI prefill, date/time, priority, kategori, repeat, reminder, create + edit
- [x] Task Detail: header + ring, mode Focus, checklist subtask, Mark as Done/Undo, Edit
- [x] Router `/home`, `/task/new`, `/task/:id` + mode offline (langsung Home saat Firebase belum dikonfigurasi)
- [x] Smoke test di HP Android: Home, Add Task (semua field), navigasi route berjalan

### Notifikasi (Fase 4)
- [x] `NotificationService`: init channel, jadwal `dueDate - reminder`, cancel, snooze, `rescheduleAll`, launch deep link
- [x] ID notifikasi stabil dari UUID task (FNV-1a, bukan `String.hashCode`)
- [x] Aksi `Mark done` & `Snooze` di foreground + background isolate
- [x] Repository menyinkronkan jadwal saat create/edit/complete/undo/delete dan task berulang
- [x] Android 13+ `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED`, receiver jadwal + boot
- [x] Dialog rationale sebelum prompt izin OS
- [x] Reschedule semua reminder saat aplikasi start

### Widget Home Screen (Android)
- [x] `TaskWidgetProvider` (native `AppWidgetProvider` + `RemoteViews`) menampilkan maks. 5 task hari ini, sisa task sebagai `+N more`; tap membuka app.
- [x] Tombol `+` membuka Add Task, baik saat cold start (`getPendingAction`) maupun saat app sudah berjalan (`onNewIntent` → channel `addTask`).
- [x] Snapshot JSON ditulis `HomeWidgetService` ke `SharedPreferences` setiap `allTasksProvider` berubah: jendela hari ini s/d 30 hari, urut due date, maks. 100 task; widget tidak menyentuh Drift/network.
- [x] Warna light/dark mengikuti `AppColors`, touch target 48dp, redraw tiap 30 menit + saat task berubah.
- [x] Verifikasi visual widget home-screen di HP (2026-12-07): widget ditambahkan dari picker MIUI, menampilkan task hari ini, dan tombol `+` membuka Add Task saat app di background maupun cold start.
- [x] `CountdownWidgetProvider`: hitung mundur ke deadline terdekat (task belum selesai dalam jendela snapshot 30 hari), label `Xd Yh`/`Yh Zm`/`Zm`, redraw tiap 30 menit dan saat task berubah.
- [x] `FocusWidgetProvider`: total menit fokus hari ini dan minggu berjalan (Senin–Minggu) dari snapshot `{todayMinutes, weekMinutes, updatedAt}` yang ditulis `HomeWidgetService` setiap sesi fokus berubah.

### Roadmap fitur (selesai 2026-12-07)
- [x] Smart reschedule overdue, search & filter (`/search`), focus session per task, quick add share-sheet
- [x] Label/tag NLP (`#kerja`, `@email`) tersimpan di kolom `labels`
- [x] Calendar view `/calendar` — grid bulan + agenda hari terpilih
- [x] Eisenhower Matrix `/matrix` — Do first / Schedule / Delegate / Eliminate
- [x] Habit tracker `/habits` — strip 7 hari + streak, Drift schema v4

### Review, Settings, AI & Polish (Fase 5)
- [x] `ReviewScreen` (`/review`) — completion minggu ini, grafik 7 hari, breakdown kategori, carry-over/overdue, streak, dan timer Pomodoro 25:00
- [x] `SettingsScreen` (`/settings`) — profil, toggle Dark Mode (`SharedPreferences`), pilihan bahasa Indonesia/English, toggle/akses Notifications, Sync Data (inert `Coming in V2`), Export JSON, Log Out / Sign In
- [x] `NotificationSettingsScreen` (`/settings/notifications`) — banner izin ditolak inline, Heads-up, Sound picker, Vibration, Snooze (5/10/15/30 menit), Play Preview + link ke `/preview/notification`
- [x] `HeadsUpPreviewScreen` (`/preview/notification`) — demo banner `heads_up_notification` interaktif
- [x] Export data JSON lewat share sheet (`DataExportService` + `share_plus`)
- [x] `GeminiTaskParser`: mendukung Gemini API Key langsung dari **Settings -> AI Assistant (Gemini)** (Google AI Studio) atau `firebase_ai`, dengan fallback otomatis ke `LocalAiParser` + chip `Gemini`/`offline`. Model direct-API diperbarui ke `gemini-3.5-flash-lite` (model `gemini-2.5-flash` sudah 404 untuk key baru). **Terverifikasi online di HP**: prompt "Meeting tim marketing lusa jam 4 sore prioritas tinggi" → chip Gemini, 7 Dec 16:00, high, kategori Meeting.
- [x] Logo & ikon: `assets/images/logo.png`, Android adaptive icon + mipmap, AppIcon iOS, dan ikon notifikasi monokrom `@drawable/ic_notification`
- [x] Bundle 3 font (`Red Hat Display`, `Instrument Sans`, `Spline Sans Mono`) sebagai asset lokal di `app/assets/fonts/`

---

## ❌ Fitur yang BELUM selesai / Verifikasi manual

- [x] Verifikasi langsung di HP Android untuk notifikasi nyata: heads-up, **Mark done** (task selesai, UI refresh saat resume tanpa restart), dan **Snooze** (+10 menit) sudah terbukti; bug `ActionBroadcastReceiver` (aksi tidak berefek) sudah diperbaiki.
- [ ] Verifikasi langsung di HP Android untuk Weekly review/Pomodoro dan Export JSON (tema gelap sudah terverifikasi di Home, `/calendar`, `/matrix`, `/habits`, dan widget)
- [x] Verifikasi visual widget home-screen di HP (2026-12-07): widget ditambahkan dari picker MIUI, menampilkan task hari ini, dan tombol `+` membuka Add Task saat app di background maupun cold start.
- [x] Verifikasi visual dark mode 2026-12-07: Home, `/calendar`, `/matrix`, `/habits`, dan widget tampil benar di `2cd6910d`.
- [ ] Verifikasi visual widget countdown & focus di HP (perangkat belum tersambung saat implementasi 2026-12-08).
- [ ] Firebase AI Logic belum di-onboard: Console terakhir masih di tombol **Get started**. Jika dilanjutkan, gunakan Gemini Developer API hanya jika setup tetap di Spark tanpa billing; jangan pilih Vertex AI/Agent Platform atau upgrade paket tanpa persetujuan pengguna.
- [ ] Jika onboarding Firebase AI Logic diteruskan, configure App Check debug provider untuk local testing dan production attestation provider sebelum merilis. Jangan klaim Firebase AI bekerja sebelum diuji dari aplikasi.
- [ ] `GoogleService-Info.plist` (iOS) belum diunduh/dipasang; iOS juga menunggu verifikasi di Mac/Xcode.
- [ ] Verifikasi iOS (butuh Mac/Xcode — belum tersedia)
- [x] Git repo diinisialisasi dan dipush ke https://github.com/rafifandriyanto/Cream-Task.git (branch `main`), author/committer `CreamTask <noreply@creamtask.app>`

**Status Firebase terbaru (2026-12-05):** build debug berhasil dan Google Sign-In sudah terverifikasi di HP (sesi Firebase bertahan setelah relaunch). Notifikasi nyata di perangkat (heads-up, Mark done, Snooze) juga sudah terverifikasi setelah memperbaiki `ActionBroadcastReceiver` di manifest. **AI via Gemini API Key pengguna juga sudah online di HP** (chip `Gemini`, parsing tanggal/jam/prioritas/kategori benar) setelah model diganti ke `gemini-3.5-flash-lite`. Probe API AI Logic (Firebase) mengembalikan `403 PERMISSION_DENIED` karena service `firebasevertexai.googleapis.com` belum diaktifkan; onboarding harus lewat Console. Gemini Developer API **free tier tetap di Spark tanpa billing** — jangan pilih Vertex AI/Agent Platform atau upgrade Blaze.

---

## 🧭 Roadmap fitur berikutnya

Fitur rekomendasi awal (smart reschedule overdue, search & filter, focus session
per task, quick add share-sheet, home-screen widget) sudah selesai. Berikutnya
(belum diimplementasikan; pilih bertahap agar scope tetap kecil):

1. ✅ **Home-screen widget (Android)** — daftar task hari ini + tombol Add Task. Selesai dan terverifikasi visual di HP 2026-12-07.
2. ✅ **NLP Quick Add lanjutan** — selesai: label/tag (`#kerja`, `@email`) tersimpan di kolom `labels`, prioritas via teks tetap didukung. Terverifikasi di HP 2026-12-07.
3. ✅ **Calendar view / timeline** — selesai 2026-12-07: layar `/calendar` dengan grid bulan + agenda per hari, dibuka dari label bulan di Home. Terverifikasi visual di HP.
4. ✅ **Eisenhower Matrix** — selesai 2026-12-07: layar `/matrix`, kuadran Do first/Schedule/Delegate/Eliminate dari prioritas + urgensi. Terverifikasi visual di HP.
5. ✅ **Habit tracker** — selesai 2026-12-07: layar `/habits`, strip 7 hari, streak, tabel Drift v4. Terverifikasi visual di HP.
6. ✅ **Countdown widget** — selesai 2026-12-08: `CountdownWidgetProvider` menghitung mundur ke deadline task belum selesai terdekat dalam jendela 30 hari; resolusi 30 menit (minimum `updatePeriodMillis`). Menunggu verifikasi visual di HP.
7. ✅ **Focus stats widget** — selesai 2026-12-08: `FocusWidgetProvider` menampilkan total menit fokus hari ini + minggu berjalan (Senin–Minggu) dari snapshot sesi fokus. Menunggu verifikasi visual di HP.
8. ✅ **Recurring advanced** — selesai 2026-12-08: pola "setiap Selasa & Kamis" (`weeklyDays` bitmask) dan "setiap bulan tanggal 5" (`monthly`, clamp ke hari terakhir bulan pendek), Drift schema v5. AI parser tetap hanya menghasilkan tiga pola lama; pola lanjutan dipilih manual di Add/Edit Task. Detail lanjutan tidak ikut Export JSON/snapshot widget (batasan terdokumentasi).

Batasan tetap: offline-first, Spark/no-cost, tanpa XP/level, jangan mengubah
Pomodoro global. Jangan mulai kolaborasi/cloud sync penuh tanpa keputusan baru.
Implementasi bertahap; mulai dari yang paling high-impact.

**Verifikasi HP 2026-12-07:** widget home-screen, chip label di Add Task, dan layar `/calendar`, `/matrix`, `/habits` sudah dicek di `2cd6910d`. Sisa: Weekly review/Pomodoro, Export JSON, dan toggle Dark Mode.

---

## ⚡ Performa

Audit performa lengkap ada di [`PERFORMANCE.md`](PERFORMANCE.md). Ringkasnya:

- Yang terpasang di HP saat ini adalah **APK debug** (±230 MB; `kernel_blob.bin`
  128 MB + 3 ABI). Debug memakai JIT dan memang jauh lebih lambat dari release.
- **Release arm64 hanya ±23,1 MB** dan harus dipakai untuk mengukur/memakai
  aplikasi sehari-hari.
- Hotspot performa utama sudah diperbaiki: stream subtask digabung, stats
  memakai satu stream `watchAllTasks`, Home memakai `CustomScrollView` +
  `SliverList`, `Opacity` whole-card diganti alpha pada elemen, startup
  menunda init notifikasi, dan `ProgressRing` di `TaskCard` tidak dianimasikan.
- Motion yang sudah ditambahkan: entrance Weekly review (summary fade/slide,
  bar 7 hari tumbuh berurutan, section masuk bertahap), bottom nav 120 ms,
  check task scale/fade, dan `RepaintBoundary` untuk `ProgressRing`. Semua
  menghormati Reduce Motion; tidak ada animasi teks angka dekoratif.
- Urutan yang disarankan: **selesaikan fitur roadmap dulu**, lalu hardening
  performa dengan protokol di `PERFORMANCE.md` §3.

---

## 🚀 Menjalankan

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
```

Setelah mengubah tabel Drift:

```powershell
& 'D:\flutter\bin\dart.bat' run build_runner build --delete-conflicting-outputs
```

**Lingkungan:** Flutter 3.50.1 / Dart 3.14.0, Android SDK di `D:\Android\Sdk`,
`compileSdk = 37` + core library desugaring.

---

## 🗂 Struktur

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
├─ stitch_task_planner_mobile_ui/  # 9 desain HTML (sumber kebenaran visual)
├─ .md/                      # PRD, AGENTS, ARCHITECTURE, SCHEMA, TASKS
├─ PROGRESS.md               # log progres
├─ HANDOFF.md                # prompt lanjutan untuk AI berikutnya
└─ README.md
```

---

## 📐 Konvensi wajib

1. **Jangan pakai warna hardcoded.** Tidak ada `Colors.*` atau literal hex di widget. Pakai `AppColors` atau `context.palette`.
2. **Jangan pakai `Icons.*`.** Pakai `Symbols.*` dari `material_symbols_icons`.
3. **Import Material:** `package:material_ui/material_ui.dart` (bukan `package:flutter/material.dart`).
4. **Clean Architecture:** ikuti folder di `ARCHITECTURE.md`.
5. **Jangan edit file `*.g.dart`.** Jalankan `build_runner`.
6. **`flutter analyze` harus bersih** sebelum menyatakan selesai.
7. **Verifikasi dulu, baru klaim.** Jalankan command dan tunjukkan output.

---

## 📚 Dokumen penting

| File | Isi |
|---|---|
| `HANDOFF.md` | **Mulai di sini untuk AI berikutnya** |
| `PROGRESS.md` | Log progres + keputusan teknis |
| `PERFORMANCE.md` | Audit performa, hotspot, protokol ukur, dan prompt hardening |
| `docs/superpowers/specs/2026-12-02-creamtask-design.md` | Spec perilaku dan data model |
| `.md/*` | PRD, AGENTS, ARCHITECTURE, SCHEMA, TASKS |
| `stitch_task_planner_mobile_ui/*/code.html` | Desain visual per layar |
