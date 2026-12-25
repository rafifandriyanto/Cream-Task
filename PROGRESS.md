# CreamTask — Progress & AI Handoff Tracker

Dokumen ini mencatat seluruh pekerjaan yang sudah selesai (**Wave 5 `[DONE]`**), serta aturan wajib proyek di [`AGENTS.md`](AGENTS.md).

> **Status Terakhir:** **Wave 5 `[DONE]` + Polish Pasca-Review + Rilis `v1.1.0` — `dart analyze lib test: No issues found!`, `flutter test --no-pub -j 1`: `185 tests passed!`, APK rilis arm64-v8a `1.1.0+3` sudah dibangun (`24,018,225` bytes / `22,91 MB`).**  
> **APK Terakhir (`app-arm64-v8a-release.apk`):** `1.1.0` (`versionName 1.1.0` / `versionCode 3`). Perangkat `145912557S011726` (TECNO CM5) terputus saat instalasi build `1.1.0`; build `1.0.1` sebelumnya sudah terpasang & berjalan. Screenshot README `v1.1.0` diambil dari build rilis di perangkat ini.

---

## Rencana Aktif Wave 5 — Polish Navbar `+`, Focus User-Friendly & 5 Fitur Guided Discovery `[DONE]`

### Sudah Selesai di Wave 5 (`[DONE]` — Terverifikasi `dart analyze lib test: No issues found!`)
- [x] **Rules & Handoff Proyek (`AGENTS.md`):** Dibuat di root repo (`AGENTS.md`) mencakup aturan desain warm cream, zero-glass, GPU 90Hz `+0 KB`, UX clarity, discovery test-safety, dan perintah build Windows.
- [x] **Persistensi Discovery & Tour (`app_settings_service.dart`, `app_providers.dart`, `main.dart`):**
  - Menambah field `hasCompletedTour`, `seenWhatsNewVersion` (`currentWhatsNewVersion = '1.1.0'`), `dismissedHints`, `discoveredHotspots` (CSV) tanpa mengganggu equality test `AppSettings`.
  - Menambah `autoDiscoveryEnabledProvider` (default `false` untuk test, di-override `true` di `main.dart`), `tourReplayRequestProvider`, dan method controller (`markTourCompleted`, `markWhatsNewSeen`, `dismissHint`, `markHotspotSeen`, `resetGuidesAndHints`).
- [x] **Split-Dock Navbar & Fix Warna `+` (`cream_bottom_nav.dart`):**
  - Memindahkan `BoxShadow` ke **luar** `Material(color: palette.primary)` (sebelumnya `DecoratedBox(boxShadow: palette.shadow)` di dalam `Material` menggelapkan warna `#FFC107` menjadi coklat-zaitun keruh).
  - Mengubah tombol `+` menjadi squircle cerah `58x58` (`BorderRadius.circular(20)`), memperbesar tab dock (`minHeight: 54`, `icon: 23`, `label: 12sp`, `scrollClearance: 104`), serta menambah param opsional `addButtonKey`, `showAddHotspot`, `onHotspotDismissed`.
- [x] **Modul 5 Fitur Discovery (`app/lib/presentation/widgets/feature_discovery.dart`):**
  - `SpotlightHotspot`: titik berdenyut lembut (*pulsing dot* + ring, berhenti saat `disableAnimationsOf` / setelah dicoba).
  - `ContextualHintBanner`: banner tips 1 baris bisa ditutup (`✕`), tersimpan per `hintId`.
  - `CoachMarkStep` + `showProductTourOverlay`: spotlight cutout lubang gelap (`PathOperation.difference`) + ring pulse + bubble tooltip berpanah (`1/4..4/4`, `Lewati`, `Lanjut`/`Selesai`).
  - `showWhatsNewSheet`: modal pengumuman fitur baru bergambar ikon vektor CreamTask dengan tombol `Mulai tur singkat (15d)` & `Mengerti`.
