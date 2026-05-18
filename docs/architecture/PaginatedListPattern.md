# Paginated List Pattern

`lib/src/utils/paginated_list.dart` exposes two base classes — pick the one matching how the backend serves the data.

| Class pair | Use when… |
|---|---|
| `PaginatedListState<T>` + `PaginatedListNotifier<T>` | Backend returns the full list in one response. Client filters / searches / chunks in memory. |
| `BackendPaginatedState<T>` + `BackendPaginatedNotifier<T>` | Backend supports `?page=` + `?search=` query params and returns a DRF-style envelope with a `next` cursor. |

Both share the same view-side ergonomics (search bar via `SearchAppHeader`, scroll listener for `loadMore`, pull-to-refresh).

## Files

| File | Purpose |
|---|---|
| `lib/src/utils/paginated_list.dart` | `PaginatedListState<T>` + `PaginatedListNotifier<T>` |
| `lib/src/widgets/search_app_header.dart` | Reusable AppBar with embedded search field |

## State — `PaginatedListState<T>`

| Field | Type | Meaning |
|---|---|---|
| `allItems` | `List<T>` | Full list from the backend |
| `displayCount` | `int` | How many items are currently rendered (chunk size = `PaginatedListState.pageSize` = 10) |
| `isLoading` | `bool` | True during initial fetch and refresh |
| `search` | `String` | Active search query (empty = no search) |
| `filter` | `String?` | Optional secondary filter, e.g. status (null = no filter) |
| `error` | `String?` | Non-null when the last fetch threw |

## Notifier — `PaginatedListNotifier<T>`

Subclasses must implement:

- `Future<List<T>> fetchItems()` — fetch the full list from the API. Throw to surface an error.
- `bool matchesSearch(T item, String query)` — return whether `item` matches the search `query`.

Subclasses may override:

- `bool matchesFilter(T item, String filter)` — for status / category filters (default: accept all).
- `void onItemsLoaded(List<T> items)` — hook for derived metadata.
- `void init()` — one-time setup (capture dependencies from `ref`).

Public API (called from the view):

| Method | What it does |
|---|---|
| `setSearch(query)` | Update search query, reset to first page. |
| `setFilter(filter)` | Update secondary filter, reset to first page. Pass `null` to clear. |
| `loadMore()` | Render the next chunk. No-op if there's nothing more. |
| `refresh()` | Re-fetch from the backend, reset to first page. |
| `replaceAll(items)` | Replace `allItems` (for optimistic mutations like un-save). |
| `displayedItems()` | Items currently rendered (filtered → truncated to `displayCount`). |
| `filteredItems()` | All items after search + filter (no pagination cap). |
| `hasMore` | Whether more chunks are available. |

## View wiring (minimum)

```dart
class _MyViewState extends ConsumerState<MyView> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(() {
      if (_scrollCtrl.position.pixels >=
          _scrollCtrl.position.maxScrollExtent - 200) {
        ref.read(myProvider.notifier).loadMore();
      }
    });
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      ref.read(myProvider.notifier).setSearch(value.trim());
    });
  }
  // ... + dispose, build with SearchAppHeader, RefreshIndicator,
  //     ListView showing notifier.displayedItems() + spinner when hasMore.
}
```

## Current users

### Client-side (`PaginatedListNotifier`)

| Screen | Provider | Notes |
|---|---|---|
| Saved Jobs | `savedJobsProvider` | Search across title / company / location. Backend has no `?page=` support — full list loaded once. |

### Backend-paginated (`BackendPaginatedNotifier`)

| Screen | Provider | Endpoint |
|---|---|---|
| All Jobs | `allJobsProvider` | `GET /jobs/posts/?page=&search=` |
| Recommended Jobs | `recommendedJobsProvider` | `POST /ai/jobs/recommend-for-profile/?page=&search=` |
| Applied Jobs | `applicationsProvider` | `GET /jobs/applications/my-applications/?page=&search=&status=` |
| External Jobs | `externalJobsProvider` | `GET /auth/profile/external-saved-jobs/?page=&search=` |

For backend-paginated providers, override `fetchPage({page, search, filter})` and return `({List<T> items, bool hasMore})`. `hasMore` is derived from the `pagination.next` field (or top-level `next` for the Recommended endpoint).

**Applied Jobs filter tabs:** `setFilter(status)` triggers a refetch with `?status=`. Tab counts are read from the backend `meta` envelope on every fetch via `ApplicationsNotifier.statusCounts()` — no client-side tallying.

For backend-paginated providers, override `fetchPage({page, search, filter})` instead of `fetchItems`. The base class handles state transitions for search/refresh/loadMore including the `isLoadingMore` flag for appended pages. `replaceItems(items)` is the optimistic-mutation hook (e.g., toggling save).

## Status filter tabs (Applied Jobs)

`ApplicationsNotifier.statusCounts()` returns a `Map<String, int>` keyed by `'all'`, `'submitted'`, `'under_review'`, `'shortlisted'`, `'accepted'`, `'rejected'`, `'withdrawn'`. The `'shortlisted'` count merges backend `shortlisted` + `silver_candidate` (same UX label).

Tab values map to filter strings:
- `null` = the "All" tab (no filter)
- `'submitted'`, `'under_review'`, `'shortlisted'`, `'accepted'`, `'rejected'`, `'withdrawn'` = exact match

## What the client-side pattern does NOT do

- It does **not** paginate against the backend. The full list is fetched once on mount and on `refresh()`.
- It does **not** persist scroll position across navigations (Riverpod re-builds the notifier when the route changes).
- It does **not** memoize the filtered list — `filteredItems()` recomputes on every call. Fine for lists of hundreds; if you ever have thousands, switch to `BackendPaginatedNotifier` (and have the backend add `?page=` support).
