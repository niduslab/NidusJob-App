# NidusJob Mobile App — Features Completed
**Last Updated:** July 8, 2026  
**Compared against:** NidusJob Web (`nidus-job-frontend`) — same backend at `backend.nidusjob.com/api/v1`

---

## 1. Onboarding & Launch
- Splash screen with auth state detection
- Onboarding walkthrough (multi-slide)
- "How It Works" explainer screen
- Auth redirect logic: unauthenticated → Login, authenticated on auth route → Feed

---

## 2. Authentication
- Email/password **Sign Up** with OTP email verification
- Email/password **Sign In**
- **Forgot Password** → OTP → Reset Password flow
- **Change Password** (for logged-in users)
- **Google Sign-In** (GoogleAuthService + `/auth/social/google/exchange-token/`)
- **Logout** with full session and RevenueCat cleanup
- Cookie-based session persistence across app restarts
- Token auto-refresh
- Employer accounts blocked with clear error message (job seeker only app)

---

## 3. Profile Management
- View and edit full profile (name, email, phone, headline, bio, location)
- Profile photo **upload**
- Profile photo **delete** (Remove Photo button)
- **Work Experience** — add, edit, delete
- **Education** — add, edit, delete
- **Skills** — add, edit, delete
- **Projects** — add, edit, delete
- **Certifications** — add, edit, delete
- Profile completion **ring visualization** on profile page
- **AI CV Parser** — one-click profile auto-fill from uploaded resume (`/ai/cv-parser/one-click-profile-creation/parse/`)

---

## 4. Resume Management
- Upload up to **3 resume slots**
- Set a resume as **primary**
- **Delete** individual resumes
- **AI Resume PDF Generation** — builds a professional PDF from profile data, saves to device, opens natively (`/ai/resume-builder/generate-pdf/`)

---

## 5. Job Discovery & Feed
- **Home Feed** with greeting, AI resume banner, and recommended jobs strip
- **All Jobs** — paginated vertical list with live API data and loading skeletons
- **Recommended Jobs** — "See all" view with AI match percentage badges
- **Job Detail** — full job info: company, title, salary, deadline, description, required skills, education requirements
- **Match Insight Card** — AI score breakdown per job
- **Match Percentage Badge** on job cards and detail
- **Save / Unsave** jobs (toggle)
- **Report Job** — reason chips + details submitted to backend

---

## 6. Job Application (3-Step Apply Sheet)
- **Step 1 — Resume Selection:**
  - Skip
  - AI-Tailored Resume (generates job-specific resume via `/ai/resume-builder/generate/`)
  - Select from saved resumes
  - Upload from device

- **Step 2 — Cover Letter:**
  - Skip
  - Write manually
  - AI from profile (`/ai/cover-letter/generate-from-profile/`)
  - AI from saved resume (`/ai/cover-letter/generate-from-resume/`)
  - AI from uploaded file (`/ai/cover-letter/generate/`)
  - Upload from device

- **Step 3 — Review & Submit**
  - Shows selected resume + cover letter summary
  - Submits to `/jobs/applications/apply/`

- AI generation uses `_AiBadge` (gold pill) and `_AiFeatureNotice` (credits warning)
- "Next" button gated — AI steps require successful generation before proceeding
- **Already Applied guard** — when "Apply Now" is tapped, calls `GET /jobs/applications/check/` first; shows spinner, blocks duplicate submission with error snackbar, falls through silently on network error so user is never blocked

---

## 7. My Applications
- **Applied Jobs** list with status (pending, accepted, rejected, etc.)
- Interview scheduling information displayed
- **Boost Application** — increases visibility via `/jobs/applications/{id}/boost/`
- **Withdraw Application** — "Withdraw Application" button shown on `submitted` and `under_review` cards only; opens a confirmation bottom sheet; calls `DELETE /jobs/applications/{id}/`; per-card spinner while in-flight

---

## 8. Saved Jobs
- Dedicated **Saved Jobs** view with full job cards
- Infinite scroll
- Remove from saved, apply from list

---

## 9. External Jobs
- View externally sourced job listings
- **Delete** external saved job entries

---