- [x] **Desain Ulang Pomodoro Focus yang User-Friendly (`interactive_focus_ring.dart`, `review_screen.dart`):**
  - Mengekstrak `FocusPresetStrip` ber-kontras tinggi di mode gelap (`15/25/45 mnt` + `Istirahat 5m`).
  - Menambah panduan kontekstual di dalam dial + tombol berlabel jelas (`Mulai fokus` saat siap; `Jeda`/`Lanjut`, `Selesai` hijau bersimbol `Symbols.check`, dan `HoldToStopButton` netral hangat `"Tahan batal"` tanpa border merah error saat diam).
  - Memasang `ContextualHintBanner(hintId: 'focus_dial', ...)` di `review_screen.dart` dan memperbaiki format ringkasan fokus mingguan (`< 1 min` jika detik > 0 agar tidak tampil `4 sesi · 0 menit`).

### Penyelesaian Wiring, Test & Rilis Wave 5 (`[DONE]` - Terverifikasi `dart analyze lib test: No issues found!` & `flutter test --no-pub -j 1`: `181 tests passed!`)
1. [x] **Discovery di Home (`home_screen.dart`):**
   - 4 `GlobalKey` anchor (`_aiBarKey`, `_quickToolsKey`, `_monthHeaderKey`, `_addButtonKey`) terpasang di `AiInputBar`, `_QuickToolsRow`, label bulan `Desember 2026 ▾`, dan tombol `+` (`CreamBottomNav.addButtonKey`).
   - `SpotlightHotspot` aktif saat `autoDiscoveryEnabledProvider` true dan hotspot `month_header` / `add_button` belum dilihat; tersimpan via `markHotspotSeen` saat diketuk/ditahan.
   - `ContextualHintBanner(hintId: 'home_gestures')` tampil di atas daftar tugas saat `tasks.isNotEmpty` dan tersimpan saat ditutup.
   - Auto-discovery sekali per versi (`showWhatsNewSheet`) + `ref.listen(tourReplayRequestProvider)` + replay dari Settings: `showProductTourOverlay` 4 langkah menunjuk keempat anchor, lalu `markWhatsNewSeen()` & `markTourCompleted()`.
   - Menambahkan pelacakan tiket replay (`hasPendingReplay` / `markReplayHandled`) di `TourReplayController` sehingga replay tidak berulang saat Home dibangun ulang dan aman dipicu dari Settings.
2. [x] **Hint Kontekstual di Tugas Baru (`add_task_screen.dart`):**
   - Menambah `ContextualHintBanner(hintId: 'add_task_dial')` ringkas tepat di atas bagian Pengingat.
3. [x] **Tombol Panduan & Tur Ulang di Pengaturan (`settings_screen.dart`):**
   - Menambah `_SettingsRow` **"Panduan & Fitur Baru"** (`Symbols.explore`): membuka `showWhatsNewSheet(context)`; jika user memilih `"Mulai tur singkat"`, memanggil `resetGuidesAndHints()`, `requestReplay()`, dan `context.go(AppRoutes.home)`.
4. [x] **Update & Tambah Test (`app/test/presentation/`):**
   - Memperbarui `phase5_screens_test.dart` (`ReviewScreen Pomodoro timer counts down on play`) agar menekan tombol berlabel `Start focus`.
   - Menambah `open_ui_wave5_test.dart` (9 test): persistensi discovery & pending replay, `SpotlightHotspot`, `ContextualHintBanner` dismiss-persist, `showWhatsNewSheet`, `showProductTourOverlay` 4 langkah, `InteractiveFocusDial` (`Start focus`, `Finish`, `Hold to stop`), alur auto-discovery Home, hint gestur Home, serta hint AddTask + menu Panduan Settings.
   - Verifikasi akhir: `dart analyze lib test` → `No issues found!`; `flutter test --no-pub -j 1` → **`181 tests passed!`**
   - Polish pasca-rilis: `HoldToStopButton` kini menggambar border di `foregroundDecoration` sehingga garis kiri atas/bawah tidak tertutup isi progres saat ditahan (regression test ditambahkan); tur fitur dirombak dengan ikon per langkah, indikator progres titik, tombol 48dp, kartu yang aman untuk layar kecil/teks besar, panah menyatu dengan border, transisi spotlight yang menghormati Reduce Motion, tombol Back mengembalikan ke langkah sebelumnya, dan ketukan scrim tidak lagi melewati langkah (`Tour handles Back, small screens and large text without overflow`).
