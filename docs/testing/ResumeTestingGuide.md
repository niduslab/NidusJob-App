# Manual Testing Guide — Resume Feature (Live API)

## Prerequisites
- Flutter app running on a device/emulator with internet access
- Logged in as: `sourdico@gmail.com` / `Pass4455`
- Backend: `https://backend.nidusjob.com/api/v1`
- Test account has a populated profile (work experience, education, skills) so PDF generation has something to render

## Endpoints under test
| Action | Method + Path |
|---|---|
| List resumes | `GET /auth/profile/resumes/` |
| Upload resume | `POST /auth/profile/resumes/` (multipart `resume_file`) |
| Set primary | `PATCH /auth/profile/resumes/?resume_id={id}` (body `{set_as_primary: true}`) |
| Delete resume | `DELETE /auth/profile/resumes/` (body `{slot}`) |
| Generate PDF from profile | `POST /ai/resume-builder/generate-pdf/` (body `{data: <ResumeData>}` → `application/pdf` blob) |

---

## SECTION A — Resume Slots (Upload / Primary / Delete)

### Test A1: Open Resume Screen

**Steps:**
1. From the Profile screen, tap the **Resumes** tile (just under Certifications)

**Expected:**
- `ResumeView` opens at route `/resumes`
- White `AppHeader` titled "My Resumes" with a back button (no notification bell)
- A `_SlotProgressStrip` is visible directly under the header showing `N / 3 slots` and a green-filled progress segment per uploaded resume
- The "Build from profile" CTA card is visible at the top of the scroll area, followed by the `YOUR RESUMES` section and three slots (filled cards or empty placeholders)

**Fail conditions:**
- Header is dark green / shows a bell → revert: should use `AppHeader(showBell: false)`
- Slots fail to load → check cookies are persisted (`PersistCookieJar`)

---

### Test A2: Upload a Resume

**Steps:**
1. Tap an empty slot ("+ Upload")
2. Pick any `.pdf`, `.doc`, or `.docx` file from device storage
3. Wait for the upload to complete

**Expected:**
- Loading spinner appears in the `AppHeader` `actions` slot
- On success: a green `SnackBar` reads "Resume uploaded successfully", the empty slot becomes a `_ResumeCard` showing the filename, upload date, and an `ATS-friendly` chip
- Slot progress strip increments (e.g. `1 / 3 slots`)
- The first uploaded resume is automatically primary (green border + "Primary" badge on the card)

**Fail conditions:**
- File extension other than pdf/doc/docx is selectable → `file_picker` `allowedExtensions` is wrong
- Red snackbar with error message → check backend `multipart/form-data` parsing

---

### Test A3: Set Primary

**Steps:**
1. With ≥2 uploaded resumes, tap "Set as primary" on a non-primary card

