# 📝 Development Progress Log (CreamTask)

## 🩹 Feedback pass: logout, pill spacing, startup, widget labels & focus sync — 2026-12-08
- **Logout tidak bisa ditekan:** akar masalahnya `minimumSize: Size.fromHeight(52)` di `filledButtonTheme`/`elevatedButtonTheme`/`outlinedButtonTheme` (`Size.fromHeight` = lebar tak terhingga), sehingga tombol di dalam `Row`/dialog gagal layout. Dialog konfirmasi kini memakai `actions` standar dengan `minimumSize` eksplisit, dan kartu Log Out di Settings diganti `OutlinedButton.icon` berlebar penuh (target sentuh ≥52 dp) plus padding bawah daftar agar tidak tertutup bottom bar.
- **Pill recurrence berdesakan:** `Wrap` pill pola pengulangan ditambahkan `runSpacing: AppSpacing.sm`; baris kedua (`Bulanan`/`Monthly`) tidak lagi menempel baris pertama.
- **Splash dihapus:** overlay `CreamTaskSplashScreen` (±1,4 s) dan file-nya dihapus; aplikasi langsung membuka Home. Launch screen native disederhanakan menjadi warna cream solid, ikon splash Android 12+ memakai drawable transparan agar tidak terpotong.
- **Label widget:** ketiga receiver kini punya label berbeda di picker launcher (`CreamTask · Tasks/Focus/Countdown`, ID: `Tugas/Fokus/Hitung mundur`). Judul widget task menjadi "Today's tasks"/"Tugas hari ini" dan widget countdown menjadi "Countdown"/"Hitung mundur".
- **Focus widget basi:** snapshot fokus kini menyertakan bagian sesi yang sedang berjalan (`activeSeconds`), dan `main.dart` mendengarkan `focusTimerProvider` untuk memperbarui widget saat menit yang ditampilkan berubah (tanpa menulis tiap detik), serta menyegarkan ulang saat app resume.
- **Test & verifikasi:** test logout dialog + snapshot sesi fokus berjalan ditambahkan. `flutter analyze` → `No issues found!`; `flutter test -j 1` → **146 tests passed**; `flutter build apk --debug` → berhasil. Verifikasi visual di HP masih menunggu perangkat tersambung.

## 🧩 Roadmap #6–#8: Countdown widget, Focus stats widget, Recurring advanced — 2026-12-08
- **#7 Focus stats widget:** native `FocusWidgetProvider` (RemoteViews) menampilkan total menit fokus hari ini + minggu berjalan (Senin–Minggu). `HomeWidgetService.encodeFocusStats/syncFocusStats` menulis snapshot `{todayMinutes, weekMinutes, updatedAt}` ke `SharedPreferences`; `main.dart` menyinkronkan setiap status sesi fokus berubah. Tanpa dependency baru dan tanpa menyentuh logika Pomodoro global.
- **#6 Countdown widget:** native `CountdownWidgetProvider` menghitung mundur ke deadline task belum selesai terdekat di dalam jendela snapshot 30 hari (tanpa konfigurasi per-widget). `HomeWidgetService.nextDeadline/countdownLabel` membantu label `Xd Yh`/`Yh Zm`/`Zm`; `MainActivity` me-refresh widget task, focus, dan countdown saat update. Resolusi 30 menit karena batas minimum `updatePeriodMillis`.
- **#8 Recurring advanced:** `RecurrenceRule.weeklyDays(bitmask)` (Sen=1 … Min=64) dan `monthly(day, clamp ke hari terakhir bulan pendek)` di domain, Drift schema **v5** (`recurrenceDays`, `recurrenceMonthDay`, default 0), repository create/edit/clone menyalin field baru. UI Add/Edit Task menampilkan pill `Custom days`/`Hari tertentu` + chip 7 hari dan pill `Monthly`/`Bulanan` + dropdown tanggal. AI parser tetap hanya menghasilkan tiga pola lama (pola lanjutan manual); Export JSON dan snapshot widget tidak berubah, jadi detail lanjutan tidak diekspor (batasan terdokumentasi).
- **Test baru:** `recurrence_rule_test` (7), repository advanced (bagian dari 13), `add_task_recurrence_test` (2), snapshot countdown/focus widget. Full suite **144 passed**.
- Verifikasi: `flutter analyze` → `No issues found!`; `flutter test -j 1` → **144 tests passed**; `flutter build apk --debug` → berhasil (`app/build/app/outputs/flutter-apk/app-debug.apk`).
- Belum diverifikasi visual di HP: perangkat tidak tersambung dan MIUI memblokir injeksi tap/uiautomator. Perlu cek manual countdown/focus widget dan UI recurrence lanjutan.

## 🌐 Bilingual, splash animation, login & motion polish — 2026-12-08
- **Bilingual ID/EN** memakai helper runtime bertipe `context.tr(en, id)` + `AppLanguage.tr` untuk kode non-widget (tanggal, notifikasi, pesan auth, profil). Tidak memakai ARB/codegen agar finder test bahasa Inggris tetap stabil. Bahasa default **Indonesia**; pilihan `English` di Settings disimpan sebagai `creamtask.language_code`.
- Seluruh layar diterjemahkan: Home, Add Task, Task Detail, Calendar, Matrix, Habits, Search, Review, Settings, Notification Settings, Heads-up Preview, Login, Profile, widget bersama, toast/snackbar, dan error auth/Firebase. Tanggal memakai nama hari/bulan Indonesia (`Sen`, `Des`, `Hari ini`, `Besok`).
- **Auth** dirombak ke gaya editorial hangat: latar cream, bentuk kuning lembut tanpa blur, headline besar, satu kartu form, error inline, toggle lihat kata sandi, entrance fade/slide ≤420 ms, dan palet gelap mengikuti `context.palette`.
- **Splash** native + overlay Flutter `CreamTaskSplashScreen` (±1,4 s): arc C luar/dalam, checkmark overshoot, dot elastic, wordmark fade; Reduce Motion menampilkan statis lalu lanjut setelah 500 ms. **(Dihapus pada sesi 2026-12-08 berikutnya: aplikasi langsung ke Home.)**
- **Motion tambahan:** entrance stagger kartu Home (maks. 6 kartu), press-scale tombol quick add, fade/scale ikon empty state, semuanya mematikan gerak saat Reduce Motion.
- **Widget Android:** `values-in/strings.xml` ditambahkan (Hari ini, Belum ada tugas hari ini, Tambah tugas, +N lagi). Catatan: resource Android mengikuti locale sistem; toggle bahasa in-app tidak mengubah widget/native notification channel secara langsung.
- **Launcher icon & logout dialog** (commit `b4e5e9f`): ikon adaptif dari logo pengguna (`#FBC00D`) dan dialog logout satu baris.
- Verifikasi: `flutter analyze` → `No issues found!`; `flutter test -j 1` → **128 tests passed**; `flutter build apk --debug` berhasil; `flutter build apk --release --split-per-abi` berhasil (arm64 25,2 MB, armv7 23,4 MB, x86_64 26,5 MB).
- Belum terverifikasi di HP pada sesi ini: perangkat tidak tersambung dan MIUI memblokir injeksi tap/uiautomator. Perlu cek manual untuk login, bahasa, dark mode, Weekly review/Pomodoro, dan Export JSON.

