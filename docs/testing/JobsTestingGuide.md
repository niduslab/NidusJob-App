# Manual Testing Guide — Jobs Feature (Live API)

## Prerequisites
- Flutter app running on a device/emulator with internet access
- Logged in as: `sourdico@gmail.com` / `Pass4455`
- Backend: `https://backend.nidusjob.com/api/v1`
- Jobs are loaded from `POST /api/v1/ai/jobs/recommend-for-profile/` — **no mock data**

---

## SECTION A — Feed Screen (Recommended Strip)

### Test 1: Jobs Load from Real API

**Steps:**
1. Log in and land on the **Feed** screen
2. Scroll down past the AI Resume banner

**Expected Result:**
- A `CircularProgressIndicator` briefly appears while the API call completes
- "Recommended for You" section header appears with a "See All" link
- Horizontal strip of real job cards loads — you should see NidusLab and Nidus Job positions (e.g. "AI Marketing Intern", "Junior Marketing Specialist", "Full-Stack Developer")
- Each card shows the **real company logo** loaded from `backend.nidusjob.com/media/...`

**Fail Conditions:**
- Cards still show Stripe/Linear/Notion/Vercel/Figma/Loom → mock data was not removed, check `job_repository.dart`
- Blank strip with no loading indicator → provider error, check Dio cookies

---

### Test 2: Company Logo Loads

**Steps:**
1. Observe the logo circle on each job card in the feed strip

**Expected Result:**
- NidusLab logo (`589070674_...jpg`) loads from the backend CDN
- Nidus Job logo (`nidusjob-987fa76d.png`) loads from the backend CDN
- If a logo URL is broken/empty, the first letter of the company name appears in dark green (`AppColors.primaryDark`) — no broken-image icon

---

### Test 3: Match Score is Real

**Steps:**
1. Look at the "AI Match" progress bar on each card

**Expected Result (approximate, from API):**
- AI Marketing Intern (NidusLab): **~44%** match
- AI Marketing Intern (Nidus Job): **~44%** match
- Junior Marketing Specialist: **~42%** match
- Full-Stack Developer (Laravel): **~40%** match
- AI Software Engineer Intern: **~36%** match

**Fail Condition:** Cards show 91%, 88%, 82% etc. → mock data is still active

---

### Test 4: Save/Unsave (Feed Strip)

**Steps:**
1. Tap the bookmark icon on any job card
2. Note the icon state (filled vs outlined)
3. Tap again to unsave

**Expected Result:**
- Toggle is **instant** (optimistic — no spinner)
- Saved: bookmark fills, background turns light green
- Unsaved: reverts to outlined bookmark, grey background
- Save state is **in-memory only** — resets on app restart (no persist endpoint yet)

---

### Test 5: Tap Card → Job Detail

**Steps:**
1. Tap anywhere on a job card (not the bookmark)

**Expected Result:**
- Job Detail screen slides in with the tapped job's real data
- Title, company, location all match what was shown on the card

---

### Test 6: "See All" Navigation

**Steps:**
1. Tap **"See All"** next to "Recommended for You"

**Expected Result:**
- Navigates to the Recommended Jobs screen
- Same real jobs listed vertically

---

## SECTION B — Recommended Jobs Screen

### Test 7: All Real Jobs Listed

**Steps:**
1. Open Recommended Jobs screen

**Expected Result:**
- All 7 jobs from the API are listed in order of match score (highest first)
- Each card shows: rounded-square company logo, job title, company name, optional badge, location (`Dhaka, Bangladesh`), salary (`Salary not disclosed`), match % pill

---

### Test 8: Field Mapping is Correct

For each job, verify the displayed values match the API response:

| API field | Displayed as | Example |
|---|---|---|
| `contract_type: "internship"` | "Internship" | AI Marketing Intern |
| `contract_type: "full_time"` | "Full-time" | Junior Marketing Specialist |
| `location: "onsite"` | "On-site" | all jobs |
| `city + country` | "Dhaka, Bangladesh" | all jobs |
| `experience_min: 0, max: 2` | "0–2 Years" | AI Marketing Intern |
| `experience_min: 0, max: 0` | "Entry Level" | AI Software Engineer Intern |
| `experience_min: 3, max: 5` | "3–5 Years" | Full-Stack Developer |
| No salary in API | "Salary not disclosed" | all jobs |

---

### Test 9: Badge Derivation

**Steps:**
1. Look at the badge pill on each card

**Expected Result:**
- Jobs with `match_score >= 85` → **"Hot"** badge (red background)
- Jobs posted within the last 3 days → **"New"** badge (green background)
- Older jobs with match < 85 → **no badge**

> With this test account's data, no job scores ≥ 85, so badges only appear on recently posted jobs.

---

### Test 10: Special Instructions Displayed (Detail only)

**Steps:**
1. Open the **AI Marketing Intern** (job_id 164) detail screen
2. Scroll to "Job Description"

