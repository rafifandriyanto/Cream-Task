# HANDOFF — CreamTask

Dokumen ini adalah **titik masuk untuk AI/model berikutnya**. Tujuannya: siapa pun
(atau model apa pun) yang membacanya bisa melanjutkan proyek tanpa konteks
percakapan sebelumnya.

Terakhir diperbarui: **2026-12-08** (bilingual ID/EN default Indonesia, startup langsung ke Home tanpa splash overlay, login editorial, roadmap #6–#8: countdown widget, focus stats widget, recurring advanced Drift v5, feedback pass logout/pill/widget/focus, 146 test lulus; verifikasi visual widget baru di HP masih tertunda karena perangkat tidak tersambung). Roadmap fitur berikutnya ada di **§12**; audit performa ada di [`PERFORMANCE.md`](PERFORMANCE.md).

---

## 0. Prompt siap tempel

Salin blok ini ke model/AI baru (AntiGravity, Claude, GPT, Gemini, dll.):

```text
Kamu melanjutkan proyek Flutter bernama CreamTask di
"D:\Coding\MOBILE (Android)\aplikasi-CreamTask".

BACA DULU, BERURUTAN:
1. HANDOFF.md (root proyek) — status, konvensi, tugas berikutnya
2. README.md (root proyek) — ringkasan fitur & yang belum selesai
3. docs/superpowers/specs/2026-12-02-creamtask-design.md — spec perilaku
4. PROGRESS.md — log keputusan teknis
5. stitch_task_planner_mobile_ui/<screen>/code.html — desain visual

TUGAS TERBARU: lanjutkan dari Weekly review (`/review`) yang sudah menggantikan
Goals/XP; jangan mengulang Fase 1–5 atau setup Google provider.
- Project `creamtask-e1a9e` masih pada Spark/no-cost, provider Google sudah
  Enabled, SHA debug sudah didaftarkan, dan `app/android/app/google-services.json`
  sudah diperbarui untuk `app.creamtask.app`.
- Build debug dengan config OAuth baru sudah **BERHASIL** (2026-12-05, APK 192,8 MB,
  memuat `google_app_id` + `default_web_client_id`, ditandatangani debug SHA-1
  yang terdaftar di Firebase). **Google Sign-In sudah teruji di HP** dan sesi
  Firebase bertahan setelah relaunch.
- Firebase AI Logic belum di-onboard; probe API mengembalikan **403
  `PERMISSION_DENIED`**. Gemini Developer API free tier tetap di Spark tanpa
  billing. Jangan upgrade billing, pilih Vertex AI/Agent Platform, atau menyetujui biaya.
- Sisa uji HP: notifikasi nyata sudah diverifikasi (heads-up, Mark done, Snooze; fix `ActionBroadcastReceiver`). Lanjutkan AI Logic
  hanya bila tetap di Spark; siapkan App Check debug untuk uji lokal dan production
  attestation sebelum rilis.
Fase 3 (Home, Add Task, Task Detail), Fase 4 (notifikasi), dan Fase 5
(Weekly review, Settings, AI, polish) sudah selesai; jangan dibangun ulang.
XP/level/trophy sudah dihapus dari UI.

ATURAN KERAS:
- Jangan pakai Colors.* atau hex hardcoded. Pakai AppColors / context.palette.
- Jangan pakai Icons.*. Pakai Symbols.* dari material_symbols_icons.
- Import Material: package:material_ui/material_ui.dart
- Jangan edit file *.g.dart. Jalankan build_runner.
- flutter analyze harus "No issues found!" sebelum klaim selesai.
- Jangan klaim selesai tanpa menjalankan command verifikasi dan menunjukkan output.

Lingkungan: Flutter 3.50.1 di D:\flutter. Selalu set
$env:GRADLE_USER_HOME='D:\gradle'; $env:PUB_CACHE='D:\pub-cache'
sebelum command Flutter, dan jalankan dari folder app/.
```

---

## 1. Misi saat ini

**Selesaikan verifikasi manual bilingual/login/logout dan ketiga widget di HP, lalu lanjut roadmap berikutnya hanya setelah konfirmasi manusia; Firebase AI Logic tetap menunggu onboarding Console.**

Validasi terbaru: analyzer bersih, **146 unit/widget test passed** (`flutter test -j 1`),
`flutter build apk --debug` **berhasil**, dan `flutter build apk --release --split-per-abi`
berhasil (arm64 25,2 MB, armv7 23,4 MB, x86_64 26,5 MB). Bilingual Indonesia/English
(default Indonesia, toggle di Settings) sudah mencakup seluruh layar, error auth,
toast, notifikasi, dan pratinjau heads-up. **Google Sign-In sudah teruji di HP**
(consent Google → Home; sesi Firebase bertahan setelah force-stop + relaunch),
dan **AI via Gemini API Key pengguna sudah online di HP** (chip `Gemini`, parsing
tanggal/jam/prioritas/kategori benar; model `gemini-3.5-flash-lite`).
Yang belum: verifikasi visual build 2026-12-08 di HP (login, dialog bahasa, dark mode,
Weekly review/Pomodoro, Export JSON), roadmap #6–#8 (countdown widget, focus stats
widget, recurring advanced), Firebase AI Logic lewat Console (bukan API key pengguna),
serta verifikasi UI lanjutan seperti TalkBack, tablet rail, dan font scale 2.0.

1. Notifikasi nyata **sudah terverifikasi**: heads-up muncul, **Mark done**
   menyelesaikan task (DB `is_completed=1`), dan **Snooze** menjadwalkan ulang
   +10 menit. Jangan ulangi; bug `ActionBroadcastReceiver` sudah diperbaiki.
2. Uji toggle Dark Mode di **Settings**, Export JSON via share sheet, layar
   **Weekly review** (`/review`) + timer Pomodoro, serta banner preview (`/preview/notification`).
