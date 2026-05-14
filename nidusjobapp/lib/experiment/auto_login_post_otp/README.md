# Experiment: Auto-Login After OTP Verification

## Why this exists

The backend does not currently issue an access token after OTP verification
during registration. Users are redirected to the login screen and must enter
their credentials a second time.

This experiment stores the registration password **in memory only** (never
written to disk) and uses it to call the normal login endpoint automatically
after successful OTP verification, then discards it. The net result is that
new users land on the home screen directly after verifying their email.

**Remove this experiment when:** the backend's `POST /auth/verify-otp/`
response for `purpose = "registration"` starts returning an access token or
sets the auth cookies directly.

---

## Security approach

- Password is wrapped in `RedactedString` whose `toString()` returns
  `[REDACTED]`, protecting it from crash reporters (Sentry, Crashlytics) and
  Flutter's debug error widgets.
- The object lives only in RAM for ~60 seconds while the user types their OTP.
- It is never written to `shared_preferences`, `flutter_secure_storage`, or
  any other persistent storage.
- The reference is dropped immediately after `login()` completes; the Dart GC
  collects it on the next cycle.

---

## Files changed

| File | Change |
|------|--------|
| `lib/src/features/auth/view/otp_view.dart` | `OtpArgs` gets optional `credentials` field; `_submit()` auto-logs in on registration success |
| `lib/src/features/auth/view/signup_view.dart` | Passes `RedactedString(password)` when navigating to OTP |
| `lib/experiment/auto_login_post_otp/redacted_string.dart` | New — the `toString()` guard |

---

## How to revert (manual login flow)

### 1. `lib/src/features/auth/view/otp_view.dart`

**Remove** the import at the top:
```dart
import 'package:nidusjob_mobile/experiment/auto_login_post_otp/redacted_string.dart';
```

**Revert `OtpArgs`** to remove the `credentials` field:
```dart
// BEFORE (original)
class OtpArgs {
  final String email;
  final String purpose;
  const OtpArgs({required this.email, required this.purpose});
}

// AFTER experiment (current) — revert to BEFORE
class OtpArgs {
  final String email;
  final String purpose;
  // EXPERIMENT: auto_login_post_otp
  final RedactedString? credentials;
  const OtpArgs({required this.email, required this.purpose, this.credentials});
}
```

**Revert `_submit()`** — replace the entire registration branch:
```dart
// BEFORE (original)
if (widget.args.purpose == 'registration') {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Email verified! Please log in.')),
  );
  context.go(LoginView.routePath);
}
```

### 2. `lib/src/features/auth/view/signup_view.dart`

**Remove** the import at the top:
```dart
import 'package:nidusjob_mobile/experiment/auto_login_post_otp/redacted_string.dart';
```

**Revert `OtpArgs` construction** in the `_submit()` method:
```dart
// BEFORE (original)
context.pushReplacement(
  OtpView.routePath,
  extra: OtpArgs(email: email, purpose: 'registration'),
);
```

### 3. Delete the experiment folder
```
lib/experiment/auto_login_post_otp/
```

---

## How to implement properly when backend supports it

When `POST /auth/verify-otp/` (with `purpose = "registration"`) returns auth
cookies or a token in its response:

1. Revert all experiment changes (see above).
2. In `auth_repository.dart`, update `verifyOtp()` to read the token/cookies
   from the response the same way `login()` does.
3. In `auth_provider.dart`, update `verifyOtp()` to set
   `state = AsyncData(user)` on successful registration verification, just
   like `login()` does. The router redirect will handle navigation
   automatically — `/otp` is in `_authRoutes`, so an authenticated state
   while on that page triggers an automatic redirect to `FeedView`.
4. No changes needed to `OtpView` itself — the router handles the rest.

---

## How the auto-redirect works (no explicit navigation needed)

`router.dart` listens to `authProvider`. When `authProvider` state becomes
`AsyncData(user)` (non-null), and the current route is in `_authRoutes`
(which includes `/otp`), the redirect fires automatically to `FeedView`. This
means after `authProvider.notifier.login()` succeeds, the router redirects
without any `context.go()` call from the OTP screen.
