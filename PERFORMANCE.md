# PERFORMANCE — CreamTask

Terakhir diperbarui: **2026-12-08**

Dokumen ini adalah audit performa + rencana hardening. **Belum semua item di
sini sudah diperbaiki.** Item yang sudah dikerjakan ditandai `DONE`.

---

## 0. Ringkasan

Keluhan “masih slow” paling besar kemungkinan berasal dari **build debug yang
terpasang di HP**, bukan dari fitur aplikasi.

Bukti ukuran:

| Build | Ukuran | Catatan |
|---|---:|---|
| Debug APK | ±230 MB | `kernel_blob.bin` 128 MB, 3 ABI, validation layer |
| Profile APK | ±111 MB | masih debug-ish untuk profiling |
| Release arm64-v8a | **23,1 MB** | `--split-per-abi`, tree-shaken icons |
| Release armeabi-v7a | **21,0 MB** | |
| Release x86_64 | **24,3 MB** | |

Baseline historis yang tercatat di `PROGRESS.md`:

| Skenario | Waktu |
|---|---:|
| Debug cold start | 8,4–9,0 s |
| Profile cold start | 1,751–2,142 s |
| Profile hot start | 118 ms |

Debug memakai JIT dan membawa `kernel_blob.bin`; release memakai AOT. Jadi
sebelum menyimpulkan aplikasi lambat, ukur build release/profile di perangkat
yang sama.

**Tindakan pertama untuk pengguna:** install build release arm64, bukan debug.

```bash
flutter build apk --release --split-per-abi
adb install -r build/app/outputs/flutter-apk/app-arm64-v8a-release.apk
```

---

## 1. Temuan statis (kode)

Diurutkan berdasarkan dampak. Nomor file mengacu pada kode saat audit.

### P1 — Satu stream subtask per TaskCard (N+1 query) [DONE]

`app/lib/presentation/widgets/task_card.dart` memanggil:

```dart
ref.watch(subtasksProvider(task.id))
```

Setiap kartu membuka query Drift sendiri lewat
`TaskDao.watchSubtasks(taskId)`. Di Home, 30 task = 30 stream + 30 query.
Saat daftar bertambah, biaya buka stream, query, dan rebuild ikut bertambah.

**Perbaikan yang disarankan:**
- Tambah `watchAllSubtasks()` di `TaskDao`, kelompokkan per `taskId` di satu
  provider (`subtasksByTaskProvider`).
- Atau kirim `subtaskProgress` dari parent yang sudah punya data.
- Target: satu query untuk seluruh daftar Home.

**Status:** DONE.

### P1 — Dua provider stats mengamati seluruh task dan reload penuh [DONE]

Di `app/lib/presentation/providers/app_providers.dart`:

```dart
statsProvider      -> taskDao.watchAllTasks().asyncMap((_) => repository.load())
todayStatProvider  -> taskDao.watchAllTasks().asyncMap((_) => repository.dailyStatFor(...))
```

Setiap perubahan task memicu dua query tambahan. `StatsRepository.load()` juga
membaca seluruh `DailyStats` untuk menghitung total dan streak.

**Perbaikan yang disarankan:**
- Tambah stream khusus `watchUserStat(userId)` dan `watchDailyStats()`.
- Gabungkan stats menjadi satu provider, bukan dua yang sama-sama menonton
  `watchAllTasks()`.
- Hitung streak dari query harian yang terbatas, bukan seluruh riwayat, jika
  data sudah besar.

**Status:** DONE (shared allTasksWatchProvider).

### P1 — Home membangun seluruh daftar secara eager [DONE]

`app/lib/presentation/screens/home/home_screen.dart` memakai:

```dart
ListView(children: [ ...tasks.map(...), ... ])
```

Semua kartu, “Up next”, dan milestones dibangun sekaligus. Untuk daftar kecil
masih aman; untuk puluhan task, ini menambah biaya layout awal.