3. Firebase AI Logic (jalur Firebase, bukan API key pengguna): onboarding lewat
   Console (**Get started**) dengan Gemini Developer API free tier — tetap Spark,
   tanpa billing. Probe API saat ini mengembalikan 403 PERMISSION_DENIED. Setelah
   aktif, tambahkan App Check (debug provider untuk lokal, Play Integrity sebelum
   rilis) dan uji parser online terpisah dari fallback lokal. Jalur API key
   pengguna **sudah terverifikasi** dengan `gemini-3.5-flash-lite`.

---

## 2. Baseline proyek sebelum pembaruan Firebase

Hasil berikut adalah baseline historis yang tercatat sebelum konfigurasi Firebase
Android terbaru dipasang. Untuk progres Firebase dan percobaan build setelahnya,
ikuti catatan **Firebase dan verifikasi yang BELUM selesai** di atas.

Jangan mengulang pekerjaan ini. Semua sudah ada dan lulus verifikasi:

| Verifikasi | Hasil |
|---|---|
| `flutter analyze` | `No issues found!` |
| `flutter test -j 1` | `146 tests passed` |
| `flutter build apk --debug` | Berhasil |
| `dart run build_runner build` | Output tergenerate tanpa error |

**Yang SUDAH ada:**
- Design system lengkap (light + dark) + 3 font lokal terbundel di `assets/fonts/`
- Auth Google + profil + router guard + mode offline (langsung Home tanpa Firebase)
- 5 tabel Drift + DAO + seed kategori
- `TaskRepository`, `StatsRepository`
- `GeminiTaskParser`: mendukung Gemini API Key langsung dari Settings, `firebase_ai`, atau fallback `LocalAiParser` + chip `Gemini` / `offline`
- `AppSettingsStore` (`SharedPreferences`) untuk tema, preferensi notifikasi/snooze, `geminiApiKey`, dan `localDisplayName`
- `DataExportService` (ekspor JSON via `share_plus`)
- Provider Riverpod + widget bersama (`CreamBottomNav`, `TaskCard`, `CategoryChip`, `UserAvatar`)
- Logo & ikon custom CreamTask (`assets/images/logo.png`, Android adaptive & mipmap, iOS AppIcon, `@drawable/ic_notification`)
- Layar lengkap: Home (geser minggu + `Today`, swipe-to-delete, pill streak, kartu pintasan Weekly review), Add Task (create/edit, `At time`, warning reminder lewat), Task Detail (delete + focus), Weekly review (`/review`), Settings (`/settings`), Notification Settings (`/settings/notifications`), Heads-up Preview (`/preview/notification`)
- Notifikasi: `NotificationService`, `ReminderScheduler`, aksi Mark done/Snooze,
  rationale izin + banner ditolak/nonaktif inline, reschedule saat start
- Widget home-screen Android: `TaskWidgetProvider` + `HomeWidgetService`
  (snapshot `SharedPreferences`, maks. 5 task hari ini, tombol `+` → Add Task),
  `CountdownWidgetProvider` (deadline terdekat), `FocusWidgetProvider`
  (menit fokus hari ini/minggu)
- 146 unit/widget test

**Firebase dan verifikasi yang BELUM selesai:**
- Build debug dengan config baru sudah berhasil (2026-12-05 19:05, 192,8 MB, memuat `google_app_id` + `default_web_client_id`, signed dengan SHA-1 debug terdaftar). Heap Gradle tetap 2 GB; jangan naikkan ke 8 GB.
- Google Sign-In di HP **sudah terverifikasi** (2026-12-05). Notifikasi nyata (heads-up, Mark done, Snooze) juga sudah terverifikasi setelah fix `ActionBroadcastReceiver`.
- AI via **Gemini API Key pengguna** sudah terverifikasi online di HP. Model direct-API `gemini-3.5-flash-lite` (model lama `gemini-2.5-flash` 404 untuk key baru); parser menerima `HH:mm:ss`.
- Audit UI/UX diterapkan: target sentuh 48dp (checkbox task, pill form, tombol AI, bottom nav, profil), `Semantics`, centang pada pill terpilih, teks 10px→11px. Build terbaru sudah terpasang dan dicek visual di HP 2026-12-07 (dark mode: Home, `/calendar`, `/matrix`, `/habits`, widget).
- Firebase AI Logic (jalur Firebase) belum di-onboard; probe API mengembalikan 403 `PERMISSION_DENIED`. Onboarding lewat Console (**Get started**) memakai Gemini Developer API free tier (tetap Spark, tanpa billing). Jangan pilih provider/opsi berbayar; berhenti dan bertanya jika ada permintaan upgrade/biaya.
- Jika Firebase AI Logic diaktifkan, setup-nya menerapkan App Check: debug provider untuk local testing, production attestation sebelum rilis. Uji AI online terpisah dari fallback parser lokal.
- Verifikasi TalkBack, layout tablet/rail, dan font scale 2.0 (belum)
- `GoogleService-Info.plist` untuk iOS
- Verifikasi iOS di macOS / Xcode

---

## 3. Setup lingkungan (jika mesin baru)

```powershell
# 1. Flutter 3.50.1 harus terpasang (D:\flutter)
& 'D:\flutter\bin\flutter.bat' --version

# 2. Cache ke drive D (C: pernah penuh)
$env:GRADLE_USER_HOME='D:\gradle'
$env:PUB_CACHE='D:\pub-cache'

# 3. Ambil dependency
cd "D:\Coding\MOBILE (Android)\aplikasi-CreamTask\app"
& 'D:\flutter\bin\flutter.bat' pub get

# 4. Cek baseline
& 'D:\flutter\bin\flutter.bat' analyze
& 'D:\flutter\bin\flutter.bat' test

# 5. Jalankan
& 'D:\flutter\bin\flutter.bat' run
```

