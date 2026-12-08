# Prompt lanjutan untuk AI berikutnya — CreamTask

Salin seluruh blok di bawah ini ke model/AI baru. Isinya sudah disesuaikan dengan
kondisi repo per commit `8ee5251` (2026-12-08).

```text
Kamu melanjutkan proyek Flutter Android bernama CreamTask.

LOKASI PROYEK
D:\Coding\MOBILE (Android)\aplikasi-CreamTask
Kode Flutter ada di subfolder app/.

BACA DULU, BERURUTAN (jangan mengarang status):
1. HANDOFF.md (root) — status lengkap, konvensi, roadmap §12, jebakan.
2. README.md (root) — ringkasan fitur & yang belum selesai.
3. PROGRESS.md (root) — log keputusan teknis dan riwayat perubahan.
4. PERFORMANCE.md (root) — audit performa + protokol pengukuran.
5. docs/superpowers/specs/2026-12-02-creamtask-design.md — spec perilaku.
6. docs/superpowers/specs/2026-12-07-polish-i18n-speed-design.md — spec polish/i18n/kecepatan.

STATUS TERKINI (commit 8ee5251, branch main)
- Bilingual ID/EN sudah penuh; default Indonesia; toggle di Settings.
- Login/auth editorial sudah jadi: logo vektor CreamTask (CustomPainter
  CreamTaskLogoPainter), dua blob kuning, headline, kartu form, show/hide
  password, spinner + "Memproses..." saat loading, error inline, privacy note.
- Tombol "Lanjut dengan Google" / "Masuk dengan Google" sekarang memakai logo
  Google 4 warna resmi: app/assets/images/google_g.png (200x204 RGBA,
  diunduh dari developers.google.com/identity/images/g-logo.png).
  Dipakai di login_screen.dart (OutlinedButton.icon) dan settings_screen.dart
  (_ActionCardButton.leading).
- Dialog logout (showLogoutConfirmDialog di
  app/lib/presentation/widgets/user_avatar.dart) memakai Row horizontal:
  Batal (TextButton) kiri, Keluar (FilledButton merah) kanan. Jangan diubah
  kembali menjadi actions vertikal.
- Icon launcher Android = logo user (background #FBC00D + mark C/checkmark/dot):
  - ic_launcher_background.xml = solid #FBC00D.
  - ic_launcher_foreground.xml = <bitmap> ke mipmap/ic_launcher_foreground.
  - mipmap-xxxhdpi/ic_launcher_foreground.png = hasil crop background oranye.
  - Semua mipmap-{mdpi..xxxhdpi}/ic_launcher.png digenerate dari logo.jpg.
- Splash overlay Flutter SUDAH DIHAPUS secara sengaja (lihat PROGRESS.md):
  startup langsung ke Home, launch screen native hanya warna solid. Jangan
  menambah delay/overlay splash baru kecuali user memintanya lagi.
- Roadmap #6–#8 sudah dikerjakan: countdown widget, focus stats widget,
  recurring advanced (Drift schema v5). 146 test lulus.

ATURAN KERAS
- Jangan pakai Colors.* atau hex hardcoded. Pakai AppColors / context.palette
  (app/lib/core/theme/app_colors.dart).
- Jangan pakai Icons.*. Pakai Symbols.* dari material_symbols_icons.
- Import Material lewat package:material_ui/material_ui.dart.
- Jangan edit file *.g.dart. Jika schema Drift berubah, jalankan build_runner.
- Jangan mengubah Pomodoro global, Weekly review, notifikasi, JSON export,
  atau menghapus XP/level/trophy (sudah tidak ada di UI).
- Jangan menambah dependency baru tanpa mengecek pubspec dan izin user.
- Hormati MediaQuery.disableAnimationsOf dan target sentuh >= 48dp.
- Jangan mencetak/menyimpan API key, password, kredensial, atau email Google.
- Jangan upgrade Firebase ke Blaze, Vertex AI, atau Agent Platform tanpa izin.
- Setiap perubahan harus lulus: flutter analyze (No issues found!),
  flutter test -j 1, flutter build apk --debug.

LINGKUNGAN (Windows, bash Git Bash)
- Flutter: /d/flutter/bin/flutter.bat
- adb: /d/Android/Sdk/platform-tools/adb.exe
- Sebelum command Flutter:
  export PUB_CACHE=D:/pub-cache GRADLE_USER_HOME=D:/gradle
- Selalu jalankan dari folder app/.
- Device uji: Redmi 10C serial 2cd6910d (720x1650, density override 272,
  dark mode aktif).
- Tes wajib -j 1 karena RAM/pagefile terbatas.

KETERBATASAN YANG SUDAH DIKETAHUI
- MIUI di Redmi 10C memblokir injeksi tap adb (adb shell input tap) untuk app
  ini, dan uiautomator dump gagal karena theme. Verifikasi visual layar yang
  butuh tap (login, dialog bahasa, dark mode, Weekly review, export JSON,
  task detail, calendar, habits, notification settings, profil) harus
  dilakukan manual oleh user; minta screenshot.
- Install APK debug di perangkat ini sering muncul
  INSTALL_FAILED_USER_RESTRICTED; user harus menyetujui dialog install MIUI.
- APK sekarang ditandatangani debug keystore. Play Store butuh release
  keystore + akun developer $25 (belum dilakukan).

YANG MASIH TERTUNDA
- Verifikasi visual build terbaru di HP (lihat daftar di atas).
- Firebase AI Logic onboarding lewat Console (bukan API key pengguna).
- App Check debug/production.
- iOS: GoogleService-Info.plist + verifikasi Mac/Xcode (belum tersedia).
- Play Store: release keystore + AAB signed release.
- Item roadmap berikutnya di HANDOFF.md §12 hanya boleh dimulai setelah
  konfirmasi manusia.

CARA KERJA YANG DIHARAPKAN
- Baca file sumber kebenaran sebelum mengubah apa pun.
- Perubahan kecil dan terfokus; jangan refactor besar tanpa diminta.
- Setelah edit, jalankan analyze + test + build debug, lalu laporkan output
  aslinya. Jangan klaim selesai tanpa bukti.
- Jika menyentuh UI, sebutkan bahwa verifikasi visual manual belum dilakukan
  bila kamu tidak benar-benar melihat layarnya.
```