**Expected:**
- Tapped card gets the green border + "Primary" badge
- Previously primary card loses the badge (sibling cards' `is_primary` flips locally without a refetch — the notifier reuses the `ResumeModel` for siblings via `copyWith`-style rebuild)

---

### Test A4: Delete a Resume

**Steps:**
1. Tap the trash icon on any uploaded card
2. Confirm in the dialog ("Delete")

**Expected:**
- Confirmation dialog with title "Delete resume?" and red "Delete" button
- On confirm: card is removed, slot becomes "+ Upload" empty placeholder
- Slot progress strip decrements

**Fail conditions:**
- Cancel button doesn't dismiss the dialog → check `Navigator.pop(ctx)` wiring
- Backend returns 405 → `DELETE` body must be sent as `data:` in Dio (not `queryParameters`)

---

## SECTION B — Build PDF from Profile (NEW)

This is the feature backed by `POST /ai/resume-builder/generate-pdf/`. The mobile mapper at `lib/src/features/resume/repository/resume_pdf_mapper.dart` converts `ProfileModel` + sections (work / education / skills / projects / certifications) into the web's `ResumeData` shape before sending.

### Test B1: Happy Path — Generate and Open PDF

**Steps:**
1. Open Resume screen (`/resumes`)
2. Tap the **Build** button on the "Build PDF from profile" CTA card at the top

**Expected:**
- Button shows a small white spinner; it is disabled while in flight
- After ~1–4 seconds the OS file viewer opens (Android: any installed PDF viewer / Google Drive PDF Viewer / Chrome; iOS: Quick Look)
- The PDF displays the user's profile data:
  - Name, email, phone, location from `ProfileModel`
  - Professional summary (if filled)
  - Skills grouped by category label (Web Development, Cloud Computing, etc.)
  - Work experience entries — company, position, dates, description
  - Education entries — institution, degree label (e.g. "Bachelor Degree"), field of study, end date as graduation
  - Projects with technologies + project/github links
  - Certifications with issuer + dates
- After dismissing the PDF viewer, the **Build** button returns to its idle state

**Verify (optional — devtools):**
- Inspect network: a single `POST /ai/resume-builder/generate-pdf/` with `Content-Type: application/json`, request body `{"data": {...}}`, response `application/pdf` of a few KB (typically 5–30 KB depending on profile completeness)
- The saved file lands in the app's temp directory as `<slugified_name>_<epoch_ms>.pdf` (e.g. `shahriar_kabir_arnab_1715990400000.pdf`)

**Fail conditions:**
- Spinner never resolves → check Dio timeout / cookie persistence
- Red SnackBar with "This field is required" → mapper is sending wrong shape; compare against `nidus-job-frontend/src/pages/Dashboard/JobSeeker/JobApplication/AIResumeBuilder/types.ts`
- PDF opens but content is empty → backend rendered the partial payload but profile had no data; populate the profile first
- "Couldn't open file" toast (Android) → `open_filex` failed; verify the package is installed and the temp file was actually written

---

### Test B2: Empty Profile — Graceful Fallback

**Steps:**
1. Sign in with a fresh account (or temporarily clear profile fields)
2. Tap **Build**

**Expected:**
- Request still succeeds (backend tolerates empty fields)
- Returned PDF shows just the user's name/email/empty skeleton — no crash, no client-side validation blocker

**Fail conditions:**
- Client throws before sending → mapper should default missing strings to `""` and lists to `[]`, never null

---

### Test B3: Concurrency — Spam Tap Protection

**Steps:**
1. Tap **Build** rapidly 4–5 times in a row before the first response returns

**Expected:**
- Button is disabled immediately on first tap (`isBuilding` flag drives `onPressed: null` and dim color)
- Only ONE network request fires
- Subsequent taps are absorbed by the disabled button

**Fail conditions:**
- Multiple requests in flight → the `resumePdfProvider` state isn't being watched correctly; check `ref.watch(resumePdfProvider).isLoading`

---

### Test B4: Error Handling — Network Down

**Steps:**
1. Enable airplane mode (or disconnect Wi-Fi)
2. Tap **Build**

**Expected:**
- After Dio timeout, a red SnackBar appears with a network error message (e.g. "Connection timed out" or similar from `ApiError.message`)
- Button returns to idle (re-enabled) so the user can retry

**Fail conditions:**
- Silent failure / no SnackBar → check `_buildPdfFromProfile` shows the snackbar when `err != null`

---

### Test B5: Session Expired Mid-Flow

**Steps:**
1. Manually invalidate cookies (e.g. log out from another device, or wait for token expiry)
2. Tap **Build**

**Expected:**
- 401 response → Dio interceptor refreshes the token via `nidus_refresh` cookie → request retries → PDF opens normally
- If refresh also fails: user is redirected to login (per the global auth-redirect router guard)

---

## SECTION C — FloatingNavBar Responsiveness Regression

The Resume screen does **not** render the FloatingNavBar (it's a child route off Profile). Still verify the nav bar across the bottom of Feed/Jobs/Profile/Settings at narrow widths since the resume route is reached through Profile.

### Test C1: 320dp Width Compact Mode

**Steps:**
1. Launch on a 320dp-wide device (Galaxy Fold cover, small phone, or emulator with `adb shell wm size 320x720`)
2. Land on Feed; scroll past content to see the nav bar

**Expected:**
- All 4 nav icons (Home, Jobs, Profile, Settings) are visible, none truncated
- The selected item shows ONLY its icon (no expanding label) — compact mode is active because `constraints.maxWidth < 360`
- The chat FAB is visible to the right of the pill with a small gap (~12dp)
- No yellow/black overflow warning stripes anywhere

**Fail conditions:**
- Selected item shows label "Settings" / "Profile" → compact-mode branch isn't engaging; check the `isCompact` threshold in `lib/src/widgets/floating_nav_bar.dart`
- Right edge of FAB is clipped → reduce `hMargin` further or shrink `fabSize`

---

### Test C2: ≥360dp Width Normal Mode

**Steps:**
1. Reset to a standard phone width (e.g. 390dp — iPhone 14 / Pixel 7)
2. Switch tabs

**Expected:**
- Selected nav item expands to show its label ("Home", "Jobs", "Profile", "Settings") with the animated pill
- Margins around the bar are ~40dp, gap between pill and FAB is ~40dp

**Fail conditions:**
- Compact mode is still active at 390dp → the `isCompact` threshold is too high; should be `< 360`

---

## Reference

| File | What it does |
|---|---|
| `lib/src/features/resume/repository/endpoints.dart` | Constants for both `resumes` and `generatePdf` paths |
| `lib/src/features/resume/repository/resume_pdf_mapper.dart` | Profile → `ResumeData` JSON builder |
| `lib/src/features/resume/repository/resume_repository.dart` | `generatePdf({resumeData, filenameSlug})` — POST, save bytes, return file path |
| `lib/src/features/resume/provider/resume_provider.dart` | `resumePdfProvider` exposes `buildAndOpen()` |
| `lib/src/features/resume/view/resume_view.dart` | `_BuildFromProfileCard` CTA + `_buildPdfFromProfile` action |
| `lib/src/widgets/floating_nav_bar.dart` | `LayoutBuilder` branch on `constraints.maxWidth < 360` |

### Web counterpart (cross-platform parity)
- `nidus-job-frontend/src/services/ai/resumeBuilder.ts` — `generateResumePDF(resumeData)`
- `nidus-job-frontend/src/pages/Dashboard/JobSeeker/JobApplication/AIResumeBuilder/types.ts` — canonical `ResumeData` shape the mobile mapper mirrors