Android SDK di `D:\Android\Sdk`. `compileSdk = 37` + core library desugaring
sudah diatur di `android/app/build.gradle.kts`.

---

## 4. Peta file & tanggung jawab

```
app/lib/
├─ main.dart                  # ProviderScope, Firebase opsional, MaterialApp.router
├─ core/
│  ├─ l10n/app_language.dart   # context.tr(en, id) + AppLanguage.tr
│  ├─ router/app_router.dart  # GoRouter + auth guard (HANYA /login, /profile)
│  ├─ theme/app_colors.dart   # AppColors + AppPalette + context.palette
│  ├─ theme/app_theme.dart    # AppTheme.light/dark, AppRadii, AppSpacing, AppDurations
│  ├─ theme/app_typography.dart # AppTypography (headlineLg, bodyMd, dll.)
│  ├─ utils/
│  │  ├─ date_formatter.dart  # startOfDay, addDays, isSameDay
│  │  ├─ hex_color.dart       # parse #RRGGBB dari kategori
│  │  └─ local_ai_parser.dart # LocalAiParser.parse(input, {now})
├─ domain/entities/
│  ├─ task_priority.dart      # low=0, medium=1, high=2
│  ├─ recurrence_rule.dart    # none=0, daily=1, weekly=2, weeklyDays=3, monthly=4
│  ├─ parsed_task.dart        # hasil parser
│  └─ stats_snapshot.dart     # totalCompleted, streak, lastCompletedDate
├─ data/
│  ├─ database/
│  │  ├─ tables.dart          # Tasks, Subtasks, Categories, UserStats, DailyStats
│  │  ├─ app_database.dart    # AppDatabase(), AppDatabase.forTesting(executor)
│  │  └─ daos/{task_dao,stats_dao}.dart
│  └─ repositories/
│     ├─ auth_repository.dart
│     ├─ task_repository.dart
│     └─ stats_repository.dart
└─ presentation/
   ├─ providers/
   │  ├─ auth_provider.dart
   │  └─ app_providers.dart    # database, repositories, selected date, streams
   ├─ widgets/                 # ProgressRing, DateStrip, TaskCard,
   │                           # CreamTaskLogoPainter, EmptyState, UserAvatar
   └─ screens/
      ├─ auth/{login,profile}_screen.dart
      ├─ home/home_screen.dart
      └─ task/{add_task,task_detail}_screen.dart
```

**File yang WAJIB dibaca sebelum Fase 3:**
- `app/lib/data/repositories/task_repository.dart`
- `app/lib/data/repositories/stats_repository.dart`
- `app/lib/data/database/app_database.dart`
- `app/lib/core/theme/app_theme.dart`
- `app/lib/core/router/app_router.dart`
- Desain HTML: `home_dashboard`, `to_do_list_home`, `add_new_task`,
  `task_detail_dashboard`, `task_detail`

---

## 5. API yang sudah tersedia (jangan reinvent)

### `AppDatabase`

```dart
AppDatabase();                              // produksi, file 'creamtask'
AppDatabase.forTesting(QueryExecutor executor); // test, mis. NativeDatabase.memory()
final TaskDao taskDao;
final StatsDao statsDao;
```

### `TaskRepository`

```dart
TaskRepository(AppDatabase db, StatsRepository stats,
    {DateTime Function()? clock, Uuid? uuid});

Stream<List<Task>> watchTasksForDay(DateTime day);
Stream<List<Task>> watchAllTasks();
Future<Task?> findTask(String id);
Stream<Task?> watchTask(String id);
Stream<List<Subtask>> watchSubtasks(String taskId);
Stream<List<Category>> watchCategories();
Future<List<Category>> allCategories();

Future<Task> createTask({
  required String title,
  required DateTime dueDate,
  String? description,
  TaskPriority priority = TaskPriority.medium,
  String? categoryId,
  RecurrenceRule recurrence = RecurrenceRule.none,
  int? reminderOffsetMinutes,
  String userId = StatsRepository.localUserId,
  int sortIndex = 0,
});

Future<void> updateTask(Task task);
Future<void> deleteTask(String id);
Future<void> setTaskCompleted(String id, {required bool completed});

Future<Subtask> addSubtask({required String taskId, required String title, int sortIndex = 0});
Future<void> updateSubtask(Subtask subtask);
Future<void> setSubtaskCompleted(String id, {required bool completed});
Future<void> deleteSubtask(String id);
static double progressFor(List<Subtask> subtasks);
```

Catatan: `createTask` **mewajibkan** `dueDate` (non-null). Hasil parser bisa
`null`, jadi Add Task screen harus memberi default (mis. hari ini 09:00).

### `StatsRepository`

```dart
StatsRepository(AppDatabase db, {DateTime Function()? clock});

static const String localUserId = 'local';

Future<StatsSnapshot> load({String userId = localUserId, DateTime? now});
Future<int> currentStreak({DateTime? now});
Future<void> recordTaskCompletion({
  required DateTime completedAt,
  String userId = localUserId,
});
```

### `LocalAiParser`

```dart
const LocalAiParser();
ParsedTask parse(String input, {DateTime? now});
```

`ParsedTask`: `title`, `dueDate` (nullable), `priority`, `categoryName`
(nama, bukan id), `recurrence`, `reminderOffsetMinutes`.

### Theme

```dart
context.palette.surface / onSurface / primary / primarySoft / success /
  danger / outlineCard / trackNeutral / ...   // light/dark aware
AppColors.*          // token kanonik light
AppRadii.sm/md/lg/xl/full + smAll/mdAll/lgAll/xlAll/sheetTop
AppSpacing.xs=4 sm=8 md=12 lg=16 xl=20 section=24 pageMargin=20
AppDurations.stateChange=120ms progressFill=250ms
AppTypography.headlineLg / headlineMd / titleMd / bodyMd / bodySm /
  labelMd / labelSm / monoSm
```

