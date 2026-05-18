# NidusJob Web API Reference

Derived from `nidus-job-frontend/src/services/`. Every endpoint listed here is
actively called by the React web app. Endpoints are relative to the base URL.

---

## Base URL

```
https://backend.nidusjob.com/api/v1
```

Environment variable on the web side: `VITE_BACKEND_URL`

---

## HTTP Client Configuration

The web frontend uses a single shared **axios** instance (`services/api-clients.ts`):

```ts
axios.create({
  baseURL: VITE_BACKEND_URL,        // https://backend.nidusjob.com/api/v1
  headers: { "Content-Type": "application/json" },
  withCredentials: true,            // required — sends HttpOnly cookies cross-origin
})
```

### Auth cookies

| Cookie | Purpose |
|---|---|
| `nidus_access` | Short-lived JWT access token — HttpOnly, set by backend |
| `nidus_refresh` | Long-lived refresh token — HttpOnly, set by backend |

No tokens are stored in `localStorage` or sent in headers manually — the browser
sends cookies automatically on every request because `withCredentials: true`.

### Automatic token refresh (401 interceptor)

On any **401** response the interceptor:
1. Queues all in-flight requests
2. POSTs `POST /auth/login/token/refresh/` (no body — relies on `nidus_refresh` cookie)
3. On success: dispatches `auth:token-refreshed` event, replays the queued requests
4. On failure: dispatches `auth:logout-required`, rejects the queue

Auth endpoints (`/auth/login/`, `/auth/register/`, `/auth/logout/`,
`/token/refresh/`) are excluded from this interceptor to avoid infinite loops.

### Django trailing slash

All Django REST Framework endpoints **require** a trailing slash. Requests
without it will receive a 301 redirect or 404.

---

## Authentication

### Register

```
POST /auth/register/
```

**Body:**
```json
{
  "email": "user@example.com",
  "password": "SecurePass123#",
  "password_confirm": "SecurePass123#",
  "user_type": "job_seeker | employer",
  "full_name": "...",          // job_seeker only
  "phone_number": "+880...",   // job_seeker only
  "company_name": "..."        // employer only
}
```

**200:**
```json
{ "success": true, "message": "Registration successful! OTP has been sent to your email.", "email": "...", "user_id": 42 }
```

---

### Login

```
POST /auth/login/
```

**Body:** `{ "email": "...", "password": "..." }`

**200:** Sets `nidus_access` + `nidus_refresh` HttpOnly cookies.

---

### Logout

```
POST /auth/logout/
```

No body. Clears cookies server-side.

---

### Token Refresh

```
POST /auth/login/token/refresh/
```

No body required — `nidus_refresh` cookie is sent automatically.

---

### OTP Verify

```
POST /auth/verify-otp/
```

**Body (registration):** `{ "email": "...", "otp": "123456", "purpose": "registration" }`

**Body (password reset):** `{ "email": "...", "otp": "123456", "purpose": "password_reset" }`

---

### Resend OTP

```
POST /auth/resend-otp/
```

**Body:** `{ "email": "..." }`

---

### Forgot Password

```
POST /auth/forgot-password/
```

**Body:** `{ "email": "..." }`

---

### Reset Password (after OTP)

```
POST /auth/update-password/
```

**Body:** `{ "email": "...", "new_password": "...", "new_password_confirm": "..." }`

---

### Change Own Password (logged-in)

```
POST /auth/update-password/
```

**Body:** `{ "old_password": "...", "new_password": "...", "new_password_confirm": "..." }`

---

## Job Seeker Profile

### Get Profile

```
GET /auth/profile/jobseeker/
```

**200:** `data.data` or `data` — includes `user`, `referral`, `profile_completed`.

**Key response fields:**
```json
{
  "id": "...",
  "user_id": 42,
  "email": "...",
  "professional_headline": "...",
  "professional_summary": "...",
  "current_job_title": "...",
  "current_company": "...",
  "years_of_experience": 3,
  "current_salary": null,
  "expected_salary": null,
  "date_of_birth": "1995-01-01",
  "gender": "male",
  "address": "...",
  "country": "BD",
  "city": "Dhaka",
  "state": "...",
  "zip_code": "...",
  "profile_urls": ["https://linkedin.com/..."],
  "preferred_job_types": ["full_time"],
  "preferred_locations": ["Dhaka"],
  "notice_period_days": 30,
  "profile_image": "https://...",
  "profile_completed": 72,
  "user": { "id": "...", "email": "...", "first_name": "...", "last_name": "...", "full_name": "..." },
  "referral": { "eligible": true, "code": "ABC123", "referral_link": "...", "total_referred_users": 2 }
}
```