5. [x] **Verifikasi Final & Pasang ke HP:**
   - Build `app-arm64-v8a-release.apk` dengan Gradle rendah memori (perintah di `AGENTS.md`) sukses: `24,017,785` bytes (`22.91 MB`), lalu dipasang via `adb -s 2cd6910d install -r` (`Success`) dan diluncurkan (`PID 4293`, `topResumedActivity=app.creamtask.app/.MainActivity`).

### Polish Pasca-Review (`[DONE]` — Terverifikasi `dart analyze lib test: No issues found!` & `185 tests passed!`)
- [x] **`HoldToStopButton` border utuh (`interactive_focus_ring.dart`):** Border dipindah ke `foregroundDecoration` agar isi progres tidak menutupi garis tepi; regression test di `open_ui_wave5_test.dart`.
- [x] **Tur fitur dirombak (`feature_discovery.dart`):** Ikon per langkah, indikator progres titik, tombol `Lewati`/`Lanjut`/`Selesai` 48dp lebar penuh, spotlight morph, tombol `Kembali`, scrim tidak lagi memajukan langkah, aman untuk layar kecil & teks besar.
- [x] **Kategori kustom kembali mudah ditemukan (`add_task_screen.dart`):** Pemilih kategori 1 baris (`category-selector`) + tombol **Baru** yang selalu terlihat (`category-new-button`, `OutlinedButton.icon`); membuka bottom sheet `_CategoryPickerSheet` (`Tanpa kategori`, semua kategori dalam `Wrap` yang bisa scroll, `Kategori baru`). Kategori baru otomatis terpilih + toast konfirmasi. Banner tips kontekstual `add_task_category` tampil di atas pemilih kategori saat pertama membuka form (`Tips: ketuk Kategori untuk memilih atau menghapus, atau ketuk Baru untuk membuat kategori sendiri.`) dan tersimpan saat ditutup. Test di `open_ui_wave3_test.dart` termasuk layout 320dp + skala teks 1.45, plus assertion banner di `open_ui_wave5_test.dart`.
- [x] **Ring avatar utuh (`user_avatar.dart`, `profile_screen.dart`, `settings_screen.dart`):** `UserAvatarFrame` menggambar ring di `foregroundDecoration` di atas foto/inisial, dipakai di Profil dan kartu akun Pengaturan; regression test `ProfileScreen avatar ring paints above the avatar fill`.
- [x] **Center Dock Navbar (`cream_bottom_nav.dart`):** Tombol `+` terbesar dan terpusat — bulat `72dp` + ring `4dp` (luar 80dp), ikon `34dp`, bayangan lembut di luar `Material`, diangkat di atas kapsul 4 tab (2 kiri, 2 kanan dengan celah tengah 84dp). Indikator kapsul geser kini melompati celah tengah; `scrollClearance: 128`; tinggi kapsul stabil di compact mode; quick-create pill (tahan `+`) mengambang di tengah atas tombol, aman dari overflow (scroll horizontal + clamp margin 16dp). Test baru: `bottom nav centers and enlarges the New task button` di `touch_targets_test.dart` + pengecekan posisi quick bar di `open_ui_animations_test.dart`.
- [x] **Rilis `v1.1.0`:** Versi dinaikkan ke `1.1.0+3` di `pubspec.yaml`, README ditulis ulang dengan bahasa yang lebih hangat dan 9 screenshot baru dari perangkat (`home`, `add_task`, `category_picker`, `whats_new`, `tour`, `focus`, `weekly_review`, `calendar`, `settings` — semua `*_v1.1.0.png`), APK arm64-v8a dibangun (`24,018,225` bytes / `22,91 MB`), lalu commit + push + GitHub Release `v1.1.0`.

---

## Rencana & Riwayat Terdahulu (Wave 1–4 — Selesai)

