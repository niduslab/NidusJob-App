# Work Log

Newest on top. One entry per work session.

## 2026-11-07

- Dashboard insights merged (PR #10). New branch `feature/jobseeker_verification`:
  - **Job-seeker verification** (port of web `/jobseeker/verification`, 4-step wizard → one scrolling screen on mobile). `features/verification/`: model (status, eligibility gate w/ missing fields, about-you fields, docs w/ review status + admin remark + editable flag, required/optional slots w/ "accepted" list, admin-requested docs, `submission_problems`, events), repository (`GET/PATCH /auth/verification/jobseeker/`, `POST documents/` multipart w/ `doc_type` or `document_id`, `DELETE documents/{id}/`, `POST submit/` / `resubmit/` — every call returns the full object), `verificationProvider`.
  - `VerificationView` `/verification`: status card (not requested / under review / verified / rejected + admin message / more docs + deadline), profile-gate card (% + missing fields → Profile), 1 About you (licensed professional → issuer + credential ID, social URL, Save), 2 Identity (ID type chips + upload/replace/remove), 3 Education & experience (slots, Required/Optional, "Any one of", Add another), admin-requested docs, 4 Submit/Resubmit (server problems listed, consent text), History. Read-only doc list while in review/verified.
  - Entry: Settings → Profile → Profile Verification; Home Next Steps verification step now opens it (was nidusjob.com). Chat FAB hidden on `/verification`; logout cleanup. Any change refreshes Home insights.
  - Not done: document preview (files stream from an authenticated endpoint).
  - Test `test/features/verification_model_test.dart`. `flutter analyze` clean, `flutter test` 44/44. Not yet tested on device.
  - **Verified badge** beside the name (web shows it, app did not): `ProfileModel.isVerified` ← `is_verified` on `GET /auth/profile/jobseeker/`; `widgets/verified_badge.dart` (green seal, web "seeker" gradient #2ED3B0→#0E9F76, tooltip "Verified Candidate"). Shown in Profile header, Settings account card, Home greeting ("Hi, Name ✓") and Home sticky bar.
  - Settings account card (opens Profile) had no tap affordance → added the same grey `›` chevron as the rows below.
- ATS + Remote jobs merged (PR #9). New branch `feature/dashboard_insights`:
  - **Dashboard insights** (port of web dashboard 2026-10-31): `dashboard_insights_model.dart` (pipeline stages — `viewed`/`shortlisted` null = hidden by plan, response rate, 12-week activity, closing-soon jobs, primary resume ATS, verification). `DashboardRepository.getInsights()` → `GET /dashboard/jobseeker/insights/`; `dashboardInsightsProvider` (refreshed on Feed open, cleared on logout).
  - `dashboard/view/dashboard_insights_section.dart` on Home after Quick actions (hidden while loading / on error): **Next Steps** (profile % + missing sections, resume ATS step, verification step → opens nidusjob.com since the app has no verification screen yet, closing-soon jobs → job detail by id), **Application Pipeline** (web rows/labels, optional rows hide at 0, locked rows → "Upgrade to see" → Plans, response rate), **Application Activity** (12 weekly bars, this/last week, active weeks).
  - Test `test/features/dashboard_insights_test.dart`. `flutter analyze` clean, `flutter test` 40/40. Not yet tested on device.
- Application detail + tracker + job-detail design merged (PR #8). New branch `feature/ats_remote_jobs`:
  - **ATS resume score** (port of web Resume/AtsReportPanel): `ats_report_model.dart` (`AtsReport`, categories, checks, `topFixes`, `atsGrade()` bands 85/70/55/40 = backend). `ResumeModel` now has `atsStatus` (pending/outdated/scored/unreadable/unsupported, same resolution as web) + `atsReport`; `atsScore` only when scored. `ResumeRepository.checkAts()` → `POST /auth/profile/resumes/ats-check/` (60 s). `ResumeNotifier.scanAts()` + `atsScanningProvider`; pending/outdated resumes auto-scan on load and after upload. Card: scanning row / unreadable warning / "Check ATS score" / bar + "View full report". `ats_report_sheet.dart`: score + grade + summary + caps, category breakdown (tap → checks), top fixes, what's working, stats, skills (backed vs listed), Re-check (force). Card badge/bar colours switched to the same grade bands.
  - **Remote jobs**: "All jobs / Remote only" chips on All Jobs → `getAllJobs(workMode: 'remote')` → `GET /jobs/posts/?work_mode=remote` (web `/remote-jobs`). Remote-specific count + empty state.
  - Test `test/features/ats_report_test.dart`. `flutter analyze` clean, `flutter test` 37/37. Not yet tested on device.
- Plan gates + credits fixes merged (PR #6, #7). New branch `feature/application_detail_tracker`:
  - **Application Detail** `/applications/:id` (`application_detail_view.dart`): status chip, applied date, **Live Tracker** + **View Job** buttons, ATS score bar + matched/missing keywords, resume (opens URL), cover letter, screening Q&A. Applied Jobs card tap now opens this (was: job post). `applicationDetailProvider` loads detail + answers in parallel.
  - **Live Application Tracker** `/applications/:id/tracker` (`application_tracker_view.dart`): plan-gated via new `planFlagAccess()` + `SubscriptionPlanInfo.antiGhostingTrackerEnabled`; server 403 → `kPlanLocked` → same locked card (View plans). Sections: progress timeline w/ rank bucket, employer engagement (profile/resume/cover-letter views, ACTIVE TODAY, history), status history, AI evaluation, hiring pipeline, job health (applicants, HR last active, selection window), closed/sleeping notices. Auto-refresh 60 s + pull-to-refresh.
  - Models `application_detail_model.dart`, `application_tracker_model.dart`; shared `applicationStatusLabel()`. Test `test/features/application_tracker_test.dart`. `flutter analyze` clean, `flutter test` 30/30.
  - Device test #1: `/jobs/applications/{id}/` returned 200 but `applicationDetailProvider` failed (parse). Made detail/tracker parsing tolerant (decimal strings like "72.50", keyword lists as comma strings, numeric strings). `_get` now logs parse errors to Talker ("Parsing … failed").
  - Design: Live Tracker / View Job labels wrapped on large fonts → `FittedBox(scaleDown)` one line. Hiring Pipeline fixed-width tiles wrapped unevenly (2–3 per row) → `_PipelineBars` rows (label · proportional bar · count; hired green, rejected red).
  - AI Evaluation Score now matches web: "X above/below average", lowest→highest range bar with avg tick + your dot, "N candidates scored · Top Candidate Analysis / Bulk Hiring Automation", folded "How is this score calculated?" (4 weighted factors 35/30/20/15 %, screening note, tip). `AiEvaluation.source` added.
  - Hiring Pipeline: briefly hidden to match web (`SHOW_HIRING_PIPELINE = false`, undocumented "product decision" since 2026-07-13), then **shown again by owner decision** (`_kShowHiringPipeline = true`). App ≠ web here until web flips its flag.
- **Job Detail design pass** (`job_detail_view.dart`): meta-row dots centered (`WrapCrossAlignment.center`); deadline / positions / applicants share one `_InfoRow` style (18 px grey icon, 14 px text); deadline badge from calendar days — past → red "Expired", today → "Last day" (API `days_until_deadline` floors at 0 → showed "0d left"); floating Apply pill (overlapped AI Match card) → full-width bottom bar.
- Interview Invitations merged via PR #5; Support Tickets + Interview Invitations device-tested ✅. New branch `feature/plan_feature_gates`.
- **Plan feature gates:** web only gates job seekers on Messages (`feature_usage.direct_message`) and the anti-ghosting tracker (app lacks that page). Added `FeatureUsageModel` + `CurrentSubscriptionModel.featureUsage`, `plan_access.dart` (`planAccess()` — web rules), `widgets/locked_feature_banner.dart` (Upgrade → Plans). `chat_thread_view.dart`: proactive gate before send/file send, reason-specific banner replaces old `_QuotaBanner`, rejected pending bubble removed + subscription refreshed on `chat_error`. Test `test/features/plan_access_test.dart` (7). `flutter analyze` clean, `flutter test` 25/25. Not yet tested on device.
- My Subscription credits grid: "BOTTOM OVERFLOWED BY 8.6 PIXELS" on every card (fixed `childAspectRatio: 1.6` + larger system font). Replaced `GridView` with content-sized rows of two (`IntrinsicHeight`). `-1` credits now show "Unlimited". Bottom row was hidden under the chat bubble + system nav bar → list bottom padding 40 → 80 + safe-area inset (120 was too much).

- Support Tickets merged via PR #4 (with delete-account). New branch `feature/interview_invitations`. **Interview Invitations** (port of web SlotPicker / JobSeekerInvitations):
  - `features/interview_invitations/` — model (row, detail, slot, confirmed interview; times `.toLocal()`), repository (`/jobs/my-interview-invitations/`, `/jobs/interview-invitations/{token}/` + `hold|release|confirm|decline`; 409 → `SLOT_TAKEN`, 410 → `INVITATION_EXPIRED`), providers (list AsyncNotifier, `pendingInvitationCountProvider`, `invitationByTokenProvider` family).
  - Views: `interview_invitations_view.dart` (tabs + cards), `invitation_detail_view.dart` (hero, day chips, slot grid, hold countdown + 60 s refresh, confirm/decline, WS live updates, release on dispose; accepted/declined/cancelled/expired/rescheduled states), `pending_invitations_banner.dart` (Feed).
  - Routes `/interviews`, `/interviews/:token`; Applied Jobs top link with pending count; Feed refreshes invites on open; chat FAB hidden on detail; logout cleanup; in-app + FCM notification routing for `job_interview_invitation_*`.
  - Test `test/features/interview_invitation_model_test.dart`. `flutter analyze` clean, `flutter test` 18/18. Device-tested by user ✅.
- `feature/delete_account` was NOT merged (neither local nor origin `main` had `7aead20`). Fast-forwarded local `main` to it — **push `main`**.
- New branch `feature/support_tickets`. **Support Tickets** (port of web `/jobseeker/support`):
  - `features/support/` — model (ticket/reply/attachment, `TKT-0042` ref), repository (`GET/POST /support/tickets/`, `GET …/{id}/`, `POST …/{id}/replies/`, `POST …/{id}/reopen/`; multipart `attachments` repeated), providers (`supportTicketsProvider` paginated + status filter; `supportTicketDetailProvider` autoDispose family with reply/reopen, syncs list).
  - Views: `support_view.dart` (list + New Ticket sheet), `support_ticket_view.dart` (chat-style thread, reply composer, resolved → Reopen banner, closed → read-only), `support_widgets.dart` (status badge, category icon, file picker w/ web limits 5 files × 5 MB).
  - Routes `/support`, `/support/:id`; Settings → Support → Help & Support; chat FAB hidden on support screens; `supportTicketsProvider` added to logout cleanup.
  - Notifications: `NotificationData.ticketId` from `additional_data.ticket_id`; in-app list + FCM router open the ticket for `support_ticket_*`.
  - Test `test/features/support_ticket_model_test.dart`. `flutter analyze` clean, `flutter test` 15/15. Device-tested by user ✅.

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
- Google Sign-In `ApiException: 10`: old `GOOGLE_WEB_CLIENT_ID` (`276909568469-…`, from `docs/api/GoogleSignIn.md`) is in a GCP project we can't access. Switched to Web client "Nidusjob OAuth" in GCP project **NidusJob** (`97087565057`, id `nidusjob-495910`) — the one nidusjob.com uses. Added Android client "Android client 2" there with this PC's debug SHA-1 `D0:56:93:…:AB:E2`. Confirmed: Google login works end-to-end on device (so backend uses the same Web ID). Updated `docs/api/GoogleSignIn.md`.
- Previous developer has left — I now maintain the app alone. Kept GCP client "Nidusjob Android" (SHA-1 `B1:9F:…`): could be old dev's PC or the Codemagic `nidusjob_upload_keystore`; decide at Play Store setup. → Later same day: deleted it (old dev gone, not on Play Store; restorable 30 days). GCP now has only: Web "Nidusjob OAuth" + Android "NidusJob Android" (renamed from "Android client 2"; SHA-1 `D0:56:…`, this PC's debug key).
- Rebuilt team APK (`--split-per-abi`) with the new Google client ID.
- Full web-vs-app feature audit (frontend `main` @ `c6a9f3d` 2026-11-03 + live sitemap). Rewrote `docs/STATUS_LEFT.md`: 7 of the 10 July items were already done; new gaps listed (delete account, interview invitations, support tickets, plan gates, Refer & Earn, verification, ATS, offers, …).
- **Delete Account** (Play Store requirement): `AuthEndpoints.deleteAccount` → `AuthRepository.deleteAccount()` (`DELETE /auth/profile/`, clears cookies on success only) → `AuthNotifier.deleteAccount()` (Google sign-out, clear cache, invalidate user providers) → Settings tile + `_DeleteAccountDialog` (type DELETE). `flutter analyze` clean. Not yet tested against backend — no docs for that DELETE; found via OPTIONS.
  - First device test → 500 `password` + `confirm_deletion` required. Now sends `{password, confirm_deletion: true}`; dialog has password field. Backend bugs noted in STATUS_LEFT §1 (500 vs 400; social users have no password).
  - ✅ Delete works on device (email/password account).
  - Wrong password showed "Internal Server Error: …". Fixed in `utils/api_error.dart`: when `detail` is a Python `ErrorDetail` repr, show only the extracted field message (applies app-wide). Added `test/utils/api_error_test.dart` (4 cases). `flutter test`: 9/9 pass.
  - Delete of a user with certifications → backend 500 FK violation (`certifications.email` → `users.email`, no cascade). Backend must fix; logged in STATUS_LEFT §1. App now never shows raw 5xx detail: `ApiError` returns `LocalErrors.serverError` for 5xx unless detail is an extractable validation message. Tests 6/6 in `api_error_test.dart`.
- Backend dev: delete-account API not officially ready (will be before Play Store). Added `_kAccountDeletionEnabled = false` flag in `settings_view.dart` → "Coming soon" dialog; real `_DeleteAccountDialog` + repo/provider code kept for later.
- Profile About delete → 400 "Validation failed" (field error only inside `_legacy.error`). `ApiError` now also searches `_legacy.errors` / `_legacy.error` (nested, string or list values). Removed About's delete button (`_ItemRow.onDelete` now optional) — About is required server-side and web only allows edit. Tests 12/12.

- Took over app from previous developer.
- No code changes.
- Created `nidusjobapp/.env` (was missing).
- Installed JDK 17, set `flutter config --jdk-dir` (Java 25 broke Gradle 8.14).
- `flutter pub get`, `flutter analyze` clean, debug APK built, app runs on Pixel 7 emulator → Login screen.
- Wrote [setup/LocalSetup.md](setup/LocalSetup.md).
- Open: Google Sign-In SHA-1 registration, release keystore, test account — see LocalSetup §7.
- Confirmed dev loop: `flutter run -d emulator-5554` + `r` hot reload works.
- Noted tech debt: Gradle / AGP / Kotlin deprecation warnings (LocalSetup §5).