---

### Update Profile

```
PATCH /auth/profile/jobseeker/
Content-Type: application/json   (or multipart/form-data when uploading profile_image)
```

JSON body: any subset of profile fields.

Multipart body: when `profile_image` (File) is included, all fields are form
strings; arrays are JSON-stringified.

---

### Profile Completion Breakdown

```
GET /auth/profile/jobseeker/completion-breakdown/
```

**200:**
```json
{
  "total_completion": 72,
  "breakdown": {
    "basic_info":           { "score": 20, "max": 20, "percentage": 100, "label": "Basic Info" },
    "personal_details":     { "score": 10, "max": 15, "percentage": 67,  "label": "Personal Details" },
    "professional_profile": { "score": 8,  "max": 15, "percentage": 53,  "label": "Professional Profile" },
    "work_experience":      { "score": 15, "max": 20, "percentage": 75,  "label": "Work Experience" },
    "education":            { "score": 10, "max": 15, "percentage": 67,  "label": "Education" },
    "skills":               { "score": 9,  "max": 15, "percentage": 60,  "label": "Skills" }
  }
}
```

---

### Job Seeker Dashboard Stats

```
GET /dashboard/jobseeker/
```

**200:**
```json
{
  "filter_applied": "all_time",
  "job_seeker_id": 42,
  "total_applications":   { "total": 12, "current_month": 3, "last_month": 2, "percentage_change": 50, "trend": "positive" },
  "total_interviews":     { "total": 4, ... },
  "profile_views":        { "total": 87, ... },
  "rejected_applications":{ "total": 2, ... }
}
```

---

## Resumes (Job Seeker)

### List Resumes

```
GET /auth/profile/resumes/
```

**200:** `data.data[]` or `data[]`
```json
[
  {
    "id": 1, "user_id": 42, "email": "...",
    "resume_file": "https://...", "original_filename": "cv.pdf",
    "display_name": "My Resume", "slot": 1, "is_primary": true,
    "ats_scores": {}, "uploaded_at": "2026-05-17T10:00:00Z"
  }
]
```

`meta` (may be present): `{ "available_slots": 2, "max_profile_resumes": 3 }`

---

### Upload Resume

```
POST /auth/profile/resumes/
Content-Type: multipart/form-data
```

| Field | Required | Description |
|---|---|---|
| `resume_file` | Yes | PDF / DOC / DOCX file |
| `display_name` | No | Custom label |

**201:** `{ "success": true, "message": "Resume uploaded successfully", "data": { ...ResumeResponse } }`

---

### Set Primary

```
PATCH /auth/profile/resumes/?resume_id={id}
```

**Body:** `{ "set_as_primary": true }`

Mobile and web both use this shape (resume_id as query string, `set_as_primary` flag in body).

---

### Update Display Name

```
PATCH /auth/profile/resumes/
```

**Body:** `{ "resume_id": 1, "display_name": "New Title" }`

---

### Delete Resume

```
DELETE /auth/profile/resumes/
```

**Body (sent as axios `data:`):** `{ "slot": 1 }`

> Django DRF requires the body via the `data:` option — cannot use `params`. Same
> pattern in Dio on the Flutter side.

---

### Download Resume (by slot)

```
GET /jobs/download-resume/{slot}/
responseType: blob
```

Returns raw file bytes.

---

## Work Experience

```
GET    /auth/profile/work-experience/          # list
POST   /auth/profile/work-experience/          # create
PATCH  /auth/profile/work-experience/{id}/     # update
DELETE /auth/profile/work-experience/{id}/     # delete
```

**Create/Update body:**
```json
{
  "job_title": "Software Engineer",
  "company_name": "Acme Corp",
  "employment_type": "full_time",
  "start_date": "2022-01-01",
  "end_date": null,
  "is_current": true,
  "description": "..."
}
```

