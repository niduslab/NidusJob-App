# Premium / Credit-Gated Features — NidusJob

Source: backend `job_back/job-backend-payment_gateway_ssl_flutter/` (Django). Verified against `ai/credit_utils.py`, each `ai/all_views/*.py`, `c_suite/services/unlock_service.py`, and `subscription_structure.md`. Cross-checked against Flutter job seeker app (`job_app/NidusJob-App/nidusjobapp`) to confirm what's actually wired in the UI. Employer app (`job_app_employee/`) is still a scaffold — its API calls are TODO stubs, so none of the employer-side gates below are live in that app yet.

Snapshot date: 2026-08-03. Re-verify against code before relying on this for a pricing decision — gating logic lives in the views, this doc is a summary of it.

## 1. Job seeker — credit-gated (1 credit each, deducted only on success)

| Feature | Endpoint(s) | Wired in app? |
|---|---|---|
| AI Cover Letter | `POST /ai/cover-letter/generate/`, `generate-from-profile/`, `generate-from-resume/` | Yes — apply sheet Step 2, `job_repository.dart` |
| AI Resume Builder / Tailoring | `POST /ai/resume-builder/generate/` | Yes — apply sheet Step 1, `job_repository.dart` |
| AI Interview Questions | `POST /ai/interview-questions/generate/` | Yes — `applications_repository.dart` |

Notes:
- `POST /ai/resume-builder/generate-pdf/` is **free** — it's just the JSON→PDF render step of the same flow, charge already happened at `generate/`.
- Credit check + deduction goes through `ai/credit_utils.py` (`ensure_jobseeker_ai_credit_available` / `consume_jobseeker_ai_credit`), except interview questions, which does the same check inline in `interview_question_views.py` against the same `UserCredits.available_credits` pool.
- Insufficient-credit error message always says: "upgrade your plan or purchase credits."

## 2. Job seeker — free (no credit, no subscription gate)

| Feature | Endpoint | Notes |
|---|---|---|
| CV Camera Scan / CV Parser | `POST /ai/cv-parser/parse/`, `.../one-click-profile-creation/parse/` | Confirms [[project_cv_camera_scan]] flow is free |
| AI Job Search | `POST /ai/search/jobs/` | |
| Search history / popular queries | `GET /ai/search/history/`, `.../popular-queries/` | |
| Job recommendations | `POST /ai/jobs/recommend-for-profile/` | Feed screen |
| Resume ↔ Job match analysis | `POST /ai/resume-matcher/match/` | No credit/subscription check found in `resume_matcher_views.py` |

## 3. Job seeker — plan-feature gated (not credit, backend-only right now)

| Feature | Endpoint | Gate |
|---|---|---|
| UBCF Recommendations | (UBCF endpoint) | `is_jobseeker_plan_feature_enabled(user, 'ubcf_recommendation_enabled')` — plan flag, not credit. No sign it's called from the Flutter app yet. |

## 4. Employer — credit-gated (backend exists; app not wired)

| Feature | Endpoint | Cost | Notes |
|---|---|---|
| AI Job Description Generator | `POST /ai/job-generator/generate/` | 1 credit | Comes from subscription pool, or `per_job_ai_credits` if employer is on a per-job plan (`ensure_employer_ai_credit_available` branches on `employer_model.current_model == 'per_job'`) |
| C-Suite Profile Unlock | (unlock service) | **2 credits** | `c_suite/services/unlock_service.py`, `UNLOCK_CREDIT_COST = 2`. Also rate-limited: `DAILY_UNLOCK_LIMITS` per tier + hourly cap. Free if profile already unlocked. |

## 5. Employer — subscription/plan gated (not credit)

| Feature | Endpoint | Gate |
|---|---|---|
| Top Candidate Recommendation | `POST /ai/jobs/top-candidates/` | Permission `can_use_ai_top_candidates`, quota/cache tied to employer owner account (team members trigger, owner pays) |
| Talent Pool Rediscovery | (job-to-profile recommendation) | Requires active employer subscription (`is_subscription_accessible`); 403 `NO_ACTIVE_SUBSCRIPTION` otherwise |
| Bulk Hiring Automation | `POST /ai/jobs/bulk-hiring/` | Plan field `bulk_hiring_mode_accuracy` + `bulk_hiring_scope_type` / `bulk_hiring_uses_per_scope` quota, not a per-use credit |

## Credit economics (from `subscription_structure.md`)

- Job seeker credits/period: Free 0, Basic 5, Standard 10, Professional 15 (monthly figures; quarterly/yearly scale up)
- Employer credits/period: Free 0, Basic 9, Standard 40, Professional 120
- Job seeker credit packages: 5/40৳, 10/80৳, 20/120৳ (BDT)
- Employer credit packages: 5/50৳, 10/90৳, 20/150৳ (BDT)
- Credit pools drain in order: `subscription_credits` → `purchased_credits` → `stored_credits` → `per_job_ai_credits`
- Purchased/stored credits don't expire on billing cycle; subscription credits do

## App-side UX for credit gating

`_AiFeatureNotice` (amber "costs AI credit" warning) + `_AiBadge` (gold pill) shown on every AI card in the apply sheet (`job_apply_sheet.dart`). Backend returns `{"error": "Insufficient AI credits", "details": "..."}` on 4xx — surfaced by mapping to the standard insufficient-credit UI state, not raw error text.

## Open questions / things to double check with backend if pricing changes

- Whether interview questions should be migrated onto `credit_utils.py` helpers instead of its inline check (currently duplicated logic, same effective behavior)
- Whether UBCF and bulk hiring will ever move from plan-gate to per-use credit (currently no credit cost, just plan/quota gate)
