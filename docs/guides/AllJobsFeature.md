# All Jobs Feature

## Overview

The All Jobs screen is the primary Jobs tab in the bottom navigation bar (index 1). It shows a searchable, paginated list of all published job posts from the backend. Tapping any card navigates to the full job detail screen.

---

## Navigation

- **Route:** `/jobs/all`
- **Entry point:** Jobs icon in `FloatingNavBar` (`currentIndex: 1`)
- **Transition:** `NoTransitionPage` (same as Home, Profile, Settings — no animation on tab switch)
- **Back button:** Not shown (top-level destination, `context.canPop()` returns false → navigates to `/`)

---

## File Structure

```
features/jobs/
├── model/
│   └── job_model.dart          — JobModel.fromSavedJob() used to parse listing API
├── repository/
│   ├── endpoints.dart          — JobEndpoints.allJobs = '/jobs/posts/'
│   └── job_repository.dart     — getAllJobs(search, page)
├── provider/
│   └── all_jobs_provider.dart  — AllJobsNotifier + AllJobsState
└── view/
    ├── all_jobs_view.dart      — Screen widget
    └── job_card.dart           — Shared card widgets (also used by RecommendedJobsView)
```

---

## API

**Endpoint:** `GET /api/v1/jobs/posts/`

**Query parameters:**

| Param    | Type   | Description                        |
|----------|--------|------------------------------------|
| `search` | string | Optional keyword filter            |
| `page`   | int    | Page number, starting at 1         |

**Response shape (DRF paginated):**
```json
{
  "count": 120,
  "next": "https://backend.nidusjob.com/api/v1/jobs/posts/?page=2",
  "previous": null,
  "results": [ ...job objects... ]
}
```

The repository also handles a plain list response (non-paginated) for forward compatibility.

**Job object fields used:** same shape as the saved-jobs endpoint — parsed via `JobModel.fromSavedJob()`.

---

## State — `AllJobsState`

| Field           | Type             | Description                                              |
|-----------------|------------------|----------------------------------------------------------|
| `jobs`          | `List<JobModel>` | Currently loaded jobs                                    |
| `isLoading`     | `bool`           | True during initial load and search resets               |
| `isLoadingMore` | `bool`           | True while appending the next page                       |
| `hasMore`       | `bool`           | False when the API `next` cursor is null (last page)     |
| `searchQuery`   | `String`         | Current active search string                             |
| `error`         | `String?`        | Non-null when the last fetch failed                      |

---

## Provider — `AllJobsNotifier`

Extends `Notifier<AllJobsState>`. Key methods:

| Method          | Behaviour                                                                 |
|-----------------|---------------------------------------------------------------------------|
| `search(query)` | Resets to page 1, replaces job list. Called with 500 ms debounce.         |
| `refresh()`     | Resets to page 1, keeps current query. Triggered by pull-to-refresh.      |
| `loadMore()`    | Increments page, appends results. No-op if already loading or `!hasMore`. |
| `toggleSave(id)`| Optimistic save toggle — reverts on API failure.                          |

Pagination is page-number based. `_page` is a private counter reset on every `search()` or `refresh()` call.

---

## View — `AllJobsView`

- **Search:** `_SearchAppBar` — custom `PreferredSizeWidget` with title + search field in the bottom slot. Search is debounced 500 ms via `Timer`.
- **Load more:** `ScrollController` listener triggers `loadMore()` when within 200 px of the list bottom.
- **Loading spinner:** Appended as the last list item while `isLoadingMore` is true.
- **Pull-to-refresh:** `RefreshIndicator` wrapping the `ListView`.
- **States handled:** initial loading, error (with retry button), empty (no jobs / no search results), populated list.

---

## Shared Job Card — `job_card.dart`

Extracted from `recommended_jobs_view.dart` so both views use the same card. Public classes:

| Class           | Description                                              |
|-----------------|----------------------------------------------------------|
| `JobCard`       | Full card — logo, title, company, chips, skills, footer  |
| `JobCompanyLogo`| 52×52 rounded logo with letter-initial fallback          |
| `JobTypeChip`   | Coloured pill chip (work type / job type / experience)   |
| `JobSkillChip`  | Skill tag; `isOverflow: true` for the "+N" chip          |
| `JobMatchBadge` | AI match % badge — green ≥85%, amber ≥65%, grey below    |

---

## Bottom Nav Bar Changes

As part of this feature the nav bar behaviour was also updated:

- **Jobs tab** now navigates to `/jobs/all` instead of `/jobs/recommended`
- **Selected item** shows **text label only** (icon hidden via `AnimatedSize(width: 0)`)
- **Unselected items** show **icon only** (label hidden via `AnimatedSize(width: 0)`)
- This eliminates the previous overflow issue where icon + label + padding exceeded the available pill width on standard phone screens
- Left/right margins reduced from 40 dp to 12 dp; FAB gap reduced from 40 dp to 8 dp
