# Local Setup — Run NidusJob App on a New Machine

Verified working: 2026-10-14 (Windows 11, Pixel 7 emulator, debug build).

## 1. Tool versions (known good)

| Tool | Version | Note |
|---|---|---|
| Flutter | 3.47.6 stable | Dart 3.13.5 |
| JDK for Android build | **Temurin 17** | Java 25 (Android Studio's bundled JBR) **fails** with Gradle 8.14 |
| Gradle wrapper | 8.14 | `android/gradle/wrapper/gradle-wrapper.properties` |
| Android Gradle Plugin | 8.11.1 | `android/settings.gradle.kts` |
| Kotlin | 2.2.20 | |
| Android SDK | 37 (Platform 34 auto-installed on first build) | |

## 2. One-time machine setup

```powershell
# Install JDK 17
winget install --id EclipseAdoptium.Temurin.17.JDK -e

# Tell Flutter to use it (path may differ by patch version)
flutter config --jdk-dir="C:\Program Files\Eclipse Adoptium\jdk-17.0.20.101-hotspot"

flutter doctor        # should show: No issues found
```

Optional — only for Windows desktop build: enable **Developer Mode** (`start ms-settings:developers`). Needed for plugin symlinks. Not needed for Android.

## 3. `.env` file (required — app will not build without it)

`.env` is not in the repo copy we got. It is listed as an asset in `pubspec.yaml`, so the build fails if missing.
Create `nidusjobapp/.env`:

```env
API_BASE_URL=https://backend.nidusjob.com/api/v1
GOOGLE_WEB_CLIENT_ID=97087565057-04hd9aboga5uo56urqnisj7thf47se6g.apps.googleusercontent.com
```

| Key | Used in | Source |
|---|---|---|
| `API_BASE_URL` | `lib/src/const/endpoints.dart` | Same as web frontend `VITE_BACKEND_URL` |
| `GOOGLE_WEB_CLIENT_ID` | `lib/src/features/auth/service/google_auth_service.dart` | `docs/api/GoogleSignIn.md` (Web OAuth client ID) |

Note: `.env` is **not** in `.gitignore`. Values are not secret (public URL + public OAuth client ID), but never put real secrets here — it ships inside the APK.

## 4. Run

```powershell
cd nidusjobapp
flutter pub get
flutter emulators --launch Pixel_7
flutter run                 # pick the emulator; r = hot reload, R = hot restart
```

Build APK only:

```powershell
flutter build apk --debug   # output: build\app\outputs\flutter-apk\app-debug.apk
```

First Android build takes ~8 min (Gradle download + SDK platform). Later builds are fast.

## 5. Known issues / troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `Gradle build failed due to Java/Gradle incompatibility ... Java 25` | Flutter using Android Studio JBR (Java 25) | Step 2 — `flutter config --jdk-dir` to JDK 17 |
| `Unable to load asset: .env` / build asset error | `.env` missing | Step 3 |
| `Building with plugins requires symlink support` | Windows Developer Mode off | Enable it (only matters for Windows desktop target) |
| `Device emulator-5554 is offline` | Emulator hung | Kill `emulator`/`qemu-system-x86_64` processes, cold boot: `emulator -avd Pixel_7 -no-snapshot-load` |
| Google Sign-In `ApiException: 10` | This machine's debug SHA-1 not registered in Google Cloud | Add SHA-1 below to the Android OAuth client in Google Cloud Console (needs project owner access) |
| Log: `Impeller opt-out deprecated` | Old run used `--no-enable-impeller` | Warning only, ignore |
| Code change not visible in app | App was installed by `adb install` / not started by `flutter run`, or no reload | Start with `flutter run -d emulator-5554`, save file, press `r` (or `R` if state is stuck) |
| Real Xiaomi/Redmi phone: APK builds, then `Error: ADB exited with exit code 1` / `adb.exe: failed to install ... app-debug.apk` (manual `adb install` shows `abb_exec. Error: closed` / `no devices/emulators found`, or `INSTALL_FAILED_USER_RESTRICTED`) | MIUI/HyperOS blocks USB installs unless allowed, and the USB link drops mid-transfer (seen 2026-11-15 on Redmi 13C `23106RN0DA`) | Developer options → turn on **Install via USB** + **USB debugging (Security settings)** (needs SIM + Mi account). Keep phone unlocked, tap **Install** on the pop-up. USB mode = File transfer; use a data cable straight into the PC (no hub). If still failing, uninstall the old app from the phone. If `adb devices` shows `offline` or `adb shell` hangs: unplug, Developer options → **Revoke USB debugging authorisations**, USB debugging off → on, replug, accept "Allow USB debugging?" with **Always allow** (or use Wireless debugging). `adb` is not on PATH: `%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe` |
| `flutter run` warns Gradle 8.14 / AGP 8.11.1 / Kotlin 2.2.20 support "will soon be dropped" | Android build tooling older than Flutter 3.47 wants | Safe to ignore for now. **Tech debt:** upgrade to Gradle ≥9.1, AGP ≥9.0.1, Kotlin ≥2.3.20 as a separate tested task. Tried 2026-11-08 (9.3.1 / 9.1.0 / 2.4.0): fails until `file_picker`, `share_plus`, `device_info_plus`, `package_info_plus`, `flutter_web_auth_2` get major upgrades (SDK 36 / built-in Kotlin) |

Debug keystore SHA-1 (this machine, `%USERPROFILE%\.android\debug.keystore`):
`D0:56:93:A2:65:A4:CB:81:01:33:0A:94:FF:7D:42:31:BE:D8:AB:E2`

## 6. Status checks

- `flutter analyze` → 1 info (`use_null_aware_elements` in `job_repository.dart:89`), no errors.
- App launches to Login screen against production backend.

## 7. Open questions for handover

- [ ] Is there a staging/local backend, or do we always hit production?
- [ ] Who owns the Google Cloud project (for SHA-1 registration)?
- [x] Release keystore location + passwords → see §8 (new upload key created 2026-11-08; old developer's key was never handed over).
- [ ] Test account credentials?

## 8. Release signing (Play Store builds)

Play uses **Play App Signing**: Google holds the app signing key (SHA-1 `83:6A:…:35:09`); we only hold the **upload key**, which signs the AAB we upload.

| Item | Value |
|---|---|
| Keystore | `D:\2026\NidusLab\Nidus Job\keys\nidusjob-upload.jks` (outside the repo); backup in company storage |
| Type / alias | PKCS12, RSA 2048, alias `upload`, valid to 2054 |
| Upload SHA-1 | `96:D3:88:D7:57:7C:24:22:0A:D9:51:41:8C:B2:4B:3D:FC:05:39:81` |
| Password | Only in `nidusjobapp/android/key.properties` (git-ignored) + company password manager. Never commit or paste it. |

`nidusjobapp/android/key.properties` (git-ignored; store and key password are the same for PKCS12):

```properties
storePassword=<password>
keyPassword=<password>
keyAlias=upload
storeFile=D:/2026/NidusLab/Nidus Job/keys/nidusjob-upload.jks
```

If `key.properties` is missing, `build.gradle.kts` silently signs release builds with the **debug** key, and Play will reject that AAB.

Build + check:

```powershell
cd nidusjobapp
flutter build appbundle --release   # bump version in pubspec.yaml first: versionCode must be > last uploaded
keytool -printcert -jarfile build\app\outputs\bundle\release\app-release.aab   # SHA1 must be 96:D3:…:39:81
```

New PC: copy the `.jks` from backup and create `key.properties` as above. Lost key: Play Console → Test and release → App integrity → App signing → *Request upload key reset*.