## 📱 Verifikasi HP — 2026-12-07
- Perangkat `2cd6910d` (220333QAG, Redmi 10C). APK debug `1.0.0+1` dipasang dengan `adb install -r -d` karena perangkat menyimpan build `versionCode 2001`; data lama aman (14 done this week, streak 4).
- **Widget:** ditambahkan dari picker MIUI (long-press home → Widget → CreamTask). Tampil "Today" + task selesai 16:00 + tombol `+`. Tombol `+` membuka New task saat app di background dan setelah `force-stop` (cold start). Warna dark mode sesuai.
- **Label NLP:** input `Beli susu #Meeting` → judul `Beli susu`, chip `Labels → Meeting` terpilih, kategori `Meeting` juga terpilih.
- **`/calendar`:** grid Desember 2026, dot hijau/kuning per tanggal, agenda hari terpilih.
- **`/matrix`:** empat kuadran dengan hitungan dan empty state ("Nothing here").
- **`/habits`:** tambah "Read 10 pages", centang 2 hari → "2 days streak · 2/7 this week"; empty state dan strip 7 hari benar.
- Catatan: koneksi USB sempat putus-putus; `svc power stayon usb` diaktifkan. Habit uji "Read 10 pages" masih tersimpan di perangkat (bisa dihapus manual bila tidak diperlukan).

## 🗓️ Roadmap #3 — Calendar view / timeline (2026-12-07)
- Layar baru `/calendar` (`app/lib/presentation/screens/calendar/calendar_screen.dart`): grid bulan Senin–Minggu, navigasi bulan `‹ ›`, chip `Today`, dan agenda/hari terpilih dengan jam di gutter kiri plus `TaskCard` (tap → Task Detail, checkbox tetap bisa dicentang).
- Dot di sel tanggal menandai jumlah task per hari (maks. 3): `primary` bila masih ada yang belum selesai, `success` bila semua selesai. Hari ini diberi border, hari terpilih diisi `primary`. Tiap sel punya `Semantics` (`button`, `selected`, label “Sen, 8 Des, 2 tasks”) dengan target sentuh ≥48dp.
- Data diambil dari `allTasksProvider` yang sudah ada — tanpa query Drift baru dan tanpa dependency baru, jadi tetap offline-first. Memilih tanggal juga meng-update `selectedDateProvider`, sehingga Home langsung menampilkan hari tersebut saat kembali.
- Entry point: label bulan + ikon kalender di Home kini bisa di-tap (`Open calendar`), tanpa menambah item bottom nav.
- Helper murni `app/lib/core/utils/calendar_grid.dart` (`monthGridCells`, `monthStart`, `addMonths`) supaya padding minggu dan pergantian tahun mudah dites.
- Test baru: `app/test/presentation/calendar_screen_test.dart` (3 unit test grid + 4 widget test: daftar hari terpilih, pindah hari dengan tap, empty day card, navigasi bulan + 48dp, dan anti-overflow pada text scale 1.3).
- Verifikasi: `flutter analyze` → `No issues found!`; `flutter test -j 1` → **107 tests passed**; `flutter build apk --debug` berhasil.
- **Terverifikasi visual di HP 2026-12-07** (dark mode): grid bulan, dot status, dan agenda hari terpilih tampil benar pada perangkat `2cd6910d`.

## 🧩 Home-screen widget Android — 2026-12-07
- Widget read-only native (`AppWidgetProvider` + `RemoteViews`), tanpa dependency baru: judul **Today**, maks. 5 task hari ini (belum selesai dulu), `+N more`, empty state, dan tombol `+` 48dp untuk Add Task.
- Data tidak diambil dari Drift oleh widget. `HomeWidgetService` menulis snapshot JSON `{id,title,due,done}` ke `SharedPreferences` (`flutter.creamtask.widget_tasks`) setiap `allTasksProvider` berubah, lalu memanggil channel `creamtask/widget` → `TaskWidgetProvider.updateAll`. Snapshot dibatasi hari ini s/d 30 hari ke depan, urut due date, maks. 100 task agar task lama tidak mendorong task hari ini keluar.
- Widget memfilter hari ini memakai zona waktu lokal dan redraw tiap 30 menit + setiap task berubah. Warna light/dark mengikuti `AppColors` lewat `values/colors.xml` + `values-night/colors.xml`.
- Tombol `+`: cold start memakai `pendingWidgetAction` + `consumeLaunchAction` setelah frame pertama; saat app sudah berjalan, `onNewIntent` mengirim `addTask` ke Dart (tidak ada event resume, jadi tanpa ini tombol diam). Intent action dibersihkan setelah dipakai agar recreation tidak memutar ulang.
- Design note: `docs/superpowers/specs/2026-12-07-home-screen-widget.md`.
- Verifikasi: `flutter analyze` → `No issues found!`; `flutter test -j 1` → **100 tests passed** (8 test widget service + 3 test manifest/resource); `flutter build apk --debug` berhasil; `aapt2 dump resources/xmltree` pada APK memuat layout/drawable/xml widget dan receiver `app.creamtask.app.TaskWidgetProvider` dengan `APPWIDGET_UPDATE` + meta-data `@xml/creamtask_widget_info`.
- **Terverifikasi visual di HP 2026-12-07:** widget ditambahkan dari picker MIUI dan menampilkan task hari ini; tombol `+` membuka Add Task saat app di background maupun setelah `force-stop`. Detail bukti ada di bagian verifikasi di atas.
- Non-goal tetap: mencentang task dari widget, konfigurasi per-widget, iOS widget, countdown.

## 🔄 Weekly Review menggantikan Goals/XP — 2026-12-06
- XP, level, trophy, dan `XpBadge` dihapus dari UI. Database lama tetap dipertahankan agar export/riwayat tidak rusak.
- `StatsSnapshot` sekarang berisi `totalCompleted`, `streak`, dan `lastCompletedDate`; `StatsRepository` mencatat completion + streak tanpa memberi XP.
- Goals (`/goals`, `SuccessScreen`) diganti **Weekly review** (`/review`, `ReviewScreen`): completion minggu ini, grafik 7 hari, breakdown kategori, carry-over/overdue, streak, dan timer Pomodoro 25:00.
- Home memakai pill streak di kanan header dan kartu pintasan **Weekly review** di bawah AI bar (menampilkan jumlah selesai minggu ini + streak); tap membuka `/review`. `TaskDetail` dan flow "semua task hari ini selesai" juga diarahkan ke `/review`.
- **Send Test Notification** diverifikasi ulang di HP: notifikasi tampil dan `dumpsys notification` mencatat sound custom `content://media/external_primary/audio/media/...`.
- **Ukuran build:** APK debug 230 MB (kernel JIT 128 MB + 3 ABI + validation layer); instalasi di HP terlihat 385 MB karena APK + data 134 MB + dex teroptimasi. `flutter build apk --release --split-per-abi` menghasilkan arm64 **23,7 MB**, armv7 **21,6 MB**, x86_64 **24,9 MB**.
- Verifikasi: `flutter analyze` bersih, `flutter test -j 1` → **88 tests passed**, build debug berhasil, APK dipasang di `2cd6910d`. Screenshot light mode: `docs/screenshots/review_light.png`; dark mode: `docs/screenshots/review_real.png`.
- Catatan: screenshot `review_real.png` diambil sebelum aksen warna kategori disempurnakan; `review_light.png` adalah hasil final.

