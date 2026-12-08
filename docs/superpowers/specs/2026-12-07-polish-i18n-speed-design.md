# CreamTask — Polish, Bahasa Indonesia, dan Kecepatan

Tanggal: 2026-12-07
Status: menunggu persetujuan

## Intent

Membuat CreamTask terasa lebih cepat dan lebih ramah untuk pengguna Indonesia:
UI berbahasa Indonesia yang mudah dipahami (dengan pilihan English), layar
masuk yang layak dipakai sebagai kesan pertama, ikon aplikasi yang lebih rapi,
splash tanpa kilatan putih, animasi masuk yang singkat, dan perbaikan performa
yang terukur. Identitas visual cream/kuning yang sudah ada dipertahankan.

## Kenapa sekarang

- Splash Android masih putih; pengguna melihat kilatan terang sebelum UI cream.
- UI masih Inggris dengan beberapa kalimat Indonesia campur.
- Layar login berupa satu kartu statis tanpa hierarki, tanpa motion, dan copy
  Inggris.
- Ikon launcher hanya PNG lama; adaptive icon memakai foreground raster.
- Rekomendasi animasi di `PERFORMANCE.md` §5 belum semuanya dipakai.
- Home masih membangun daftar task secara eager dan `ProgressRing` di kartu
  masih beranimasi.

## Goals

1. Semua teks yang dilihat pengguna tersedia dalam Bahasa Indonesia yang wajar
   dan mudah dipahami; English tetap tersedia lewat Settings.
2. Layar login/daftar memakai arah **warm editorial**, tetap satu layar,
   accessible, dan punya entrance singkat.
3. Ikon launcher baru: refine centang + sparkle, aman untuk adaptive icon,
   konsisten light/dark.
4. Splash native dan transisi Flutter memakai latar cream/gelap yang sama;
   tidak ada kilatan putih.
5. Animasi masuk aplikasi singkat dan tidak menunda data.
6. Tiga rekomendasi motion yang belum ada ditambahkan: entrance list, feedback
   quick add, empty-state icon.
7. Performa: daftar Home lazy, ring kartu tidak beranimasi, dan pengukuran
   release dicatat.

## Non-goals

- Tidak mengubah logika Weekly review, streak, Pomodoro global, notifikasi,
  widget snapshot, export JSON, atau skema Drift.
- Tidak menambah backend, Firebase Blaze, Vertex AI, layanan berbayar, atau
  dependency berat.
- Tidak mengganti identitas cream/kuning menjadi dunia visual baru.
- Tidak menerjemahkan nama fitur/brand (`CreamTask`, `Gemini`, `JSON`).
- Tidak membuat animasi dekoratif di setiap kartu atau animasi angka.

## Anti-goals

- Terjemahan literal yang kaku atau campur bahasa di satu layar.
- Splash animasi yang menahan `runApp` atau menambah delay buatan.
- Animasi `width`/`height`/blur di Home.
- Ikon yang kehilangan safe zone adaptive icon sehingga terpotong di MIUI.
- Klaim "lebih cepat" tanpa angka release/profile.

## Constraints

- Offline-first, Spark/no-cost. Tanpa network saat runtime untuk fitur ini.
- Flutter 3.50.1, `material_ui`, Riverpod, go_router, Drift v4.
- Jangan edit `*.g.dart`; jalankan `build_runner` bila skema berubah (tidak
  direncanakan).
- Setiap tahap lulus `flutter analyze`, `flutter test -j 1`, dan
  `flutter build apk --debug`.
- Hormati `MediaQuery.disableAnimationsOf` lewat `AppDurations.resolve`.
- Hanya properti murah: opacity, color, transform.
- Target sentuh minimal 48dp; kontras teks minimal 4.5:1.

## Approaches yang dipertimbangkan

### 1. Internasionalisasi

- **ARB + `flutter gen-l10n` (dipilih).** Standar Flutter, type-safe,
  mendukung plural/parameter, dan locale bisa diganti lewat `MaterialApp`.
  Biaya: dua file ARB (~300 key) dan migrasi string di semua layar.
- **Map statis `AppStrings`.** Lebih sedikit tooling, tetapi tidak type-safe,
  tidak menangani plural, dan mudah drift. Ditolak.
- **Terjemahan runtime/API.** Melanggar offline-first dan menambah biaya.
  Ditolak.

Keputusan: template `id`, fallback `en`, default `id`. Preferensi disimpan di
`SharedPreferences` sebagai `languageCode` (`id`/`en`). Bila perangkat memakai
bahasa lain, fallback ke `id`.