**Perbaikan yang disarankan:**
- Pindah ke `CustomScrollView` + `SliverList.builder` untuk bagian task.
- Pertahankan section statis sebagai sliver terpisah.
- Target: hanya item yang terlihat yang dibangun.

**Status:** DONE (CustomScrollView + SliverList).

### P2 — `Opacity` seluruh kartu untuk task selesai [DONE]

`TaskCard` membungkus seluruh kartu dengan `Opacity(opacity: 0.62)` saat
selesai. Opacity non-0/1 memaksa layer/compositing tambahan.

**Perbaikan yang disarankan:**
- Ganti dengan warna teks/ikon yang sudah di-alpha, atau
  `AnimatedOpacity` + `RepaintBoundary` jika animasi tetap diinginkan.
- Ukur dengan DevTools sebelum/sesudah.

**Status:** DONE (opacity removed; alpha on text/stripe).

### P2 — Animasi ProgressRing per kartu

`ProgressRing` memakai `TweenAnimationBuilder` 250 ms. Di daftar dengan banyak
subtask, banyak ring beranimasi bersamaan saat pertama render.

**Sudah dilakukan:** `RepaintBoundary` ditambahkan di `ProgressRing`.

**Perbaikan lanjutan:** beri opsi `animate: false` untuk ring kecil di
`TaskCard`; animasi hanya di Task Detail / ring ringkasan.

**Status:** sebagian DONE.

### P2 — Startup menunggu beberapa operasi sebelum frame pertama [DONE] sebelum frame pertama

`main.dart` menunggu:
1. `Firebase.initializeApp()` (opsional),
2. `AppSettingsStore.readCurrent()`,
3. `notifications.init(...)`.

`rescheduleAll()` sudah dipindah ke `addPostFrameCallback` (bagus). Namun tiga
operasi di atas masih berjalan sebelum `runApp`.

**Perbaikan yang disarankan:**
- Jalankan inisialisasi Firebase dan pembacaan settings secara paralel
  (`Future.wait`) bila aman.
- Tunda `notifications.init` sampai setelah frame pertama, lalu selesaikan
  deep-link launch setelah init.
- Ukur dengan `flutter run --profile --trace-startup`.

**Status:** DONE (Firebase/settings parallel + notifications deferred).

### P2 — Resume meng-invalidate semua family provider [DONE]

`main.dart` meng-invalidate `taskProvider` dan `subtasksProvider` (family) saat
app resumed, lalu mengulanginya 2 detik kemudian. Ini bisa memicu reload semua
kartu dan semua subtask.

**Perbaikan yang disarankan:**
- Invalidasi hanya provider yang terdampak aksi background.
- Atau pakai revision counter tunggal yang di-watch oleh query yang perlu
  refresh.

**Status:** DONE (removed family invalidation).

### P3 — Preview blur hanya di layar preview

`heads_up_preview_screen.dart` memakai `ImageFiltered` blur. Ini tidak berada di
Home, jadi bukan penyebab utama. Jangan menambah blur di layar utama.

**Status:** tidak diprioritaskan.

---

## 2. Motion yang sudah ditambahkan

Prinsipnya bukan “banyak animasi”, tapi satu momen utama + feedback yang jelas.
Semua jalur gerak memakai `MediaQuery.disableAnimationsOf` / `AppDurations.resolve`
sehingga Reduce Motion mematikan gerakan tanpa menghilangkan perubahan state.

### Focal moment — Weekly review entrance
Saat `/review` dibuka, layar tidak muncul sebagai blok statis:
- summary card fade + slide halus (0–55% dari 560 ms),
- bar 7 hari tumbuh dari baseline dengan stagger 45 ms per hari,
  memakai `Transform.scale(scaleY)` — bukan animasi `height` yang memicu
  relayout setiap frame,
