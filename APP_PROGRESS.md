# NidusJob Mobile - Development Progress & Roadmap

This document tracks the current status of the NidusJob mobile Flutter application. It mirrors the web platform feature-by-feature and serves as a guide for what has been implemented and what remains.

---

## 📊 Overall Status Summary

| Feature | Status | Notes |
|---|---|---|
| **Authentication & Identity** | 100% | Full auth flow, session persistence |
| **Profile & Resume Management** | 95% | All CRUD, PDF generation, AI parsing |
| **Job Discovery** | 95% | Recommended feed, search, company browse, saved jobs |
| **Job Application** | 90% | Submit wired, AI resume/cover letter pending |
| **User Settings** | 100% | Notifications, password, subscription, billing |
| **Chat & Messaging** | 0% | Not started |
| **Employer Features** | 0% | Not started |
| **AI Features (Advanced)** | 15% | Resume tailoring & cover letter generation endpoints TBD |
| **Payment & Credits** | 60% | Subscription view complete, purchase/upgrade flow pending |

---

## ✅ Completed Features

### 1. Authentication & Identity — 100%
**Endpoints:** `/auth/register/`, `/auth/login/`, `/auth/verify-otp/`, `/auth/forgot-password/`, `/auth/reset-password/`, `/auth/profile/change-password/`

- [x] User registration with role selection (job seeker / employer)
- [x] Email/password login with cookie-based session (HTTP-only)
- [x] OTP verification for account activation
- [x] Forgot password → reset password flow (3-step)
- [x] Session persistence via `PersistCookieJar` (auto-login on restart)
- [x] Logout with session cleanup
- [x] Change password from settings

**Files:** `features/auth/` | **Status:** Production-ready

---

### 2. Profile & Resume Management — 95%
**Endpoints:** `/auth/profile/`, `/auth/profile/resumes/`, `/ai/resume-builder/generate-pdf/`

**Profile CRUD:**
- [x] View profile with completion ring and breakdown (work, education, skills, projects, certifications)
- [x] Edit profile sections (experience, education, skills, projects, certifications)
- [x] One-click profile creation via AI CV parsing (resume upload → auto-fill fields)

**Resume Management:**
- [x] 3-slot PDF upload system with primary/secondary/tertiary slots
- [x] Set primary resume
- [x] Delete resume
- [x] ATS score display (grade + checklist + recommendations)
- [x] Resume PDF generation from profile (maps profile sections → ResumeData → `/ai/resume-builder/generate-pdf/`)
- [x] PDF saved to temp directory and opened via `open_filex`

**Files:** `features/profile/`, `features/resume/` | **Status:** Production-ready, minor Polish pending (CV parser edge cases)

---

### 3. Job Discovery — 95%
**Endpoints:** `/ai/jobs/recommend-for-profile/`, `/jobs/posts/`, `/jobs/posts/{slug}/`, `/auth/profile/saved-jobs/toggle/`, `/jobs/posts/?company_id=...`

**Recommended Jobs Feed:**
- [x] Live recommended jobs list (POST `/ai/jobs/recommend-for-profile/`)
- [x] Job card with match score badge, save toggle, company info
- [x] Infinite scroll with pagination
- [x] Shimmer skeleton loading state
- [x] Save/unsave toggle (optimistic, reverts on failure)

**Job Details:**
- [x] Detail page per job (GET `/jobs/posts/{slug}/`)
- [x] Full job description (HTML parsing + section rendering)
- [x] Required skills (max 8 shown, expandable "See more")
- [x] Education requirements
- [x] Match Insight card (circular progress, skills/education/experience breakdown)
- [x] Salary range display
- [x] Application deadline and positions count
- [x] Company logo and location
- [x] Follow/save/apply buttons in header

**Job Search & Browse:**
- [x] All Jobs view with search and pagination
- [x] Saved Jobs dedicated view (filtered list of bookmarked jobs)
- [x] Applied Jobs tracking view
- [x] External Jobs view (jobs from external sources)

**Company Browse:**
- [x] Companies list with logo, name, open positions count
- [x] Company detail view with description, location, website
- [x] **NEW:** Company Jobs tab — loads real jobs via GET `/jobs/posts/?company_id=...` (replaces static placeholder)
- [x] Tap job to open JobDetailView

**Files:** `features/jobs/`, `features/companies/`, `features/saved_jobs/`, `features/applications/`, `features/external_jobs/` | **Status:** Production-ready

---

### 4. Job Application — 90%
**Endpoints:** `/jobs/applications/apply/`, `/ai/resume/tailor/` (TBD), `/ai/cover-letter/generate/` (TBD)

**Apply Flow:**
- [x] Apply button on job detail (disabled if already applied or job closed)
- [x] 3-step bottom sheet modal: Resume → Cover Letter → Review
- [x] Resume selection: pick from saved resumes or AI-tailored (AI shows "coming soon")
- [x] Cover letter options: skip, manual input, or AI-generated (AI shows "coming soon")
- [x] Submit via POST `/jobs/applications/apply/` (multipart: job ID, resume ID, cover letter text)
- [x] Success: sheet dismisses, button changes to "Applied" (non-tappable, green checkmark)
- [x] Failure: red SnackBar with error message, sheet stays open for retry
- [x] Optimistic state update: local `isApplied=true` + sync recommendations list

**AI Features (Pending):**
- [ ] AI Resume Tailoring: POST `/ai/resume/tailor/` (reshape resume for specific job)
- [ ] AI Cover Letter Generation: POST `/ai/cover-letter/generate/` (craft letter based on profile + job)

**Files:** `features/jobs/view/job_apply_sheet.dart`, `features/jobs/provider/`, `features/jobs/repository/` | **Status:** Core submit complete; AI flows pending backend endpoints

---

