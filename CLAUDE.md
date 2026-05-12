# NidusJob Mobile — Claude Code Context

## Project
Flutter mobile app for a job marketplace platform. Job seekers and employers both use the app. Backend is a Django REST Framework API at `https://backend.nidusjob.com/api/v1`.

## Package Name
`nidusjob_mobile`

## Flutter App Directory
`nidusjobapp/` — all Flutter work happens inside here. Run all `flutter` commands from this directory.

## Key Commands
```bash
cd nidusjobapp

flutter run                   # run on connected device/emulator
flutter analyze               # static analysis
flutter pub get               # install dependencies after pubspec changes
flutter pub run build_runner build --delete-conflicting-outputs  # Riverpod codegen
```

## Tech Stack
| Concern | Package |
|---|---|
| State management | `flutter_riverpod ^3.1.0` (manual `Provider`/`AsyncNotifier`, no codegen yet) |
| Navigation | `go_router` — single router, auth redirect guard in `router.dart` |
| HTTP client | `dio` — configured in `main()`, injected via `dioProvider` |
| Cookie auth | `cookie_jar` + `dio_cookie_manager` + `path_provider` |
| Session persistence | `shared_preferences` |
| Error type | `fpdart` — `Either<Failure, T>` pattern, aliased as `FutureEither<T>` |

## Folder Structure (inside `lib/src/`)

```
src/
├── app.dart                      MaterialApp.router — uses routerProvider
├── const/
│   └── endpoints.dart            Endpoints.baseUrl
├── model/
│   └── failure.dart              Failure(message, code?, stackTrace?)
├── network/
│   ├── dio_provider.dart         dioProvider + cookieJarProvider (overridden in main)
│   ├── network.dart              Generic skeleton — unimplemented, leave for now
│   └── types.dart                FutureEither<T> typedef
├── features/
│   └── <feature>/
│       ├── model/                Data classes with fromJson/toJson
│       ├── repository/
│       │   ├── endpoints.dart    URL constants for this feature
│       │   └── <name>_repository.dart  Raw Dio calls → FutureEither<T>
│       ├── provider/
│       │   └── <name>_provider.dart   AsyncNotifier wrapping the repository
│       └── view/
│           └── <name>_view.dart  ConsumerStatefulWidget screens
└── utils/
    └── router.dart               GoRouter provider + _RouterNotifier (auth redirect)
```

## Established Patterns

### Feature structure
Every feature has four layers: `model → repository → provider → view`. See `features/auth/` as the reference implementation.

### Auth state
`authProvider` is an `AsyncNotifierProvider<AuthNotifier, UserModel?>`.
- `null` value = logged out
- `UserModel` value = logged in
- Router auto-redirects based on this state

### Riverpod usage
- Use `ConsumerStatefulWidget` for screens (not `StatefulWidget`)
- Use `ConsumerWidget` for stateless screens that read providers
- Prefer `ref.watch` in `build()` for reactive UI
- Prefer `ref.read(provider.notifier)` in callbacks for actions

### HTTP calls
Repositories take `Dio` directly. Cookies are sent automatically — no manual auth headers needed for most endpoints. For `Authorization: Bearer` endpoints, read the access token from `cookieJarProvider`.

### Navigation
Use `context.go(path)` to replace stack, `context.push(path)` to push onto stack. Pass data with `extra:` parameter; define typed arg classes alongside the view.

### Error handling
Repository methods return `FutureEither<T>`. Provider methods unwrap this and return `String?` (null = success, string = error message). Views show errors in a `SnackBar`.

## UI Reference File
All app UI designs are in `NidusJob-App\Extrenal Assets\UI.dart`. This is a large file containing the complete UI of the app. When implementing or updating any screen, take the relevant UI from this file and incorporate it into the appropriate view file — do not invent layouts from scratch.

## Important Notes
- `tempmain.dart` is a design prototype — DO NOT modify or reference it
- `lib/src/utils/auth_router.dart` is superseded by `router.dart` — ignore it
- All auth endpoint URLs have trailing slashes (required by Django)
- Tokens are HTTP-only cookies managed by Dio automatically; they persist across restarts via `PersistCookieJar` stored in the app's documents directory

## Current State
- Auth system fully implemented: register, OTP verify, login, logout, forgot password, reset password, change password
- Feed screen is a placeholder — needs real content
- `NetworkRepository` in `network.dart` is an unimplemented skeleton — leave it
- No tests written yet
