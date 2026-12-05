# 🏗️ Architecture & Tech Stack - CreamTask

## 1. Tech Stack & Dependencies
- **Framework:** Flutter (Stable 3.x)
- **State Management:** `flutter_riverpod` (Standard, tanpa codegen agar build cepat).
- **Routing:** `go_router` (untuk navigasi dan Auth Guard).
- **Database:** `drift` + `sqlite3_flutter_libs` (SQLite lokal).
- **Authentication:** `firebase_auth`, `google_sign_in`.
- **AI:** `firebase_ai` (Gemini API) + `regex` (untuk parser offline).
- **Notifications:** `flutter_local_notifications`, `timezone` (untuk penjadwalan presisi).
- **Media:** `image_picker` (untuk foto profil).
- **Icons:** `material_symbols_icons`.

## 2. Folder Structure (Clean Architecture)
```text
lib/
├── core/
│   ├── theme/
│   │   ├── app_colors.dart      # Definisi warna dari DESIGN.md
│   │   ├── app_typography.dart  # Font Red Hat & Instrument Sans
│   │   └── app_theme.dart       # ThemeData Light & Dark
│   ├── router/
│   │   └── app_router.dart      # GoRouter setup (Auth Guard)
│   ├── utils/
│   │   ├── date_formatter.dart  # Helper format tanggal
│   │   └── local_ai_parser.dart # Fallback regex parser
│   └── services/
│       ├── notification_service.dart # Inisialisasi & jadwal notif
│       └── firebase_service.dart     # Wrapper Auth & AI
├── data/
│   ├── database/
│   │   ├── app_database.dart    # Drift Connection
│   │   ├── tables.dart          # Definisi tabel Tasks, Subtasks, dll
│   │   └── daos/                # Data Access Objects (Query)
│   ├── models/
│   │   └── ...                  # Model data (jika ada yang tidak di-generate Drift)
│   └── repositories/
│       ├── auth_repository.dart # Implementasi Firebase Auth
│       ├── task_repository.dart # Implementasi CRUD ke Drift
│       └── stats_repository.dart# Implementasi Gamifikasi (XP, Streak)
├── domain/
│   └── entities/                # (Opsional) Core business objects
├── presentation/
│   ├── providers/
│   │   ├── auth_provider.dart   # State login/logout user
│   │   ├── task_provider.dart   # Stream list tugas dari Drift
│   │   └── theme_provider.dart  # State Dark/Light mode
│   ├── screens/
│   │   ├── auth/
│   │   │   ├── login_screen.dart
│   │   │   └── profile_screen.dart
│   │   ├── home/
│   │   │   ├── home_screen.dart
│   │   │   └── add_task_screen.dart
│   │   ├── task/
│   │   │   └── task_detail_screen.dart
│   │   ├── settings/
│   │   │   └── settings_screen.dart
│   │   └── success_screen.dart
│   └── widgets/
│       ├── task_card.dart
│       ├── xp_badge.dart
│       └── progress_ring.dart   # CustomPainter untuk ring
└── main.dart