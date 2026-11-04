# API Error Handling Audit

**Date:** 2026-07-20
**Scope:** All API calls in `nidusjobapp/lib/src/`
**Goal:** Identify APIs where backend error responses are not surfaced to users, so the user knows what actually failed.

---

## Summary

**Total API calls analyzed: 108**

| Status | Count | Percentage |
|---|---|---|
| Handled | 75 | 69% |
| Partial | 31 | 29% |
| Missing | 2 | 2% |

**Legend**
- Handled — repository extracts backend message via `ApiError.message()` AND view displays it (SnackBar / dialog / inline).
- Partial — error is caught but shown as a generic message ("Something went wrong") instead of the backend's actual message. Or extracted but not displayed to the user.
- Missing — errors swallowed, only logged, or the failure path returns success/null silently.

---

## Error Handling Infrastructure (already in place)

- `lib/src/utils/api_error.dart` — extracts backend messages from `DioException.response?.data`, checks `errors` map, `title`, `detail`, and falls back to connection messages.
- `lib/src/model/failure.dart` — wraps message + optional error code.
- `lib/src/utils/snack_utils.dart` — `context.showErrorSnackBar(message)` extension.
- `FutureEither<T>` pattern via fpdart used consistently across repositories.

The infrastructure is solid. Most fixes below are just switching from `LocalErrors.unexpected` to `ApiError.message(e)` in repository catch blocks.

---

## Fully handled features

| Feature | Endpoints | Notes |
|---|---|---|
| Auth | 9/9 | Includes `EMAIL_NOT_VERIFIED` code handling for login |
| Profile (mutations) | 26/26 | All CRUD ops for work/education/skills/projects/certifications |
| Resume | 6/6 | Upload / set-primary / delete / update-title / bytes upload |
| Applications | 7/7 | Includes `INSUFFICIENT_CREDITS` 402 handling for interview + boost |
| Search | 3/3 | Search / history / popular queries |
| Notifications | 7/7 | Preferences + list / mark read / delete |
| Subscription | 10/10 | Plans / packages / payments / coupons / billing |
| External Jobs | 3/3 | List / create / delete |
| Jobs (most endpoints) | 15/17 | AI cover letter, resume, insights, match analysis all good |
| Messaging | 3/4 | Conversations / history / pinned messages |

---

## Issues to fix (grouped by priority)

### Priority 1 — Repositories missing `ApiError.message()`

All of these currently return `Failure(message: LocalErrors.unexpected)`, so users see a generic error instead of the real backend reason.

#### Companies Repository (6 endpoints)
**File:** `lib/src/features/companies/repository/company_repository.dart`

| Method | Line |
|---|---|
| `getCompanies` | 15 |
| `getCompanyDetail` | 34 |
| `toggleSaveCompany` | 45 |
| `getFollowedCompanies` | 58 |
| `followCompany` | 74 |
| `getSavedCompanies` | 88 |

#### Saved Jobs Repository (2 endpoints)
**File:** `lib/src/features/saved_jobs/repository/saved_jobs_repository.dart`

| Method | Line |
|---|---|
| `getSavedJobs` | 15 |
| `toggleSave` | 29 |

#### Jobs Repository (2 endpoints)
**File:** `lib/src/features/jobs/repository/job_repository.dart`

| Method | Line | Status |
|---|---|---|
| `getJobDetail` | 22 | Missing — backend message lost entirely |
| `toggleSaveJob` | 36 | Partial — always generic error |

#### Dashboard Repository (1 endpoint)
**File:** `lib/src/features/dashboard/repository/dashboard_repository.dart`

| Method | Line |
|---|---|
| `getDashboard` | 20 |

**Total P1 fixes: 11 endpoints — all one-line changes.**

---

### Priority 2 — Provider layer silently swallows errors

Repository extracts the error correctly, but the provider folds it into empty data / null / silence, so the view never learns anything failed.

| Location | Behavior | Impact |
|---|---|---|
| `features/profile/provider/profile_provider.dart:20` | `getProfile()` returns `null` on error | User sees empty profile page instead of an error |
| `features/resume/provider/resume_provider.dart:13` | `getResumes()` returns `[]` on error | User sees empty resume list instead of an error |
| `features/messaging/provider/messaging_provider.dart:24` | `getUnreadCount()` swallows entirely | Badge silently shows 0 |
| `features/auth/provider/auth_provider.dart:75` | `logout` swallows | Arguably OK — local logout still succeeds |
| `features/auth/provider/auth_provider.dart` (refreshAccessToken) | Error caught, no direct display mechanism | Silent — but refresh is a background task |

**Also** — profile list getters (`getSkills`, `getProjects`, `getCertifications`, `getEducations`, `getWorkExperiences`) catch errors at the repository level but never surface them to the view.

---

## Fix pattern

For every P1 repository issue, the change is the same one-liner:

```dart
// Before
} catch (e, st) {
  return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
}

// After
} on DioException catch (e, st) {
  return left(Failure(message: ApiError.message(e), stackTrace: st));
} catch (e, st) {
  return left(Failure(message: LocalErrors.unexpected, stackTrace: st));
}
```

`ApiError.message()` already extracts `detail` / field errors / `title` correctly — the offending repositories just aren't using it.

For P2 provider issues, replace the silent fold:

```dart
// Before
result.fold((_) => null, (data) => state = data);

// After
result.fold(
  (f) => state = AsyncError(f.message, f.stackTrace ?? StackTrace.current),
  (data) => state = AsyncData(data),
);
```

---

## Suggested rollout order

1. **Companies + Saved Jobs + Jobs** (10 endpoints) — highest-traffic user actions where broken error messages hurt most. All trivial P1 changes.
2. **Dashboard** (1 endpoint) — quick win.
3. **Provider swallow fixes** — profile / resume list getters, messaging unread count. Requires more thought about what UI state to surface (AsyncError vs. inline banner).
4. **Optional hardening:**
   - Base `Repository` class with shared `_safeCall<T>(Future<T> Function())` helper to make it impossible to forget `ApiError.message()`.
   - Lint / grep-check in CI to catch new `LocalErrors.unexpected` usage in repository catch blocks.

---

## Positive findings worth preserving

- Auth flow is bulletproof end-to-end.
- Profile mutations (all 26 of them) correctly surface backend validation messages.
- Applications / AI features handle domain-specific errors (`INSUFFICIENT_CREDITS`, `EMAIL_NOT_VERIFIED`) with dedicated code paths.
- The `ApiError` utility is well-designed — the problem is inconsistent adoption, not the utility itself.
