# Authentication Use Guide — NidusJob

A developer reference for using the auth system in new features.

---

## Architecture Overview

```
main.dart
  └─ Initializes Dio + PersistCookieJar → injects via ProviderScope overrides

lib/src/
├── network/
│   ├── dio_provider.dart          Provider<Dio> + Provider<PersistCookieJar>
│   └── types.dart                 FutureEither<T> = Future<Either<Failure, T>>
├── model/
│   └── failure.dart               Failure(message, code?, stackTrace?)
├── features/
│   └── auth/
│       ├── model/
│       │   └── user_model.dart    UserModel — mirrors API user object
│       ├── repository/
│       │   ├── endpoints.dart     AuthEndpoints — all URL constants
│       │   └── auth_repository.dart  Raw API calls via Dio
│       ├── provider/
│       │   └── auth_provider.dart AuthNotifier + authProvider
│       └── view/
│           ├── login_view.dart
│           ├── signup_view.dart
│           ├── otp_view.dart
│           ├── forgot_password_view.dart
│           └── reset_password_view.dart
└── utils/
    └── router.dart                Single GoRouter with auth redirect guard
```

---

## Reading Auth State

Use `authProvider` anywhere in your widget tree with `ConsumerWidget` or `ConsumerStatefulWidget`:

```dart
class MyWidget extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the async auth state
    final authState = ref.watch(authProvider);

    // Pattern match:
    return authState.when(
      loading: () => const CircularProgressIndicator(),
      error: (e, _) => Text('Error: $e'),
      data: (user) {
        if (user == null) return const Text('Logged out');
        return Text('Hello, ${user.name}');
      },
    );
  }
}
```

**Get the user synchronously (returns null if not logged in or loading):**
```dart
final user = ref.watch(authProvider).whenOrNull(data: (u) => u);
```

**Check if logged in:**
```dart
final isLoggedIn = ref.watch(authProvider).whenOrNull(data: (u) => u) != null;
```

---

## Calling Auth Actions

All `AuthNotifier` methods return `null` on success or an error message string on failure.

### Login
```dart
final result = await ref.read(authProvider.notifier).login(
  email: email,
  password: password,
);
// result.error == null → success (router redirect fires automatically)
// result.code == 'EMAIL_NOT_VERIFIED' → navigate user to OTP screen
// result.error != null → show error message
```

### Register
```dart
final error = await ref.read(authProvider.notifier).register(
  email: email,
  password: password,
  passwordConfirm: confirmPassword,
  userType: 'job_seeker', // or 'employer'
  fullName: 'Jane Doe',   // required for job_seeker
  // companyName: 'Acme', // required for employer
  // phoneNumber: '+8801234567890', // optional
);
if (error == null) {
  // success → navigate to OTP screen
}
```

### Logout
```dart
await ref.read(authProvider.notifier).logout();
// Cookies cleared, user state set to null, router redirects to login
```

### Verify OTP
```dart
final result = await ref.read(authProvider.notifier).verifyOtp(
  email: email,
  otp: otp,
  purpose: 'registration', // or 'password_reset'
);
// result.error == null && result.data != null → success
// For password_reset, extract reset_token from result.data
```

### Forgot Password
```dart
final error = await ref.read(authProvider.notifier).forgotPassword(
  email: email,
);
// null → OTP sent, navigate to OTP screen
```

### Reset Password (after OTP verification)
```dart
final error = await ref.read(authProvider.notifier).resetPassword(
  email: email,
  resetToken: resetToken, // from OTP verify response
  newPassword: newPassword,
  newPasswordConfirm: confirmPassword,
);
```

### Change Password (while logged in)
```dart
final error = await ref.read(authProvider.notifier).changePassword(
  oldPassword: currentPassword,
  newPassword: newPassword,
  newPasswordConfirm: confirmPassword,
);
```

---

## Navigating to Auth Screens

All screens are registered in `routerProvider` and use GoRouter:

```dart
// From anywhere with BuildContext:
context.push(OtpView.routePath, extra: OtpArgs(
  email: 'user@example.com',
  purpose: 'registration', // or 'password_reset'
));

context.push(ResetPasswordView.routePath, extra: ResetPasswordArgs(
  email: 'user@example.com',
  resetToken: 'token-from-api',
));

context.go(LoginView.routePath);   // replace stack
context.push(ForgotPasswordView.routePath);
```

---

## Adding a New Protected Route

1. Create your new screen widget
2. Add a `static const routePath = '/your-path'` to it
3. Register it in `lib/src/utils/router.dart`:

```dart
GoRoute(
  path: YourScreen.routePath,
  builder: (ctx, _) => const YourScreen(),
),
```

4. The redirect guard in `_RouterNotifier.redirect()` automatically protects all non-auth routes. No extra code needed — any route not in `_authRoutes` requires the user to be logged in.

---

## UserModel Reference

```dart
user.id              // int — internal user ID
user.slug            // String — URL-safe identifier
user.email           // String
user.userType        // 'employer' | 'job_seeker'
user.isEmployer      // bool shorthand
user.isJobSeeker     // bool shorthand
user.name            // String — companyName for employer, fullName for job seeker
user.displayName     // String — server-provided display name
user.fullName        // String? — job seeker only
user.companyName     // String? — employer only
user.phoneNumber     // String?
user.isEmailVerified // bool
user.isActive        // bool
```

---

## Cookie & Token Management

Tokens are stored as **HTTP-only cookies** by the backend and managed transparently by Dio's `CookieManager` + `PersistCookieJar`.

- **Access token** (`nidus_access`): expires in 24 hours
- **Refresh token** (`nidus_refresh`): expires in 7 days
- **Persistence**: Cookies survive app restarts via `PersistCookieJar` with file storage
- **Authenticated requests**: Dio automatically attaches cookies to every request to `nidusjob.com` — no manual header injection needed for most endpoints
- **Authorization header** (for `update-password` change flow): `AuthRepository.changePassword()` reads the access token from the cookie jar and injects it as `Authorization: Bearer <token>` automatically

To make an authenticated API call in a new repository, just inject `dioProvider` — Dio sends cookies automatically:

```dart
class SomeRepository {
  final Dio _dio;
  SomeRepository(this._dio);

  Future<SomeData> fetchSomething() async {
    // Cookies are sent automatically — no extra auth headers needed
    final res = await _dio.get('$baseUrl/some/endpoint/');
    return SomeData.fromJson(res.data);
  }
}

// In a provider:
final someRepoProvider = Provider((ref) => SomeRepository(ref.read(dioProvider)));
```

---

## Error Handling Pattern

All repository methods return `FutureEither<T>` (`Future<Either<Failure, T>>`):

```dart
final result = await someRepo.someMethod();
result.fold(
  (failure) {
    // failure.message — human-readable error string
    // failure.code    — machine-readable code (e.g., 'EMAIL_NOT_VERIFIED')
    showSnackBar(failure.message);
  },
  (data) {
    // success path
  },
);
```

The `AuthNotifier` wraps this further so views only deal with `String?` (null = success, string = error message).