---

## 6. Rencana Fase 3 — langkah demi langkah

> ✅ **Sudah selesai.** Bagian ini dipertahankan sebagai referensi keputusan
> implementasi; jangan diulang. Lanjut ke ringkasan Fase 4/5 di bagian 7.

### Langkah 3.1 — Provider database & repository

Buat `app/lib/presentation/providers/app_providers.dart` (atau pecah per file):

```dart
final Provider<AppDatabase> databaseProvider =
    Provider<AppDatabase>((ref) {
      final AppDatabase db = AppDatabase();
      ref.onDispose(db.close);
      return db;
    });

final Provider<StatsRepository> statsRepositoryProvider = ...;
final Provider<TaskRepository> taskRepositoryProvider = ...;
final Provider<DateTime> selectedDateProvider = ...; // Notifier<DateTime>
final StreamProvider<List<Task>> tasksForSelectedDayProvider = ...;
final StreamProvider<StatsSnapshot> statsProvider = ...;
```

**Verifikasi:** `flutter analyze` bersih.

> Jangan lupa `ref.onDispose(db.close)` supaya koneksi DB ditutup.

### Langkah 3.2 — Widget bersama

Buat di `app/lib/presentation/widgets/`:

| Widget | Tanggung jawab |
|---|---|
| `progress_ring.dart` | Ring melingkar dari `double progress` (0..1), animasi 250ms |
| `task_card.dart` | Judul, kategori, prioritas, jam, ring subtask, tap → detail |
| `date_strip.dart` | 7 hari horizontal, tanggal terpilih highlight |
| `ai_input_bar.dart` | TextField + tombol auto_awesome → callback hasil parse |
| `empty_state.dart` | Ilustrasi/ikon + teks saat tidak ada task |

**Aturan:** semua warna dari `context.palette`, semua ikon `Symbols.*`.
Progress ring **tidak boleh** hardcode persentase — hitung dari
`TaskRepository.progressFor(subtasks)`.

**Test:** widget test `ProgressRing` merender persentase yang dihitung, dan
`TaskCard` merender prioritas + kategori + ring.

### Langkah 3.3 — HomeScreen

Buat `app/lib/presentation/screens/home/home_screen.dart`.

Isi (gabungan `home_dashboard` + `to_do_list_home`, sesuai spec):

1. Header: sapaan ("Good morning, ...") + `XpBadge`
2. `AiInputBar` — saat submit, parse via `LocalAiParser`, buka Add Task
   dengan nilai terisi
3. `DateStrip` — 7 hari, mengubah `selectedDateProvider`
4. Daftar `TaskCard` untuk hari terpilih
5. Kartu "Upcoming meeting" (dari desain `to_do_list_home`)
6. Milestones: maksimal 3 bar progres per kategori
   (`completed / total` dari task kategori itu) — **derive, jangan simpan tabel**
7. `EmptyState` bila tidak ada task
8. Pill streak kanan header dan kartu "Weekly review" di bawah AI bar → buka `/review`

Gunakan `ConsumerWidget` + `ref.watch`.
Background `context.palette.surface`, kartu `context.palette.surfaceCard`.

### Langkah 3.4 — AddTaskScreen

Buat `app/lib/presentation/screens/task/add_task_screen.dart` sebagai bottom
sheet (`showModalBottomSheet`), route `/task/new`.

Isi:
- AI textarea → tombol parse → isi judul/ tanggal/prioritas/kategori/reminder
- Field judul + deskripsi
- Date picker + time picker (`showDatePicker`, `showTimePicker`)
- Priority selector (low/medium/high)
- Category dropdown (dari `watchCategories()`)
- Repeat selector (none/daily/weekly)
- Reminder selector (none/5/10/15/30/60 menit)
- Tombol Save → `TaskRepository.createTask(...)`
- **Save tidak boleh menutup tanpa menulis.**

`ParsedTask.categoryName` harus dipetakan ke `Category.id` dengan mencari nama
yang cocok (case-insensitive); kalau tidak ada, biarkan `null`.

### Langkah 3.5 — TaskDetailScreen

Buat `app/lib/presentation/screens/task/task_detail_screen.dart`, route
`/task/:id`.

Isi (gabungan `task_detail_dashboard` + `task_detail`):
- Header kartu: judul, kategori, tanggal, prioritas
- Progress ring besar (160 px) di mode Focus, ring kecil di mode biasa
- Toggle "Focus" di AppBar → tukar blok header
- Checklist subtask: checkbox, tambah subtask, swipe/hapus
- Tombol **Mark as Done** → `setTaskCompleted(id, completed: true)`
- Tombol **Edit** → buka Add Task dalam mode edit (`updateTask`)
- Ring ikut berubah saat subtask dicentang

### Langkah 3.6 — Router

Ubah `app/lib/core/router/app_router.dart`:

- Tambah `AppRoutes.home = '/home'`, `taskNew = '/task/new'`,
  `taskDetail = '/task/:id'`
- Setelah login, arahkan ke `/home` (bukan `/profile`)
- Profil tetap bisa diakses dari Home/Settings
- `redirect` harus mengizinkan `/home` hanya saat signed-in

**Verifikasi akhir Fase 3**

```powershell
& 'D:\flutter\bin\flutter.bat' analyze     # No issues found!
& 'D:\flutter\bin\flutter.bat' test        # semua lulus
& 'D:\flutter\bin\flutter.bat' build apk --debug
```

Manual test di emulator:
buat task → muncul di Home → buka detail → centang subtask → ring bergerak →
Mark as Done → completion tercatat dan streak bertambah.

---

## 7. Fase 4 (selesai) & 5 — ringkas

### Fase 4 — Notifikasi — ✅ kode selesai
- `lib/data/services/reminder_scheduler.dart` — `ReminderScheduler` interface,
  `NoopReminderScheduler`, dan `ReminderSchedule.nextFireFor` (pure).