### 5. User Settings — 100%
**Endpoints:** `/jobs/notifications/preferences/`, `/auth/update-password/`, `/payment/subscription/current/`, `/payment/history/`, `/payment/subscription/history/`

**Settings Hub:**
- [x] Account card (avatar, name, email)
- [x] Navigation tiles to 4 subsections
- [x] Sign-out dialog with confirmation

**Notification Preferences:**
- [x] Email notifications toggle
- [x] Push notifications toggle
- [x] 10 notification type toggles (applicant, status, accepted, rejected, interview, deadline, closed, recommended, profile viewed, discount coupon)
- [x] Quiet hours: toggle, time-picker for start/end (24-hour format)
- [x] Saves optimistically, reverts on API failure

**Change Password:**
- [x] Old password field
- [x] New password field with inline validation (strength rules)
- [x] Confirm password field
- [x] Submit with error/success feedback
- [x] Success → green SnackBar, redirect to settings

**My Subscription:**
- [x] Plan card: tier name, billing cycle, status badge (Active/Grace Period/Inactive), expiry date, days left, amount paid
- [x] Job posts usage bar (X / limit used with progress indicator)
- [x] Plan features list (checkmark icon + feature text, max 8 items shown)
- [x] Credits grid: 6 credit types (AI, Match Analysis, Interview Prep, External Saves, Messages, Boosts)
- [x] Free plan fallback: "Upgrade to unlock AI credits" banner when all credits = 0

**Billing History:**
- [x] Payment records table: amount, status (VALID/other), purpose, card issuer, date, transaction ID
- [x] Plan activity timeline: subscription transitions (from → to plan), amount, proration credit, date
- [x] Empty states for each section

**Files:** `features/notifications/`, `features/settings/`, `features/subscription/` | **Status:** Production-ready

---

## 🚧 In-Progress / Next Steps

### Job Application — AI Features (High Priority)
- [ ] **AI Resume Tailoring:** Implement POST `/ai/resume/tailor/` endpoint integration
  - Input: resume ID, job ID
  - Output: tailored resume PDF or text
  - UI: Step 1 in apply sheet → "AI Resume" option → show result
  
- [ ] **AI Cover Letter Generation:** Implement POST `/ai/cover-letter/generate/` endpoint integration
  - Input: profile + job description or resume ID + job ID
  - Output: generated cover letter text
  - UI: Step 2 in apply sheet → "AI Cover Letter" option → show result

### Subscription & Payment (Medium Priority)
- [ ] **Upgrade / Change Plan Flow:** Allow users to select a different plan and proceed to checkout
- [ ] **Payment Processing:** Integrate checkout (SSLCommerz / Stripe, per web implementation)
- [ ] **Invoice History:** Download past invoices
- [ ] **Usage Analytics:** Show detailed credit consumption per feature

### Saved & Applied Jobs (Polish)
- [ ] **Empty state** for Saved Jobs list (when no jobs bookmarked)
- [ ] **Sync behavior:** Ensure save toggle on detail → updates list view automatically

---

## ⏳ Roadmap / Not Started

### Chat & Messaging — 0%
- [ ] Chat list view (active conversations)
- [ ] Chat detail view (message thread)
- [ ] Real-time message sync (WebSocket or polling)
- [ ] Message notifications

### Employer Features — 0%
- [ ] Employer dashboard (stats: applications, posts, profile views)
- [ ] Job posting flow (create, edit, publish, close job)
- [ ] Applications management (view candidates, move through pipeline, send messages)
- [ ] Candidate profile view (from employer perspective)

### Advanced AI Features — 0%
- [ ] AI Interview Preparation (generate Q&A per job)
- [ ] AI Job Matcher feedback (why this match score, what skills to develop)
- [ ] Skill gap analysis (compare profile skills vs job requirements)

### Notifications & Push (Advanced)
- [ ] Set up FCM (Firebase Cloud Messaging) for push delivery
- [ ] In-app notification center (all notifications in one view)
- [ ] Notification deeplinks (tap notification → open relevant screen)

---

## 🛠 Technical Guideline Reminders

- **Architecture:** Follow `model → repository → provider → view` pattern strictly
- **State Management:** Use Riverpod `AsyncNotifier` for async data; `AsyncValue` for UI binding
- **API Pattern:** All repositories return `FutureEither<T>` (Either from fpdart)
- **Loading States:** Use Shimmer skeletons for list/card loading; `CircularProgressIndicator` for actions
- **Error Handling:** Show errors in SnackBar; allow retry without losing user input
- **Navigation:** Use `go_router` with typed routes; pass data via `extra:` parameter
- **Design:** Always reference `NidusJob-App\Extrenal Assets\UI.dart` for layout/colors/typography
- **Trailing Slashes:** All Django endpoints require `/` (e.g., `/jobs/`, not `/jobs`)
- **Cookies:** HTTP-only, auto-managed by Dio; no manual token headers needed

---

## 📋 Completed Tasks (Recent)

- ✅ **Companies feature:** Real job listing per company
- ✅ **Settings feature:** 4 complete subsections (notifications, password, subscription, billing)
- ✅ **Apply integration:** Full API wiring for job submission
- ✅ **Feed bugfix:** Overflow in company card (dynamic content handling)
- ✅ **Documentation:** API docs for apply and settings endpoints

---

## 📝 Long-term Considerations

- **Push Notifications:** Integrate FCM for real-time job alerts, application updates
- **Performance:** Optimize image caching, lazy-load lists, profile completion calculation
- **Animations:** Add page transitions, save/apply button feedback animations
- **Testing:** Unit tests for auth, repository calls; widget tests for key screens
- **Accessibility:** Add semantic labels, contrast checks, screen reader support
- **Analytics:** Track user flows (apply rate, job view duration, saved job conversion)
