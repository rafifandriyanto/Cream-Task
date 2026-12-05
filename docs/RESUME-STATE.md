# Resume state — CreamTask

Last updated: 2026-12-02

## Status sekarang: SDK siap, siap membuat proyek Flutter

### Yang sudah selesai

| Item | Detail |
|---|---|
| Flutter SDK | `D:\flutter`, versi 3.50.1, stable channel, Dart 3.14.0 |
| Flutter PATH | Ditambahkan ke user PATH permanen (`D:\flutter\bin`) |
| Android SDK | `D:\Android\Sdk`, API level 36, build-tools 36.0.0, platform-tools |
| Android lisensi | Semua 8 paket lisensi telah diterima |
| Java / JDK | `D:\androidstudioo\jbr\bin\java` (OpenJDK 25) dari Android Studio |
| `flutter doctor` | Bersih untuk Android (Visual Studio hanya untuk Windows desktop, boleh diabaikan) |
| File zip unduhan | `%TEMP%\flutter_3.50.1-stable.zip` (1,10 GB, hash terverifikasi) |
| File `.part` lama | Sudah dihapus |

### Design doc (menunggu approval)

`docs/superpowers/specs/2026-12-02-creamtask-design.md` — 243 baris, 11 KB.
Berisi keputusan: Drift (bukan Isar), Riverpod tanpa codegen, go_router, material_symbols_icons,
merge layar duplikat (home_dashboard + to_do_list_home menjadi satu halaman; task_detail_dashboard
dengan Focus toggle), AI offline fallback, dan lain-lain.

### Belum ada (belum dimulai)

- `app/pubspec.yaml` — belum dibuat
- Proyek Flutter — belum di-`flutter create`
- Kode Dart apa pun — belum ditulis

### Langkah berikutnya saat di rumah

1. Buka terminal baru (agar PATH Flutter aktif).
2. `flutter create --platforms=android,ios --org app.creamtask app`
   di `D:\Coding\MOBILE (Android)\aplikasi-CreamTask\`
   (hasilnya akan ada di `D:\Coding\MOBILE (Android)\aplikasi-CreamTask\app\`)
3. `cd app && flutter pub get`
4. `flutter doctor` — verifikasi tidak ada error Android
5. Mulai menulis kode berdasarkan design doc:
   - `lib/core/theme/` — tokens warna, radius, spacing, type scale
   - `lib/data/models/` — Drift tables (tasks, subtasks, categories, daily_stats)
   - `lib/data/repositories/` — task, subtask, category repositories
   - `lib/data/services/` — NotificationService, AiTaskParser
   - `lib/domain/usecases/` — SaveTask, ScheduleNotification, dll.
   - `lib/presentation/providers/` — Riverpod notifiers
   - `lib/presentation/screens/` — 7 layar (home, add_new_task, task_detail, notification_settings, settings, goals, preview_notification)
   - `lib/presentation/widgets/` — progress ring, task card, badge, toggle switch
   - `assets/fonts/` — Red Hat Display, Instrument Sans, Spline Sans Mono
   - `assets/sounds/` — notification chime

### Perintah cepat

```
D:\flutter\bin\flutter.bat --version
flutter doctor -v
flutter create --platforms=android,ios --org app.creamtask app
cd app && flutter pub get
```

## Catatan

- Visual Studio tidak perlu diinstal kecuali ingin build untuk Windows desktop.
- Untuk iOS, perlu Mac dengan Xcode (tidak tersedia di mesin ini).
- File zip Flutter (1,1 GB) masih ada di `%TEMP%` jika perlu install ulang.
