# Job Application API Documentation

**Verified against live backend on 2026-05-19.**  
All endpoints require cookie-based auth (`nidus_access` cookie). Base URL: `https://backend.nidusjob.com/api/v1`

---

## POST /jobs/applications/apply/

Submit a job application.

**Request:** `multipart/form-data`

| Field | Type | Required | Notes |
|---|---|---|---|
| `job` | int | yes | Job post ID (numeric) |
| `resume_id` | int | no | ID from `/auth/profile/resumes/` — omit to apply without a resume |
| `cover_letter` | string | no | Plain text cover letter |

**Success response — 201 Created:**
```json
{
  "success": true,
  "message": "Application submitted successfully",
  "data": {
    "id": 130,
    "job": 111,
    "job_id": 111,
    "job_slug": "intern-paid-to-senior-marketing-executive-dhaka-111",
    "job_title": "AI Marketing Intern",
    "company_name": "NidusLab",
    "user_id": 212,
    "resume_file": "https://...",
    "resume_filename": "...",
    "resume_url": "https://...",
    "used_profile_resume": true,
    "cover_letter": "...",
    "application_status": "submitted",
    "applied_date": "2026-05-19T15:56:27.303763+06:00"
  }
}
```

**Error responses — 400 Bad Request:**
- Already applied: `{"detail": "{'job': [ErrorDetail(string='You have already applied for this job.', code='invalid')]}"}`
- Invalid job ID: `{"detail": "{'job': [ErrorDetail(string='Invalid pk \"X\" - object does not exist.', code='does_not_exist')]}"}`

**Notes:**
- The app only reads `success: true` / HTTP 201 — no data fields are parsed from the response body.
- `resume_id` should be omitted entirely if no resume is selected (not sent as null).
- On success the app sets `job.isApplied = true` locally without re-fetching the job detail.