## 🗺 Backlog fitur berikutnya — 2026-12-06
Belum ada implementasi. Detail lengkap ada di `HANDOFF.md` §12. Audit performa,
protokol ukur, dan prompt hardening ada di `PERFORMANCE.md`.

1. **Smart reschedule overdue** — aksi `Move to today`/`Move to tomorrow` di carry-over Weekly review, termasuk reschedule notifikasi. Effort kecil–sedang.
2. **Search & filter** — cari judul/deskripsi; filter status, kategori, dan tanggal. Effort kecil.
3. **Focus session per task** — Pomodoro menyimpan `taskId` dan sesi fokus, lalu tampil di Weekly review. Butuh tabel Drift baru + migrasi. Effort sedang.
4. **Quick add dari luar aplikasi** — Android home-screen widget atau share-sheet. Effort sedang–besar karena native.

Batasan: tetap offline-first, Spark/no-cost, tanpa XP/level, dan jangan mengubah Pomodoro global yang sudah ada. Tunda kolaborasi/cloud sync penuh dan habit tracker terpisah.

## ⚡ Audit performa — 2026-12-06
- Penyebab utama keluhan lambat: build yang terpasang adalah **debug** (JIT, APK ±230 MB, data ±134 MB). Release arm64 hanya **23,1 MB**; baseline historis profile cold start 1,75–2,14 s vs debug 8,4–9,0 s.
- Hotspot kode yang ditemukan (belum diperbaiki): satu `subtasksProvider(task.id)` per `TaskCard` (N+1 query), `statsProvider` + `todayStatProvider` sama-sama menonton `watchAllTasks`, daftar Home eager, dan `Opacity` whole-card untuk task selesai.
- Motion ditambahkan: focal entrance Weekly review (summary fade/slide, bar 7 hari tumbuh berurutan, section masuk bertahap), bottom nav 120 ms, check task scale/fade, `RepaintBoundary` pada `ProgressRing`; semuanya menghormati Reduce Motion. Animasi angka teks di Home dihapus karena hanya dekorasi.
- Aset `trophy.png` yang tidak dipakai lagi dihapus dari `pubspec.yaml` dan folder aset.
- Detail lengkap, protokol ukur, dan prompt AI berikutnya: `PERFORMANCE.md`.
- Verifikasi setelah perubahan: `flutter analyze` bersih, `flutter test -j 1` → **88 tests passed**.

## 🔁 Firebase continuation — 2026-12-05
- Firebase project: `creamtask-e1a9e`; paket tetap **Spark / No-cost**. Tidak ada upgrade billing.
- Android app/package: `app.creamtask.app`.
- Google provider sudah **Enabled** pada Firebase Authentication; SHA-1/SHA-256 debug sudah didaftarkan pada setup sebelumnya.
- `app/android/app/google-services.json` sudah diperbarui setelah provider Google diaktifkan. Plugin Google Services sudah terpasang di `settings.gradle.kts` dan `app/build.gradle.kts`; jangan ulangi setup plugin.
- **Build debug setelah config baru BERHASIL** (2026-12-05 19:05): `app/build/app/outputs/flutter-apk/app-debug.apk`, 192,8 MB. APK memuat resource `google_app_id` dan `default_web_client_id` (diverifikasi dengan `aapt2 dump resources`).
- APK ditandatangani debug keystore dengan SHA-1 `94:4B:C4:...:06` dan SHA-256 `C8:EB:A6:...:06`, sama dengan fingerprint debug yang didaftarkan di Firebase (diverifikasi dengan `apksigner verify --print-certs`).
- `flutter analyze` → `No issues found!`; `flutter test -j 1` → **83 tests passed** setelah config Firebase baru.
- **Uji Google Sign-In di HP BERHASIL** (2026-12-05 ~19:23, perangkat `220333QAG`): dialog consent Google muncul, setelah **Setuju dan bagikan** aplikasi masuk ke Home dengan profil akun Google. Setelah `force-stop` + relaunch, aplikasi tetap langsung ke Home tanpa layar login, jadi sesi Firebase Auth bertahan. (Email akun tidak dicatat di dokumen.)
- Firebase AI Logic **belum** di-onboard. Probe `POST https://firebasevertexai.googleapis.com/v1beta/projects/creamtask-e1a9e/models/gemini-2.5-flash:generateContent` (tanpa mencetak API key) mengembalikan **HTTP 403 `PERMISSION_DENIED` / `ACCESS_DENIED` untuk service `firebasevertexai.googleapis.com`**, konsisten dengan API yang belum diaktifkan. Onboarding tetap harus lewat Console (**Get started**).
- Harga resmi Firebase AI Logic: penggunaan layanan AI Logic gratis; **Gemini Developer API free tier tetap di Spark tanpa billing account**. Yang berbayar adalah tier paid (butuh Blaze) dan sebagian model preview/media. Jangan pilih Vertex AI/Agent Platform, upgrade Blaze, atau menyetujui biaya; hentikan dan minta keputusan pengguna bila Console memintanya.
- App Check belum ditambahkan ke `pubspec.yaml`/kode. Onboarding AI Logic menerapkan App Check: debug provider untuk local testing, attestation provider (Play Integrity) sebelum rilis. Konfigurasi ini baru relevan setelah AI Logic diaktifkan.
- **Aksi notifikasi nyata sudah diverifikasi di HP** (2026-12-05 ~19:41–19:53): heads-up muncul (`mIsInterruptive=true`, `airtimeCount=1`), **Snooze 10 min** menghapus notifikasi dan menjadwalkan exact alarm baru +10 menit (19:41:24 → alarm 19:51:25), dan **Mark done** menghapus notifikasi serta menandai task selesai di database (`is_completed=1`, `xp_awarded=1`). Bukti DB diambil lewat `adb exec-out run-as app.creamtask.app cat app_flutter/creamtask.sqlite`.
- **Bug manifest ditemukan & diperbaiki:** `AndroidManifest.xml` belum mendeklarasikan `com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver`, sehingga broadcast Mark done/Snooze dibuang diam-diam. Receiver sudah ditambahkan + regression test `test/android_manifest_test.dart` (gagal sebelum fix, lulus sesudahnya). APK diperbarui dan dipasang ulang.
- **Refresh UI setelah aksi background (terverifikasi):** aksi notifikasi menulis DB di background isolate sehingga stream Drift di UI isolate tidak melihat perubahan. `CreamTaskApp` sekarang `WidgetsBindingObserver` dan meng-invalidate provider data saat app `resumed` (plus sekali lagi setelah 2 detik). Bukti: setelah **Mark done** dari shade, resume app menampilkan **2 pending** (sebelumnya 3) tanpa proses restart (PID sama, tidak ada `Start proc` baru), notifikasi hilang, dan DB `Tes final` = `is_completed=1, xp_awarded=1` (kolom lama tetap dipakai sebagai penanda completion).
- Tindakan berikutnya: onboarding AI Logic tanpa biaya + App Check debug, lalu uji parser online; catat fallback offline secara terpisah.
- Jangan menganggap perubahan UI/kode biasa butuh verifikasi Firebase ulang; perubahan package ID atau signing key perlu memperbarui registrasi/fingerprint Firebase. Jika memakai release signing key, daftarkan fingerprint release juga.

