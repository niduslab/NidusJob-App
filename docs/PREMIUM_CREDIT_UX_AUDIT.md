# Credit/Premium Warning Audit — NidusJob Job Seeker App

Tour of every credit-or-quota-gated action in `job_app/NidusJob-App/nidusjobapp` — checked whether the app warns the user before spending, and what happens when they run out. Verified against actual widget/repository code (line refs below), not assumptions. Snapshot date: 2026-08-03.

Scope: job seeker app only. Employer app (`job_app_employee/`) has no AI calls wired yet (all TODO stubs) — nothing to audit there.

## Score card

| Feature | Pre-action warning | Insufficient-quota UX | Verdict |
|---|---|---|---|
| AI Resume Builder | Yes | **Dead end** — "Try Again" only | Partial |
| AI Cover Letter (all 3 modes) | **Missing** | **Dead end** — "Try Again" only | Gap |
| AI Interview Prep | Yes | Good — dedicated screen + Upgrade Plan CTA | Good |
| Application Boost | Yes (confirm sheet) | Good — same pattern, Upgrade Plan CTA | Good |
| AI Match Analysis (skill gap) | **Missing** | **Missing** — generic error + Retry | Gap |
| External Job Save quota | Not consumed anywhere in app UI yet | n/a | Backend-only |
| Direct Message quota | Not consumed anywhere in app UI yet | n/a | Backend-only |
| CV Camera Scan / Parser | n/a — feature is free | n/a | Correct (no false warning) |
| AI Job Search / Recommendations | n/a — free | n/a | Correct |
| Resume ↔ Job free match (`resume_matcher_views`) | n/a — free | n/a | Correct |

## 1. Warned well — reference pattern

**AI Interview Prep** — `applied_jobs_view.dart:1780-1911`
- Before tap: "Generate 10 tailored interview questions... **Uses 1 interview prep credit.**"
- On 402: dedicated screen, gold icon, "No Interview Prep Credits", message from backend, **"Upgrade Plan" button** that pushes `PlansView`.
- `applications_repository.dart:107-113` explicitly catches `statusCode == 402` and maps to a hardcoded, clear message + `code: 'INSUFFICIENT_CREDITS'`.

**Application Boost** — `applied_jobs_view.dart:128-138, 1408-1497`
- Confirm sheet before any network call: "This will use 1 boost credit." User must tap "Yes, Boost."
- On 402: same `_showCreditsDialog` pattern with "No Boost Credits" title + Upgrade path (`applied_jobs_view.dart:176-190`).
- Terminology note (not a warning gap, just worth knowing): backend implements this as a **plan quota** (`boost_limit` / `FeatureUsage`, `jobs/all_views/job_application_views.py:1165-1234`), not an actual entry in the `UserCredits` wallet. App calls it a "credit" in copy for consistency with the rest of the UI — fine for users, but don't confuse it with the real AI-credit pool if you ever build a "buy more boosts" flow.

## 2. AI Resume Builder / AI Cover Letter — warned going in, no way out coming back

Apply sheet, `job_apply_sheet.dart`. Resume section (`_AiResumeExpandedContent`, ~line 1001) shows `_AiFeatureNotice`:
> "AI will analyze this job and craft a tailored resume from your profile. This uses AI credits from your subscription."

Cover Letter section (~line 1770-1946, all 3 sub-modes: from profile / from primary resume / from uploaded file) has the **same** `_AiBadge` "AI" pill in its header (line 1808) but **no `_AiFeatureNotice` block at all** — grep for `_AiFeatureNotice(` in the whole file returns exactly one hit, and it's the resume one. A user picking "Generate with AI" for the cover letter gets zero indication it costs a credit until it either succeeds or fails.

Both features share a worse problem on the failure side. When credits run out:
- Backend raises `business_logic_error(...)` (`resume_builder_views.py:88-98`, same pattern in `cover_letter_views.py`) → global RFC-7807 middleware wraps it with `title` + `detail` = the real "you don't have enough AI credits... upgrade or purchase" message.
- `ApiError.message()` (`utils/api_error.dart:25-56`) does correctly surface that combined message — so the text itself isn't lost.
- But the UI renders it through `_AiAssetState.error` (`job_apply_sheet.dart:1095-1105` for resume, `2173-2180` for cover letter), which is generic: an error row + a **"Try Again" button only**. No branch checks for a credit-specific error code, no "Upgrade Plan" button, nothing pointing at `PlansView`. A zero-credit user just keeps hitting the same wall on retry.

