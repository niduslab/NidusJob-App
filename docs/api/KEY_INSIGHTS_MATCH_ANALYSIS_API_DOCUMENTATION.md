# Key Insights and Match Analysis API Documentation

## Scope
This document includes only:
- API documentation
- cURL examples
- end-to-end feature flow from user point of view
- source references

---

## Common API Context

- Base URL: `VITE_BACKEND_URL`
- Transport: JSON over HTTPS
- Auth: cookie-based session (`withCredentials: true`)
- Token refresh behavior: on `401`, client calls `POST /auth/login/token/refresh/` and retries

---

## 1) Key Insights API

### Endpoint
- Method: `GET`
- Path: `/jobs/posts/{job_id}/key-insights/`
- Auth: required

### Request
- Path param: `job_id` (number)
- Body: none

### cURL

```bash
curl -X GET "${BASE_URL}/jobs/posts/123/key-insights/" \
  -H "Accept: application/json" \
  -b "sessionid=<your_session_cookie>"
```

### Success Response (shape)

```json
{
  "job_id": 123,
  "job_title": "Frontend Developer",
  "company_name": "Example Inc",
  "has_applied": true,
  "job_insights": {
    "total_applications": 100,
    "shortlisted_count": 12,
    "interview_scheduled_count": 5,
    "profile_views_count": 40,
    "avg_applicant_experience": 3.4,
    "avg_ats_score_all_applicants": 68,
    "positions_count": 2,
    "applications_per_position": 50,
    "competition_level": "high",
    "recent_applications_24h": 7,
    "recent_applications_7d": 31,
    "application_deadline": "2026-06-10",
    "days_until_deadline": 20
  },
  "your_insights": {
    "application_status": "shortlisted",
    "your_ats_match_score": 76,
    "your_experience_years": 4,
    "profile_viewed": true,
    "profile_viewed_at": "2026-05-19T12:01:00Z",
    "applied_date": "2026-05-17",
    "days_since_applied": 4,
    "avg_ats_of_other_applicants": 68,
    "your_ats_vs_avg": 8,
    "your_experience_vs_avg": 0.6
  },
  "meta": {
    "benchmark_excludes_withdrawn": true,
    "generated_at": "2026-05-21T08:00:00Z"
  }
}
```

### Notes
- Response may come either as direct object or inside `data` wrapper.
- Some `your_insights` numeric fields can appear as numbers or object-style values with `difference`.

---

## 2) Match Analysis API

### Endpoint
- Method: `POST`
- Path: `/ai/resume-matcher/match/`
- Auth: required

### Request Body

```json
{
  "job_id": 123
}
```

### cURL

```bash
curl -X POST "${BASE_URL}/ai/resume-matcher/match/" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -b "sessionid=<your_session_cookie>" \
  -d '{"job_id":123}'
```

### Success Response (shape)

```json
{
  "match_score": 78,
  "match_level": "GOOD",
  "strengths": ["React", "TypeScript", "Problem solving"],
  "weaknesses": ["Testing depth"],
  "missing_skills": ["GraphQL", "Docker"],
  "recommendations": "Add GraphQL project. Improve Docker exposure.",
  "model_used": "...",
  "processing_time": 1.24,
  "request_id": "...",
  "success": true,
  "job_id": 123
}
```

### Notes
- This feature is available only for authenticated job seekers.
- On plan/usage limitation, backend can return an error message used by UI.

---

## 3) Total Flow (User POV)

### Key Insights flow
1. User opens a job details page.
2. User taps the `Key Insights` section.
3. App requests `GET /jobs/posts/{job_id}/key-insights/`.
4. If user has access, app shows competition and personal insight data.
5. If user does not have access, app shows locked/upgrade state.
6. If no data exists yet, app shows empty state.

### Match Analysis flow
1. User opens a job details page.
2. User taps `Match Analysis`.
3. If not logged in, user is asked to log in.
4. If logged in but not a job seeker, feature is blocked.
5. If eligible, app sends `POST /ai/resume-matcher/match/` with `job_id`.
6. On success, app shows score, strengths, weaknesses, missing skills, recommendations.
7. On error (for example plan limitation), app shows backend message and upgrade option.

---

## 4) Text-Based Diagrams

### Key Insights

```text
Job Details Page
  -> User taps Key Insights
    -> GET /jobs/posts/{job_id}/key-insights/
      -> Success + access: show insights
      -> Success + no access: show locked state
      -> Success + empty: show no insights message
      -> Error: show failure state
```

### Match Analysis

```text
Job Details Page
  -> User taps Match Analysis
    -> Check login
      -> Not logged in: prompt login
    -> Check role
      -> Not job seeker: block feature
    -> POST /ai/resume-matcher/match/ { job_id }
      -> Success: show analysis result
      -> Error: show backend error + upgrade option
```

---

## 5) Source References

- Key Insights contract and fetch: `src/services/jobs/index.ts`
- Match Analysis contract and fetch: `src/services/ai/resumeMatcher.ts`
- Job details feature flow and guards: `src/pages/Job/JobDetails.tsx`
- Match Analysis result modal UI flow: `src/pages/Job/JobSearchResult/components/JobMatchModal.tsx`
- Subscription query source: `src/hooks/payment/useCurrentSubscription.ts`
- Subscription service endpoint source: `src/services/payment/subscriptionPlans.ts`
- Credits field (`skill_gap_analysis`): `src/types/payment.ts`
- API client and refresh handling: `src/services/api-clients.ts`
- API error mapping utility: `src/utils/apiError.ts`
