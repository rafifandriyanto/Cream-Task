# CreamTask — Project Rules & AI Guidelines

Every AI agent working in this repository MUST read `PROGRESS.md` first and follow all rules below without exception.

---

## 1. Design System & Visual Identity (Warm Cream Only)
- **Zero Glassmorphism:** Do NOT import `liquid_glass_widgets`, backdrop blur shaders, or translucent glass chrome. Use solid surfaces from `AppColors` / `context.palette` (`app/lib/core/theme/app_colors.dart`).
- **Semantic Tokens Only:** Never write `Colors.*`, `Icons.*`, or raw hex strings inside widgets. Use `context.palette.*`, `AppColors`, `AppSpacing`, `AppRadii`, `AppTypography`, and Material Symbols (`Symbols.*` from `package:material_symbols_icons/symbols.dart`).
- **Import Convention:** Always import Material components via `package:material_ui/material_ui.dart`.
- **Theme Shadows & Rounded Ink:** Never place `BoxShadow` inside a colored `Material` widget (it paints dark tint over fill colors); wrap outer `DecoratedBox` around `Material`. Always wrap `InkWell` rows inside a `Material(shape: RoundedRectangleBorder(...), clipBehavior: Clip.antiAlias)` so press ripples never leak sharp rectangular corners.
- **No Orphan / Clipped Pills:** Wrap dynamic `ListView` scales with breathing padding (`clipBehavior: Clip.none` + vertical margin >= scale delta) and lay out small sets (like 7 weekdays) evenly in `Row(Expanded(...))`.

## 2. Motion, 90Hz Performance & APK Size (`+0 KB` Rule)
- **No Heavy Animation Dependencies:** Never add `lottie`, `rive`, `flutter_animate`, or extra animation packages to `pubspec.yaml`. Build all motion with built-in Flutter primitives (`AnimationController`, `SpringSimulation`, `CustomPainter` + `PathMetric`, `Hero`, `AnimatedSize`, `AnimatedSwitcher`, `RepaintBoundary`).
- **90Hz / 120Hz Compositor Discipline:** Prefer GPU-only `Transform` and `Opacity` inside `RepaintBoundary`. Isolate scroll/pull feedback inside `ValueNotifier` + `ValueListenableBuilder` so scrolling never triggers screen rebuilds.
- **Accessibility & Reduced Motion:** Every animation MUST check `MediaQuery.disableAnimationsOf(context)` / `AppDurations.resolve(context, ...)` and pause infinite loops (`repeat`) when offscreen, paused, or disabled so widget tests (`pumpAndSettle()`) never hang.
- **Target APK Budget:** Release builds (`app-arm64-v8a-release.apk`) must stay lean (`~22.8 MB`, R8 minification & resource shrinking + `--tree-shake-icons`).

## 3. User-Friendliness, Copy & Discovery ("Hidden Gems")
- **Bilingual Copy:** Every user-facing string MUST be bilingual via `context.tr(english, indonesian)` (`AppLanguage`). Indonesian is default.
- **Clarity Over Cryptic UI:** Primary actions (`Start focus`, `Finish`, `Hold to stop`, `New task`) must clearly explain their consequence via labels or helper captions—never leave ambiguous icon-only actions or red error styling on idle safe controls.
- **Non-Blocking Progressive Discovery:** Use `app/lib/presentation/widgets/feature_discovery.dart`:
  1. `showWhatsNewSheet` (1x per `AppSettings.currentWhatsNewVersion`)
  2. `showProductTourOverlay` (`CoachMarkStep` spotlight cutout + arrow tooltip bubble, skippable anytime and replayable from Settings)
  3. `SpotlightHotspot` (pulsing dot until tried or Reduce Motion)
  4. `ContextualHintBanner` (1-line dismissible tip strip per feature screen, persisted via `dismissedHints`)
- **Test-Safety Rule for Auto-Popups:** Keep `autoDiscoveryEnabledProvider` defaulting to `false` (overridden to `true` only in `main.dart`) so widget tests remain deterministic unless explicitly testing discovery.

## 4. Architecture, Quality & Skills
- Follow `impeccable`, `ui-ux-pro-max`, `ponytail` (stdlib/native first, reuse existing helpers), and check `open-ui/` guides before inventing UI/motion patterns.
- Never edit generated `*.g.dart` files manually; run `build_runner` if changing Drift tables (`app/lib/data/database/tables.dart`).
- Avoid `O(N^2)` lookups in Riverpod providers (`_subtasksByTaskMapProvider` memoizes by task ID).
- Minimum Android touch target size: **48x48 dp** on all interactive controls.

## 5. Windows Build, Test & ADB Commands
Always set environment variables in every PowerShell session from `app/`:
```powershell
$env:GRADLE_USER_HOME='D:\gradle'
$env:PUB_CACHE='D:\pub-cache'
```
- **Static Analysis:** `& 'D:\flutter\bin\dart.bat' analyze lib test`
- **Tests (REQUIRED `-j 1` to avoid Windows OOM):** `& 'D:\flutter\bin\flutter.bat' test --no-pub -j 1`
- **Low-Memory Release APK:**
  1. `& 'D:\flutter\bin\flutter.bat' build apk --release --config-only --target-platform android-arm64`
  2. In `app/android`: `cmd /c 'gradlew.bat --stop'` then:
     `cmd /c 'gradlew.bat assembleRelease --no-daemon --max-workers=1 -x lintVitalAnalyzeRelease -x lintVitalReportRelease -x lintVitalRelease "-Pkotlin.compiler.execution.strategy=in-process" "-Dorg.gradle.jvmargs=-Xmx960m -XX:MaxMetaspaceSize=512m -XX:ReservedCodeCacheSize=128m -XX:+UseSerialGC" "-Ptarget-platform=android-arm64" "-Psplit-per-abi=true" "-Ptree-shake-icons=true" "-Psplit-debug-info=build/symbols" "-Pobfuscate=true"'`
- **ADB Device (`2cd6910d`):** `& 'D:\sdkandroidstudio\platform-tools\adb.exe' -s 2cd6910d install -r build\app\outputs\flutter-apk\app-arm64-v8a-release.apk`