- `lib/data/services/notification_service.dart` — `init()`, `scheduleTask`,
  `cancelTask`, `snoozeTask`, `rescheduleAll`, `launchTaskId`,
  `notificationsAllowed`, `requestPermissions`. ID = FNV-1a dari UUID.
- `lib/data/services/notification_actions.dart` — `NotificationActions`
  (Mark done / Snooze) + `notificationActionCallback` background isolate.
- `TaskRepository` — `reminders:` opsional; schedule create/edit/undo/next
  occurrence, cancel complete/delete, semua best-effort.
- `main.dart` — init sebelum `runApp`, `rescheduleAll()` saat start, deep link
  ke `/task/:id` saat notifikasi di-tap.
- `add_task_screen.dart` — dialog rationale sebelum prompt izin OS.
- Android manifest — `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`,
  `RECEIVE_BOOT_COMPLETED`, `VIBRATE` + `ScheduledNotificationReceiver`,
  `ScheduledNotificationBootReceiver`, dan `ActionBroadcastReceiver`
  (wajib agar Mark done/Snooze tidak dibuang diam-diam).
- Test: `reminder_schedule_test`, `task_reminder_test`,
  `notification_actions_test`, `add_task_permission_test`,
  `android_manifest_test`.
- **Sudah diverifikasi di HP** (2026-12-05): heads-up nyata, Mark done
  (DB `is_completed=1`, completion tercatat, UI refresh saat resume tanpa restart),
  dan Snooze (+10 menit, alarm baru).

### Fase 5 — Weekly Review & Polish
- `/review` (`review_screen`) — completion minggu ini, grafik 7 hari, kategori,
  carry-over, streak, dan Pomodoro
- `/settings` — profil, tema, notifikasi, sync (inert), export, logout
- `/settings/notifications` — heads-up, sound, vibration, snooze (pakai
  `NotificationService` yang sudah ada; tampilkan state izin ditolak inline)
- `/preview/notification` — demo banner
- Toggle dark mode → butuh `shared_preferences` (belum ada di pubspec)
- Export JSON via share sheet
- `AiTaskParser` interface + `GeminiTaskParser` (`firebase_ai`) → fallback
  `LocalAiParser`
- Bundle font sebagai asset (unduh 3 font, daftarkan di `pubspec.yaml`,
  ganti `GoogleFonts.*` dengan `TextStyle(fontFamily: ...)`)
- Widget test + fidelity pass 9 layar

---

## 8. Jebakan teknis (sudah pernah menggagalkan build)

1. **Import Material salah.** Flutter 3.50 memakai
   `package:material_ui/material_ui.dart`. `package:flutter/material.dart`
   deprecated.
2. **`ColorScheme(...)` hanya menerima parameter inti.** Container/outline
   diatur lewat `.copyWith(...)`.
3. **Nama tipe theme:** `CardThemeData`, `DialogThemeData`, `AppBarThemeData`,
   `InputDecorationThemeData`, `ChipThemeData`, `NavigationBarThemeData`.
4. **`TextTheme` memakai nama Material** (`bodyMedium`, `bodySmall`,
   `labelSmall`), bukan `bodyMd`/`bodySm`/`labelSm` (itu milik `AppTypography`).
5. **Drift `orderBy` butuh `List<OrderingTerm Function(T)>`**, bukan list
   `OrderingTerm`. Contoh benar ada di `task_dao.dart`.
6. **Regex dengan tanda kutip di raw string** (`'...jum\'at...'`) merusak
   parser. Sudah dihapus; jangan dikembalikan.
7. **`build_runner`** harus dijalankan dari folder `app/`. Opsi
   `--delete-conflicting-outputs` di versi ini diabaikan (warning saja).
8. **`compileSdk = 37` + desugaring** wajib untuk
   `flutter_local_notifications 23.x`.
9. **Disk C pernah penuh.** Selalu set `GRADLE_USER_HOME` dan `PUB_CACHE` ke D.
10. **Jangan edit `*.g.dart`.** Regenerate.
11. **Widget test jangan menyentuh Drift.** Stream Drift tidak emit di
    `fake_async`, dan `pumpAndSettle()` menunggu `CircularProgressIndicator`
    selamanya (test 10 menit lalu timeout). Pola yang dipakai sekarang:
    override provider dengan stream statis, lalu `pump()` sekali:

    ```dart
    ProviderScope(
      overrides: [
        tasksForSelectedDayProvider.overrideWith(
          (ref) => Stream<List<Task>>.value(tasks),
        ),
        subtasksProvider.overrideWith(
          (ref, id) => Stream<List<Subtask>>.value(const <Subtask>[]),
        ),
      ],
      child: ...,
    )
    ```

    Jangan pakai database in-memory + `pumpAndSettle`. Contoh lengkap ada di
    `test/presentation/{task_card,home_screen,empty_state}_test.dart`.
12. **`AsyncValue.valueOrNull` tidak ada di Riverpod 3.** Pakai `.value`.
13. **`AppRadii.full` adalah `double`**, bukan `BorderRadius`. Pakai
    `BorderRadius.circular(AppRadii.full)`.
14. **ID notifikasi jangan pakai `String.hashCode`.** Hash-nya bisa berubah
    antar-run sehingga notifikasi lama jadi yatim. Pakai FNV-1a di
    `NotificationService.idFor`.
15. **Jangan panggil plugin notifikasi di unit test.** `NotificationService`
    dibuat lewat provider; untuk test override `notificationServiceProvider`
    dengan subclass yang menimpa `notificationsAllowed`/`requestPermissions`.
    Plugin dipanggil hanya di device.
