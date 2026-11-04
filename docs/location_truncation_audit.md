# Location Truncation Audit

## Problem
In multiple screens, location text is long enough to get cut off with `...` but there is no way for the user to reveal the full text.

---

## Where It Happens

### Job Seeker App (`nidusjobapp/`)

| Screen | File | Line | Context | Can See Full? |
|---|---|---|---|---|
| Job Card (all lists) | `lib/src/features/jobs/view/job_card.dart` | 202–207 | Row with location + posted time; `maxLines: 1, overflow: ellipsis` inside `Expanded` | ❌ No |
| Feed Horizontal Job Strip | `lib/src/features/feed/view/feed_view.dart` | 1447–1450 | Compact horizontal card; `maxLines: 1, overflow: ellipsis` inside `Expanded` | ❌ No |
| Job Detail — Company Row | `lib/src/features/jobs/view/job_detail_view.dart` | 628–632 | Below company name, inside `Expanded` column; **no `maxLines`** but still constrained if location is very long | ⚠️ Wraps but no explicit control |
| Company Detail — Stat Pill | `lib/src/features/companies/view/company_detail_view.dart` | 823–832 | Small pill at top of company page; `maxLines: 1, overflow: ellipsis` inside `Flexible` | ❌ No |
| Company List Tile | `lib/src/features/companies/view/company_detail_view.dart` | 291–300 | Row inside company browse list; `maxLines: 1, overflow: ellipsis` inside `Flexible` | ❌ No |
| Applied Jobs Card | `lib/src/features/applications/view/applied_jobs_view.dart` | 579 | Combined `"Company • Location"` string; `maxLines: 1, overflow: ellipsis` | ❌ No |
| External Jobs Card | `lib/src/features/external_jobs/view/external_jobs_view.dart` | 550–557 | `maxLines: 1, overflow: ellipsis` inside `Flexible` | ❌ No |

### Employer App (`job_app_employee/`)

| Screen | File | Line | Context | Can See Full? |
|---|---|---|---|---|
| Job Posts Card | `lib/src/features/job_posts/view/job_posts_view.dart` | 102–104 | Plain `Text` in a `Row` with no `Expanded`/`Flexible` wrapper — can overflow or wrap unpredictably | ❌ No (and no overflow guard) |

---

## Priority

- **High** — Job Detail Company Row and Company Detail Stat Pill. These are **detail pages** where users expect to see full information.
- **Medium** — Job Card, Company List Tile, External Jobs Card. Truncation in list cards is normal but ideally tappable to reveal.
- **Low** — Feed strip, Applied Jobs header. Small-format cards where truncation is acceptable UX.

---

## UI Solutions

### Option A — Wrap on Detail Pages (Recommended for detail views)
On `job_detail_view.dart` and `company_detail_view.dart`, remove `maxLines` and set `softWrap: true`. Let the location text flow to a second line. These are full-page detail screens with room to breathe.

```dart
// Before
Text(j.location, style: ..., maxLines: 1, overflow: TextOverflow.ellipsis)

// After — detail pages only
Text(j.location, style: ..., softWrap: true)
```

Applies to:
- `job_detail_view.dart` line 628 (already has no maxLines — just verify it wraps correctly)
- `company_detail_view.dart` StatPill line 830 (change `maxLines: 1` → remove it, add `softWrap: true`)

---

### Option B — Tappable Location Row with Bottom Sheet (Recommended for list cards)
Wrap the location row in a `GestureDetector`. On tap, show a small `showModalBottomSheet` with the full address, a pin icon, and a **Copy** button.

```
┌─────────────────────────────────┐
│  📍 Full Location Text Here     │
│     Mirpur, Dhaka-1216,         │
│     Bangladesh                  │
│                                 │
│  [ Copy Address ]               │
└─────────────────────────────────┘
```

Applies to: Job Card, Company List Tile, Feed strip, External Jobs Card.

---

### Option C — Expand In-Place on Tap (Minimal, good for Company Detail Stat Pill)
The StatPill is already a small pill-shaped widget. On tap, toggle `maxLines: null` so the label expands and the pill grows taller. A second tap collapses it.

```dart
bool _expanded = false;

GestureDetector(
  onTap: () => setState(() => _expanded = !_expanded),
  child: Text(label, maxLines: _expanded ? null : 1, overflow: _expanded ? null : TextOverflow.ellipsis),
)
```

---

### Option D — Tooltip on Long Press (Simplest, no new UI)
Add Flutter's built-in `Tooltip` widget wrapping the `Text`. On long press, it shows the full string in a floating label.

```dart
Tooltip(
  message: location,
  child: Text(location, maxLines: 1, overflow: TextOverflow.ellipsis),
)
```

Downside: tooltip is a desktop/hover pattern — on mobile it requires a long press, which most users won't discover.

---

## Recommended Plan

| Location | Fix |
|---|---|
| Job Detail — Company Row | Option A (let it wrap naturally — no truncation on a detail page) |
| Company Detail — Stat Pill | Option C (tap to expand in-place) |
| Job Card / Feed / External Jobs / Company List Tile | Option B (tap → bottom sheet with full address + copy) |
| Employer Job Posts Card | Add `Expanded` wrapper + `maxLines: 1, overflow: ellipsis` first, then Option B |