**Response** includes `experience_id`, `email`, all fields, timestamps.

---

## Education

```
GET    /auth/profile/education/
POST   /auth/profile/education/
PATCH  /auth/profile/education/{id}/
DELETE /auth/profile/education/{id}/
```

**Create/Update body:**
```json
{
  "degree": "bachelor",
  "institution_name": "BUET",
  "field_of_study": "Computer Science",
  "start_date": "2016-01-01",
  "end_date": "2020-12-31",
  "is_current": false,
  "grade": "3.8",
  "description": "..."
}
```

**Response** includes `education_id`, all fields, timestamps.

---

## Skills

```
GET    /auth/profile/skills/
POST   /auth/profile/skills/
PATCH  /auth/profile/skills/{id}/
DELETE /auth/profile/skills/{id}/
```

**Create/Update body:**
```json
{
  "skill_name": "Flutter",
  "proficiency_level": "expert",
  "years_of_experience": 3,
  "skills_category": "Mobile Development"
}
```

**Response** includes `skill_id`, `email`, all fields, timestamps.

---

## Projects

```
GET    /auth/profile/projects/
POST   /auth/profile/projects/
PATCH  /auth/profile/projects/{id}/
DELETE /auth/profile/projects/{id}/
```

**Create/Update body:**
```json
{
  "project_name": "NidusJob",
  "project_description": "...",
  "project_url": "https://...",
  "github_url": "https://github.com/...",
  "technologies_used": ["Flutter", "Django"],
  "start_date": "2024-01-01",
  "end_date": null,
  "is_ongoing": true
}
```

**Response** includes `project_id`, `email`, all fields, timestamps.

> Note: `GET` response may be nested as `data.data.projects[]` or `data.data[]`
> or a direct array.

---

## Certifications

```
GET    /auth/profile/certifications/
POST   /auth/profile/certifications/
PATCH  /auth/profile/certifications/{id}/
DELETE /auth/profile/certifications/{id}/
```

**Create/Update body:**
```json
{
  "certification_name": "AWS Certified Developer",
  "issuing_organization": "Amazon",
  "issue_date": "2024-03-01",
  "expiration_date": "2027-03-01",
  "does_not_expire": false,
  "credential_id": "ABC123",
  "credential_url": "https://..."
}
```

> Field name is `issue_date` (not `issued_date`).

**Response** includes `certification_id`, `email`, all fields, timestamps.

---

## Saved Jobs

### Toggle Save

```
POST /auth/profile/saved-jobs/toggle/
```

**Body:** `{ "job_id": 149 }`

**200:** `{ "success": true, "message": "Job saved", "is_saved": true }`

---

### List Saved Jobs

```
GET /auth/profile/saved-jobs/
```

**200:** `{ "success": true, "data": [ ...SavedJobResponse[] ] }`

---

## External Saved Jobs

Used to track jobs from external sites (LinkedIn, Indeed, etc.) in the app.

### List

```
GET /auth/profile/external-saved-jobs/
```

**200:** `data.data[]` or `data[]`
```json
[
  {
    "id": 1,
    "job_title": "Flutter Developer",
    "original_job_url": "https://linkedin.com/jobs/...",
    "company_name": "TechCorp",
    "job_description": "...",
    "parsed_location": "Dhaka",
    "parsed_job_type": "Full Time",
    "parsed_skills": ["Flutter", "Dart"]
  }
]
```

---

### Save an External Job

```
POST /auth/profile/external-saved-jobs/
```

**Body:**
```json
{
  "job_title": "Flutter Developer",
  "original_job_url": "https://linkedin.com/jobs/12345",
  "company_name": "TechCorp",
  "job_description": "..."
}
```

**201:** `{ "success": true, "message": "...", "data": { ...ExternalJobResponse } }`

---

### Delete

```
DELETE /auth/profile/external-saved-jobs/{id}/
```

---

## Jobs (Public)

### Job Detail (by ID or slug)

```
GET /jobs/posts/{id_or_slug}/
```

Slug format: `{title-kebab}-{city-kebab}-{id}` using Django `slugify` rules
(lowercase, spaces→hyphens, drop `[^a-z0-9-]`).

**200:** `data.data` or `data` — full job object including `screening_questions`,
`is_applied`, `is_withdrawn`, `company_logo`, `key_responsibilities`, `benefits`.

