# Manual Testing Guide — All Jobs Feature

## Prerequisites
- Flutter app running on a device/emulator with internet access
- Logged in as a valid job seeker account
- Backend: `https://backend.nidusjob.com/api/v1`

---

## SECTION A — Navigation & Entry

### Test 1: Jobs Tab Opens All Jobs Screen

**Steps:**
1. Open the app and land on the Feed (Home) screen
2. Tap the **Jobs** icon in the bottom navigation bar

**Expected:**
- Navigates to the All Jobs screen (`/jobs/all`) with no slide animation
- App bar shows "All Jobs" title with a search field below
- A loading spinner appears briefly, then a list of jobs loads
- Bottom nav bar shows "Jobs" text (label only, no icon) in the selected pill

**Fail conditions:**
- Still navigates to "Recommended Jobs" → `floating_nav_bar.dart` still has old route
- Slide animation plays → route should use `NoTransitionPage`

---

### Test 2: Back Button Behaviour

**Steps:**
1. Navigate to All Jobs via the bottom nav bar
2. Tap the back arrow in the top-left of the app bar (if visible)

**Expected:**
- Navigates back to Home (`/`), not a blank/error screen
- If no back arrow is shown (correct for top-level nav), this test passes automatically

---

## SECTION B — Job List

### Test 3: Job Cards Load from Real API

**Steps:**
1. Open All Jobs screen
2. Wait for the list to load

**Expected:**
- Real job cards appear (NidusJob/NidusLab positions or other real postings)
- Each card shows: company logo (or initial fallback), job title, company name, type chips, location, posted time, skills
- Count strip below the app bar shows e.g. "24+ jobs available"

**Fail conditions:**
- Mock data (Stripe, Linear, Figma) appears → check `JobRepository.getAllJobs`
- Blank list with no error → check `AllJobsState.error` in provider

---

### Test 4: Tap Job Card Opens Detail

**Steps:**
1. Tap any job card in the list

**Expected:**
- Navigates to Job Detail screen for that job
- Back button on detail screen returns to All Jobs list

---

### Test 5: Save / Unsave Job

**Steps:**
1. Tap the bookmark icon on any job card
2. Observe the icon state change
3. Pull to refresh the list

**Expected:**
- Bookmark icon fills immediately (optimistic update)
- After refresh, bookmark state persists (confirmed by backend)

**Fail condition:**
- Bookmark reverts after a moment → API call failed, check `toggleSaveJob` in repository

---

## SECTION C — Search

### Test 6: Search Filters the List

**Steps:**
1. Tap the search field in the app bar
2. Type "developer"
3. Wait ~500 ms (debounce)

**Expected:**
- List resets to a loading spinner, then shows only jobs matching "developer"
- Count strip updates to e.g. `3 results for "developer"`
- Search sends `GET /api/v1/jobs/posts/?search=developer&page=1`

---

### Test 7: Clear Search Restores Full List

**Steps:**
1. Enter any search term
2. Tap the × (clear) button that appears in the search field

**Expected:**
- Search field clears
- Full job list reloads (no search param in request)
- Count strip returns to "N+ jobs available"

---

### Test 8: Search with No Results

**Steps:**
1. Type a nonsense string in the search field, e.g. `zxzxzxzx`

**Expected:**
- Empty state shows: search-off icon + `No results for "zxzxzxzx"` + "Try a different search term."

---

## SECTION D — Pagination

### Test 9: Load More on Scroll

**Steps:**
1. Open All Jobs (ensure there are more than one page of results)
2. Scroll to the bottom of the list

**Expected:**
- A small `CircularProgressIndicator` appears at the bottom of the list
- New job cards are appended below the existing ones
- Spinner disappears when the next page finishes loading

**Fail condition:**
- App freezes or crashes → check `loadMore()` guard conditions in `AllJobsNotifier`

---

### Test 10: Pull to Refresh

**Steps:**
1. Pull down on the job list

**Expected:**
- `RefreshIndicator` spinner appears
- List resets to page 1 and reloads
- Current search query is preserved

---

## SECTION E — Error Handling

### Test 11: Network Error State

**Steps:**
1. Disable network on the device
2. Navigate to All Jobs (or refresh)

**Expected:**
- Error state displays: wifi-off icon + error message text + **Retry** button
- Tapping Retry attempts the fetch again

---

## SECTION F — Bottom Nav Bar

### Test 12: Nav Bar Selected Item — Text Only

**Steps:**
1. Observe the bottom nav bar from any of the four main screens

**Expected:**
- The **active** tab shows its **text label only** (no icon) inside the green pill
- The **three inactive** tabs show their **icon only** (no label)
- Switching tabs animates smoothly (icon fades out / text fades in)
- No overflow error appears in the debug console

### Test 13: Nav Bar on Narrow Screen (360 dp or less)

**Steps:**
1. Use an emulator with screen width ≤ 360 dp
2. Navigate between tabs

**Expected:**
- No overflow warnings in the Flutter debug console
- All four items are visible and tappable