## 10. AI Job Search
- **AI-powered search** — queries `/ai/search/jobs/` with natural language
- **Filter sheet** — title, location, job type, salary range, experience level
- Animated rotating placeholder in search bar
- **Search history** — loads past queries from `/ai/search/history/`
- **Popular queries** — loads trending searches from `/ai/search/popular-queries/`

---

## 11. Companies
- **Browse All Companies** — search, filter, follow/save toggles
- **Company Detail** — name, logo, description, open positions, follower count
- **Follow / Unfollow** company
- **Save / Unsave** company
- **Following Companies** — dedicated list view
- **Saved Companies** — dedicated list view

---

## 12. Messaging & Chat
- **Conversations list** — all threads, last message preview, unread count badge
- **Chat Thread** — full message history, send messages
- **Real-time** via WebSocket (auto-reconnect with exponential backoff)
- Unread count updates live
- **Global Floating Chat Button** — visible on all authenticated screens (except auth, messaging, shell tabs)

---

## 13. Notifications
- **Notifications list** — paginated, infinite scroll
- **Mark as read** on tap (auto)
- **Mark all as read**
- **Delete individual** notification
- **Delete all** notifications (trash icon in AppBar)
- **Notification preferences** — toggle channels (email, in-app)
- Notification tap routing: job match → Recommended Jobs, application update → Applied Jobs, interview → Applied Jobs

---

## 14. Subscription & Payments
- **Current subscription** view — plan name, price, billing date, usage breakdown, credits inventory
- **Available plans** — all subscription tiers with features comparison
- **Purchase / Upgrade** plan via RevenueCat in-app purchase
- **Per-job plans** — separate section showing per-application pricing
- **Buy per-job plan** directly from plans screen
- **AI Credit packages** — view and purchase credit packs
- **Apply coupon code** to subscription
- **Billing history** — past transactions and invoices
- **Cancel subscription** — button shown on active subscriptions (calls `/payment/subscription/cancel/`)
- RevenueCat fully integrated (user identification, purchase handling, logout cleanup)

---

## 15. Settings
- Link to Edit Profile
- Link to Notification Settings
- Link to Subscription management
- Terms of Service (web view)
- Privacy Policy (web view)
- **Sign Out** with full session cleanup

---

## 16. Navigation & Global UI
- **4-tab floating pill nav bar** — Feed, Jobs, Companies, Settings
- `AppColors.primaryDark` (dark green) for headers and nav bar
- Responsive scaling via `LayoutBuilder`
- **Loading skeletons** (shimmer) on all major list screens
- Real-time **notification bell** with unread badge in app headers
- WebSocket auto-reconnect (max 20 retries)

---

## Summary Table

| Area | Status |
|------|--------|
| Onboarding & Splash | ✅ Complete |
| Email/Password Auth | ✅ Complete |
| Google Sign-In | ✅ Complete |
| OTP Verification | ✅ Complete |
| Forgot / Reset Password | ✅ Complete |
| Full Profile CRUD | ✅ Complete |
| AI CV Parser | ✅ Complete |
| Resume Upload & Management | ✅ Complete |
| AI Resume PDF Generator | ✅ Complete |
| Job Feed & Discovery | ✅ Complete |
| Job Detail with AI Match | ✅ Complete |
| 3-Step Apply Sheet + Already Applied Guard | ✅ Complete |
| AI Resume Tailoring (Apply) | ✅ Complete |
| AI Cover Letter (Apply) | ✅ Complete |
| Report Job | ✅ Complete |
| My Applications + Withdraw | ✅ Complete |
| Saved Jobs | ✅ Complete |
| External Jobs | ✅ Complete |
| AI Job Search + Filters | ✅ Complete |
| Search History & Popular | ✅ Complete |
| Companies Browse & Detail | ✅ Complete |
| Follow / Save Companies | ✅ Complete |
| Real-time Chat & Messaging | ✅ Complete |
| Notifications (full) | ✅ Complete |
| Subscription & Plans | ✅ Complete |
| Per-Job Plans & Purchase | ✅ Complete |
| Credits & Coupon | ✅ Complete |
| Billing History | ✅ Complete |
| Cancel Subscription | ✅ Complete |
| Settings & Legal | ✅ Complete |