### 2. Ikon launcher

- **Vector adaptive icon + PNG legacy yang dihasilkan (dipilih).** Foreground
  vector (centang + sparkle) di atas background gradient kuning; PNG mipmap
  digambar ulang dari master yang sama agar konsisten.
- **Satu PNG 1024 di semua ukuran.** Cepat, tetapi blur dan tidak punya safe
  zone. Ditolak.
- **Library generator pihak ketiga.** Menambah dependency hanya untuk aset.
  Ditolak.

Keputusan: master 1024, adaptive foreground 108dp dengan konten di 66% tengah,
background gradient `#FFC107 → #FFB300`, centang `#201B11`, sparkle putih.
Legacy PNG: 48/72/96/144/192.

### 3. Layar auth

- **Warm editorial (dipilih pengguna).** Headline besar, kartu form cream,
  aksen kuning, satu mini task card dekoratif, entrance halus.
- **Calm minimal.** Terlalu dekat dengan tampilan sekarang.
- **Playful sticker.** Terlalu ramai untuk aplikasi produktivitas harian.

Keputusan: warm editorial. Struktur: brand row → headline 2 baris → subcopy →
kartu form → privacy note. Mini task card dekoratif hanya di layar lebar/tinggi
yang cukup; tidak menutupi form dan tidak menangkap sentuhan.

### 4. Splash dan animasi masuk

- **Native splash saja.** Cepat, tetapi transisi ke Flutter bisa terasa kasar.
- **Overlay Flutter saja.** Masih ada kilatan putih dari native splash.
- **Keduanya dengan latar identik (dipilih).** Native splash cream/gelap +
  ikon; Flutter menampilkan brand overlay yang memudar setelah frame pertama.

Keputusan: native splash pre-31 dan Android 12+ (`values-v31`,
`values-night-v31`), lalu overlay Flutter maksimal 260 ms yang tidak menahan
`runApp`. Reduce Motion: overlay langsung hilang tanpa animasi.

### 5. Performa

- **Hanya micro-optimization.** Tidak mengubah pengalaman startup.
- **Release build + micro-optimization (dipilih).** Build release arm64 adalah
  perbaikan terbesar; kode merapikan sisa biaya render.

Keputusan: pecah daftar Home menjadi sliver statis + `SliverList.builder` untuk
task, matikan animasi `ProgressRing` di `TaskCard`, dan ukur cold/hot start
release saat perangkat tersedia.

## Desain yang disetujui

### Bahasa Indonesia

- Tambah dependency SDK `flutter_localizations`, `intl`, dan konfigurasi
  `generate: true` di `pubspec.yaml`.
- File: `lib/l10n/app_id.arb` (template), `lib/l10n/app_en.arb`,
  `l10n.yaml`.
- `AppSettings` mendapat `languageCode` (default `id`), getter/setter di
  `AppSettingsStore`, dan provider notifier yang sudah ada.
- `MaterialApp` memakai `locale`, `supportedLocales`, dan delegates.
- Settings mendapat baris **Bahasa** dengan pilihan `Bahasa Indonesia` dan
  `English`.
- Copy ditulis ulang, bukan diterjemahkan kata per kata. Contoh:
  - `Your day, warm and organised.` → `Hari kamu, lebih ringan.`
  - `Nothing here yet` → `Belum ada tugas`
  - `Add your first task and it will show up here.` →
    `Tambahkan tugas pertama, nanti muncul di sini.`
  - `Mark done` → `Tandai selesai`
  - `Snooze` → `Tunda 10 menit`
- Semua string yang dilihat pengguna, termasuk tooltip, Semantics label,
  dialog, snackbar, dan pesan error auth, ikut dilokalkan.
- Nama bulan/hari memakai locale aktif (`formatMonthYear` dan date strip).

### Layar auth warm editorial

- Latar cream dengan dua bentuk kuning lembut (tanpa blur).
- Baris brand: logo 40dp + `CreamTask`.
- Headline besar: `Hari kamu,\nlebih ringan.` dengan aksen garis kuning.
- Subcopy: `Catat tugas dengan kalimat biasa. Sisanya kami rapikan.`
- Kartu form: radius 24, border `outlineCard`, padding 20.
  - Judul: `Masuk` / `Buat akun`.
  - Field Nama (mode daftar), Email, Password dengan ikon dan tombol
    tampilkan/sembunyikan password.
  - Tombol utama penuh: `Masuk` / `Buat akun`; saat loading spinner + teks
    `Memproses...`.
  - Toggle: `Belum punya akun? Daftar` / `Sudah punya akun? Masuk`.
  - Tombol Google hanya bila Firebase terkonfigurasi:
    `Lanjut dengan Google`.
  - Error inline di dalam kartu, bukan snackbar.
