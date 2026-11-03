# Work Log

Newest on top. One entry per work session.

- Took over app from previous developer.
- No code changes.
- Created `nidusjobapp/.env` (was missing).
- Installed JDK 17, set `flutter config --jdk-dir` (Java 25 broke Gradle 8.14).
- `flutter pub get`, `flutter analyze` clean, debug APK built, app runs on Pixel 7 emulator → Login screen.
- Wrote [setup/LocalSetup.md](setup/LocalSetup.md).
- Open: Google Sign-In SHA-1 registration, release keystore, test account — see LocalSetup §7.
- Confirmed dev loop: `flutter run -d emulator-5554` + `r` hot reload works.
- Noted tech debt: Gradle / AGP / Kotlin deprecation warnings (LocalSetup §5).
