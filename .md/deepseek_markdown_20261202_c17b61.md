# 📱 Product Requirements Document (PRD) - CreamTask

## 1. Product Overview
**CreamTask** adalah aplikasi *To-Do List* premium berbasis Flutter (Cross-Platform Android & iOS) dengan desain antarmuka "Warm Cream & Orange". Aplikasi ini mengintegrasikan AI untuk input bahasa alami, notifikasi pengingat presisi (Heads-up), dan sistem gamifikasi (XP, Level, Streak) untuk meningkatkan produktivitas pengguna.

**Tujuan Utama:** Menyediakan aplikasi manajemen tugas yang *offline-first*, estetik, dan cerdas, dengan pengalaman pengguna yang mulus di Android dan iOS.

---

## 2. Core Features & User Stories (MVP)

### A. Authentication & Profile Management
- **Google Sign-In:** Pengguna dapat login menggunakan akun Google. Sesi harus persisten (tetap login saat aplikasi ditutup).
- **Profile CRUD:** 
  - Pengguna dapat melihat profil (Nama, Email, Foto).
  - Pengguna dapat mengubah nama tampilan.
  - Pengguna dapat mengunggah/mengubah foto profil dari galeri perangkat (`image_picker`).
  - Foto profil disimpan secara lokal (dan disinkronkan ke Firebase Storage jika memungkinkan).

### B. Task Management
- **CRUD Tugas:** Tambah, Lihat, Edit, Hapus tugas.
- **Prioritas:** High (Merah `#C92A1D`), Medium (Oranye `#FFC107`), Low (Hijau `#4CAF50`). Ditandai dengan *vertical line* berwarna di sisi kiri kartu.
- **Kategori (Tags):** Label visual (`#Design`, `#Meeting`, `#Product`) dengan *background* pastel.
- **Subtask (Checklist):** Memecah tugas menjadi langkah kecil. Progress ring (0-100%) dihitung otomatis (`subtask_selesai / total_subtask`).
- **Tugas Berulang:** Opsi "Daily", "Weekly", atau "None".

### C. AI Integration
- **AI Magic Input:** Kolom input bahasa alami (contoh: *"Meeting besok jam 3 sore #Meeting"*).
- **Gemini API:** Mengekstrak teks menjadi data terstruktur (Judul, Tanggal, Waktu, Kategori).
- **Offline Fallback:** Jika tidak ada internet/Firebase gagal, gunakan *Local Regex Parser* untuk mendeteksi kata kunci waktu sederhana (misal: "besok", "jam 3").

### D. Notifications & Reminders
- **Pengingat Presisi:** Opsi "5 min before", "10 min before", atau "At time of task".
- **Heads-Up Notification:** Notifikasi melayang dengan tombol aksi **"Mark Done"** dan **"Snooze"**.
- **Custom Sound:** Pengguna dapat mengganti suara notifikasi via *Settings*.
- **Snooze:** Menunda alarm (default 5, 10, 15, 30 menit) langsung dari notifikasi tanpa membuka aplikasi.

### E. Gamification
- **XP System:** +10 XP untuk tugas biasa, +20 XP untuk High Priority, +5 XP untuk menyelesaikan subtask.
- **Level:** Setiap kelipatan 500 XP, pengguna naik level (Lv. 1, Lv. 2, dst).
- **XP Indicator:** Badge di Home Screen yang menunjukkan Level dan Progress XP (contoh: Lv. 3 | 150/500 XP).
- **Streak:** Menghitung hari berturut-turut menyelesaikan tugas.
- **Success Screen:** Muncul saat tugas terakhir hari itu diselesaikan (Trophy illustration).

---

## 3. Platform Specifics (Cross-Platform Constraints)

### iOS
- **Custom Sound:** Maksimal 30 detik, format `.aiff`, `.wav`, atau `.caf`.
- **Notifications:** Tidak ada *Exact Alarms*. Gunakan `zonedSchedule`. Sistem iOS dapat menunda notifikasi jika perangkat dalam mode hemat daya.
- **Permissions:** Wajib meminta `UNUserNotificationCenter` saat pertama kali dibuka.

### Android
- **Notifications:** Gunakan `AlarmManager` presisi via `flutter_local_notifications` dengan mode `exactAllowWhileIdle`.
- **Permissions:** Wajib meminta `POST_NOTIFICATIONS` (Android 13+) dan `SCHEDULE_EXACT_ALARM` (Android 12+).
- **Reboot:** Alarm harus dijadwal ulang otomatis setelah HP menyala (Boot Receiver).

---

## 4. Non-Functional Requirements
- **Offline-First:** Semua fitur CRUD, checklist, dan penjadwalan harus berfungsi 100% tanpa internet. Database lokal (Drift) adalah *Single Source of Truth*.
- **Performance:** Transisi layar mulus (60fps). Database lokal merespons < 100ms.
- **Design System:** Konsisten menggunakan warna, font, dan ikon (Material Symbols) yang didefinisikan di `DESIGN.md`.