### Langkah A — Split-Dock Navbar (Opsi 1) & Perampingan Home + Sheet Tugas Baru `[DONE]`
- [x] **Split-Dock Navbar (`cream_bottom_nav.dart`):** Kapsul kiri berisi 4 tab inti (`Hari ini` / `Today`, `Kalender` / `Calendar`, `Kebiasaan` / `Habits`, `Tinjauan` / `Review`) dengan sliding capsule indicator (`Amie 1551272824`), tombol `+` terpisah di sebelah kanan (`Things 3 1926076783` Hero), mode scroll-ringkas berbasis `ValueListenable<bool>` (`Airbnb 1421843024`), animasi defocus slide saat membuka detail (`Calendar 1637014975`), dan aksi cepat tahan lama pada `+` (`Amie 1207517234`: `Tugas`, `Kebiasaan`, `Fokus`).
- [x] **Integrasi Router & Layar Tab (`app_router.dart`, `home_screen.dart`, `calendar_screen.dart`, `habits_screen.dart`, `review_screen.dart`, `settings_screen.dart`):** Pasang Split-Dock di 4 tab utama (navigasi top-level via `context.go`, transisi cepat 90Hz), pindah `Pengaturan` ke ikon header Home + `AppBar` di `settings_screen.dart`.
- [x] **Perampingan Home (`home_screen.dart` — `impeccable distill`):** Header 1 baris bersih (`Avatar`, sapaan/nama, `Cari`, `Pengaturan`, `Streak`), hapus pil status duplikat di bawah nama, hapus kartu penuh `Tinjauan mingguan`, ringkas strip cepat menjadi 3 pil muat penuh (`Fokus`, `Energi`, `Matriks`), tampilkan chevron pada label bulan `Desember 2026 ▾`, ganti kotak hijau besar menjadi pil ringkas sebaris (`1/1 cleared · Review`), dan lipat default `Pencapaian` menjadi accordion.
- [x] **Perapihan Sheet Tugas Baru (`add_task_screen.dart`):** 7 hari (`Sen`–`Min` / `Mon`–`Sun`) dalam 1 baris `Row` (`Expanded`, bebas orphan pill), ringkas `Pengingat` jadi 5 opsi inti (`None`, `At time`, `15 min`, `30 min`, `Custom...`), baris `Kategori` scroll horizontal 1 baris, dan scrim backdrop lebih tegas.

### Langkah B — 5 Animasi `open-ui` Tepat Guna (+0 KB, 90Hz GPU-Only) `[DONE]`
- [x] **Slide & Reorder Tugas Selesai (`Clear 1939126436`, `home_screen.dart`):** Item tersisa naik mulus mengisi ruang sementara tugas selesai turun ke bawah (`SliverAnimatedList`).
- [x] **Collapsible Accordion & Ekspansi Kontrol Form (`Amie 1317709420`, `Superlist 1374177408`):** Animasi lipat-buka `Pencapaian` di Home dan sub-opsi pengulangan di `add_task_screen.dart`.
- [x] **Search Sheet Sinkron Keyboard (`Amie 1262776232`, `app_router.dart`, `search_screen.dart`):** Transisi sheet pencarian naik lembut + fokus otomatis ke kolom cari.
- [x] **Breathing Pulse Timer Fokus (`Gentler Streak 1611720064`, `home_screen.dart`):** Denyut lembut indikator timer aktif di Home saat berjalan (mati saat jeda / Reduce Motion).
- [x] **Morph Quick Actions di Tombol `+` (`Amie 1207517234`, `cream_bottom_nav.dart`):** Long-press tombol `+` memekarkan kapsul aksi cepat (`Tugas`, `Kebiasaan`, `Fokus`).

### Langkah C — Verifikasi Test, Update Dokumen & Build APK `[DONE]`
- [x] **Perapihan & Bugfix Visual (`date_strip.dart`, `home_screen.dart`):** Menambah ruang vertikal (`height: 96 * fontScale + 10`, `clipBehavior: Clip.none`) di `DateStrip` agar skala `1.03x` tidak memotong tepi kapsul tanggal atas/bawah, serta membungkus `_CollapsibleMilestones` dalam `Material(shape: RoundedRectangleBorder, clipBehavior: Clip.antiAlias)` agar *ripple* `InkWell` tidak memunculkan sudut siku tajam saat ditekan.
- [x] Perbarui test terdampak (`open_ui_animations_test.dart`, `home_screen_test.dart`, `touch_targets_test.dart`, `open_ui_wave2_test.dart`, `phase5_screens_test.dart`, `add_task_layout_test.dart`, `calendar_screen_test.dart`).
- [x] Jalankan `dart analyze lib test` (`No issues found!`) dan `flutter test --no-pub -j 1` (`170 tests passed!`).
- [x] Perbarui `PROGRESS.md` & `README.md`, build `app-arm64-v8a-release.apk` (`22.84 MB` / `23,944,725` bytes), pasang ke perangkat `2cd6910d` (`PID 13272`).

