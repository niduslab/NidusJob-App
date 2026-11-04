# Work Log

Newest on top. One entry per work session.

## 2026-11-04

- Build broke: merge `fb4d850` (main → feature/api/payment+v1-latest) mangled `feed/view/feed_view.dart` (unclosed `Positioned`, widget inside `TextSpan`, missing `profileLoaded`).
- Main side only reformatted that file → restored feature-parent version `9f887cf`. `flutter analyze` clean.
- Note: run `flutter` from `nidusjobapp/`; app uses `.env`, not `--dart-define-from-file`.
- Built `flutter build apk --release` (120 MB, ~11 min) for team testing. No `key.properties` → debug-signed, not Play-Store-ready.
- Rebuilt with `--split-per-abi` → `app-arm64-v8a-release.apk` 46.6 MB (send this one to team).
- Removed unused scratch: `demo/`, `docs/memode/`, `docs/context/` (unreferenced; recoverable from git).
- Added `Extrenal Assets/analysis_options.yaml` excluding the folder — `UI.dart` is reference-only, its 5,600 "errors" were just unresolved `package:flutter` imports.
- Full-app check: fixed 3 analyzer hints (`profile_view.dart` if-braces, `splash_view.dart` dialog context `mounted` guard) → `flutter analyze` clean.
- Removed `test/widget_test.dart` (stock counter template, always failed). `flutter test`: 5/5 pass.

- Took over app from previous developer.
- No code changes.
- Created `nidusjobapp/.env` (was missing).
- Installed JDK 17, set `flutter config --jdk-dir` (Java 25 broke Gradle 8.14).
- `flutter pub get`, `flutter analyze` clean, debug APK built, app runs on Pixel 7 emulator → Login screen.
- Wrote [setup/LocalSetup.md](setup/LocalSetup.md).
- Open: Google Sign-In SHA-1 registration, release keystore, test account — see LocalSetup §7.
- Confirmed dev loop: `flutter run -d emulator-5554` + `r` hot reload works.
- Noted tech debt: Gradle / AGP / Kotlin deprecation warnings (LocalSetup §5).