**Expected Result:**
- Text reads: *"Make sure your profile is complete before applying for a job, as a complete profile will help us review your application more effectively."*
- **No HTML tags** visible — `<p>`, `<span>`, `style=` attributes are all stripped
- If `special_instructions` is `null` (e.g. Junior Marketing Specialist), description reads: *"No additional information provided."*

---

### Test 11: Pull to Refresh

**Steps:**
1. On Recommended Jobs screen, pull down to refresh

**Expected Result:**
- Refresh indicator appears
- API is called again (`POST /ai/jobs/recommend-for-profile/`)
- List reloads with fresh data
- Any saved state resets (save is in-memory, not persisted to API)

---

## SECTION C — Job Detail Screen

### Test 12: All Sections Render with Real Data

**Steps:**
1. Tap **AI Marketing Intern** (NidusLab, job_id 164)

**Expected Result (top to bottom):**
- **Title:** "AI Marketing Intern"
- **Company row:** NidusLab logo + "NidusLab" + "Dhaka, Bangladesh"
- **Meta row:** "Internship · On-site · 0–2 Years"
- **Salary row:** "Salary not disclosed" + applicant count ("0 Applicants")
- **Match Insight card:** circular arc at ~44%, label "Partial Match"
- **Match Insight rows (real API values):**
  - Skills Match: ~5%
  - Education Match: ~71%
  - Experience Match: 100%
- **Required Skills chips:** Digital marketing, Social media, Customer communication, Branding, Business development, Microsoft Office, Google Workspace, Canva, AI tool, Claude(marketing)
- **Job Description:** Plain text, no HTML tags
- **Sticky bottom:** "Apply Now →" button

---

### Test 13: Match Insight Uses Real Breakdown

**Steps:**
1. Open **Full-Stack Developer (Laravel/PHP)** detail (job_id 149)
2. Check the Match Insight breakdown rows

**Expected Result (from API `score_breakdown`):**
- Skills Match: ~10%
- Education Match: ~50%
- Experience Match: 100%

Compare with the AI Marketing Intern which has Skills Match ~5% and Education Match ~71% — they should differ, confirming the data is coming from the real API rather than derived from the overall match score.

---

### Test 14: Applicant Count Display

**Steps:**
1. Open **Junior Marketing Specialist** (total_applications: 1) detail
2. Open **AI Marketing Intern** job_id 111 (total_applications: 2) detail
3. Open **AI Marketing Intern** job_id 164 (total_applications: 0) detail

**Expected Result:**
- Shows "1 Applicants", "2 Applicants", "0 Applicants" respectively

---

### Test 15: Apply Now Button

**Steps:**
1. On any Job Detail screen, tap **"Apply Now →"**

**Expected Result:**
- A floating SnackBar appears: *"Apply feature coming soon — stay tuned!"*
- No navigation, no crash
- Button remains tappable (not disabled)

---

### Test 16: Save from Detail Syncs to List

**Steps:**
1. Open any job detail
2. Tap the bookmark icon in the top bar
3. Press back → go to Recommended Jobs list

**Expected Result:**
- The card for that job now shows a filled bookmark icon
- Navigate to Feed strip → same job shows filled bookmark there too
- All three views read from the same `recommendedJobsProvider` state

---

### Test 17: Back Navigation

**Steps (from Feed strip):**
1. Tap a card in the feed → Detail opens
2. Tap "← Detail Job"

**Expected Result:** Returns to Feed, scroll position preserved

**Steps (from Recommended list):**
3. Tap a card in the list → Detail opens
4. Tap "← Detail Job"

**Expected Result:** Returns to Recommended Jobs list, not Feed

---

## SECTION D — Error & Edge Cases

### Test 18: No Internet Connection

**Steps:**
1. Turn off Wi-Fi / mobile data
2. Open the Feed screen (or pull to refresh)

**Expected Result:**
- Feed strip area shows `CircularProgressIndicator` briefly, then disappears (error state renders `SizedBox.shrink()` — the section becomes empty)
- Recommended Jobs screen shows "Something went wrong: ..." error message
- No crash

**Recovery:**
- Turn internet back on
- Pull to refresh on Recommended Jobs screen → data loads

---

### Test 19: Session Expiry (Logged-Out State)

**Steps:**
1. Log out via Settings
2. Try to navigate directly to `/jobs/recommended` via deep link

**Expected Result:**
- GoRouter auth redirect fires → user lands on Login screen
- No jobs data is fetched while logged out

---

### Test 20: Route Guard — Detail Without Job Object

**Steps:**
1. Navigate directly to `/jobs/detail` without passing a `JobModel` via `extra:`

**Expected Result:**
- Router redirect sends user to Feed (`/`)
- No blank screen or crash

---

## SECTION E — Null Safety (Missing Data Visibility Rules)

Each section in the Job Detail screen only renders if it has real data. Use these tests to verify nothing blank or broken appears.

### Test 21: Job Description Hidden When Absent

The API fields `special_instructions` is `null` for some jobs (e.g. Junior Marketing Specialist, Senior Marketing Specialist).

**Steps:**
1. Open **Junior Marketing Specialist** (job_id 165) detail screen