---

## Sudah Dikerjakan

### 1. Integrasi `21ar/open-ui` + Wave 1 (Selesai)
- Clone sparse `https://github.com/21ar/open-ui` ke `open-ui/` (di-ignore di `.gitignore`) untuk pola referensi UI/UX produktivitas & fokus.
- `app/lib/presentation/widgets/cream_toast.dart`: Floating top pill toast (`showCreamToast`, `hideCreamToast`, `showTaskCompletionToast`).
- `app/lib/presentation/widgets/ai_input_bar.dart`: Focus amber border glow + sparkle transition yang menghormati `disableAnimationsOf`.
- `app/lib/presentation/widgets/circular_reminder_dial.dart` & `add_task_screen.dart`: Bottom sheet rotary dial kustom `5–120m` + stepper `-5/+5` `1–240m`.
- `app/lib/presentation/screens/home/home_screen.dart`: Swipe kanan (selesai/undo + toast), swipe kiri (konfirmasi hapus), `AnimatedSwitcher` counter, `_ReviewPill` pulse `900ms`, `_AllDoneCelebrationCard` (`_StarburstPainter`), tap pil fokus membuka `showFocusSessionSheet`.
- `app/lib/presentation/widgets/interactive_focus_ring.dart` & `focus_timer_provider.dart`: Dial fokus 60 radial ticks + gestur putar selesai, `HoldToStopButton` (`800ms`), serta dukungan tombol fallback & Semantics.
- Test: `app/test/presentation/open_ui_wave1_test.dart` (6 widget test).

### 2. Penghapusan Unsur Glass & Fokus Warm Cream (Selesai)
- Menghapus `liquid_glass_widgets: ^1.27.0` dari `app/pubspec.yaml` & `pubspec.lock`.
- Menghapus `app/lib/core/theme/cream_glass.dart`, inisialisasi shader glass & wrapper di `app/lib/main.dart`.
- Mengganti `GlassContainer` di `cream_bottom_nav.dart`, `cream_toast.dart`, dan header `add_task_screen.dart` ke permukaan solid palet warm cream (`AppPalette` / `AppColors`).

### 3. Wave 2 — Calendar, Matrix, Habits, Review, Search (Selesai)
- **Calendar** (`calendar_screen.dart`): Segmented scale `Month` / `Week`, swipe horizontal ganti bulan/minggu, animasi grid (`AnimatedSize` + `AnimatedSwitcher`), swipe kanan agenda + toast Undo.
- **Matrix** (`matrix_screen.dart`): Accordion kuadran bisa dilipat/dibuka + `Quick triage` sheet untuk ubah prioritas & reschedule live.
- **Habits** (`habits_screen.dart`): Banner progres harian, bar konsistensi 7 hari per kartu, check animation pop + celebration toast.
- **Review** (`review_screen.dart`): Progress bar kategori animasi bertahap + modal `Recap card` dengan tombol `Copy summary`.
- **Search** (`search_screen.dart`): Segmented capsule filter `All` / `Active` / `Done`, perbaikan layout overflow `DropdownButtonFormField`, dan swipe kanan agenda + toast Undo.
- **Add Task** (`add_task_screen.dart`): Titik swatch warna kategori pada pil pilihan.
- Test: `app/test/presentation/open_ui_wave2_test.dart` (6 widget test).

---

## Rencana Aktif (Wave 3) — Urutan Eksekusi