---

### List Jobs (by company)

```
GET /jobs/posts/?company_id={id}
```

Response: `results[]`, `data[]`, or direct array.

---

### Screening Questions for a Job

```
GET /jobs/posts/{jobId}/screening-questions/
```

**200:** `ScreeningQuestion[]`
```json
[{ "id": 1, "question_text": "...", "question_type": "yes_no", "is_required": true, "order": 1 }]
```

`question_type` values: `text | yes_no | multiple_choice | checkbox`

---

### Job Categories

```
GET /jobs/categories/
```

**200:** `JobCategory[]` — `{ "id": 1, "name": "Software Engineering", "slug": "software-engineering" }`

---

### Job Key Insights

```
GET /jobs/posts/{jobId}/key-insights/
```

**200:** `data.data` or `data`
```json
{
  "job_id": 149,
  "has_applied": true,
  "job_insights": {
    "total_applications": 87, "shortlisted_count": 12,
    "competition_level": "high", "recent_applications_24h": 5,
    "application_deadline": "2026-06-01", "days_until_deadline": 14
  },
  "your_insights": {
    "application_status": "under_review", "your_ats_match_score": 78,
    "avg_ats_of_other_applicants": 65
  }
}
```

---

### External Link Tracking

```
GET  /jobs/external-links/stats/?job_id={id}         # returns { statistics: { total_clicks } }
POST /jobs/external-links/track-click/               # body: { external_url, purpose, job_id, context_data? }
```

---

### Category Name Check

```
GET /jobs/categories/check-name/?category_name={encoded}
```

**200:** `{ "exists": false, "can_request": true, "message": null }`

---

### Request Category Access

```
POST /jobs/categories/request-access/
```

**Body:** `{ "category_name": "Blockchain Dev", "request_reason": "..." }`

---

### Report a Job Post

```
POST /auth/reports/job-post/
```

**Body:** `{ "job_id": 149, "reason": "scam", "description": "..." }`

`reason` values: `spam | scam | inappropriate | duplicate | incorrect_info | discriminatory | harassment | copyright | other`

---

### Landing Page Data

```
GET /jobs/landing/
```

**200:** `{ "featured_jobs": [...], "top_companies": [...] }`

Each `FeaturedJob` has `job_id`, `job_slug`, `job_title`, `company_name`, `plan_tier`, `is_boosted`, `is_saved`.
Each `TopCompany` has `company_id`, `company_slug`, `company_name`, `open_positions`, `plan_tier`.

---

## Job Applications (Job Seeker)

### Application Status Values

`submitted | under_review | shortlisted | interview_scheduled | rejected | accepted | withdrawn | silver_candidate`

---

### My Applications

```
GET /jobs/applications/my-applications/?sort_by=-applied_date&status={status}
```

**200:**
```json
{
  "success": true,
  "data": [ ...JobApplication[] ],
  "meta": { "total_applications": 12, "submitted": 3, "under_review": 5, ... },
  "pagination": { "total_count": 12, "page": 1, "page_size": 20, "total_pages": 1 }
}
```

---

### Application Detail

```
GET /jobs/applications/{applicationId}/
GET /jobs/applications/job/{jobId}/          # by job ID
```

---

### Check Application Status

```
GET /jobs/applications/check/?job_id={idOrSlug}
```

**200:**
```json
{ "success": true, "data": { "job_id": 149, "is_applied": true, "application_id": 77, "application_status": "shortlisted" } }
```

---

### Apply for Job

```
POST /jobs/applications/apply/
Content-Type: multipart/form-data
```

| Field | Required | Description |
|---|---|---|
| `job` | Yes | Job ID (string) |
| `resume_id` | No | ID of an uploaded resume slot |
| `resume_file` | No | Raw file upload if not using a slot |
| `cover_letter` | No | Cover letter text |
| `cover_letter_file` | No | Cover letter as file |

**201:** `{ "success": true, "message": "Applied successfully", "application_id": 77 }`

---

### Submit Screening Answers

```
POST /jobs/applications/{applicationId}/screening-answers/submit/
```

**Body:**
```json
{
  "answers": [
    { "question": 1, "answer_boolean": true },
    { "question": 2, "answer_text": "5 years" }
  ]
}
```

