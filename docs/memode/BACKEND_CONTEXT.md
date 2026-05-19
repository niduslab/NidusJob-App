# NidusJob Backend Integration Guide

This guide provides the necessary backend context, API endpoints, and data structures for implementing search, filtering, and pagination in the mobile app.

## 1. Authentication
All protected endpoints require a Bearer Token in the `Authorization` header.

**Login Endpoint:**
`POST https://backend.nidusjob.com/api/v1/auth/login/`

**cURL:**
```bash
curl -X POST https://backend.nidusjob.com/api/v1/auth/login/ \
     -H "Content-Type: application/json" \
     -d '{"email":"your_email", "password":"your_password"}'
```

---

## 2. AI Recommended Jobs
Fetches job recommendations based on the user's profile with real-time AI scoring.

**Endpoint:**
`POST https://backend.nidusjob.com/api/v1/ai/jobs/recommend-for-profile/`

**Parameters:**
- `search` (Query): Search string (e.g., `?search=Software`)
- `page` (Query): Page number for pagination.

**cURL:**
```bash
curl -X POST "https://backend.nidusjob.com/api/v1/ai/jobs/recommend-for-profile/?search=Ab&page=1" \
     -H "Authorization: Bearer YOUR_TOKEN"
```

**Key Response Fields:**
- `next`: URL for the next page (null if last).
- `count`: Total number of recommendations.
- `data.recommendations`: Array of job objects with `match_score` and `score_breakdown`.

---

## 3. Applied Jobs & Filter Counts
Retrieves the user's job applications and the status counts for UI badges.

**Endpoint:**
`GET https://backend.nidusjob.com/api/v1/jobs/applications/my-applications/`

**cURL:**
```bash
curl -X GET "https://backend.nidusjob.com/api/v1/jobs/applications/my-applications/" \
     -H "Authorization: Bearer YOUR_TOKEN"
```

**Filtering Logic:**
The response includes a `meta` object with counts for filter tabs:
```json
"meta": {
    "total_applications": 10,
    "submitted": 2,
    "under_review": 3,
    "shortlisted": 1,
    "rejected": 2,
    "accepted": 2
}
```

---

## 4. External Saved Jobs
Jobs saved from external platforms (e.g., BDJobs).

**Endpoint:**
`GET https://backend.nidusjob.com/api/v1/auth/profile/external-saved-jobs/`

**cURL:**
```bash
curl -X GET "https://backend.nidusjob.com/api/v1/auth/profile/external-saved-jobs/?page=1" \
     -H "Authorization: Bearer YOUR_TOKEN"
```

**Pagination Standard:**
Uses the standard `pagination` envelope:
```json
"pagination": {
    "total_count": 50,
    "page": 1,
    "next": "url_to_next_page",
    "previous": null
}
```

---

## 5. Implementation Strategy for LLM
1. **Server-Side Pagination:** Migrate `Applied Jobs` and `External Jobs` from local filtering (`PaginatedListNotifier`) to server-side (`BackendPaginatedNotifier`) using the `next` and `page` parameters.
2. **Badge Updates:** Use the `meta` object from the Applied Jobs response to dynamically update count badges on the filter tabs.
3. **Debouncing:** Implement a 300ms debounce on search inputs before triggering API calls to prevent rate-limiting and ensure smooth UI.
4. **Loading Indicators:** Use the `isLoadingMore` state to show a bottom-loading spinner when fetching subsequent pages.
