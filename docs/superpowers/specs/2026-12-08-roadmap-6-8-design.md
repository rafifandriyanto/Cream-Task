# Design — Roadmap #6–#8 (Countdown, Focus stats, Recurring advanced)

Tanggal: 2026-12-08
Status: menunggu persetujuan manusia

## Tujuan

Menuntaskan tiga item roadmap terakhir tanpa mengubah batasan proyek:
offline-first, Spark/no-cost, tanpa XP/level, Pomodoro global tetap, dan
snapshot widget/Export JSON yang sudah ada tetap kompatibel.

## Keputusan yang sudah diambil

- #6 dan #7 dibuat sebagai **widget home screen Android native**, mengikuti
  pola `TaskWidgetProvider` yang sudah ada. Bukan kartu in-app.
- Urutan kerja: #7 (paling kecil) → #6 → #8 (perlu migrasi database).
- Release APK dan push GitHub baru dilakukan setelah manusia menyatakan
  hasilnya bagus.

---

## #7 Focus stats widget

**Perilaku**
- Widget launcher baru `FocusWidgetProvider` menampilkan dua angka:
  `Fokus hari ini` dan `Fokus minggu ini`, dalam menit (mis. `50 mnt`).
- Sumber data: `HomeWidgetService` menulis snapshot ringkas ke
  `SharedPreferences` (`flutter.creamtask.widget_focus`) berisi
  `todayMinutes`, `weekMinutes`, dan `updatedAt`.
- Snapshot dihitung dari `focusSessionsProvider` dan ditulis ulang setiap ada
  sesi baru; widget di-refresh lewat channel `creamtask/widget` yang sudah ada.
- Tap widget membuka aplikasi. Empty state: `Belum ada sesi fokus`.
- Light/dark mengikuti resource warna widget yang ada.

**Yang tidak berubah**
- Tidak menyentuh logika timer Pomodoro, hanya membaca `focus_sessions`.
- Tidak menambah dependency.

**Test**
- Unit test encoder snapshot fokus (hitung hari ini vs minggu, batas Senin,
  sesi lintas tengah malam dihitung ke hari mulai).
- Widget test tidak memungkinkan untuk RemoteViews; verifikasi build + APK.

---

## #6 Countdown widget

**Perilaku**
- Widget launcher baru `CountdownWidgetProvider` menampilkan deadline
  terdekat dari task yang belum selesai:
  - judul task,
  - tanggal/jam deadline,
  - hitung mundur (`2h 15m`, `3d 4h`, atau `Jatuh tempo`).
- Sumber data memakai snapshot task yang sudah ada
  (`flutter.creamtask.widget_tasks`) tanpa mengubah format JSON-nya. Task
  terdekat dipilih dari `due` terkecil yang masih `done = false` dan belum
  lewat.
- Bila tidak ada deadline dalam jendela snapshot 30 hari: empty state
  `Tidak ada deadline`.
- Widget di-refresh setiap 30 menit (batas minimum Android) dan setiap task
  berubah. Tap membuka aplikasi.
- Countdown hanya sampai resolusi jam/menit; tidak memakai alarm/timer baru.

**Yang tidak berubah**
- Format snapshot widget dan perilaku widget `Today` tidak diubah.
- Tidak ada konfigurasi per-widget pada iterasi ini; deadline "penting"
  diartikan sebagai deadline terdekat yang belum selesai.

**Test**
- Helper Dart murni untuk memilih deadline terdekat + format countdown,
  diuji unit.
- Build debug memastikan receiver/layout/resource terbentuk.

---

## #8 Recurring advanced

**Perilaku**
- Dua pola baru di samping `none`, `daily`, dan `weekly` yang sudah ada:
  - **Hari tertentu**: pilih beberapa hari (Sen–Min), mis. Selasa & Kamis.
  - **Bulanan**: tanggal 1–31 setiap bulan.
- UI Add/Edit Task: pilihan recurrence menampilkan chip hari (multi-select)
  saat mode "Hari tertentu", dan pemilih tanggal saat mode "Bulanan".
  Teks ringkasan mengikuti bahasa aktif (ID/EN).
- Task yang selesai tetap membuat occurrence berikutnya dengan waktu yang
  sama, label, prioritas, kategori, reminder, dan subtask baru.
- Bulan tanpa tanggal tersebut (mis. 31 Februari) memakai hari terakhir bulan.
- AI parser tetap memakai tiga nilai lama; pola advanced diatur manual.

**Perubahan data**
- Migrasi Drift **v5**: tambah kolom
  `recurrenceDays` INTEGER default 0 (bitmask Sen=1 … Min=64) dan
  `recurrenceMonthDay` INTEGER default 0.
- `RecurrenceRule` mendapat nilai `weeklyDays(3)` dan `monthly(4)`, plus
  perhitungan `nextAfter` yang sadar hari/bulan.
- `TaskRepository` menyimpan dan menyalin dua kolom baru.
- `*.g.dart` diregenerasi dengan `build_runner`; tidak diedit manual.

**Yang tidak berubah**
- Export JSON dan snapshot widget tetap format lama. Konsekuensi: detail
  hari/bulanan tidak ikut terekspor; ini dicatat sebagai keterbatasan.
- Notifikasi, Weekly review, dan Pomodoro tidak diubah perilakunya.

**Test**
- Unit test `nextAfter` untuk Selasa/Kamis, bulanan tanggal 5, dan akhir bulan.
- Repository test: clone occurrence mempertahankan hari/bulanan.
- Widget test Add Task: memilih dua hari dan menyimpan; mode bulanan.
- Migrasi diuji lewat test database yang sudah ada (schema versi baru).

---

## Risiko

- Native widget butuh rebuild Gradle; ukuran APK naik sedikit. Diverifikasi
  lewat build debug.
- Migrasi v5 harus aman untuk data lama; semua kolom baru punya default 0.
- Countdown beresolusi 30 menit karena batas `updatePeriodMillis`; teks
  menit bisa tertinggal sampai refresh berikutnya. Diterima untuk widget.
