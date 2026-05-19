# Job Seeker Feature Audit — Mobile vs Web

_Last updated: 2026-05-19_

---

## Implemented on Mobile ✅

| Feature | Notes |
|---|---|
| Auth — login, signup, OTP, forgot/reset/change password | Complete |
| Feed / Home screen | Recommended jobs strip + AI resume banner |
| All Jobs | Browse + search + pagination |
| Recommended Jobs | AI-matched list + match score card |
| Job Detail | Full detail, skills, match insight, apply bar |
| Job Apply sheet | **UI complete — API not wired yet** |
| Saved Jobs | List + toggle save from all job views |
| Applied Jobs | List + status filter tabs (submitted / in review / shortlisted / accepted / rejected / withdrawn) |
| External Jobs | Manually tracked applications |
| Search | Search sheet + results page |
| Companies list | Browse + search |
| Company Detail | Follow + save buttons, open positions |
| Profile — view + edit | Personal info, about, work exp, education, skills, projects, certs |
| Resume management | Upload, set primary, delete, generate PDF from profile |
| Settings | Basic settings screen |
| Legal | Privacy policy + terms |

---

## Not Yet Implemented ❌

| Feature | Priority | Notes |
|---|---|---|
| **Job application submission** | 🔴 High | `job_apply_sheet.dart` UI is done — needs `applyToJob()` in repository and `_submit()` wired. CLAUDE.md has integration plan. |
| **Notifications** | 🔴 High | Web has a full notification center. Mobile has zero. |
| **Application detail view** | 🟠 Medium | After applying, user views what resume/cover letter was sent, full status timeline. Web has `ApplicationDetailsModal`. |
| **Saved companies page** | 🟠 Medium | Save button exists in company detail but no "My Saved Companies" list page. |
| **Following companies page** | 🟠 Medium | Follow button works but no "Companies I Follow" list page. |
| **Dashboard stats** | 🟡 Low-medium | Web shows applied/viewed/shortlisted counts + application progress. Could integrate into feed screen. |
| **AI Interview Prep** | 🟡 Low-medium | After applying, AI generates interview prep material. Web has `InterviewPrepModal`. |
| **CV parse on signup** | 🟡 Low-medium | Web lets users upload CV during signup to auto-fill profile. Mobile is manual-entry only. |
| **AI Resume Builder (editable)** | 🟡 Low | Web has full editor + live preview after generation. Mobile generates PDF only, no editing. |
| **Messages / Chat** | 🟡 Low | Web has messages page. Needs backend work too. |
| **Payments / Credits / Pricing** | 🔵 Separate track | Needs payment gateway integration. |

---

## User Flows

### 1. New User Onboarding
1. Opens app → **Login screen**
2. Taps "Sign up" → **Signup screen** (name, email, password)
3. Submits → **OTP screen** (6-digit code sent to email)
4. Enters OTP → lands on **Feed screen** (home tab)

### 2. Browsing & Finding Jobs
**From feed:**
1. Opens app → **Feed screen**
2. Sees "Recommended Jobs" horizontal strip → taps a card → **Job Detail**
3. Or taps "See All" on the strip → **Recommended Jobs** (vertical full list)

**From All Jobs tab:**
1. Taps "All Jobs" tab in bottom nav → **All Jobs screen**
2. Scrolls or types in search bar → results update live
3. Taps a job card → **Job Detail**

**From Search:**
1. Taps search icon (anywhere) → **Search sheet** slides up (text input)
2. Types query → taps submit → **Search Results screen**
3. Taps a result → **Job Detail**

### 3. Job Detail → Apply
1. Arrives at **Job Detail**
2. Scrolls through: company, location, salary, match score, skills, description
3. Taps "Apply Now" bar at the bottom → **Job Apply sheet** (3-step modal)
   - Step 1: Pick a resume from uploaded resumes
   - Step 2: Add / generate cover letter (or skip)
   - Step 3: Review + Submit
4. _(API not wired yet — submit does nothing currently)_

### 4. Saving a Job
1. On any job card or **Job Detail** → taps bookmark icon
2. Job is toggled saved/unsaved (optimistic update)
3. To view saved jobs: taps "Saved" from wherever it's surfaced → **Saved Jobs screen**
4. Taps a saved job card → **Job Detail**

### 5. Tracking Applications
1. Navigates to **Applied Jobs** screen
2. Sees all submitted applications with status chips (Submitted / In Review / Shortlisted / Accepted / Rejected / Withdrawn)
3. Taps filter tabs at the top to narrow by status
4. Taps an application card → fetches job detail → navigates to **Job Detail**
5. _(No dedicated application detail view yet — tapping opens the job itself, not the application)_

### 6. External Job Tracking
1. Navigates to **External Jobs** screen
2. Sees jobs applied to outside NidusJob (LinkedIn, etc.)
3. Taps "+" to add a new external application manually
4. Taps a card to open the external URL in browser

### 7. Profile Editing
1. Taps **Profile** tab in bottom nav → **Profile screen**
2. Sees completion ring + section cards (About, Work Experience, Education, Skills, Projects, Certifications)
3. Taps edit icon on any section → inline edit page slides in
4. Edits and saves → section updates immediately

### 8. Resume Management
1. From **Profile** → taps "Resumes" section → **Resume screen**
2. Sees up to 3 resume slots
3. Taps "+" to upload a PDF resume
4. Taps ⭐ on a resume to set it as primary
5. Taps "Build from profile" → app generates a PDF from their profile data → opens in device PDF viewer

### 9. Companies
1. From feed or navigation → **Companies list** screen
2. Searches or scrolls → taps a company card → **Company Detail**
3. Sees company info, follower count, open positions
4. Taps Follow / Save buttons (state updates immediately)
5. Taps an open position → **Job Detail**
6. _(No "My Saved Companies" or "Following" list pages yet)_

### 10. Settings & Account
1. Taps **Settings** tab → **Settings screen**
2. Can change password, view legal pages, log out

---

## Gaps in User Flows (from the missing features)

| Gap | Impact |
|---|---|
| After applying, user has no confirmation screen or application detail to revisit | High — user doesn't know if submission worked |
| No notifications — user never learns of status changes (shortlisted, accepted) in-app | High — kills re-engagement |
| Saved/Following companies have no dedicated list — buttons work but are effectively hidden | Medium |
| Profile auto-fill from CV not available on signup — friction to complete profile | Medium |