16. **MIUI menolak `adb install` saat aplikasi lain di foreground**
    (`INSTALL_FAILED_USER_RESTRICTED: Install canceled by user`). Tutup
    game/aplikasi, nyalakan layar, lalu ulangi
    `adb install -r -t --user 0 <apk>`. Jika masih ditolak, push APK lalu
    install lewat shell: `adb push <apk> /data/local/tmp/app.apk` dan
    `adb shell pm install -r /data/local/tmp/app.apk` (cara ini berhasil).
17. **`zonedSchedule` menerima instant UTC.** `_clock()` mengembalikan waktu
    lokal; `tz.TZDateTime.from(when, tz.UTC)` mempertahankan instant-nya.
    Jangan mengganti ke `tz.local` tanpa men-set local location dari platform.
18. **APK debug memang besar.** Build debug saat ini ±230 MB dan bisa tampil
    ±385 MB terpasang karena `kernel_blob.bin` (JIT), 3 ABI, validation layer,
    dan data aplikasi. Untuk ukuran normal, pakai
    `flutter build apk --release --split-per-abi` (arm64 ±23,7 MB).

---

## 9. Definisi selesai (per fase)

Sebuah fase **boleh dilaporkan selesai** hanya jika:

- [ ] Fitur yang diminta berjalan, bukan stub.
- [ ] `flutter analyze` → `No issues found!` (output ditunjukkan).
- [ ] `flutter test` → semua lulus (jumlah ditunjukkan).
- [ ] `flutter build apk --debug` → berhasil.
- [ ] `PROGRESS.md` diperbarui.
- [ ] Tidak ada warna/ikon hardcoded di file baru.

**Jangan** menulis "seharusnya jalan", "kemungkinan lulus", atau "sudah
beres" tanpa output command di atas.

---

## 10. Keputusan yang sudah dikunci (jangan dibuka lagi)

| Topik | Keputusan | Alasan |
|---|---|---|
| Database | Drift (bukan Isar) | Isar tidak dirawat, gagal di Dart baru |
| State | Riverpod tanpa codegen | Satu generator (Drift) saja |
| Priority | 0=low, 1=medium, 2=high | Ikut `SCHEMA.md`; `ORDER BY priority DESC` |
| Tabel stats | `UserStats` + `DailyStats` | Lifetime vs per hari, keduanya dibutuhkan |
| Gamifikasi | XP/level/trophy dihapus; streak + Weekly review dipertahankan | Fokus ke review progres, bukan hadiah |
| Completion ganda | Dicegah `Tasks.xpAwarded` | Uncheck→check tidak menambah statistik |
| Home ganda | `home_dashboard` + `to_do_list_home` jadi satu | Spec desain |
| Detail ganda | `task_detail` jadi mode "Focus" | Spec desain |
| Auth | Firebase opsional, offline-safe | Tanpa `google-services.json` tetap jalan |
| Foto profil | URI `file://` di `photoURL` | Firebase Storage belum ada |
| ID notifikasi | FNV-1a 31-bit dari UUID task | `String.hashCode` tidak stabil antar-run |
| Snooze | 10 menit (default service) | Settings menyusul di Fase 5 |
| Jadwal notifikasi | `dueDate - reminderOffsetMinutes`, instant UTC | Zona lokal perangkat belum queryable |

---

## 11. Blocker yang butuh manusia

| Blocker | Dampak | Solusi |
|---|---|---|
| Firebase AI Logic belum di-onboard | AI online melalui Firebase belum siap | Lanjut hanya jika tetap di Spark tanpa billing; jaga App Check; stop dan tanyakan pengguna jika perlu upgrade/biaya |
| Notifikasi nyata | Sudah diverifikasi di HP: heads-up, Mark done, Snooze; fix `ActionBroadcastReceiver` | Aksi background menulis DB di isolate lain; UI refresh lewat lifecycle `resumed` |
| `GoogleService-Info.plist` belum ada | iOS auth | Daftarkan/unduh config iOS dari Firebase Console |
| Tidak ada Mac/Xcode | iOS tidak bisa diverifikasi | Uji di macOS |
| Repo sudah ada | Riwayat/rollback tersedia | https://github.com/rafifandriyanto/Cream-Task.git |

---

## 12. Roadmap fitur berikutnya

Urutan prioritas yang disarankan. 12.1–12.5 plus label/tag, calendar, Eisenhower
matrix, dan habit tracker **sudah selesai**; sisa roadmap #6–#8 ada di
`README.md`. **Jangan anggap fitur lain sudah ada** hanya karena disebut di
README/PROGRESS.

Setelah fitur selesai, lanjut ke hardening performa di `PERFORMANCE.md`. Prompt
siap tempel untuk AI berikutnya ada di `PERFORMANCE.md` §4.

Aturan umum:
- Tetap **offline-first** dan **Spark/no-cost**. Jangan menambah layanan berbayar,
  Firebase Blaze, Vertex AI, atau backend baru tanpa persetujuan pengguna.
- Jangan mengembalikan XP/level/trophy. Weekly review dan streak tetap dipakai.
- Pertahankan Pomodoro global yang sudah ada; fitur focus session menambah
  pencatatan per task, bukan mengganti timer global.
- Setiap fitur harus punya test dan diverifikasi dengan `flutter analyze`,
  `flutter test -j 1`, serta build debug.

### 12.1 Smart reschedule overdue — prioritas #1 ✅ selesai 2026-12-06
**Tujuan:** menyelesaikan carry-over dari Weekly review tanpa memindahkan task
satu per satu.

**Perilaku:**
- Di bagian **Carry-over** pada `ReviewScreen`, tambah aksi:
  - `Move to today`
  - `Move to tomorrow`
- Tampilkan konfirmasi berisi jumlah task yang akan dipindahkan.
- Setelah dipindahkan, jadwal notifikasi task harus di-reschedule dan daftar
  carry-over langsung ter-update.
- Task berulang tidak boleh kehilangan aturan recurrence; cukup ubah `dueDate`
  occurrence yang sedang overdue.