Compare that to Interview Prep and Boost, which both special-case the 402 and give an explicit upgrade path. Resume Builder and Cover Letter are the two highest-value AI features (they gate the actual job application) and have the weakest failure UX of the bunch.

## 3. AI Match Analysis ("skill gap insight") — no warning at all

`job_detail_view.dart:1735-1770` (`_MatchAnalysisCard._buildPrompt`), button labeled "Analyze My Fit":
> "Get a detailed AI analysis of how your profile and resume match this role — including strengths, gaps, and recommendations."

No mention of cost, no `_AiBadge`, no notice — reads like a free feature. It isn't: backend endpoint `/ai/resume-matcher/match/` routes to `ResumeJobMatchView` (`ai/urls.py:87` → `resume_job_match_views.py`), which enforces a **per-billing-cycle and per-scope quota** (`skill_gap_insight_uses_per_cycle`, `skill_gap_insight_uses_per_scope`, `_skill_gap_context()` at `resume_job_match_views.py:68-93`) via the plan's `skill_gap_insight_*` fields — separate from the AI-credit wallet, shown to the user elsewhere as "Match Analysis" remaining count on the Subscription screen (`subscription_view.dart:671`).

Failure side is also the weakest of anything audited: `job_repository.dart:302-315` (`runMatchAnalysis`) does no special-casing at all — any error, including quota-exhausted, falls through to generic `ApiError.message(e)` and renders via `_MatchAnalysisCard._buildError` (`job_detail_view.dart:1786-1812`) — plain red text + a "Retry" button. No distinction between "network hiccup" and "you're out of Match Analysis uses this cycle," no upgrade CTA.

This is the one feature in the whole app where a user can hit a paywall with **zero warning going in and zero explanation coming out.**

## 4. Where the balance actually IS shown — but only if the user goes looking

`subscription_view.dart:660-709` (`_CreditsGrid`) is the single place in the app that lays out all six quota types together:
- AI Credits (`credits.availableCredits`)
- Match Analysis (`credits.skillGapAnalysis`)
- Interview Prep (`credits.interviewQuestionCredits`)
- External Saves (`credits.externalJobSaveCredits`)
- Messages (`credits.directMessageCredits`)
- Job/App Boosts (`credits.jobBoostCredits` / `applicationBoostCredits`)

This is good — it's honest and complete. The gap is that it's a passive screen the user has to navigate to (Subscription tab), not something surfaced at the point of decision on the apply sheet, job detail page, or applications list. Only Interview Prep and Boost currently pull the "you're about to spend X" message down into the actual action screen; Resume Builder does it partially (in but not out); Cover Letter and Match Analysis do it nowhere.

Two of the six types shown in that grid — **External Saves** and **Messages** — don't appear to be consumed by any other screen in the app at all (`grep` for `external_job_save`/`direct_message` in `lib/` only hits the subscription model/view). Either those features aren't built yet on the app side, or they're gated server-side on endpoints the app doesn't call yet — worth confirming with backend which is true before assuming it's just a missing warning.

## Suggested fix priority

1. **Cover Letter notice** — copy the exact `_AiFeatureNotice` block already written for Resume Builder into the cover letter idle state. Ten-minute fix, same component exists.
2. **Match Analysis warning + quota-exhausted state** — add a one-line cost notice to `_buildPrompt`, and give `_buildError` a `isQuotaExceeded` branch (mirror `_buildError` in `applied_jobs_view.dart:1845-1911`) with an Upgrade Plan button.
3. **Resume Builder / Cover Letter error state** — check for the credit-insufficient case (backend already sends a distinguishable message; could match on substring or, better, have backend attach a stable `error_code` these views can check like `interview-questions` already does via HTTP 402) and swap "Try Again" for "Upgrade Plan" when the cause is exhausted credits, not a real failure.
