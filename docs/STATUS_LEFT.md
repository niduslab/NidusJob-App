# NidusJob Mobile App — Features Pending / Not Yet Implemented
**Last Updated:** November 8, 2026 (full re-audit Nov 4; progress updates since)
**Compared against:** NidusJob Web (`nidus-job-frontend`, `main` @ `c6a9f3d`, 2026-11-03) + live sitemap of nidusjob.com
**Scope:** job-seeker features only. Employer / admin / C-suite are out of scope (see bottom).

> The July 8 version of this file is obsolete. Of its 10 items, 7 are now DONE:
> LinkedIn sign-in, screening questions in apply, AI interview prep (Smart Guide), dashboard stats,
> profile completion breakdown, return/refund policy link, add external job.

---

## 🔴 HIGH — needed before Play Store / core flows broken

### 1. Delete Account ✅ BUILT (2026-11-14, `feature/account_controls`) — + Deactivate / Reactivate
- **Now:** backend shipped account controls (web `services/auth/account.ts`). App: Settings → Account → Deactivate account / Delete account (`account_action_view.dart`); password or typed word for social-only accounts; optional reason. Login of a deactivated account → "Welcome back!" → reactivate + sign in. See WorkLog 2026-11-14.
- **Before Play Store:** test both with a throwaway email account and a Google-only account on the real server.
- **Older notes (2026-11-04), kept for history:**
- **Why:** Google Play policy requires in-app account deletion for any app that lets users sign up. Store review will reject without it.
- **App (2026-11-04):** Settings → Account → "Delete Account" → type `DELETE` → `DELETE /auth/profile/` → local session cleared → Login screen. Server error message is shown as-is if the call fails.
- **Body (learned from 500 error):** `{password, confirm_deletion}` — app sends `confirm_deletion: true`; dialog now asks for password.
- **Backend issues to raise:** (a) returns 500 instead of 400 on validation errors; (b) requiring `password` blocks Google/LinkedIn-only users from deleting — Play policy needs every user to be able to delete.
- **🔴 Backend bug (blocks delete for many users):** user with a certification → 500 `update or delete on table "users" violates foreign key constraint "certifications_email_…_fk_users_email"`. `certifications.email` → `users.email` FK has no `ON DELETE CASCADE`. Check other profile tables (education, skills, projects, work-experience, resumes, applications…) for the same FK.
- **Open:** soft vs hard delete? Endpoint found via `OPTIONS /api/v1/auth/profile/` → `Allow: GET, PATCH, DELETE`. Confirm with backend; Play Console also asks for a web URL where users can request deletion.

### 2. Interview Invitations ✅ DONE (2026-11-07, device-tested)
- **Web:** `/jobseeker/interview-invitations` + slot dialog + dashboard card (refactored 2026-10-26).
- **App:** `features/interview_invitations/` — `/interviews` (status tabs w/ counts) → `/interviews/:token` (day chips + time grid in local time, tap = hold with countdown + auto-refresh every 60 s, Confirm, Decline with note; live `interview_slot_held/released/status_changed`; release on leave). Accepted → date, Join meeting, Add to calendar (.ics). Entry: Feed banner (pending only) + Applied Jobs link. Notifications `job_interview_invitation_*` open the list (or the invite if `additional_data.token` is sent).
- **Limits:** WS re-subscribe after a socket reconnect isn't done (screen re-open fixes it); notification token key is a guess.
- **Endpoints:** `GET /jobs/my-interview-invitations/?status=`, `GET /jobs/interview-invitations/{token}/`, `POST …/{token}/hold/ | release/ | confirm/ {slot_id}`, `POST …/{token}/decline/ {reason}`. WS: `interview_invite_subscribe/unsubscribe`, server `interview_slot_held/released`.

