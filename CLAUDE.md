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
- Feed screen has: AI resume banner + "Recommended for You" horizontal job card strip (live API)
- Resume management implemented: 3-slot upload, set-primary, delete (live API at `/auth/profile/resumes/`)
- Resume PDF generation from profile implemented: maps `ProfileModel` + sections (work / education / skills / projects / certifications) to the web's `ResumeData` shape and POSTs to `/ai/resume-builder/generate-pdf/` (returns `application/pdf` bytes). PDF is saved to the OS temp directory and opened via `open_filex`. Entry point: "Build from profile" CTA at the top of `ResumeView`. Provider: `resumePdfProvider` (`AsyncNotifier<void>`). Mapper: `features/resume/repository/resume_pdf_mapper.dart`.
- Jobs feature fully live — no mock data anywhere (see Jobs Feature section below)
- `NetworkRepository` in `network.dart` is an unimplemented skeleton — leave it
- No tests written yet

## Jobs Feature

### Overview
Recommended jobs list + single job detail page. Both endpoints are live and all mock data has been removed.

- Recommendations: `POST /api/v1/ai/jobs/recommend-for-profile/` (no body, cookie auth)
- Job detail: `GET /api/v1/jobs/posts/{slug}/` where slug = `slugify(title)-slugify(city)-id`
  - Slug mirrors Django slugify: lowercase, spaces→hyphens, remove `[^a-z0-9-]`
  - Example: "Full-Stack Developer (Laravel/PHP)" in Dhaka with id 149 → `full-stack-developer-laravelphp-dhaka-149`
- Media base URL: strip `/api/v1` from `_dio.options.baseUrl` → `https://backend.nidusjob.com`
- Salary is returned as `"0.00"` strings — treat 0.0 as null (not disclosed)

### Files
| File | Purpose |
|---|---|
| `features/jobs/model/job_model.dart` | `JobModel` — all fields; `fromRecommendation`, `fromDetail`, `fromJson` factories; `salaryDisplay`, `postedTimeAgo` getters |
| `features/jobs/repository/endpoints.dart` | `recommendForProfile`, `jobDetail(slug)` |
| `features/jobs/repository/job_repository.dart` | `getRecommendedJobs()`, `getJobDetail(slug)` — both live Dio calls |
| `features/jobs/provider/job_provider.dart` | `RecommendedJobsNotifier` + `recommendedJobsProvider`, `toggleSave(jobId)` |
| `features/jobs/view/job_detail_view.dart` | `ConsumerStatefulWidget` — fetches detail on init, shows recommendation data immediately; category chip, deadline, positions, Match Insight, skills (max 8 + See more), education, full description; apply bar respects `isApplied`/`isAcceptingApplications` |
| `features/jobs/view/recommended_jobs_view.dart` | "See all" vertical list with badge + save toggle |
| `features/jobs/view/job_apply_sheet.dart` | 3-step modal bottom sheet: Resume → Cover Letter → Review + Submit (UI complete, API pending approval) |

### Routes
| Route | Extra | Widget |
|---|---|---|
| `/jobs/detail` | `JobModel` (required via `extra:`) | `JobDetailView` |
| `/jobs/recommended` | — | `RecommendedJobsView` |

Navigation to detail: `context.push(JobDetailView.routePath, extra: job)`. Router redirects to `/` if `extra` is not a `JobModel`.

### Null safety rules (section visibility)
| Section | Visible when | Hidden when |
|---|---|---|
| Category chip | `categoryName != null` | absent in recommendation data |
| Job Description | `description.isNotEmpty` | `special_instructions`/`job_description` null or empty |
| Salary+applicant row | `salaryMin != null` OR `salaryMax != null` OR `applicantCount > 0` | all null/zero |
| Deadline row | `applicationDeadline != null` | only in detail API response |
| Positions row | `numberOfPositions != null` | only in detail API response |
| Match Insight card | `matchPercent != null` | no `match_score` from recommendation |
| Skills section | `skills.isNotEmpty` | `required_skills` empty |
| Education section | `educationFields.isNotEmpty` | empty list |

### AppColors additions
`accentLight`, `cardBorder`, `textMuted` added to `lib/src/const/app_colors.dart` to match the UI reference palette.

## Job Application Feature (API Integration — PENDING APPROVAL)

### Endpoints needed (verify with backend before implementing)
| Action | Expected endpoint | Method | Auth |
|---|---|---|---|
| Submit application | `POST /api/v1/jobs/posts/{slug}/apply/` | POST | cookie |
| Generate AI tailored resume | `POST /api/v1/ai/resume/tailor/` (TBD) | POST | cookie |
| Generate AI cover letter | `POST /api/v1/ai/cover-letter/generate/` (TBD) | POST | cookie |

### Request body for submit application (expected shape — confirm with backend)
```json
{
  "resume_id": 3,          // int, null if AI-generated or not provided
  "cover_letter_text": "", // string, null if skipped
  "cover_letter_type": "manual" | "ai" | "skip"
}
```

### Response on success
- `201 Created` → parse `is_applied: true` back into the `JobModel` to update the apply button state

### Integration plan (once approved)
1. Add `applyToJob(slug, body)` to `JobRepository`
2. Add `applyToJob` method on `RecommendedJobsNotifier` (or a new `JobApplicationNotifier`)
3. Wire `_submit()` in `_JobApplySheetState` to call the repository and handle errors
4. On success: invalidate the job detail so `isApplied` refreshes to `true`
5. AI generation endpoints are separate flows — implement those only after submit works
