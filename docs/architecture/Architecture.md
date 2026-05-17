# Architecture

## Layer Diagram

```
┌─────────────────────────────────────┐
│              View Layer             │
│  ConsumerStatefulWidget / Consumer  │
│  – reads authProvider               │
│  – calls notifier methods           │
│  – navigates via GoRouter           │
└──────────────┬──────────────────────┘
               │ ref.read / ref.watch
┌──────────────▼──────────────────────┐
│           Provider Layer            │
│  AsyncNotifier<T>                   │
│  – wraps repository calls           │
│  – exposes String? (null = success) │
│  – holds and caches state           │
└──────────────┬──────────────────────┘
               │ direct call
┌──────────────▼──────────────────────┐
│         Repository Layer            │
│  Plain Dart class                   │
│  – takes Dio (injected)             │
│  – returns FutureEither<T>          │
│  – owns error extraction logic      │
└──────────────┬──────────────────────┘
               │ HTTP via Dio
┌──────────────▼──────────────────────┐
│       Backend REST API              │
│  https://backend.nidusjob.com/api/v1│
│  Django + JWT (cookie-based)        │
└─────────────────────────────────────┘
```

---

## Dependency Injection

Dio and PersistCookieJar are created **once** in `main()` (async init required) and injected as `ProviderScope` overrides:

```
main()
  ├── await getApplicationDocumentsDirectory()
  ├── new PersistCookieJar(FileStorage(...))
  ├── new Dio(BaseOptions(...))
  │     └── .interceptors.add(CookieManager(cookieJar))
  └── ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(dio),
          cookieJarProvider.overrideWithValue(cookieJar),
        ],
        child: Applications()
      )
```

Providers that need Dio or the cookie jar read from `dioProvider` / `cookieJarProvider`.

---

## Authentication Flow

### Login
```
LoginView
  └─ authProvider.notifier.login(email, password)
       └─ AuthRepository.login()
            └─ POST /auth/login/
                 └─ 200: Set-Cookie nidus_access + nidus_refresh
                          └─ CookieManager stores cookies automatically
                             UserModel parsed from response body
                             SharedPreferences caches user JSON
       └─ authProvider state = AsyncData(UserModel)
            └─ _RouterNotifier detects change → GoRouter.redirect()
                 └─ Redirects to FeedView (/)
```

### Session Restore (App Restart)
```
main() starts
  └─ PersistCookieJar loads cookies from disk (automatically)
  └─ authProvider.build()
       └─ SharedPreferences.getString('cached_user')
            └─ found → AsyncData(UserModel) → router → FeedView
            └─ not found → AsyncData(null) → router → LoginView
```

### Logout
```
LogoutButton pressed
  └─ authProvider.notifier.logout()
       └─ AuthRepository.logout()
            └─ reads nidus_refresh from cookie jar
               POST /auth/logout/ {refresh: token}
               cookieJar.deleteAll()
       └─ SharedPreferences.remove('cached_user')
       └─ authProvider state = AsyncData(null)
            └─ _RouterNotifier → GoRouter.redirect() → LoginView
```

### Forgot Password (3-step flow)
```
ForgotPasswordView  →  POST /auth/forgot-password/
                             └─ OTP emailed to user
OtpView (purpose=password_reset)  →  POST /auth/verify-otp/
                                          └─ returns reset_token
ResetPasswordView  →  POST /auth/update-password/ {email, reset_token, new_password, ...}
                            └─ success → navigate to LoginView
```

---

## Router & Navigation Guard

```
routerProvider (Provider<GoRouter>)
  └─ _RouterNotifier extends ChangeNotifier
       └─ ref.listen(authProvider) → notifyListeners()
       └─ redirect() called on every navigation event:
            isLoading? → return null (wait)
            not logged in + not on auth page → /login
            logged in + on auth page → /
            otherwise → null (allow)
```

**Auth routes** (no login required):
- `/login`
- `/signup`
- `/otp`
- `/forgot-password`
- `/reset-password`

All other routes require a logged-in session.

---

## Error Handling Chain

```
Dio throws DioException
  └─ AuthRepository._extractMessage() → human-readable String
     AuthRepository._extractCode()    → machine code (e.g. 'EMAIL_NOT_VERIFIED')
  └─ left(Failure(message, code?))

FutureEither<T> returned to provider
  └─ result.fold(
       (failure) → return failure.message (String)
       (data)    → update state, return null
     )

String? returned to view
  └─ null   → success (state updated, router may redirect)
     String → ScaffoldMessenger.showSnackBar(...)
```

---

## State Types

| State | AsyncValue | Meaning |
|---|---|---|
| App just started | `AsyncLoading()` | `build()` running, loading cached user |
| Logged in | `AsyncData(UserModel)` | Active session |
| Logged out | `AsyncData(null)` | No session |
| Auth error | `AsyncError(e, st)` | Treated as logged out by router |

---

## Cookie Security Model

| Property | Value | Meaning |
|---|---|---|
| `HttpOnly` | true | Browser JS can't read; mobile Dio reads via cookie jar |
| `Secure` | true | HTTPS only |
| `SameSite` | Lax | Sent on top-level navigation, safe from CSRF |
| `Domain` | `.nidusjob.com` | Applies to all subdomains |
| Access token TTL | 24 hours | `nidus_access` |
| Refresh token TTL | 7 days | `nidus_refresh` |

On mobile, `PersistCookieJar` stores cookies in the app's private document directory — not accessible by other apps.