### Langkah 1 — Fondasi 90Hz/120Hz, Optimasi Performa & Perkecil APK `[DONE]`
- [x] **Android 90Hz/120Hz (`MainActivity.kt`):** Memilih `Display.Mode` dengan `refreshRate` tertinggi pada resolusi layar fisik aktif di `onCreate`/`onResume`.
- [x] **Flutter Input Resampling & Lifecyle (`main.dart`):** Mengaktifkan `GestureBinding.instance.resamplingEnabled = true` dan menghapus double-invalidation `Timer(2s)` berlebih di `_refreshDatabaseViews()`.
- [x] **Sinkronisasi Subtask Tanpa O(N²) Filter (`app_providers.dart`):** Menambah `_subtasksByTaskMapProvider` memoized di atas `allSubtasksProvider` sehingga lookup `subtasksProvider(taskId)` menjadi `O(1)`.
- [x] **Perkecil APK (`pubspec.yaml`, `build.gradle.kts`, `proguard-rules.pro`):**
  - Menghapus aset mati `assets/images/logo.jpg` (`-1.45 MB`).
  - Mengaktifkan `isMinifyEnabled = true` + `isShrinkResources = true` di `release` (memanfaatkan `res/raw/keep.xml`) + rules R8 minimal.
  - Verifikasi `app-arm64-v8a-release.apk` dengan `-Ptree-shake-icons=true` turun dari `25.31 MB` → **`22.83 MB`** (`23,940,501` bytes).

### Langkah 2 — Perbanyak Animasi Ringan (GPU-Only 90Hz) `[DONE]`
- [x] **TaskCard & Subtask (`task_card.dart`, `task_detail_screen.dart`):** `RepaintBoundary` per kartu/checklist, `AnimatedOpacity` + checkbox pop, dan `TweenAnimationBuilder` progress fill.
- [x] **Tactile Press Scale (`tap_ripple.dart`):** Scale tekan responsif `0.97` (`95 ms`, GPU-only, menghormati `disableAnimationsOf`).
- [x] **Rolling Counters, DateStrip & Focus Dial (`home_screen.dart`, `date_strip.dart`, `interactive_focus_ring.dart`):** Transisi angka slide vertikal ringan (`AnimatedSwitcher`), scale sel terpilih `DateStrip` (`1.03`), dan `RepaintBoundary` dial fokus.
- [x] **Pull-Down Quick Add (`home_screen.dart`):** Kapsul tarik `Clear 1243747108` berbasis `ValueNotifier` agar zero rebuild di 90Hz.

### Langkah 3 — Fitur Baru Wave 3 & Poles Akhir `[DONE]`
- [x] **Home Quick-Workspace Strip (`home_screen.dart`):** Pil akses 1-ketuk di Home ke `Habits`, `Focus`, `Check energy`, `Calendar`, dan `Matrix`.
- [x] **Custom Kategori + Color Picker (`task_dao.dart`, `task_repository.dart`, `add_task_screen.dart`):** `+ New` sheet (`_NewCategorySheet`) dengan pilih warna swatch `AppColors.categorySwatches` & proteksi duplikat nama case-insensitive (memakai tabel `categories` Drift yang ada).
- [x] **Preset Durasi Pomodoro & Focus Inline (`focus_timer_provider.dart`, `interactive_focus_ring.dart`, `review_screen.dart`, `task_detail_screen.dart`):** Pilihan preset `15 / 25 / 45 mnt` + `5 mnt Istirahat`, plus kontrol focus aktif saat Focus Mode di `TaskDetailScreen`.
- [x] **Daily Energy / Mood Check-In Ringan (`app_settings_service.dart`, `app_providers.dart`, `home_screen.dart`, `review_screen.dart`):** Pilihan energi harian (`Low / Steady / High`) tersimpan di `SharedPreferences` per tanggal dan tampil di Recap card.
- [x] **Migrasi Toast & Test (`settings_screen.dart`, `notification_settings_screen.dart`, `add_task_screen.dart`, `open_ui_wave3_test.dart`):** Seluruh `SnackBar` bermigrasi ke `showCreamToast` + 5 unit/widget test baru.
- **Catatan Pemeliharaan:** Custom kategori belum memiliki UI hapus kategori (baru tersedia di level repository `deleteCategory`, lihat `task_repository.dart`) dan `README.md` screenshot masih v1.0.1.