## 🤖 AI online & UI/UX audit — 2026-12-05
- **AI Gemini aktif terverifikasi di HP.** Dengan API key pengguna (disimpan lewat Settings; tidak pernah dicetak), prompt `Meeting tim marketing lusa jam 4 sore prioritas tinggi` menghasilkan chip **Gemini**, judul `Meeting tim marketing`, tanggal `Mon, 7 Dec`, jam `16:00`, prioritas **high**, kategori **Meeting**. Bukti DB: `priority=2`, `category=Meeting`, `due_date` = 2026-12-07 16:00.
- **Akar masalah fallback offline:** model `gemini-2.5-flash` mengembalikan **HTTP 404 `NOT_FOUND`** untuk API key baru ("no longer available to new users"). Model diganti ke **`gemini-3.5-flash-lite`** (HTTP 200, structured JSON). Parser juga menerima `dueTime` `HH:mm:ss` karena model lite mengembalikan detik.
- **Audit UI/UX** (impeccable `audit.native` + ui-ux-pro-max): target sentuh <48dp diperbaiki pada checkbox task (24→48), pill prioritas/kategori/repeat/reminder (~32→48), tombol submit AI (36→48), ikon bottom nav (44→48), tombol profil Home (38→48), dan tombol Fill fields (36→48). Ditambahkan `Semantics` (button/selected/checked/label) dan ikon centang pada pill terpilih agar seleksi tidak hanya lewat warna. Teks 10px dinaikkan ke 11px (chip AI, bulan date strip, persen progress).
- **Performa terukur (debug):** cold start `TotalTime 8430–8976 ms`, HOT start **151 ms**, PSS **436 MB**, APK debug **229,7 MB**. Profile APK **87,5 MB** sudah dibangun; pengukuran cold start profile menunggu HP tersambung kembali.

## 🎨 UI/UX & speed audit pass 3 — 2026-12-05
- **Bottom nav kini sesuai Material 3:** ikon Home/Settings punya label teks (sebelumnya icon-only → sulit dikenali first-timer). Touch target ≥48dp tetap (test lulus).
- **Adaptivitas:** `MaterialApp.builder` membatasi lebar konten maks. 640dp dan menengahkannya; HP portrait tidak berubah, landscape/tablet tidak lagi meregang. Diverifikasi screenshot landscape (app area 941dp, konten 640dp).
- **Reduce Motion:** animasi pill/date strip/progress ring/heads-up preview dihormati — `MediaQuery.disableAnimationsOf(context)` → `Duration.zero`.
- **Hint AI tidak terpotong:** `AiInputBar` pakai widget `hint` dengan `maxLines: 1, overflow: ellipsis` (sebelumnya clip di font scale besar).
- **Performa terukur (profile APK, 2cd6910d):** cold start 1751–2142 ms (4 run, pasca-install), hot start 118 ms. Debug cold start 8.4–9.0 s (JIT, bukan ukuran release). `gfxinfo` melaporkan 0 frame (Impeller/SurfaceView) — frame jank tidak terukur dengan tool ini.
- **Font scale 1.3:** diverifikasi — DateStrip tumbuh via `MediaQuery.textScalerOf` (clamp 1–1.8), pill tumbuh via minHeight, tanpa clipping. Tes kembali ke 1.0.
- **Kontras:** semua pasangan token dihitung ≥4.5:1 (onSurfaceVariant/surface 7.32, onPrimary/gold 10.47, onPrimarySoft/primarySoft 8.23, dst.) di light & dark.
- **Light & dark theme:** keduanya discreenshot; konsisten.
- `flutter analyze` → **No issues found!**; `flutter test -j 1` → **87 tests passed**; APK debug dibangun ulang dan dipasang di 2cd6910d.

## 🎨 UI/UX & speed audit pass 2 — 2026-12-05
- **Bug layout nyata ditemukan dari screenshot HP:** pill Priority/Category/Repeat/Reminder di Add Task melebar penuh satu layar. Penyebab: `AnimatedContainer` ber-`alignment` di dalam `Wrap` selalu mengisi lebar maksimum. Pill kini shrink-wrap (hanya `constraints: minHeight: 48` + padding), jadi terbaca sebagai chip berjajar dan form jauh lebih pendek. Regression test baru: `test/presentation/add_task_layout_test.dart` (lebar pill < 80% sheet, tinggi ≥ 48).
- **Ripple tap konsisten:** widget bersama `lib/presentation/widgets/tap_ripple.dart` dipakai pill Add Task dan sel `DateStrip` (`GestureDetector` → ripple di atas fill). `StackFit.passthrough` dipakai supaya tinggi child tetap terjaga.
- **Performa:** `TaskCard` tidak lagi memakai `IntrinsicHeight` (extra layout pass per kartu); garis prioritas digambar sebagai `Positioned` fill. `_rescheduleReminders()` dipindah ke `addPostFrameCallback` setelah `runApp` supaya tidak menahan frame pertama. Cold start debug sebelum perubahan: **7802 ms** (`am start -W`, build debug, bukan ukuran release).
- **Aksesibilitas teks besar:** `DateStrip` menyesuaikan tinggi/lebar sel dengan `MediaQuery.textScalerOf` (clamp 1–1.8) supaya 3 baris teks tidak terpotong di font scale Android.
- **Copy/semantik warna:** hitungan pending di Home tidak lagi merah (merah dipakai untuk error); status selesai tetap hijau.
- `flutter analyze` → **No issues found!**; `flutter test -j 1` → **87 tests passed**; APK debug dibangun ulang.
- **Belum terverifikasi di HP:** kabel USB terputus saat sesi ini, jadi build terbaru belum dipasang. Perlu: install APK baru, screenshot Home + Add Task (pill berjajar), ukur cold start sesudah perubahan, dan uji `font_scale 1.3`.