**Perubahan yang mungkin diperlukan:**
- `TaskRepository`: method bulk reschedule, misalnya
  `rescheduleOverdue({required DateTime targetDay})`.
- `ReviewScreen`: tombol + dialog konfirmasi + state loading.
- Test repository untuk memastikan `dueDate`, `reminderOffsetMinutes`, dan
  recurrence tetap benar, serta notifikasi lama dibatalkan/dijadwalkan ulang.

**Acceptance criteria:**
- Semua task overdue yang dipilih pindah ke tanggal target.
- Notifikasi task mengikuti tanggal baru.
- Tidak ada task yang terduplikasi.
- Weekly review merefresh carry-over tanpa restart.

**Effort:** kecil–sedang. **Risiko:** rendah.

### 12.2 ✅ selesai 2026-12-06 Search & filter — prioritas #2
**Tujuan:** task tetap mudah ditemukan saat jumlahnya banyak.

**Perilaku:**
- Search berdasarkan judul dan deskripsi.
- Filter: status (semua/aktif/selesai), kategori, dan rentang tanggal.
- Hasil bisa dibuka ke Task Detail seperti biasa.
- Empty state yang jelas saat tidak ada hasil.

**Perubahan yang mungkin diperlukan:**
- Query Drift di `TaskDao` + method repository, atau filter di provider jika
  dataset masih kecil.
- Layar/search sheet baru atau search bar di Home.
- Test query/filter dan widget test empty state.

**Acceptance criteria:**
- Pencarian case-insensitive untuk judul/deskripsi.
- Filter bisa dikombinasikan.
- Hasil tidak menampilkan task yang sudah dihapus.

**Effort:** kecil. **Risiko:** rendah.

### 12.3 ✅ selesai 2026-12-06 Focus session per task — prioritas #3
**Tujuan:** menghubungkan Pomodoro ke task tertentu dan menampilkan riwayat
fokus di Weekly review.

**Perilaku:**
- Dari Task Detail, user bisa memilih `Focus on this task`.
- Timer global tetap berjalan, tetapi menyimpan `taskId` sesi aktif.
- Selesaikan sesi otomatis saat timer mencapai 0; session juga bisa dihentikan
  manual.
- Weekly review menampilkan total sesi/menit fokus per task atau per kategori.
- Jangan menambah XP; fokus hanya metrik produktivitas.

**Perubahan yang mungkin diperlukan:**
- Tabel Drift baru, misalnya `FocusSessions` (`id`, `taskId`, `startedAt`,
  `endedAt`, `durationSeconds`, `completed`), plus migrasi schema dan
  `build_runner`.
- `focus_timer_provider.dart`: simpan task aktif dan hasil sesi.
- `TaskDetailScreen`, `ReviewScreen`, dan test timer/persistence.

**Acceptance criteria:**
- Sesi fokus tersimpan setelah app ditutup/dibuka.
- Task yang dihapus tidak membuat crash; relasi `taskId` memakai
  `onDelete: setNull` atau cascade yang disengaja.
- Timer global yang sudah ada tidak regresi.

**Effort:** sedang. **Risiko:** sedang (migrasi DB).

### 12.4 ✅ selesai 2026-12-06 Quick add dari luar aplikasi — prioritas #4
**Tujuan:** menangkap task tanpa membuka aplikasi penuh.

**Opsi:** Android home-screen widget, share-sheet receiver, atau keduanya.
Mulai dari salah satu; jangan kerjakan keduanya sekaligus.

**Perilaku:**
- Widget menampilkan task hari ini + tombol `+` untuk quick add.
- Share teks dari aplikasi lain membuka Add Task dengan judul terisi.
- Tetap mendukung mode offline dan penyimpanan lokal.

**Perubahan yang mungkin diperlukan:**
- Native Android widget (`AppWidgetProvider`, layout XML, deep link).
- Atau intent filter `ACTION_SEND` + handler Flutter.
- Test minimal untuk deep link/quick add; widget perlu verifikasi manual di HP.

**Acceptance criteria:**
- Quick add menghasilkan task yang sama seperti Add Task biasa.
- Tidak ada crash saat app belum pernah dibuka atau sedang logout.

**Effort:** sedang–besar (native). **Risiko:** sedang.

### 12.5 ✅ selesai 2026-12-07 Home-screen widget Android — prioritas #5
**Tujuan:** task hari ini terlihat dan Add Task bisa dibuka dari home screen.

**Perilaku:**
- `TaskWidgetProvider` menampilkan judul **Today**, maks. 5 task hari ini
  (belum selesai dulu), `+N more`, empty state, dan tombol `+` 48dp.
- Tap widget membuka app; tap `+` membuka Add Task saat cold start maupun saat
  app sudah berjalan.
- Snapshot JSON dari `HomeWidgetService` → `SharedPreferences`
  (`flutter.creamtask.widget_tasks`): hari ini s/d 30 hari, urut due date,
  maks. 100 task. Widget tidak membuka Drift/network.
- Warna light/dark dari `AppColors`; redraw tiap 30 menit dan setiap task
  berubah.

**Verifikasi:** `flutter analyze` bersih, `flutter test -j 1` → 120 passed,
`flutter build apk --debug` berhasil, resource + receiver widget ada di APK.
**Terverifikasi visual di HP 2026-12-07:** widget tampil di home screen dan tombol
`+` membuka Add Task saat app di background maupun cold start.

**Effort:** sedang (native). **Risiko:** rendah–sedang.

### ✅ selesai 2026-12-07 Calendar view / timeline — prioritas #6
**Tujuan:** melihat dan memilih tanggal tanpa menggulir satu minggu demi satu minggu.

**Perilaku:**
- Route `/calendar` (`calendar_screen.dart`): grid bulan Senin–Minggu, navigasi
  `‹ ›`, chip `Today`, dot jumlah task per hari (`primary` = masih ada yang
  belum selesai, `success` = semua selesai).