- Catatan privasi: `Tugas tetap tersimpan di perangkat ini.`
- Entrance: logo/headline/kartu fade + slide 12px, total ≤ 420 ms, stagger
  ringan; Reduce Motion mematikan gerakan.
- Mini task card dekoratif hanya muncul bila tinggi layar ≥ 700dp; tidak
  menangkap sentuhan.
- Keyboard: `SingleChildScrollView`, `textInputAction`, autofill, dan error
  tidak tertutup keyboard.

### Ikon dan splash

- `ic_launcher_foreground.xml` menjadi vector centang + sparkle.
- `ic_launcher_background.xml` menjadi gradient kuning.
- `mipmap-anydpi-v26/ic_launcher.xml` memakai kedua layer tersebut; tambah
  `ic_launcher_round`.
- PNG legacy digambar ulang dari master 1024.
- `values-v31/styles.xml` dan `values-night-v31/styles.xml` memakai
  `windowSplashScreenBackground` cream/gelap dan
  `windowSplashScreenAnimatedIcon` ikon baru.
- `launch_background.xml` (dan `drawable-v21`) memakai cream + logo tengah;
  varian night memakai `#1E1E1E`.
- `ic_notification` tidak diubah.

### Animasi

- `StartupReveal`: overlay brand di `MaterialApp.builder`, fade out 260 ms
  setelah frame pertama. Tidak ada timer yang menunda UI.
- Home task entrance: satu `AnimationController` di Home, maksimal 6 kartu
  pertama, opacity + translateY 8px, 160 ms, stagger 30 ms. Hanya saat mount.
- Quick add: tombol `+` di bottom nav memberi scale press 0.94 → 1 dalam
  120 ms.
- `EmptyState`: ikon fade + scale 0.92 → 1 dalam 240 ms saat pertama muncul.
- Semua memakai `AppDurations.resolve` dan `RepaintBoundary` bila perlu.

### Performa

- Home: section statis sebagai sliver terpisah; daftar task memakai
  `SliverList.builder`.
- `TaskCard` memanggil `ProgressRing(animate: false)`.
- Widget snapshot sync tidak dijalankan berulang tanpa perubahan daftar
  (debounce/guard bila perlu).
- Ukur `flutter build apk --release --split-per-abi`, lalu cold/hot start
  dengan `am start -W` saat perangkat tersedia.

## File yang disentuh

- `app/pubspec.yaml`, `app/l10n.yaml`, `app/lib/l10n/*.arb`
- `app/lib/main.dart`, `app/lib/core/router/app_router.dart`
- `app/lib/data/services/app_settings_service.dart`
- `app/lib/presentation/providers/*`
- `app/lib/presentation/screens/**` (string + auth + Home)
- `app/lib/presentation/widgets/empty_state.dart`,
  `cream_bottom_nav.dart`, `task_card.dart`, `progress_ring.dart`
- `app/android/app/src/main/res/**` (ikon, splash, styles)
- `app/test/**` (finder, locale, tes baru)
- `README.md`, `PROGRESS.md`, `HANDOFF.md`, `PERFORMANCE.md`

## Verifikasi

- `flutter analyze` → tanpa issue.
- `flutter test -j 1` → semua lulus; tambah tes:
  - default locale `id` dan switch ke `en` tersimpan,
  - teks kunci muncul dalam dua bahasa,
  - auth menampilkan copy Indonesia dan toggle password,
  - `ProgressRing(animate: false)` tidak memulai animasi,
  - manifest/resource splash dan adaptive icon ada.
- `flutter build apk --debug` berhasil.
- `flutter build apk --release --split-per-abi` berhasil.
- Saat perangkat tersambung: install release arm64, ukur cold/hot start,
  screenshot auth (light/dark), Home, empty state, ikon di launcher, dan
  splash.

## Risiko

- Migrasi ~300 string bisa memecahkan finder test. Mitigasi: migrasi per layar,
  jalankan test setelah tiap layar, dan pertahankan fallback locale.
- Adaptive icon bisa terpotong di MIUI. Mitigasi: konten di 66% tengah dan uji
  di launcher.
- Animasi startup bisa terasa lambat bila overlay terlalu lama. Mitigasi:
  batas 260 ms dan tanpa delay buatan.
- Release build butuh waktu. Mitigasi: jalankan sekali di akhir, bukan setiap
  edit.