---

### Withdraw Application

```
DELETE /jobs/applications/{applicationId}/
```

---

### Boost Application

```
POST /jobs/applications/{applicationId}/boost/
```

**200:** `{ "success": true, "boosted_until": "2026-05-24T00:00:00Z" }`

---

## AI Features

All AI endpoints require cookie auth. All use `POST` unless noted.

### Job Recommendations

```
POST /ai/jobs/recommend-for-profile/
```

Optional query param: `?search={query}`. No request body needed.

**200:** `data.data.recommendations[]` — list of `RecommendedJob` with `match_score`.

---

### AI Job Search

```
POST /ai/search/jobs/?search_query={q}&location_query={loc}&job_type={type}&experience_level={lvl}&education={edu}&pay_range={range}&job_category={cat}&page={n}&page_size={n}
```

No body.

**200:** `{ "results": [...SearchJob[]], "search_metadata": { "search_id": "abc123", "query": "..." } }`

---

### Get Cached Search Results

```
GET /ai/search/jobs/{searchId}/
```

---

### Search Suggestions

```
GET /ai/search/popular-queries/    # cached 15 min client-side; returns { popular_queries: [{query, count}] }
GET /ai/search/history/            # user's recent searches; returns { search_history: [{query, timestamp}] }
```

---

### Resume Builder — Generate from Job

```
POST /ai/resume-builder/generate/
```

**Body:** `{ "job_id": 149 }`

**200:** `{ "data": <ResumeData & { filename? }>, "message": "..." }`

Returns a `ResumeData` object tailored to the specific job.

---

### Resume Builder — Generate PDF

```
POST /ai/resume-builder/generate-pdf/
```

**Body:** `{ "data": <ResumeData> }`

**200:** `application/pdf` blob (5–30 KB). Tolerates empty/partial fields.

`ResumeData` shape: `nidus-job-frontend/src/pages/Dashboard/JobSeeker/JobApplication/AIResumeBuilder/types.ts`

---

### Resume Matcher

```
POST /ai/resume-matcher/match/
```

**Body:** `{ "job_id": 149 }`

**200:**
```json
{ "match_score": 78, "match_level": "good", "strengths": [...], "weaknesses": [...], "missing_skills": [...], "recommendations": "..." }
```

---

### Cover Letter Generation

```
POST /ai/cover-letter/generate/
Content-Type: multipart/form-data
```

Form fields: `cv_file` (File), `job_id` (string), `additional_info?` (string)

```
POST /ai/cover-letter/generate-from-profile/
POST /ai/cover-letter/generate-from-resume/
```

JSON body: `{ "job_id": "149", "additional_info?": "..." }`

**200 (all three):** `{ "cover_letter": "Dear ...", "model_used": "...", "processing_time": 1.23 }`

---

### Interview Question Generator

```
POST /ai/interview-questions/generate/
```

**Body:** `{ "job_id": 149 }`

**200:** `{ "success": true, "data": { "questions": [{ "number": 1, "question": "...", "answer": "..." }] } }`

---

### CV Parser (One-Click Profile Creation)

```
POST /ai/cv-parser/one-click-profile-creation/parse/
Content-Type: multipart/form-data
```

Form field: `cv_file` (PDF/DOC)

**200:** `data.data` or `data` — `CVParsedData` with `skills[]`, `work_experience[]`, `education[]`, `projects[]`, `certifications[]`, and all personal fields.

---

### AI Job Description Generator

```
GET  /ai/job-generator/health/
POST /ai/job-generator/generate/
```

**POST body (key fields):**
```json
{
  "job_title": "Senior Flutter Developer",
  "company_name": "Nidus Lab",
  "category": "Mobile Development",
  "experience_level": "senior",
  "required_skills": "Flutter, Dart, Firebase"
}
```

**200:** `{ "success": true, "data": { "outputs": { "sections": { "Job Responsibilities": [...], "skills": [...] } } } }`

---

### AI Top Candidates

```
POST /ai/jobs/top-candidates/
```

**Body:**
```json
{ "job_id": 149, "search?": "...", "status?": "shortlisted", "experience_level?": "senior", "page?": 1, "page_size?": 20 }
```