- Agenda hari terpilih menampilkan jam di gutter kiri + `TaskCard`, jadi tap ke
  Task Detail dan centang selesai tetap jalan.
- Memilih tanggal ikut meng-update `selectedDateProvider`, Home menampilkannya
  saat kembali.
- Data dari `allTasksProvider` yang sudah ada: tanpa query baru, tanpa dependency
  baru, tetap offline-first.
- Entry point: label bulan di Home (`Open calendar`), bottom nav tetap 3 item.

**Verifikasi:** `flutter analyze` bersih, `flutter test -j 1` → 120 passed,
`flutter build apk --debug` berhasil.
**Terverifikasi visual di HP 2026-12-07:** grid bulan, dot status, dan agenda
hari terpilih tampil benar.

### ✅ selesai 2026-12-07 Eisenhower Matrix
**Tujuan:** memprioritaskan task terbuka berdasarkan importance + urgency.

- Route `/matrix` (`matrix_screen.dart`); klasifikasi murni di
  `eisenhower_quadrant.dart` (`quadrantFor`, `groupByQuadrant`, `isUrgent`).
- Kuadran: **Do first** (penting + urgent), **Schedule** (penting, tidak urgent),
  **Delegate** (urgent, tidak penting), **Eliminate** (keduanya tidak).
- Prioritas tinggi = important; due hari ini/overdue = urgent. Task selesai
  diabaikan, urut due date, bisa dibuka/dicentang dari kuadran.
- Entry point: ikon `grid_view` di header Home. Test: klasifikasi, grouping,
  render, empty.

### ✅ selesai 2026-12-07 Habit tracker
**Tujuan:** kebiasaan harian dengan streak, tanpa XP/level.

- Tabel Drift `Habits` + `HabitEntries` (schema v3 → v4) dan `HabitRepository`
  (`watchHabits`, `watchEntries`, create/delete, `setDone`).
- Route `/habits` dari Settings → Habits: strip 7 hari, tap untuk centang,
  streak + `N/7 this week`, hapus dengan konfirmasi, empty state.
- Streak murni di `habit_streak.dart`; satu entry per habit per hari.
- Test: repository 4 + widget 2.

### ✅ selesai 2026-12-08 Countdown widget (#6)
**Tujuan:** hitung mundur ke deadline penting tanpa membuka app.

- Native `CountdownWidgetProvider` + layout `creamtask_countdown_widget.xml`;
  receiver di manifest, info XML tanpa konfigurasi per-widget.
- Deadline = task belum selesai terdekat di dalam snapshot 30 hari yang sudah
  ada (tidak ada query Drift dari widget). `HomeWidgetService.nextDeadline`
  + `countdownLabel` menghitung `Xd Yh` / `Yh Zm` / `Zm`.
- Resolusi 30 menit (batas minimum `updatePeriodMillis` Android) + refresh saat
  task berubah dari `MainActivity`.
- Test: snapshot/label countdown di `home_widget_service_test.dart`.
- Belum diverifikasi visual di HP.

### ✅ selesai 2026-12-08 Focus stats widget (#7)
**Tujuan:** total fokus hari ini dan minggu berjalan di home screen.

- Native `FocusWidgetProvider` + layout `creamtask_focus_widget.xml`;
  `HomeWidgetService.encodeFocusStats/syncFocusStats` menulis
  `{todayMinutes, weekMinutes, updatedAt}` ke `SharedPreferences`.
- `main.dart` mendengarkan status sesi fokus dan menyinkronkan snapshot; minggu
  dimulai Senin. Tidak mengubah logika Pomodoro global.
- Test: encode/format focus stats di `home_widget_service_test.dart`.
- Belum diverifikasi visual di HP.

### ✅ selesai 2026-12-08 Recurring advanced (#8)
**Tujuan:** pola "setiap Selasa & Kamis" dan "setiap bulan tanggal 5".

- `RecurrenceRule.weeklyDays(3)` dengan bitmask Sen=1 … Min=64 dan
  `RecurrenceRule.monthly(4)` yang clamp ke hari terakhir bulan pendek
  (`nextAfter`/`nextAfterReference` menerima mask/hari).
- Drift schema **v4 → v5**: kolom `recurrenceDays` + `recurrenceMonthDay`
  (default 0) di `Tasks`; migrasi `addColumn`; `*.g.dart` diregenerasi lewat
  `build_runner` (jangan diedit manual).
- `TaskRepository` create/edit/clone menyimpan dan menyalin field baru.
- UI Add/Edit Task: pill `Custom days`/`Hari tertentu` + 7 chip hari dan pill
  `Monthly`/`Bulanan` + dropdown tanggal 1–31; pilihan default mengikuti
  due date. AI parser tetap hanya tiga pola lama (lanjutan manual).
- Batasan: Export JSON dan snapshot widget tidak berubah, jadi detail lanjutan
  tidak ikut diekspor.
- Test: `recurrence_rule_test` 7, repository 13, `add_task_recurrence_test` 2.

### 12.6 Jangan dikerjakan dulu
- Kolaborasi/shared task dan cloud sync penuh: butuh backend, biaya, dan
  penanganan konflik.
- Habit tracker terpisah: berisiko mengulang gamifikasi yang sudah dihapus.
- Fitur berbayar/Vertex AI/Agent Platform: bertentangan dengan batasan Spark.

---

## 13. Cara melapor

Setelah menyelesaikan satu langkah/fase, laporkan dengan format:

```
## [Fase/Langkah] selesai

**Bukti:** [command] → [output persis]
**File dibuat/diubah:** [path]
**Keputusan baru:** [jika ada]
**Blocker:** [jika ada]
**Berikutnya:** [langkah selanjutnya]
```

Jangan lanjut ke fase berikutnya tanpa konfirmasi manusia.
