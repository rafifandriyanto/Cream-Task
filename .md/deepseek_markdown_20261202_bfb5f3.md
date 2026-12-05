# 🤖 AI Agent Rules & Guidelines (CreamTask)

## 1. Core Directives
- **Tech Stack Locked:** Flutter (Dart), Riverpod (State Management), Drift (Database), Firebase (Auth & AI). **DILARANG** menyarankan atau menggunakan alternatif (seperti Isar, Provider, atau GetX) tanpa izin eksplisit dari user.
- **Context First:** SELALU baca `PROGRESS.md` dan `ARCHITECTURE.md` sebelum menulis kode atau membuat file baru.
- **Step-by-Step:** Jangan buat 10 file sekaligus. Kerjakan satu fitur, verifikasi, lalu minta izin untuk lanjut ke fitur berikutnya.

## 2. Coding Standards (Flutter/Dart)
- **Linting:** Gunakan `flutter_lints`. Pastikan kode bebas dari *warning*.
- **Arsitektur:** Wajib mengikuti Clean Architecture (Pemisahan UI, Logic, dan Data/Repository).
- **Naming:** 
  - File/Folder: `snake_case` (contoh: `home_screen.dart`).
  - Class/Widget: `PascalCase` (contoh: `HomeScreen`, `TaskCard`).
  - Variabel/Fungsi: `camelCase` (contoh: `isLoading`, `fetchTasks()`).
- **UI/Widgets:** Pisahkan *Widget* besar menjadi *Widget* kecil yang *reusable* (di folder `presentation/widgets/`).
- **No Hardcoded Strings:** Gunakan *Constants* untuk teks atau lokalization.

## 3. Design & UI Rules
- **Colors:** DILARANG menggunakan warna acak (seperti `Colors.blue`). Gunakan `AppColors` dari `DESIGN.md`.
- **Typography:** Gunakan `GoogleFonts.redHatDisplay` dan `GoogleFonts.instrumentSans` sesuai `DESIGN.md`.
- **Icons:** Gunakan package `material_symbols_icons`. Jangan gunakan `Icons.` bawaan Flutter karena bentuknya berbeda dengan desain Stitch.

## 4. Database & Code Generation
- Menggunakan Drift. Setiap mengubah skema tabel, **WAJIB** menjalankan `dart run build_runner build --delete-conflicting-outputs`.
- Jangan pernah mengedit file `.g.dart` secara manual.

## 5. Error Handling
- Gunakan blok `try-catch` di setiap pemanggilan API (Gemini) atau database.
- Tampilkan pesan error yang ramah pengguna (Snackbar/Dialog) jika AI gagal memproses teks.