**200:** `{ "success": true, "data": { "job_id": 149, "total_candidates": 45, "candidates": [...TopCandidateItem[]] } }`

Each `TopCandidateItem` has `final_score`, `tier1_score`, `tier2_score`, `tier1_breakdown`, full candidate profile, resume URL, and screening answers.

---

### AI Bulk Hiring Automation

```
POST /ai/jobs/bulk-hiring/
```

**Body:** `{ "job_id": 149 }`

**200:** `{ "success": true, "message": "..." }`

---

### AI Talent Rediscovery

```
POST /ai/jobs/rediscover-talent/
GET  /ai/jobs/rediscover-talent/health/
```

**POST body:**
```json
{
  "job_id": 149,
  "lookback_days?": 90,
  "application_statuses?": ["rejected", "withdrawn"],
  "include_hired?": false,
  "exclude_already_applied?": true,
  "min_score?": 50,
  "search?": "flutter",
  "page?": 1,
  "page_size?": 20
}
```

**200:** Paginated list of `RediscoveredCandidate` with `match_score`, `score_breakdown`, `previous_applications[]`, `rediscovery_signal`.

---

## Employer

### Employer Jobs

```
GET /jobs/employer/posts?{page,page_size,search,status,category,from_date,to_date}
```

**200:** `{ "data": [...JobPost[]], "pagination": {...}, "meta": { "total_jobs", "active_jobs", "boost_info": {...} } }`

---

### Create Job Post

```
POST /jobs/posts/
```

**Body (key fields):**
```json
{
  "job_title": "Flutter Developer",
  "job_description": "...",
  "company_name": "Nidus Lab",
  "contract_type": "full_time",
  "category": "software-engineering",
  "location": "Dhaka, Bangladesh",
  "city": "Dhaka",
  "country": "BD",
  "experience_min": 2,
  "experience_max": 5,
  "education_level": "bachelor",
  "salary_min": "50000",
  "salary_max": "80000",
  "salary_currency": "BDT",
  "required_skills": ["Flutter", "Dart"],
  "number_of_positions": 2,
  "application_deadline": "2026-07-01",
  "application_method": "internal"
}
```

**201:** `data.data` — full `CreateJobPostResponse` with `id`, `job_slug`, etc.

---

### Update Job Post

```
PATCH /jobs/posts/{id}/
```

Partial update — any subset of create fields.

---

### Delete Job Post

```
DELETE /jobs/posts/{id}/
```

---

### Boost Job

```
POST /jobs/posts/{jobId}/boost/
```

**200:** `{ "success": true, "message": "...", "boosted_until": "2026-05-25T..." }`

---

### Screening Questions (Employer)

```
POST  /jobs/posts/{jobId}/screening-questions/
PATCH /jobs/posts/{jobId}/screening-questions/{questionId}/
```

Each question: `{ question_text, question_type, is_required, multiple_choice_options?, order }`

---

### All Applicants (cross-job)

```
GET /jobs/employer/all-applicants/?page=&page_size=&search=&status=&job_category=&job_type=&has_evaluation=&min_avg_evaluation=&min_cultural_fit=&min_professionalism=
```

**200:** Paginated `Applicant[]` with `evaluation_summary`, `ai_score`, `is_boosted`.

---

### Update Application Status

```
PATCH /jobs/applications/{id}/
```

**Body:** `{ "application_status": "shortlisted" }`

---

### Job Applications (per job)

```
GET /jobs/posts/{jobId}/applications/?status=&search=&experience_level=&page=&page_size=
```

**200:**
```json
{
  "success": true,
  "data": [...Applicant[]],
  "pagination": { "total_count": 45, "page": 1, "page_size": 20, "total_pages": 3 },
  "meta": { "job_id": 149, "job_title": "...", "total_applications": 45, "submitted": 10, ... },
  "ai_source_info": { "ai_score_unlocked": true, "top_candidates_used": true, ... }
}
```

---

### Application Detail (Employer)

```
GET /jobs/applications/{applicationId}/
```

**200:** `{ "success": true, "data": JobApplicationItem }` — includes `ai_score`, `evaluation_summary`, `status_history[]`, `screening_questions_answers[]`.

---

### Job Seeker Public Profile (viewed by employer)

