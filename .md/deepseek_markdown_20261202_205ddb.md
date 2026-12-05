# 📝 Development Progress Log (CreamTask)

## 📍 Current Status
- **Phase:** 1 (Foundation & Auth)
- **Last Active File:** `pubspec.yaml`
- **Overall Progress:** 5%

## ✅ Completed Tasks
- [x] Installed Flutter SDK (v3.50.1) to `D:\flutter`.
- [x] Created initial project folder `aplikasi-CreamTask`.
- [x] Created all documentation files (PRD, AGENTS, ARCHITECTURE, SCHEMA, DESIGN, TASKS, PROGRESS).

## 🚧 In Progress
- [ ] Setting up Firebase project & downloading config files.
- [ ] Writing `pubspec.yaml` dependencies.

## 🐛 Known Bugs / Blockers
- Flutter SDK download cancelled previously, need to verify installation via terminal.
- Android SDK is not yet installed in Android Studio.

## 🧠 Technical Decisions Log
- **Database:** Chose Drift over Isar because Isar is unmaintained and fails on newer Dart versions.
- **State:** Riverpod without codegen to keep build times fast and reduce boilerplate.
- **UI Merging:** Merged `home_dashboard` and `to_do_list_home` into a single Home screen. Milestones are derived from category progress.
- **AI:** Implemented local regex parser fallback for offline support so the app doesn't crash without internet.
- **Auth:** Added Google Sign-In and Profile Management as requested.