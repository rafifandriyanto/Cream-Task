# 🗺️ CreamTask Development Roadmap

## Phase 1: Foundation, Auth & Profile
- [ ] Setup `pubspec.yaml` dengan semua dependencies (Drift, Riverpod, Firebase, dll).
- [ ] Setup Firebase Project (Auth, Firestore/AI) & unduh config (`google-services.json` / `GoogleService-Info.plist`).
- [ ] Implementasi `AuthRepository` & `AuthProvider` (Google Sign-In).
- [ ] Setup `GoRouter` dengan *Auth Guard* (jika belum login, redirect ke Login Screen).
- [ ] Buat `LoginScreen` (Tombol Google Sign-In).
- [ ] Buat `ProfileScreen` (Tampil nama, email, foto. Bisa edit nama dan ambil foto via `image_picker`).

## Phase 2: Database & Logic (Drift)
- [ ] Definisikan tabel Drift (`Tasks`, `Subtasks`, `Categories`, `UserStats`).
- [ ] Jalankan `build_runner`.
- [ ] Buat `TaskRepository` (CRUD ke Drift).
- [ ] Buat `StatsRepository` (Logika XP, Level, Streak).
- [ ] Implementasi `LocalAiParser` (fungsi regex deteksi tanggal/waktu).

## Phase 3: UI Implementation (Home & Task)
- [ ] Setup `AppTheme` (Colors & Fonts sesuai `DESIGN.md`, support Dark Mode).
- [ ] Buat `HomeScreen`: Header (Welcome, XP Badge), AI Search Bar, Horizontal Date Picker, List `TaskCard`.
- [ ] Buat `AddTaskScreen` (Bottom Sheet): Form input, AI Textarea, Date/Time Picker, Priority, Category.
- [ ] Buat `TaskDetailScreen`: Progress Ring besar, List Subtask (bisa dicentang), Tombol "Mark as Done" & "Edit Task".

## Phase 4: Notifications & Background Tasks
- [ ] Inisialisasi `flutter_local_notifications` & `timezone` di `main.dart`.
- [ ] Buat `NotificationService` (fungsi jadwal notif & custom sound).
- [ ] Implementasi `AlarmManager` presisi (Android) & `zonedSchedule` (iOS).
- [ ] Handle aksi tombol notifikasi (Mark Done & Snooze) via background callback.

## Phase 5: Gamification & Polish
- [ ] Implementasi logika penambahan XP ke database setiap tugas/subtask selesai.
- [ ] Buat `SuccessScreen` (Trophy, Streak, Stats) yang muncul saat semua tugas hari itu selesai.
- [ ] Buat `SettingsScreen` (Toggle Dark Mode, Notification Config, Snooze Settings).
- [ ] Final UI/UX testing di Emulator Android & Simulator iOS.