### 3. Support Tickets ✅ DONE (2026-11-07, device-tested)
- **Web:** `/jobseeker/support`, `/jobseeker/support/:ticketId`.
- **App:** `features/support/` — Settings → Help & Support → `/support` (status filter, list, New Ticket sheet with up to 5 files × 5 MB) → `/support/:id` (conversation, reply with files, reopen when resolved, closed = read-only). Notification + FCM taps for `support_ticket_*` open the ticket.
- ✅ **Unread badge** (2026-11-18, `feature/support_unread`): count on Settings → Help & support + dot on the Settings tab (`/support/tickets/unread-count/`).
- **Endpoints:** `GET/POST /support/tickets/` (multipart), `GET /support/tickets/{id}/`, `POST …/{id}/replies/`, `POST …/{id}/reopen/`, `GET /support/tickets/unread-count/`.

### 4. Plan Feature Gates ✅ DONE (2026-11-07, merged PR #6/#7)
- **Finding:** on web, job-seeker gating is only used in 2 places: the anti-ghosting tracker page (`anti_ghosting_tracker_enabled`; app doesn't have that page yet → item 5) and **Messages** (`feature_usage.features.direct_message`). `application_insights_enabled`, `profile_viewers_visible`, `shortlist_visibility_enabled` exist on the plan but web doesn't use them.
- **App:** `CurrentSubscriptionModel.featureUsage` parses `feature_usage`; `subscription/model/plan_access.dart` → `planAccess(data, PlanFeature.directMessage)` = allowed / noSubscription / notInPlan / limitReached (same rules as web; never blocks while unknown). Reusable `widgets/locked_feature_banner.dart` with **Upgrade** → Plans. Chat thread checks before sending, shows reason-specific banner, disables input; on `chat_error` drops the rejected bubble and refreshes the subscription.
- **When item 5 is built:** gate it with a plan-flag check (`anti_ghosting_tracker_enabled` on `subscription.plan`) + the same banner.

### Play Store tech prep 🟡 IN PROGRESS (2026-11-08)
- ✅ App found in Play Console (Closed testing). ✅ New upload key created; reset requested — **pending Google approval**. ✅ Play app-signing SHA-1 added to GCP (Google login for Play builds). See WorkLog 2026-11-08.
- ✅ `codemagic.yaml` removed. ✅ Release AAB builds and is signed with the new upload key (SHA-1 `96:D3:…:39:81`, 96.5 MB). Release signing documented in `setup/LocalSetup.md` §8.
- ⏳ Back up `.jks` + password · GCP client for new upload SHA-1 · declare trader status (Feb 2027) · 12-testers/14-days closed test before Production · after reset approval: bump version code, upload AAB to Closed testing, test login / Google login / FCM / payment.
- **Gradle / AGP / Kotlin warnings (deferred, not blocking)** — "support will soon be dropped" only; build works. Tried Gradle 9.3.1 + AGP 9.1.0 + Kotlin 2.4.0 → fails: `file_picker` 8.x compiles against SDK 34, and `device_info_plus`, `flutter_web_auth_2`, `package_info_plus`, `share_plus` still apply the Kotlin Gradle Plugin. Needs major plugin upgrades first (file_picker 8→13, share_plus 10→13 with API changes, etc.) — do as its own tested branch after the store release.
- **Delete account** (item 1) ✅ built 2026-11-14 — test on the real server. Play Console's data-deletion URL: nidusjob.com → Settings → Account (sign-in needed) — confirm with the team that this is acceptable or add a public request page.

---

### Design system rollout ✅ DONE (2026-11-10, Batch D not merged yet)
Goal: no "AI vibe" — one palette, type scale and component set, same as nidusjob.com. Rules + previews: https://claude.ai/artifact/7v6EMkvn3m1D4TRSuUdqEQ
- ✅ Step 1 — design system page. ✅ Step 2 — foundation (fonts, tokens, theme; PR #20).
- ✅ Step 3 — every screen: A Home/bar/Jobs/Job detail (PR #21) · B Companies/Profile/Resume (PR #22) · C Applications/Invitations/Chat/Notifications/Saved jobs (PR #23) · D apply sheet, job detail/search, subscription/offers, referrals/verification/settings, auth/onboarding/splash/support/legal (`feature/ds_batch_d`).
- ✅ Step 4 — legacy aliases + `AppTextStyles` removed; guard tests in `test/const/app_theme_test.dart` block raw colours / font sizes / heavy weights / retired palette.
- Next: check every screen on a real phone (renders can't show plugins, the logo images or the ৳ glyph). Optional shared widgets still private: selectable choice card (apply sheet), segmented toggle (plans), section eyebrow (3 copies), labelled form field, bell-with-dot action; one shared `taka()` (offers has separators, referrals' doesn't); scrollable `AppSheet` variant; `confirmDestructive` `cancelLabel` param.

### Nijo, the AI assistant 🟡 PHASE 1 BUILT (2026-11-10, `feature/nijo_assistant`)
- **Web:** `/jobseeker/assistant`, `/jobseeker/assistant/activity` (2026-11-08/09). Endpoints: `GET /assistant/access/`, `POST /assistant/chat/`, `GET/DELETE /assistant/conversations/{id}/`, `POST /assistant/actions/{id}/confirm|cancel/`, `GET /assistant/activity/`, `GET/PATCH /assistant/auto-apply/`, `GET /assistant/held/`, `POST /assistant/held/{id}/answer|dismiss/`.
- **App (phase 1):** `features/assistant/` — `/assistant` chat (welcome, cards, confirm, history, CV attach, messages left, upgrade screen) + Home "Ask Nijo" card.
- **Still missing vs web (audit 2026-11-14, web @ `4c48747`)** — in priority order:
  1. ✅ **New answer cards** (2026-11-14, `assistant_coach_cards.dart`): `cv_list`, `cv_improved`, `job_compare`, `job_warning` (scam shield), `salary`, `career_path`, `rejection_help`, `memory`, `daily_brief`, `verification` (summary → Verification screen); jobs show scam-shield + reply-rate chips.
  2. ✅ **Autopilot** (2026-11-14, `feature/nijo_autopilot`; see WorkLog): `auto_apply` + `autopilot_confirm` cards (proposal edit `PATCH /assistant/auto-apply/proposal/{id}/`), panel (min match, focus, pace, pause today, stop), held screening jobs (`screening_hold`, `GET /assistant/held/`, answer/dismiss) + notifications `assistant_answers_needed` / `assistant_credits_added`, Activity page (`/assistant/activity/` with filters + summary).
  3. ✅ **Live answers** (2026-11-14, `feature/nijo_autopilot`): `POST /assistant/chat/stream/` (SSE: tool steps, then the answer word by word; falls back to the normal call).
  4. ✅ **Chat tools** (2026-11-14): search (`/assistant/search/`), pins (`/assistant/pins/`, `messages/{id}/pin/`), answer feedback (`messages/{id}/feedback/`).
  5. ✅ **Nijo settings** (2026-11-14): memories (`/assistant/memories/`), daily brief on/off + hour (`/assistant/brief/`).
  6. 🟡 **Mock interview** (2026-11-14: typed answers + interview-day card done; voice answers not done; journey milestones + Hired party + gear / festival outfits / dance ✅ 2026-11-18 `feature/nijo_journey`) (`/assistant/mock-interview/`, scored answers) + interview day (`/assistant/interview-day/`); **journey** milestones (`/assistant/journey/`).
  - Web-only cosmetics not planned: 3D look, gear, dance.
- **Mascot:** web's Nijo cricket ported 1:1 (`nijo_avatar.dart`): 8 moods, blink, antennae, hop/shake, sparkles; still under reduce motion. Header BETA + "Online · ready to help" + chat-title pill.
- **Welcome hero:** web's orbits + drop-in + landing burst + typed speech bubble + tap reactions (`nijo_hero.dart`).
- **Not ported on purpose:** aurora background, floating icons, eye tracking (no cursor on phones), typewriter on the main text, guided tour, centred composer.

## 🟡 MEDIUM — clear gaps vs web

| # | Feature | Web route / since | Endpoints |
|---|---|---|---|
| 5 | 🟡 BUILT 2026-11-07 (`application_tracker_view.dart`, gated by `anti_ghosting_tracker_enabled`) — **Anti-ghosting application tracker** | `/jobseeker/applied-jobs/:id/tracker` (07-13) | `GET /jobs/applications/{id}/tracker/` (plan-gated) |
| 6 | 🟡 BUILT 2026-11-07 (`application_detail_view.dart`, card tap) — **Application detail** (status, ATS, resume, cover letter, screening answers) | details modal | `GET /jobs/applications/{id}/`, `GET /jobs/applications/{id}/screening-answers/` |
| 7 | ✅ DONE 2026-11-08, merged PR #15 (`features/referrals/`, `/refer-earn`) — **Refer & Earn**: code/link/QR, Share on Facebook, referral rules, Share our Facebook page (brand icons), stats, wallet, bKash/Nagad cash-out, Referrals (status filter) / Earnings / Cashouts tabs, signup referral code. Also web's promo modal → Home popup (max once / 3 days, "Don't show again", only when program on; live reward amount, not web's hard-coded 300 BDT / laptops) + Home banner. Backend could add campaign fields so prize text isn't hard-coded. | `/jobseeker/refer-earn` (07-15) | `GET /referrals/me/dashboard/ · qr/ · referrals/?status= · earnings/`, `GET/POST /referrals/me/cashouts/`, `POST …/cashouts/{id}/cancel/`, `POST /referrals/me/facebook-share/`. `referral_code` at signup. |
| 8 | 🟡 BUILT 2026-11-07 (`features/verification/`, `/verification`) — **Job-seeker verification** (ID documents → badge) | `/jobseeker/verification` (09-12, 10-24) | `GET/PATCH /auth/verification/jobseeker/`, `POST/DELETE …/documents/`, `POST …/submit/`, `…/resubmit/` |
| 9 | 🟡 BUILT 2026-11-07 (auto-scan + card states + `ats_report_sheet.dart`) — **ATS resume score** | Resume page (10-25) | `POST /auth/profile/resumes/ats-check/ {resume_id, force}` |
| 10 | 🟡 BUILT 2026-11-07 (`dashboard_insights_section.dart` on Home) — **Dashboard insights** (pipeline, weekly activity, next steps) | dashboard (10-31) | `GET /dashboard/jobseeker/insights/` |
| 11 | 🟡 BUILT 2026-11-08 (`features/offers/`: Home + Plans banner, `/offer/:slug`, claim → checkout w/ auto coupon; modal pop-up ✅ 2026-11-18 `feature/offer_popup`, once a day per offer) — **Promotional offers** (top bar / modal / claim) | (10-20) | `GET /payment/offers/active/?placement=&audience=`, `GET /payment/offers/{slug}/`, `POST …/{slug}/claim/` |
| 12 | 🟡 BUILT 2026-11-07 ("Remote only" chip in All Jobs) — **Remote jobs** filter/page | `/remote-jobs` (08-30) | `GET /jobs/posts/?work_mode=remote` |
| 13 | 🟡 BUILT 2026-11-07 (`field_rules_provider.dart`, all profile forms) — **Profile field requirements** (required asterisks/validation from server) | (08-23) | `GET /auth/profile/jobseeker/field-requirements/` |
| 14 | ❌ NOT A GAP — **Start a new conversation** | web: only employers start chats (candidate cards / pipeline); job seekers reply only. App already matches. | — |

---

## 🟢 LOW — polish

- ✅ **Login `device_id`** (2026-11-07) — optional; web comment: "tells apart staff devices that share one Wi-Fi IP (Login tracking)". App sends a per-install UUID (`utils/device_id.dart`) on email login.
- ✅ **FCM token unregister on logout** (2026-11-07) — `POST /push/devices/unregister/ {token}` (found via OPTIONS) + local `deleteToken()`; on logout and account deletion.
- ✅ **Resume download** — already existed (resume card menu → Download).
- ✅ **Report employer UI** (2026-11-07) — flag button on Company detail. Also FIXED job report: app sent `job_post`/free-text reason/`details`; server expects `job_id`/reason code/`description` (≥10 chars). Shared `widgets/report_sheet.dart`.
- ✅ **Company follower count** (2026-11-08) — was already shown (Follow button, from `followers_count`); `/companies/{id}/followers/` is the employer-only "My Followers" list, not needed for job seekers. Now syncs the count from the follow/unfollow response (like web) instead of guessing ±1.
- ✅ **Job categories filter** (2026-11-08) — search filter used a hard-coded 11-item list missing e.g. Sales (most jobs), Human Resources, Management. Now loads the live `GET /jobs/categories/` list (40, sorted by open jobs; top 12 + "+N more"), labels formatted like web, built-in list as fallback. Fixed `getCategories()` parsing (`data.categories`).
- **Delete search history** — not possible.
- **Deep links** — no `/jobs/:slug` / `/companies/:slug` URL routes (needed for shared links + notifications).
- **Analytics** — web has GTM events (`sign_up`, `profile_complete`, `job_apply`, `cv_create`, `search`); app has none (Firebase Analytics is the natural fit).
- ✅ **Unreachable code** (2026-11-08) — removed the camera "scan printed CV" path (`/cv-scan` route, `OcrService`, `TextPdfBuilder`, `CvScanRepository`; packages `google_mlkit_text_recognition`, `image_picker`, `pdf` — ML Kit alone was 13.4 MB of the AAB) and `HowItWorksView`. Kept `CvScanFlow` as the review/save screen for One Click Resume (PDF CV parse — web parity). Web has no camera scan.
- ✅ **Toast / snackbar redesign** (2026-11-08, merged PR #16) — `utils/snack_utils.dart`: premium white card (shadow, coloured edge, icon badge, × inside, action button inside, shrinking time-left bar, swipe to dismiss). Success 2.5s, info 4s, error 5s, loading until replaced, push preview (title + body). New toast replaces the old one. "Copied" toast skipped on Android 13+ (system shows its own; `device_info_plus`). All 21 hand-built snackbars moved onto it; only the dev `.env` warning in `app.dart` stays raw.

---

## 🍎 iOS only (when iOS release is planned)

- **Apple Sign-In** ❌ — mandatory by App Store rules because Google + LinkedIn are offered.
- **iOS Firebase** ❌ — `firebase_options.dart` throws for iOS; `ios/Runner/GoogleService-Info.plist` is a placeholder. (Android FCM is fully wired.)

---

## Out of scope for mobile (web-only)

| Feature | Why |
|---|---|
| Employer portal, hiring pipeline, NidusTime | App is job-seeker only |
| Admin panel, moderation, analytics | Internal |
| C-suite / Executive opportunities (signup quiz, NDA, exec applications, C-suite dashboard/profile) | Separate `c_suite` user type — decide later if the app should support it |
| Traffic / Web-Vitals / servermon ingest, marketing stats `/r/:token/stats` | Web infrastructure |
| About, Career College, landing sections | Marketing pages |

---

## Quick Summary

| Pending Item | Priority | Effort |
|---|---|---|
| Delete account (+ deactivate / reactivate) | ✅ Built 2026-11-14 — test on real server | Low |
| Play Store tech prep (keystore, SHA-1, Gradle) | 🔴 High (Play Store) | Low–Medium |
| Interview invitations | ✅ Done | Medium–High |
| Support tickets | ✅ Done | Medium |
| Plan feature gates | ✅ Done | Medium |
| Anti-ghosting tracker | ✅ Done (PR #8) | Medium |
| Application detail | ✅ Done (PR #8) | Low–Medium |
| Refer & Earn (+ Home popup & banner) | ✅ Done (PR #15) | High |
| Job-seeker verification | ✅ Done (PR #11) | Medium–High |
| ATS resume score | ✅ Done (PR #9) | Low–Medium |
| Dashboard insights | ✅ Done (PR #10) | Medium |
| Promotional offers | ✅ Done (PR #14; shows when a job-seeker offer is live) | Medium |
| Remote jobs | ✅ Done (PR #9) | Low |
| Field requirements | ✅ Done (PR #12) | Low |
| New conversation | ❌ Not needed (web parity) | — |
| Toast / snackbar redesign | ✅ Done (PR #16) | Low |
| Low-priority polish (2 open: deep links, analytics) | 🟢 Low | Low each |
| Apple Sign-In, iOS Firebase | 🍎 iOS | Medium |