## 🗓️ Roadmap 12.6 — Eisenhower Matrix (2026-12-07)
- Layar baru `/matrix` (`app/lib/presentation/screens/matrix/matrix_screen.dart`) membagi task yang masih terbuka ke empat kuadran: **Do first**, **Schedule**, **Delegate**, **Eliminate**, berdasarkan importance (prioritas tinggi = priority ≥ 2) dan urgency (due hari ini atau overdue).
- Klasifikasi murni di `app/lib/domain/entities/eisenhower_quadrant.dart` (`quadrantFor`, `groupByQuadrant`, `isUrgent`) agar mudah diuji; kuadran diurutkan berdasarkan due date dan task selesai diabaikan.
- Setiap task bisa dibuka ke Task Detail dan dicentang langsung dari kuadran; kuadran kosong menampilkan "Nothing here".
- Entry point: ikon `grid_view` di header Home (`Open priority matrix`), tanpa menambah item bottom nav.
- Test baru: `app/test/presentation/matrix_screen_test.dart` (4 test: klasifikasi, grouping, render, empty).
- Verifikasi: `flutter analyze` → `No issues found!`; `flutter test -j 1` → 120 tests passed (setelah #5); `flutter build apk --debug` berhasil.

## 🗓️ Roadmap 12.7 — Habit tracker (2026-12-07)
- Dua tabel Drift baru `Habits` + `HabitEntries` (schema v3 → v4 + migrasi `createTable`) dan repository `HabitRepository` dengan `watchHabits`, `watchEntries`, create/delete, dan `setDone` yang menjaga satu baris per (habit, hari) lewat unique key.
- Streak murni di `app/lib/domain/entities/habit_streak.dart`: hitungan mundur dari hari ini, tetap mempertahankan streak jika hari ini belum dicentang.
- Layar `/habits` (dibuka dari Settings → Habits): strip 7 hari, tap untuk centang, streak + "N/7 this week", hapus habit dengan konfirmasi, empty state.
- Semua offline-first, tanpa XP/level.
- Test baru: `app/test/data/repositories/habit_repository_test.dart` (4 test) dan `app/test/presentation/habits_screen_test.dart` (2 test).
- Verifikasi: `flutter analyze` → `No issues found!`; `flutter test -j 1` → 120 tests passed; `flutter build apk --debug` berhasil (155,2 s).

## 📍 Current Status
- **Phase:** 5 (Weekly review, Settings, AI & Polish) + roadmap #1–#8 selesai.
- **Last Active File:** `app/lib/presentation/screens/task/add_task_screen.dart`
- **Overall Progress:** 99%
- **Roadmap lanjutan:** #1 widget, #2 NLP label, #3 calendar, #4 Eisenhower Matrix, #5 Habit tracker, #6 countdown widget, #7 focus stats widget, #8 recurring advanced selesai; verifikasi visual widget #6/#7 di HP masih tertunda.
- **Verifikasi HP:** selesai 2026-12-07 untuk widget, chip label Add Task, `/calendar`, `/matrix`, dan `/habits` (detail di bagian verifikasi paling atas). Widget countdown/focus dan UI recurrence lanjutan belum dicek di HP.

## ✅ Completed Tasks
- [x] Auth email/password lokal ditambahkan sebagai fallback tanpa Firebase, dengan sesi dan profil disimpan di perangkat.
- [x] UI reminder menambahkan opsi `At time` agar sesuai Stitch/PRD.
- [x] Installed Flutter SDK (v3.50.1) to `D:\flutter`.
- [x] Installed Android SDK (API 36, build-tools 36.0.0) to `D:\Android\Sdk`.
- [x] Created Flutter project (`app/`, package `app.creamtask`).
- [x] Created all documentation files (PRD, AGENTS, ARCHITECTURE, SCHEMA, DESIGN, TASKS, PROGRESS).
- [x] **Step 1 — Foundation Setup**
  - [x] `pubspec.yaml` ditulis ulang dengan seluruh dependency di `ARCHITECTURE.md`.
  - [x] Folder tree Clean Architecture dibuat persis sesuai `ARCHITECTURE.md`.
- [x] **Step 2 — Design System**
  - [x] `lib/core/theme/app_colors.dart` — token Light & Dark + `AppPalette` ThemeExtension.
  - [x] `lib/core/theme/app_typography.dart` — Red Hat Display, Instrument Sans, Spline Sans Mono.
  - [x] `lib/core/theme/app_theme.dart` — `ThemeData` Light & Dark lengkap (radius, spacing, motion, komponen).
- [x] **Step 3 — Authentication & Profile**
  - [x] `lib/data/repositories/auth_repository.dart` — Google Sign-In v7 + Firebase Auth, error mapping, guard saat Firebase belum dikonfigurasi.
  - [x] `lib/presentation/providers/auth_provider.dart` — `AuthState`, `AuthController` (Riverpod `Notifier`), stream `authStateChanges`.
  - [x] `lib/presentation/screens/auth/login_screen.dart` — cream `#FFFBF0`, kartu login, tombol amber "Sign in with Google", notice Firebase/error.
  - [x] `lib/presentation/screens/auth/profile_screen.dart` — avatar (file/URL/inisial), nama, email, dialog edit nama, ganti foto via `image_picker`, konfirmasi log out.
  - [x] `lib/core/router/app_router.dart` — `GoRouter` + auth guard (`/login`, `/profile`).
  - [x] `lib/main.dart` — `ProviderScope`, inisialisasi Firebase opsional (offline-safe), `MaterialApp.router`, tema light/dark.
  - [x] `AndroidManifest.xml` — izin `INTERNET` + label "CreamTask".
  - [x] Test token warna di `test/widget_test.dart`.
- [x] `flutter analyze` → **No issues found**.
- [x] `flutter test` → **All tests passed**.
- [x] `flutter build apk --debug` → **berhasil**
  (`app/build/app/outputs/flutter-apk/app-debug.apk`, 187,75 MB).
- [x] **Phase 2 — Database & Domain**
  - [x] `lib/domain/entities/task_priority.dart` — `TaskPriority` (0 low, 1 medium, 2 high).
  - [x] `lib/domain/entities/recurrence_rule.dart` — `RecurrenceRule` + perhitungan occurrence berikutnya.
  - [x] `lib/domain/entities/parsed_task.dart` — hasil parser AI.
  - [x] `lib/domain/entities/stats_snapshot.dart` — total completion + streak untuk UI.
  - [x] `lib/core/utils/date_formatter.dart` — helper `startOfDay`, `addDays`, `isSameDay`.
  - [x] `lib/data/database/tables.dart` — tabel `Tasks`, `Subtasks`, `Categories`, `UserStats`, `DailyStats`.
  - [x] `lib/data/database/app_database.dart` — `AppDatabase` (schema v5, FK ON, seed 5 kategori; v5 menambah `recurrenceDays` + `recurrenceMonthDay`).
  - [x] `lib/data/database/daos/task_dao.dart` — query task, subtask, kategori.
  - [x] `lib/data/database/daos/stats_dao.dart` — query stats harian & lifetime.
  - [x] `dart run build_runner build` → **wrote outputs, tanpa error**.
  - [x] `lib/data/repositories/stats_repository.dart` — total completion + streak (tanpa XP/level).
  - [x] `lib/data/repositories/task_repository.dart` — CRUD, complete/undo, completion dicatat sekali, clone recurrence, subtask.
  - [x] `lib/core/utils/local_ai_parser.dart` — parser offline ID+EN (tanggal, jam, prioritas, kategori, recurrence, reminder).
  - [x] Test: `task_repository_test.dart`, `stats_repository_test.dart`, `local_ai_parser_test.dart`.
- [x] `flutter analyze` → **No issues found**.
- [x] `flutter test` → **29 tests passed**.
- [x] **Phase 3 — Core Screens**
  - [x] `lib/presentation/providers/app_providers.dart` — provider database, repository, tanggal terpilih, task harian, stats, kategori, subtask.
  - [x] `lib/core/utils/hex_color.dart` — parse `#RRGGBB` dari tabel kategori (fallback ke token tema).
  - [x] `lib/presentation/widgets/progress_ring.dart` — ring dari nilai 0..1, animasi 250 ms.
  - [x] `lib/presentation/widgets/date_strip.dart` — 7 hari horizontal.
  - [x] `lib/presentation/widgets/task_card.dart` — checkbox/ring, kategori, jam, prioritas.
  - [x] `lib/presentation/widgets/ai_input_bar.dart` — input bahasa alami.
  - [x] `lib/presentation/widgets/empty_state.dart` — empty state.
  - [x] `lib/presentation/screens/home/home_screen.dart` — sapaan, pill streak, AI bar, date strip, daftar task, kartu "Up next", milestones per kategori (dihitung, bukan disimpan).
  - [x] `lib/presentation/screens/task/add_task_screen.dart` — bottom sheet form + AI prefill, date/time, priority, kategori, repeat, reminder; create & edit.
  - [x] `lib/presentation/screens/task/task_detail_screen.dart` — header + ring, mode Focus, checklist subtask, tambah/hapus subtask, Mark as Done/Undo, Edit.
  - [x] `lib/data/repositories/task_repository.dart` — tambah `editTask(...)`.
  - [x] `lib/core/router/app_router.dart` — route `/home`, `/task/new`, `/task/:id`; mode offline masuk langsung ke Home saat Firebase belum dikonfigurasi.
  - [x] Test `progress_ring_test.dart`, `task_card_test.dart`, `empty_state_test.dart`, `home_screen_test.dart`.
  - [x] Widget test memakai override provider statis (`Stream.value`) — bukan Drift — supaya tidak menggantung di `fake_async`.
- [x] `flutter analyze` → **No issues found**.
- [x] `flutter test` → **39 tests passed**.
- [x] `flutter build apk --debug` → **berhasil**.
- [x] Smoke test di HP (`adb install` + launch): Home, Add Task, date/time picker, priority, kategori, repeat, reminder tampil benar.
- [x] **Phase 4 — Notifications**
  - [x] `lib/data/services/reminder_scheduler.dart` — interface `ReminderScheduler` + `ReminderSchedule.nextFireFor` (pure, mudah dites).
  - [x] `lib/data/services/notification_service.dart` — channel + init, `zonedSchedule` di `dueDate - offset`, `cancel`, `snoozeTask`, `rescheduleAll`, `launchTaskId`, ID FNV-1a stabil dari UUID.
  - [x] `lib/data/services/notification_actions.dart` — aksi `mark_done`/`snooze` di foreground dan background isolate (`@pragma('vm:entry-point')`).
  - [x] `TaskRepository` — schedule saat create/edit/undo/next occurrence; cancel saat complete/delete (dibungkus best-effort agar tulisan task tetap sukses).
  - [x] `main.dart` — `NotificationService.init()` sebelum `runApp`, `rescheduleAll()` saat start, buka `/task/:id` saat notifikasi di-tap.
  - [x] Add Task — dialog rationale sebelum prompt OS, hanya saat notifikasi masih mati.
  - [x] Android manifest — `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED`, `VIBRATE`, `ScheduledNotificationReceiver`, `ScheduledNotificationBootReceiver`, dan `ActionBroadcastReceiver` (wajib untuk Mark done/Snooze).
  - [x] Test: `reminder_schedule_test.dart`, `task_reminder_test.dart`, `notification_actions_test.dart`, `add_task_permission_test.dart`.
- [x] `flutter analyze` → **No issues found**.
- [x] `flutter test` → **57 tests passed**.
- [x] `flutter build apk --debug` → **berhasil**.
- [x] **Phase 5 — Weekly Review, Settings, AI & Polish**
  - [x] `assets/fonts/` + `pubspec.yaml` + `app_typography.dart` — bundle lokal `Red Hat Display`, `Instrument Sans`, `Spline Sans Mono`; hapus ketergantungan fetch `GoogleFonts.*` di runtime.
  - [x] `assets/images/trophy.png` — diekstrak dari desain Stitch `success_goals`.
  - [x] `lib/data/services/app_settings_service.dart` — persistensi `SharedPreferences` untuk `themeMode`, `notificationsEnabled`, `headsUpEnabled`, `notificationSound`, `vibrationEnabled`, dan `snoozeMinutes`.
  - [x] `NotificationService` + `NotificationActions` — mengikuti preferensi `notificationsEnabled`, `headsUpEnabled`, `notificationSound`, `vibrationEnabled`, dan `snoozeMinutes` (termasuk di background isolate).
  - [x] `lib/data/services/ai_task_parser.dart` — interface `AiTaskParser` + `GeminiTaskParser` (`firebase_ai`, schema JSON terstruktur) dengan fallback otomatis ke `LocalAiParser`.
  - [x] `lib/data/services/data_export_service.dart` — ekspor seluruh tabel Drift (tasks, subtasks, categories, stats) ke file JSON lewat share sheet (`share_plus` + `path_provider`).
  - [x] `lib/presentation/screens/review/review_screen.dart` (`/review`) — completion minggu ini, grafik 7 hari, breakdown kategori, carry-over/overdue, streak, dan timer Pomodoro 25:00 interaktif.
  - [x] `lib/presentation/screens/settings/settings_screen.dart` (`/settings`) — kartu profil, toggle Dark Mode, toggle/akses Notifications, Sync Data (inert V2 note), Export Data JSON, Log Out / Sign In.
  - [x] `lib/presentation/screens/settings/notification_settings_screen.dart` (`/settings/notifications`) — banner izin ditolak inline + tombol Allow, Heads-up, Sound picker, Vibration, Snooze dropdown, Play Preview + link ke banner preview.
  - [x] `lib/presentation/screens/settings/heads_up_preview_screen.dart` (`/preview/notification`) — backdrop Home buram + demo banner heads-up interaktif (Mark Done / Snooze).
  - [x] `lib/presentation/widgets/cream_bottom_nav.dart` + polish Fase 3 — bar navigasi bawah (`Home`, `New task`, `Settings`), garis prioritas vertikal 4 px + progress ring kanan di `TaskCard`, header bulan + pending count + pill streak di `HomeScreen`, chip `offline` di `AddTaskScreen`, tombol Delete task di `TaskDetailScreen`, navigasi otomatis ke `/review` saat seluruh task hari ini selesai.
  - [x] Test: `ai_task_parser_test.dart`, `app_settings_service_test.dart`, `data_export_service_test.dart`, `phase5_screens_test.dart`, plus test `snoozeMinutesReader` di `notification_actions_test.dart`.
- [x] `flutter analyze` → **No issues found**.
- [x] `flutter test` → **70 tests passed**.
- [x] `flutter build apk --debug` → **berhasil**.

- [x] **Polish, Logo, AI Direct API Key & Ponytail Cleanup (2026-12-05)**
  - [x] `GeminiTaskParser` kini mendukung 3 jalur: user-supplied **Gemini API Key** (Google AI Studio via `dart:io` `HttpClient` tanpa butuh `google-services.json`), `firebase_ai` (`FirebaseAI`), dan fallback deterministik `LocalAiParser` (ditambah parser tanggal ISO `YYYY-MM-DD` & clamping akhir bulan).
  - [x] `SettingsScreen` menambahkan dialog **AI Assistant (Gemini)** untuk simpan/hapus API Key, dialog **Your name** untuk personalisasi sapaan offline, pemisah visual tombol Notification + detail, dan dialog `_PromptTextDialog` yang aman saat pop animation.
  - [x] `AddTaskScreen` menambahkan opsi pengingat `0` (`At time`), banner peringatan inline jika waktu pengingat sudah lewat, `_defaultDueDate` ke jam mendatang berikutnya, SnackBar validasi input AI kosong, dan tema picker Cream Amber (`datePickerTheme`/`timePickerTheme`).
  - [x] `HomeScreen` & `DateStrip` menambahkan tombol geser minggu `<` / `>` + chip `Today`, swipe-to-delete dengan dialog konfirmasi, dan mencegah kartu *Up next* menduplikasi task di hari terpilih.
  - [x] `NotificationSettingsScreen` menampilkan banner peringatan + tombol `Turn on` saat sakelar master notifikasi dimatikan di Settings.
  - [x] `TaskRepository._cloneNextOccurrence` mencegah duplikasi clone task berulang saat user undo lalu centang ulang.
  - [x] Ikon & aset branding baru: `app/assets/images/logo.png`, Android adaptive icon (`mipmap-anydpi-v26/ic_launcher.xml`, `ic_launcher_foreground.png`), mipmaps Android, AppIcon iOS, dan ikon notifikasi monokrom `@drawable/ic_notification`.
  - [x] Audit Ponytail & DRY: menghapus dependency tak terpakai (`google_fonts`, `cupertino_icons`), dead wrapper/getter, dan mengekstrak widget bersama `CategoryChip` & `UserAvatar`.
  - [x] `flutter analyze` → **No issues found!**
  - [x] `flutter test -j 1` → **83 tests passed** (catatan Windows: jalankan dengan `-j 1` saat RAM/pagefile ketat).

## 🚧 In Progress
- [x] **Firebase Android**: Google Sign-In sudah terverifikasi di HP (2026-12-05); notifikasi nyata (heads-up, Mark done, Snooze) juga sudah terverifikasi setelah fix `ActionBroadcastReceiver`.
- [ ] **Firebase AI Logic**: belum di-onboard/dicoba; probe API 403. Lanjut hanya jika tetap di Spark tanpa billing dan App Check dapat disiapkan.
- [ ] Verifikasi langsung di HP Android: Weekly review/Pomodoro, AI online (bedakan hasil Gemini dari fallback), dan notifikasi nyata (termasuk `At time` & action heads-up).

## 💽 Environment
- **Cache build dipindah ke D:** `GRADLE_USER_HOME=D:\gradle`,
  `PUB_CACHE=D:\pub-cache`. Disk C sempat penuh (0 byte) saat Gradle
  mengunduh NDK 28.2; cache lama di C sudah dihapus.
- Android SDK tetap di `D:\Android\Sdk` (platform 34/35/36/37.0, build-tools
  36.0.0 + 37.0.0).
- NDK 28.2 sudah terpasang otomatis oleh Gradle.
- `compileSdk = 37` dan core library desugaring (`desugar_jdk_libs 2.1.4`)
  diaktifkan di `android/app/build.gradle.kts` karena
  `flutter_local_notifications 23.0.4` + `androidx.core 1.19.0` memerlukannya.

## 🐛 Known Bugs / Blockers
- **Google Sign-In sudah diverifikasi di perangkat** (consent Google → Home, sesi bertahan setelah relaunch). Build debug baru memuat config OAuth yang benar.
- **Notifikasi nyata di perangkat sudah diverifikasi** (heads-up, Mark done, Snooze). Bug `ActionBroadcastReceiver` yang membuat aksi tidak berefek sudah diperbaiki; refresh UI setelah aksi background ditangani lewat lifecycle `resumed`.
- **Firebase AI Logic belum di-onboard atau diverifikasi.** Probe API mengembalikan 403 `PERMISSION_DENIED`; onboarding lewat Console. Pertahankan Spark/no-cost; jangan melakukan upgrade billing atau memilih provider yang butuh billing tanpa persetujuan pengguna.
- **iOS Firebase belum disiapkan.** `GoogleService-Info.plist` belum tersedia; perlu Mac/Xcode untuk verifikasi iOS.
- `sqlite3_flutter_libs 0.6.0+eol` adalah paket no-op pada `sqlite3` 3.x.
  Tetap dipertahankan agar sesuai daftar dependency `ARCHITECTURE.md`; SQLite
  native sekarang dibundel lewat native assets.
- Foto profil disimpan sebagai URI `file://` di `photoURL` karena Firebase
  Storage belum termasuk dependency Phase 1. Ganti ke upload Storage saat
  fitur itu ditambahkan.

## 🧠 Technical Decisions Log
- **Database:** Drift (bukan Isar) karena Isar tidak dirawat dan gagal di Dart baru.
- **Priority encoding:** mengikuti `SCHEMA.md` → `0 = Low`, `1 = Medium`,
  `2 = High`. Spec desain menulis urutan sebaliknya; kontrak database yang
  dipakai agar query `ORDER BY priority DESC` menampilkan High lebih dulu.
- **Tabel stats:** memakai `UserStats` (lifetime) **dan** `DailyStats` (per hari).
  `SCHEMA.md` hanya menyebut `UserStats`; spec desain menyebut `dailyStats`.
  Keduanya dibutuhkan: `UserStats` untuk total/streak, `DailyStats` untuk streak
  dan riwayat Weekly review.
- **XP/level:** dihapus dari UI pada 2026-12-06. Kolom `UserStats.totalXp`,
  `UserStats.currentLevel`, dan `DailyStats.xpEarned` dipertahankan agar data
  lama/export tetap kompatibel; tidak ada XP baru yang diberikan. `Tasks.xpAwarded`
  kini dipakai sebagai penanda "completion sudah dicatat" agar uncheck→check
  ulang tidak menggandakan statistik.
- **State:** Riverpod tanpa codegen (`Notifier`/`AsyncNotifier`).
- **UI Merging:** `home_dashboard` + `to_do_list_home` digabung jadi satu Home;
  `task_detail` besar jadi "Focus" toggle di `task_detail_dashboard`.
- **AI:** `firebase_ai` (Gemini) + fallback regex lokal agar tetap jalan offline.
- **Auth:** Google Sign-In + Profile Management (nama, email, foto via `image_picker`).
- **Routing:** `go_router` dengan auth guard; `/login` ↔ `/profile`.
- **Material import:** Flutter 3.50 memindahkan widget Material ke paket
  `material_ui`. Semua file mengimpor `package:material_ui/material_ui.dart`
  (bukan `package:flutter/material.dart` yang sudah deprecated).
- **Warna:** Tidak ada `Colors.*` hardcoded. Widget memakai `AppColors` atau
  `context.palette` (light/dark aware).
- **Ikon:** `material_symbols_icons` (`Symbols.*`), bukan `Icons.*` bawaan.
- **Google Fonts:** ketiga font (`Red Hat Display`, `Instrument Sans`, `Spline Sans Mono`) kini dibundel lokal di `app/assets/fonts/` dan didaftarkan di `pubspec.yaml`; `AppTypography` tidak lagi memanggil `GoogleFonts.*` di runtime.
- **Notifikasi:** ID = FNV-1a 31-bit dari UUID task (bukan `String.hashCode`,
  yang tidak stabil antar-run). Jadwal dikirim sebagai instant UTC lewat
  `TZDateTime.from(when, tz.UTC)` sehingga tetap tepat walau zona lokal
  perangkat tidak di-set (`flutter_timezone` belum jadi dependency). Pengaturan
  heads-up, suara, getar, dan durasi snooze (5/10/15/30 menit) kini dibaca
  dari `SharedPreferences` baik di UI maupun background isolate. Saat notifikasi
  belum diizinkan, Add Task menampilkan rationale in-app dulu dan Notification
  Settings menampilkan banner izin ditolak secara inline.

## 📦 Dependency Terpasang
`material_ui`, `material_symbols_icons`, `flutter_riverpod`,
`go_router`, `drift`, `sqlite3_flutter_libs`, `firebase_core`, `firebase_auth`,
`google_sign_in`, `firebase_ai`, `flutter_local_notifications`, `timezone`,
`image_picker`, `uuid`, `shared_preferences`, `share_plus`, `path_provider`, `crypto`;
dev: `drift_dev`, `build_runner`, `flutter_lints`.

## 🧾 Audit pass 3 — Home header & focus timer (2026-12-05)
- Global `focusTimerProvider` ditambahkan; `ReviewScreen` memakainya.
- Mini-pill Pomodoro di header Home (pause/resume).
- Avatar kiri, pill streak kanan, Semantics/Tooltip.
- Pill streak touch target ≥48dp dan layout padat untuk text scale 1.3.
- `CreamBottomNav` padding/ikon disesuaikan + `FittedBox` untuk "New task".
- Test baru: `home header tap targets meet 48dp`, `home header does not overflow at 1.3 text scale`.
- `flutter analyze` → No issues found!; `flutter test -j 1` → 88 tests passed.
- Build debug + install + screenshot Home dan Weekly review (light/dark) berhasil (device `2cd6910d`).

## 🗓️ Roadmap 12.1 — Smart reschedule overdue (2026-12-06)
- `TaskRepository.rescheduleOverdue(targetDay)` memindahkan semua task overdue yang belum selesai ke tanggal target, mempertahankan jam, prioritas, kategori, recurrence, dan reminder; jadwal notifikasi di-reschedule.
- `ReviewScreen` Carry-over menambah tombol `Move to today` dan `Move to tomorrow`, dialog konfirmasi jumlah task, loading, dan snackbar hasil.
- Test repository baru lulus; `flutter analyze` bersih; `flutter test -j 1` → 90 tests passed; build debug dan release arm64 berhasil; aksi diverifikasi di HP (4 task dipindah, carry-over kosong).

## 🗓️ Roadmap 12.2–12.4 selesai (2026-12-06)
- Search & filter: layar `/search` dengan pencarian judul/deskripsi, filter status, kategori, dan rentang tanggal; hasil membuka Task Detail.
- Focus session: tabel Drift `FocusSessions`, pencatatan sesi Pomodoro per task, tombol `Focus on this task`, dan ringkasan sesi/menit di Weekly Review.
- Quick add: Android intent filter `ACTION_SEND` text/plain + MethodChannel `creamtask/share`, membuka Add Task dengan judul terisi.
- Verifikasi: `flutter analyze` bersih, `flutter test -j 1` → 90 passed, build debug berhasil.

## ⚡ Hardening performa — 2026-12-06
- P1 subtask: `watchAllSubtasks()` + `allSubtasksProvider`, `subtasksProvider` family kini memfilter satu stream.
- P1 stats: `allTasksWatchProvider` tunggal untuk `statsProvider` dan `todayStatProvider`.
- P1 Home: `ListView` → `CustomScrollView` + `SliverPadding` + `SliverList` (`SliverChildListDelegate`).
- P2 opacity: hapus `Opacity` whole-card; alpha pada teks/stripe prioritas.
- P2 startup: Firebase init dan baca settings berjalan paralel; init notifikasi, re-arm reminder, dan deep link ditunda ke post-frame.
- P2 resume: invalidasi family `taskProvider`/`subtasksProvider` dihapus.
- P2 ProgressRing: tambah `animate` (TaskCard memakai `animate: false`).
- Verifikasi: `flutter analyze` bersih, `flutter test -j 1` → 90 passed, build debug berhasil.

## 🗺 Roadmap 8 fitur lanjutan — 2026-12-06
Belum diimplementasikan. Pilih bertahap; jangan overbuild.

1. Home-screen widget (Android) — daftar task hari ini + Add Task.
2. NLP Quick Add lanjutan — label/tag dan prioritas via teks.
3. Calendar view / timeline.
4. Eisenhower Matrix.
5. Habit tracker.
6. Countdown widget.
7. Focus stats widget.
8. Recurring advanced.

Batasan: offline-first, Spark/no-cost, tanpa XP/level, jangan ubah Pomodoro global.

## 🗓️ Roadmap 12.5 — NLP Quick Add lanjutan (2026-12-07)
- Parser lokal mengekstrak label/tag dari `#tag` dan `@mention`, menghapusnya dari judul, dan menyimpannya sebagai `labels` (comma-separated) di tabel `Tasks` (schema v3 + migrasi `addColumn`).
- `ParsedTask.labels` ditambahkan; Gemini path menggabungkan label dari fallback parser agar tetap tersimpan saat online.
- `AddTaskScreen` menampilkan label terdeteksi sebagai chip yang bisa dihapus dan mengirimkannya saat create/edit.
- Recurrence clone mempertahankan label.
- Verifikasi: `flutter analyze` bersih, `flutter test -j 1` → 100 passed, `flutter build apk --debug` berhasil.
