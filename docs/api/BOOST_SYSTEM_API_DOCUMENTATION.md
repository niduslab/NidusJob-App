# Boost System API Documentation

## Scope
This document covers the "Boost" feature for both Employers (Job Posts) and Job Seekers (Applications).
- Boosting logic and visibility enhancements
- REST API endpoints and cURL examples
- Response shapes and model fields
- Frontend wiring and UI logic (observed)
- Credit management (Job Boosts vs Application Boosts)

---

## Common API Context
- Base URL: `VITE_BACKEND_URL` / `BASE_URL`
- Transport: JSON over HTTPS
- Auth: Cookie-based session (`withCredentials: true`)
- Deducts credits upon successful POST.

---

## 1) Employer — Boost Job

### Endpoint
- Method: `POST`
- Path: `/jobs/posts/{job_id}/boost/`
- Auth: Required (Employer role)

### Request
- Path param: `job_id` (number/string)
- Body: None

### cURL
```bash
curl -X POST "${BASE_URL}/jobs/posts/123/boost/" \
  -H "Accept: application/json" \
  -b "sessionid=<your_session_cookie>"
```

### Success Response
```json
{
  "success": true,
  "message": "Your job has been boosted successfully.",
  "boosted_until": "2026-06-23T12:00:00Z"
}
```

### Notes
- Mark job as `is_boosted: true` in UI until `boosted_until` date.
- Deducts `job_boost_credits` from the employer's subscription/plan.
- Boosted jobs appear at the top of search results and have a special "Featured" or "Boosted" UI accent.

---

## 2) Job Seeker — Boost Application

### Endpoint
- Method: `POST`
- Path: `/jobs/applications/{application_id}/boost/`
- Auth: Required (Job Seeker role)

### Request
- Path param: `application_id` (number/string)
- Body: None

### cURL
```bash
curl -X POST "${BASE_URL}/jobs/applications/456/boost/" \
  -H "Accept: application/json" \
  -b "sessionid=<your_session_cookie>"
```

### Success Response
```json
{
  "success": true,
  "message": "Your application has been boosted successfully.",
  "boosted_until": "2026-06-23T12:00:00Z"
}
```

### Notes
- Deducts `application_boost_credits` from the job seeker's account.
- Boosted applications are prioritized in the Employer's applicant list.
- Adds `boost_bonus_points` (e.g., +10%) to the AI candidate score (seen in `ai_score` breakdown).

---

## 3) Boost Meta Info (Discovery)

When fetching lists (Employer Jobs or Job Seeker Applications), the `meta` field often contains boost availability:

```json
"meta": {
  "boost_info": {
    "boost_limit": 5,
    "boosts_used": 2,
    "boosts_remaining": 3
  }
}
```

---

## 4) User POV Flows

### Employer Boost Flow
1. Employer navigates to "Manage Jobs".
2. Taps the "Boost" button on a specific job card.
3. App shows a confirmation dialog: "Use 1 boost credit to feature this job for X days?"
4. On confirm: `POST /jobs/posts/{id}/boost/`.
5. Success: Job card updates with "Boosted" badge; `boosts_remaining` count decrements.

### Job Seeker Boost Flow
1. Job Seeker navigates to "My Applications".
2. Taps "Boost Application" on a job they've applied for.
3. App shows confirmation: "Boost your application to stand out to the employer?"
4. On confirm: `POST /jobs/applications/{id}/boost/`.
5. Success: Application shows "Boosted" status; UI reflects increased visibility.

---

## 5) Internal Stuffs & Logic

### Data Model Fields
- `is_boosted`: (Boolean) Indicates if the item is currently boosted.
- `boosted_until`: (ISO String) Expiration timestamp of the boost.

### AI Score Impact (Job Seeker)
Boosted applications receive a "Boost Bonus". The `ai_score` object in application details reflects this:
```json
"ai_score": {
  "final_score": 85,
  "boost_is_active": true,
  "boost_bonus_percent": 10,
  "boost_bonus_points": 7.5
}
```

### UI Styles
- **Badge:** Gold/Amber gradient background with white/dark-gold text.
- **Card Accent:** Thicker border or subtle outer glow (e.g., `AppColors.boostedGold1`).

---

## 6) Source References (Web)
- Service (Employer): `src/services/employer/jobs.ts` (`boostJob`)
- Service (Job Seeker): `src/services/jobseeker/applications.ts` (`boostApplication`)
- UI (Employer): `src/pages/Dashboard/Employer/AllJobList/AllJobList.tsx`
- UI (Job Seeker): `src/pages/Dashboard/JobSeeker/AppliedJobs/AppliedJobs.tsx`
- Dashboard Sidebar (Boost counts): `src/components/dashboard/DashboardSidebar.tsx`