- section kategori, carry-over, dan Pomodoro masuk berurutan,
- `RepaintBoundary` membatasi repaint ke chart.

Ini satu-satunya choreography masuk yang disengaja; section lain mengikuti
ritme yang sama, bukan animasi acak per widget.

### Feedback rutin
- **Bottom navigation**: background pilihan beranimasi 120 ms +
  `AnimatedDefaultTextStyle` untuk label.
- **Quick add**: press-scale 1 → 0.94 → 1 (120 ms) sebelum membuka Add Task;
  dilewati saat Reduce Motion.
- **Task completion check**: `AnimatedContainer` 120 ms + check scale/fade
  (`Curves.easeOutCubic`, bukan bounce).
- **ProgressRing**: `RepaintBoundary` agar animasi ring tidak memicu repaint
  seluruh kartu.
- **Empty state**: ikon fade + scale 0.92 → 1 (240 ms), statis saat Reduce Motion.

### Momen masuk layar
- **Startup**: tidak ada overlay splash Flutter. Setelah frame pertama, app
  langsung menampilkan rute awal (Home) sehingga tidak ada ±1,4 s tambahan
  sebelum konten. Launch screen native hanya warna cream solid.
- **Login**: tiga blok masuk berurutan (0/80/160 ms) dengan fade + slide 12 px,
  total ≤420 ms.
- **Home**: stagger fade/translate untuk maksimal 6 kartu pertama; kartu
  berikutnya langsung tampil agar daftar panjang tidak memperlambat frame awal.
  `RepaintBoundary` tetap dipakai pada pulau animasi.

Tidak ada animasi teks angka di Home; itu dihapus karena hanya dekorasi dan
menambah rebuild tanpa memberi makna.

Prinsip untuk animasi berikutnya:
- Animasi hanya properti murah: opacity, color, transform.
- Jangan animasi `width`, `height`, atau layout yang memicu relayout setiap
  frame.
- Bungkus pulau animasi dengan `RepaintBoundary`.
- Hormati `MediaQuery.disableAnimationsOf`.
- Jangan pasang blur/backdrop filter di Home/Review.

---

## 3. Protokol pengukuran setelah fitur selesai

Jalankan di **release** dan **profile**, bukan debug.

```bash
cd app
flutter build apk --release --split-per-abi
adb install -r build/app/outputs/flutter-apk/app-arm64-v8a-release.apk

# cold start (ulangi 5x, catat TotalTime)
adb shell am force-stop app.creamtask.app
adb shell am start -W -n app.creamtask.app/.MainActivity

# hot start
adb shell input keyevent KEYCODE_HOME
adb shell am start -W -n app.creamtask.app/.MainActivity
```

Untuk frame/jank:

```bash
flutter run --profile
# buka DevTools > Performance, rekam scroll Home + buka Review + toggle task
```

Catatan: `dumpsys gfxinfo` pernah melaporkan 0 frame karena Impeller/SurfaceView.
Gunakan DevTools/Perfetto, jangan hanya gfxinfo.

Target awal:
- Release cold start **< 2 detik** di perangkat uji.
- Hot start **< 500 ms**.
- Scroll Home/Review tanpa frame > 32 ms.
- Toggle task tidak memicu query subtask untuk semua kartu.
- Tidak ada penurunan waktu setelah animasi ditambahkan.

---

## 4. Prompt siap tempel untuk AI berikutnya