**Expected Result:**
- **No "Job Description" heading** and no text block below it — the section is completely absent
- The page ends after the Skills chips (or after Match Insight if skills were also empty)

**Fail Condition:** A "Job Description" heading appears with empty space, or with the text "No additional information provided."

---

### Test 22: Job Description Shown When Present

**Steps:**
1. Open **AI Marketing Intern** (NidusLab, job_id 164) detail screen
2. Scroll to the bottom

**Expected Result:**
- "Job Description" heading is visible
- Text reads: *"Make sure your profile is complete before applying for a job, as a complete profile will help us review your application more effectively."*
- No HTML tags (`<p>`, `<span>`, `style=`) visible anywhere

---

### Test 23: Salary Row Hidden When No Data

The current API returns no salary fields. The salary row is only shown if the job has salary data OR an applicant count.

**Steps:**
1. Open **AI Marketing Intern** (job_id 164, `total_applications: 0`)

**Expected Result:**
- No salary row visible — neither "Salary not disclosed" text nor the avatar stack appears

**Steps:**
2. Open **Junior Marketing Specialist** (job_id 165, `total_applications: 1`)

**Expected Result:**
- Salary row is visible because applicant count is present
- Shows avatar stack + "1 Applicants"
- No salary amount shown (salary fields are null)

> When the backend adds salary fields, the salary amount will auto-appear in this row without any code change.

---

### Test 24: Match Insight Hidden When No Score

If a job has no `match_score` in the API (hypothetical future case):

**Expected Result:**
- The entire "Match Insight" card is not rendered — no empty white box

> Currently all jobs from `recommend-for-profile` include a match_score, so this section always shows for this endpoint.

---

### Test 25: Skills Section Hidden When Empty

If `required_skills` is an empty list or contains only blank strings:

**Expected Result:**
- No "Required Skills" heading appears
- No empty chip area rendered

> All current jobs have skills, but the `_stripHtml` on empty skill strings also filters out blank entries.

---

### Test 26: Company Logo Fallback — Empty Company Name

If the API ever returns an empty `company_name` string:

**Expected Result:**
- Logo circle shows **"?"** instead of crashing with a `RangeError`
- This is safe in all three views: Job Detail, Recommended Jobs list, Feed strip

---

### Test 27: Empty Location Hidden

If `city` and `country` are both absent from the API response:

**Expected Result:**
- The location line under the company name in the detail view does not render
- No empty grey line below the company name

> Currently all jobs include city and country, so location always shows "Dhaka, Bangladesh".

---

### Null Safety Summary Table

| Section | Visible when | Hidden when |
|---|---|---|
| Job Description | `description.isNotEmpty` | `special_instructions` is null or empty after HTML strip |
| Salary row | `salaryMin != null` OR `salaryMax != null` OR `applicantCount != null` | All three are null |
| Match Insight card | `matchPercent != null` | No `match_score` in API |
| Skills section | `skills.isNotEmpty` | `required_skills` is empty or all blank |
| Location line | `location.isNotEmpty` | `city` and `country` both absent |
| Company logo | `companyLogoUrl != null` | Shows letter fallback |
| Badge pill | `badgeText != null` | match < 85 and posted > 3 days ago |

---

## SECTION F — Data Verification (Cross-Check with API)

Run this curl to verify what the app should show:

```bash
curl -s -c /tmp/c.txt -X POST https://backend.nidusjob.com/api/v1/auth/login/ \
  -H "Content-Type: application/json" \
  -d '{"email":"sourdico@gmail.com","password":"Pass4455"}' > /dev/null

curl -s -b /tmp/c.txt -X POST \
  https://backend.nidusjob.com/api/v1/ai/jobs/recommend-for-profile/
```

The app should show exactly these 7 jobs in this order:

| # | Title | Company | Match |
|---|---|---|---|
| 1 | AI Marketing Intern | NidusLab | 43.87% → **44%** |
| 2 | AI Marketing Intern | Nidus Job | 43.53% → **44%** |
| 3 | Junior Marketing Specialist | NidusLab | 42.33% → **42%** |
| 4 | Senior Marketing Specialist | NidusLab | 42.33% → **42%** |
| 5 | AI Marketing Intern | NidusLab | 40.17% → **40%** |
| 6 | Full-Stack Developer (Laravel/PHP) | NidusLab | 39.70% → **40%** |
| 7 | AI Software Engineer Intern | NidusLab | 35.56% → **36%** |

---

## Known Limitations

| Feature | Status |
|---|---|
| Apply Now | No backend endpoint yet — shows SnackBar placeholder |
| Save/unsave | In-memory only — resets on app restart |
| Job detail endpoint | No `GET /jobs/{id}/` — detail data comes from the recommendations list via GoRouter `extra:` |
| Job filter button | Visible in Recommended Jobs header, not wired up yet |
| Flag / Share icons | Visible in Detail top bar, not wired up yet |
| Salary | Not in API response — always shows "Salary not disclosed" |
| Pagination | API supports pages but app requests all at once (page_size default = 20) |