```
GET /auth/profile/jobseeker/{userId}/
```

**200:** `{ "success": true, "data": JobSeekerPublicProfile }` — full profile with skills, work experience, education, certifications, projects.

---

### Interviews

```
GET /jobs/employer/interview-scheduled-candidates/?page=&page_size=&search=&status=&job_category=&job_type=
```

**200:** Paginated `InterviewCandidate[]` with schedule details, meeting platform/link, applicant response, filter options.

```
GET /jobs/interviews/{interviewId}/
```

**200:** `data.data` — `InterviewDetail` with full schedule, timezone, meeting platform, attendees.

---

### Candidate Evaluations

```
POST   /jobs/evaluations/create/
GET    /jobs/evaluations/{id}/
PATCH  /jobs/evaluations/{id}/
DELETE /jobs/evaluations/{id}/
```

**Create body:**
```json
{
  "application": 77,
  "professionalism": 4,
  "critical_thinking": 3,
  "collaboration_adaptability": 5,
  "motivation_enthusiasm": 4,
  "cultural_fit": 4,
  "evaluator_notes": "Strong candidate..."
}
```

All scores are 1–5 integers. Response includes `average_score` computed by backend.

---

### Hired Candidates

```
GET /jobs/employer/hired-candidates/?page=&page_size=&search=&job_category=&job_type=
```

**200:** Paginated `HiredCandidate[]` with `hired_date`, `applied_date`, resume URL, filter options.

---

### Employer Dashboard

```
GET /dashboard/employer/?filter={7days|30days|quarterly|365days}
```

**200:** Stats for job posts, applicants, hired, interviewed, rejected — each with `total_all_time` + period-filtered counts.

```
GET /dashboard/employer/analytics/?filter={7days|30days|3months|6months|12months}
```

**200:** `application_timeline` (chart data), `applications_by_category` (pie data).

```
GET /dashboard/employer/overview/
```

**200:** `{ "upcoming_interviews": [...], "recent_active_jobs": [...] }` — next scheduled interviews + recently posted active jobs.

---

## Companies

> All company endpoints are under `/auth/` — there is no standalone `/companies/` prefix.

### List Companies

```
GET /auth/companies/?search=&page=&page_size=
```

**200:** Normalized to `{ "count": N, "results": [...Company[]] }`.

---

### Company Profile (by ID, slug, or user ID)

```
GET /auth/profile/company/{id_or_slug_or_userId}/
```

**200:** `data.data` or direct object — `CompanyProfile` with `company_description`, `founded`, `benefits_list`, `social_linkedin`, contact info, `is_following`, `followers_count`.

---

### Saved Companies

```
GET  /auth/profile/saved-companies/                     # list
POST /auth/profile/saved-companies/toggle/              # body: { company_id }
```

Toggle response: `{ "success": true, "message": "...", "is_saved": true }`

---

### Follow / Unfollow

```
POST   /auth/companies/{slug}/follow/      # follow
DELETE /auth/companies/{slug}/follow/      # unfollow (DELETE on same URL)
GET    /auth/profile/following/companies/  # my followed companies (params: page, page_size)
GET    /auth/companies/{userId}/followers/ # company followers (params: page, page_size)
```

---

### Report Employer

```
POST /auth/reports/employer-profile/
```

**Body:** `{ "employer_id": 42, "reason": "scam", "description": "..." }`

---

## Payments & Subscriptions

### Subscription Plans

```
GET /payment/subscription/plans/?user_type={employer|job_seeker}
GET /payment/subscription/per-job-plans/
```

**200:** `{ "success": true, "plans": [...SubscriptionPlan[]] }`

Each plan: `{ id, tier, name, description, base_price, discount_percentage, final_price, ai_credits, features[], billing_cycle, duration_days }`

---

### Initiate Payment

```
POST /payment/subscription/initiate/
```

**Body:** `{ "plan_id": 3 }`

**200:** `{ "success": true, "gateway_url": "https://...", "transaction_id": "..." }`

---

### Per-Job Plan Purchase

```
POST /payment/subscription/per-job/purchase/
```

**Body:** `{ "plan_id": 3, "job_id": 149 }`

---

### Subscription Management