```text
Kamu melanjutkan CreamTask (Flutter, offline-first) di
"D:\Coding\MOBILE (Android)\aplikasi-CreamTask".

BACA DULU:
1. HANDOFF.md — status, konvensi, dan §12 roadmap fitur
2. PERFORMANCE.md — audit performa dan protokol pengukuran
3. README.md dan PROGRESS.md

URUTAN KERJA:
FASE A — selesaikan fitur roadmap §12 HANDOFF.md secara berurutan:
1. Smart reschedule overdue
2. Search & filter
3. Focus session per task (butuh migrasi Drift)
4. Quick add Android widget/share-sheet

FASE B — setelah fitur selesai, baru lakukan hardening performa
mengikuti PERFORMANCE.md:
- ukur baseline release/profile dulu, jangan menebak;
- perbaiki P1: N+1 stream subtask per TaskCard;
- perbaiki P1: statsProvider/todayStatProvider yang menonton watchAllTasks;
- ubah daftar Home menjadi lazy sliver;
- hilangkan Opacity whole-card untuk task selesai;
- pertahankan focal motion Weekly review (staggered bars + section reveal),
  bottom nav feedback, dan check animation; jangan menambah animasi dekoratif
  tersebar. Hormati Reduce Motion.

BATASAN KERAS:
- Jangan upgrade Firebase ke Blaze/Vertex/Agent Platform atau menambah biaya.
- Jangan mengembalikan XP/level/trophy.
- Jangan merusak Weekly review, streak, Pomodoro, notifikasi, atau export JSON.
- Jangan edit file *.g.dart; jalankan build_runner jika schema berubah.
- Setiap perubahan harus lulus:
  flutter analyze
  flutter test -j 1
  flutter build apk --debug
- Untuk klaim performa, tunjukkan angka release/profile sebelum dan sesudah.
- Jangan mengklaim animasi “smooth” tanpa melihat di HP.

Lingkungan: Flutter 3.50.1 di D:\flutter; GRADLE_USER_HOME=D:\gradle;
PUB_CACHE=D:\pub-cache; jalankan dari folder app/.
```

---

## 5. Status verifikasi

| Item | Status |
|---|---|
| `flutter analyze` | bersih |
| `flutter test -j 1` | 146 passed |
| Build debug | berhasil (2026-12-08) |
| Build release split | berhasil: arm64 **25,2 MB**, armv7 **23,4 MB**, x86_64 **26,5 MB** |
| Cold start release terbaru | 497–840 ms cold, 77–109 ms hot (arm64 release sebelumnya; build 2026-12-08 belum diukur ulang) |
| Animasi baru di HP | entrance review, bottom nav, check task terverifikasi; login/Home stagger/quick add/empty state belum dicek di HP pada sesi 2026-12-08 |
| Release startup icon | diperbaiki: `@drawable/ic_notification` dipertahankan via `res/raw/keep.xml`; `main.dart` tidak lagi crash jika init gagal |

Jangan menganggap item di atas selesai hanya karena dokumen ini ada.

## 5. Prompt animasi siap tempel

```text
Kamu melanjutkan CreamTask (Flutter, offline-first).
Tujuan: tambah animasi yang banyak namun tidak alay/berat.
Batasan keras:
- Hormati Reduce Motion (MediaQuery.disableAnimationsOf / AppDurations.resolve).
- Hanya properti murah: opacity, color, transform (translate/scale).
- Jangan animasi width/height/layout yang memicu relayout tiap frame.
- Bungkus pulau animasi dengan RepaintBoundary.
- Jangan blur/backdrop filter di Home/Review.
- Jangan animasi teks angka dekoratif.
- Satu focal moment per layar; feedback rutin singkat (<=120-200 ms).
- Ukur sebelum/klaim: flutter analyze, flutter test -j 1, build debug; untuk performa tunjukkan release/profile.
- Jangan klaim smooth tanpa uji di HP.

Area yang boleh dianimasikan (pilih 3-5 dulu):
- TaskCard check scale/fade (sudah ada, pertahankan).
- Bottom nav selection fade/scale.
- List item entrance stagger ringan (opacity+translateY, <=180ms).
- FAB/quick add scale-in.
- Empty state icon gentle fade.
- SnackBar slide-in (default Material).
- ProgressRing hanya di detail/ringkasan, bukan per kartu list.

Output: patch minimal + daftar animasi yang ditambah + cara verifikasi.
```
