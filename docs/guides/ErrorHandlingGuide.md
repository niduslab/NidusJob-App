# Error Handling Guide

## Overview

Two files own all error messaging in this app:

| File | Purpose |
|---|---|
| `src/utils/api_error.dart` | Parses backend JSON error responses into a single human-readable string |
| `src/utils/local_errors.dart` | Holds every client-side error string (timeouts, no internet, etc.) |

**Rule of thumb:** If the string came from the server → `ApiError`. If the string was written in Dart → `LocalErrors`.

---

## ApiError — backend responses

### What the backend sends

```json
{
  "title": "Validation Failed",
  "status": 400,
  "detail": "{'email': [ErrorDetail(string='No account ...', code='invalid')]}",
  "errors": {
    "email": ["No account found with this email address."],
    "EMAIL_NOT_VERIFIED": []
  }
}
```

`detail` is often a raw Python repr — never display it directly. `errors` contains the clean, user-safe messages.

### Message priority (highest → lowest)

1. First entry in `errors` map that is **not** a sentinel code
2. `title` field
3. `detail` field — only if it is a plain string (not a Python repr)
4. `DioException.message` — Dio transport-level info (timeout, DNS, etc.)
5. `LocalErrors.unexpected` — absolute last resort

### Sentinel codes

Some keys in the `errors` map are not field names — they are machine-readable codes the app acts on (e.g. `EMAIL_NOT_VERIFIED`). They are identified by being ALL_CAPS_WITH_UNDERSCORES. `ApiError.message()` skips them when building the display string; `ApiError.code()` surfaces them separately.

---

## How to use in a repository

```dart
// ✅ Standard pattern — use in every repository catch block

} on DioException catch (e, st) {
  return left(Failure(
    message: ApiError.message(e),   // human-readable string for the UI
    code:    ApiError.code(e),      // e.g. 'EMAIL_NOT_VERIFIED', or null
    stackTrace: st,
  ));
} catch (e, st) {
  // Non-Dio (unexpected Dart) error — backend not involved
  return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
}
```

### Acting on a code in a provider

```dart
final result = await _repo.login(email: email, password: password);
result.fold(
  (failure) {
    if (failure.code == 'EMAIL_NOT_VERIFIED') {
      // redirect to OTP screen
    } else {
      state = AsyncError(failure.message, StackTrace.empty);
    }
  },
  (user) => state = AsyncData(user),
);
```

---

## LocalErrors — client-side strings

```dart
// src/utils/local_errors.dart
class LocalErrors {
  static const unexpected       = 'An unexpected error occurred. Please try again.';
  static const connectionTimeout = 'Connection timed out. Please check your internet connection.';
  static const noInternet       = 'No internet connection.';
  static const serverUnreachable = 'Could not reach the server. Please try again later.';
}
```

Use these whenever the app (not the server) produces the error:

```dart
// ✅ Client-side string → LocalErrors
if (password != passwordConfirm) {
  return LocalErrors.passwordMismatch;   // add to LocalErrors first
}

// ❌ Do NOT hardcode inline strings in views or providers
if (password != passwordConfirm) {
  return 'Passwords do not match';       // impossible to audit later
}
```

### Adding a new client-side string

Open `src/utils/local_errors.dart` and add a `static const`:

```dart
static const passwordMismatch = 'Passwords do not match.';
static const sessionExpired   = 'Your session has expired. Please log in again.';
```

That's the only place you touch. Every file that imports `LocalErrors` picks it up automatically.

---

## Quick audit checklist

- **Is this string from the backend?** → It must go through `ApiError.message()`, never displayed raw.
- **Is this string written in Dart?** → It must be a constant in `LocalErrors`, not an inline string literal.
- **Seeing a raw JSON blob in the UI?** → A repository is missing `ApiError.message()` in its catch block.
- **Seeing a Python `ErrorDetail(...)` string in the UI?** → `detail` is being used directly somewhere — route it through `ApiError` instead.