```
GET  /payment/subscription/current/     # active subscription
GET  /payment/history/                  # payment transaction history
GET  /payment/subscription/history/     # subscription change history
POST /payment/subscription/cancel/      # body: { "reason": "..." }
```

---

### Credits

```
GET  /payment/subscription/credit-packages/?user_type={employer|job_seeker}
POST /payment/subscription/credits/purchase/    # body: { "package_id": 5 }
```

**200(packages):** `{ "success": true, "packages": [...CreditPackage[]] }`
Each package: `{ credits, bonus_credits, total_credits, final_price, credit_type }`

---

### Coupons

```
POST /payment/coupon/apply/
```

**Body:** `{ "coupon_code": "SAVE20", "plan_id": 3 }`

**200:** `{ "success": true, "coupon_code": "SAVE20", "pricing": { "original_price": "...", "discount_percentage": "20", "final_price": "..." } }`

---

## Notifications

> All notification endpoints are under `/jobs/notifications/` — not `/notifications/`.

```
GET   /jobs/notifications/?page=1&page_size=20&ordering=-created_at&is_read={bool}&type={type}
PATCH /jobs/notifications/{id}/                    # body: { "is_read": true }
POST  /jobs/notifications/mark-all-read/
DELETE /jobs/notifications/{id}/
DELETE /jobs/notifications/delete-all/
GET   /jobs/notifications/preferences/
POST  /jobs/notifications/preferences/             # body: Partial<NotificationPreferences>
```

---

## Messaging

> All message endpoints are under `/jobs/messages/` — not `/messages/`.

```
GET /jobs/messages/unread-count/
GET /jobs/messages/conversations/?page=1&page_size=50
GET /jobs/messages/history/{otherUserId}/?page=1&page_size=200
```

---

## Response Envelope Pattern

The backend uses several response shapes — the web services normalize all of them:

| Shape | Example |
|---|---|
| Wrapped array | `{ "success": true, "data": [...] }` |
| Wrapped single | `{ "success": true, "data": { ... } }` |
| Paginated | `{ "results": [...], "count": N, "next": "...", "previous": "..." }` |
| Direct array | `[...]` |
| Direct object | `{ "id": 1, ... }` |

Services always unwrap with: `response.data?.data ?? response.data.results ?? response.data`.

---

## Error Shape

```json
{
  "type": "https://api.nidusjob.com/errors/validation-error",
  "title": "Validation Failed",
  "status": 400,
  "detail": "...",
  "errors": { "email": ["User with this email already exists."] }
}
```

The axios interceptor (`normalizeAxiosErrorPayload`) normalizes all error
responses into this shape before any service handler sees them.

---

## Cross-Reference: Mobile (Flutter) ↔ Web

| Feature | Web service file | Flutter file |
|---|---|---|
| Auth | `services/auth/` | `features/auth/repository/` |
| Profile | `services/jobseeker/profile.ts` | `features/profile/repository/` |
| Resumes | `services/jobseeker/resume.ts` | `features/resume/repository/` |
| Work experience | `services/jobseeker/work-experience.ts` | `features/profile/repository/` |
| Skills | `services/jobseeker/skills.ts` | `features/profile/repository/` |
| Projects | `services/jobseeker/projects.ts` | `features/profile/repository/` |
| Certifications | `services/jobseeker/certifications.ts` | `features/profile/repository/` |
| Jobs | `services/jobs/index.ts` | `features/jobs/repository/` |
| Applications | `services/jobseeker/applications.ts` | *(pending — see CLAUDE.md)* |
| AI Recommendations | `services/ai/recommendations.ts` | `features/jobs/repository/` |
| AI PDF Generator | `services/ai/resumeBuilder.ts` | `features/resume/repository/resume_repository.dart` |
| CV Parser | `services/ai/cvParser.ts` | *(one-click profile — implemented)* |
| Saved jobs | `services/jobseeker/profile.ts` | *(not implemented — see PROFILE_MANAGEMENT.md)* |
| External saved jobs | `services/jobseeker/external-jobs.ts` | *(not implemented)* |
| Companies | `services/companies/index.ts` | *(not implemented)* |
| Payments | `services/payment/` | *(not implemented)* |
| Notifications | `services/notification/notificationService.ts` | *(not implemented)* |
| Messaging | `services/message/messageService.ts` | *(not implemented)* |