### Langkah 4 — Animasi `open-ui` + Skill Nol-Dependency (+0 KB, 90Hz) `[DONE]`
- [x] **Path-Drawn Checkmark (`animated_checkmark.dart`, `task_card.dart`, `task_detail_screen.dart`):** `AnimatedCheckmark` & `CheckmarkToggleBadge` (`PathMetric` progressive draw `CRED 1004097393`, enter `210 ms` / exit `120 ms` asimetris, `RepaintBoundary`, snap saat Reduce Motion).
- [x] **Sliding Pill Capsule (`sliding_segmented_control.dart`, `calendar_screen.dart`, `search_screen.dart`):** `SlidingSegmentedControl<T>` berbasis `SpringSimulation` (`Amie 1551272824`), mendukung pembalikan arah di tengah animasi tanpa overshoot saat Reduce Motion.
- [x] **Hero Transitions (`task_card.dart`, `task_detail_screen.dart`, `cream_bottom_nav.dart`, `add_task_screen.dart`, `app_router.dart`):** `taskCardHeroShuttle` (`TaskCard -> TaskDetailScreen._HeaderCard` lintas Home/Calendar/Search tanpa tabrakan tag) dan `newTaskHeroTag` (`CreamBottomNav` `New task` pill -> sheet `AddTaskScreen` via `CustomTransitionPage(opaque: false)`).
- [x] **Anchored Quick-Action Menu (`task_quick_menu.dart`, `task_card.dart`):** Long-press `TaskCard` membuka menu aksi cepat tertambat (`Telegram 1007910161`) dengan stagger GPU (`Priority`, `Tomorrow`/`Next week`, `Focus`, `Delete` dengan dialog konfirmasi).
- [x] **Test (`open_ui_animations_test.dart`):** 4 widget test mencakup path-drawn checkmark + Reduce Motion, pembalikan `SpringSimulation`, rute Hero tanpa overflow, dan quick menu long-press.

---

## Panduan Lanjutan untuk AI Berikutnya
- **Aturan Desain & Kode:**
  - Tidak ada `liquid_glass_widgets`, tidak ada `Colors.*` / hardcoded hex di widget (`AppColors` / `context.palette.*`), tidak ada `Icons.*` (`Symbols.*`), import Material via `package:material_ui/material_ui.dart`, dwibahasa `context.tr(en, id)`.
  - Seluruh animasi wajib berbasis `Transform`/`Opacity` GPU-friendly dan menghormati `MediaQuery.disableAnimationsOf(context)` / `AppDurations.resolve(...)` agar test `pumpAndSettle()` tidak pernah hang.
- **Lingkungan Windows & Perintah Wajib:**
  - Selalu set env: `$env:GRADLE_USER_HOME='D:\gradle'; $env:PUB_CACHE='D:\pub-cache'` dari folder `app/`.
  - **Analyzer:** `& 'D:\flutter\bin\dart.bat' analyze`
  - **Test Suite (WAJIB `-j 1` agar RAM/Pagefile Windows tidak OOM):** `& 'D:\flutter\bin\flutter.bat' test --no-pub -j 1`
  - **Build Gradle Rendah Memori (saat FreeVirtualMemory ketat):** jalankan `gradlew.bat --stop`, lalu `cmd /c 'gradlew.bat assembleRelease --no-daemon --max-workers=1 -x lintVitalAnalyzeRelease -x lintVitalReportRelease -x lintVitalRelease "-Pkotlin.compiler.execution.strategy=in-process" "-Dorg.gradle.jvmargs=-Xmx960m -XX:MaxMetaspaceSize=512m -XX:ReservedCodeCacheSize=128m -XX:+UseSerialGC" "-Ptarget-platform=android-arm64" "-Psplit-per-abi=true" "-Ptree-shake-icons=true" "-Psplit-debug-info=build/symbols" "-Pobfuscate=true"'` (setelah `flutter build apk --release --config-only --target-platform android-arm64`).
  - **ADB Platform Tools:** `& 'D:\sdkandroidstudio\platform-tools\adb.exe'`
