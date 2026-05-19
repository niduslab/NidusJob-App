# Adding a New Feature

This is the step-by-step recipe for adding a new feature following the project's established pattern. Use `auth` as the reference implementation.

---

## Example: Adding a "Jobs" Feature

### Step 1 — Create the folder structure

```
lib/src/features/jobs/
├── model/
├── repository/
└── view/
```

---

### Step 2 — Define the endpoint constants

`lib/src/features/jobs/repository/endpoints.dart`

```dart
import 'package:nidusjob_mobile/src/const/endpoints.dart';

class JobEndpoints {
  const JobEndpoints._();
  static const _base = Endpoints.baseUrl;

  static const list    = '$_base/jobs/';
  static const detail  = '$_base/jobs/';          // append /{slug}/
  static const apply   = '$_base/jobs/apply/';
}
```

---

### Step 3 — Define the model

`lib/src/features/jobs/model/job_model.dart`

```dart
class JobModel {
  final int id;
  final String slug;
  final String title;
  final String company;

  const JobModel({
    required this.id,
    required this.slug,
    required this.title,
    required this.company,
  });

  factory JobModel.fromJson(Map<String, dynamic> json) => JobModel(
    id:      json['id'] as int,
    slug:    json['slug'] as String,
    title:   json['title'] as String,
    company: json['company'] as String,
  );
}
```

---

### Step 4 — Write the repository

`lib/src/features/jobs/repository/jobs_repository.dart`

```dart
import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/endpoints.dart';
import 'package:nidusjob_mobile/src/model/failure.dart';
import 'package:nidusjob_mobile/src/network/types.dart';

class JobsRepository {
  final Dio _dio;
  const JobsRepository(this._dio);

  FutureEither<List<JobModel>> fetchJobs() async {
    try {
      final res = await _dio.get(JobEndpoints.list);
      final items = (res.data['results'] as List)
          .map((e) => JobModel.fromJson(e as Map<String, dynamic>))
          .toList();
      return right(items);
    } on DioException catch (e, st) {
      return left(Failure(message: e.message ?? 'Failed to load jobs', stackTrace: st));
    } catch (e, st) {
      return left(Failure(message: e.toString(), stackTrace: st));
    }
  }
}
```

> Dio sends auth cookies automatically — no extra headers needed.

---

### Step 5 — Write the provider

`lib/src/features/jobs/provider/jobs_provider.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/jobs_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

class JobsNotifier extends AsyncNotifier<List<JobModel>> {
  late JobsRepository _repo;

  @override
  Future<List<JobModel>> build() async {
    _repo = JobsRepository(ref.read(dioProvider));
    return _loadJobs();
  }

  Future<List<JobModel>> _loadJobs() async {
    final result = await _repo.fetchJobs();
    return result.fold(
      (failure) => throw failure.message,
      (jobs) => jobs,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_loadJobs);
  }
}

final jobsProvider = AsyncNotifierProvider<JobsNotifier, List<JobModel>>(
  JobsNotifier.new,
);
```

---

### Step 6 — Build the view

`lib/src/features/jobs/view/jobs_view.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/jobs/provider/jobs_provider.dart';

class JobsView extends ConsumerWidget {
  const JobsView({super.key});

  static const routePath = '/jobs';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(jobsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Jobs')),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (jobs) => ListView.builder(
          itemCount: jobs.length,
          itemBuilder: (ctx, i) => ListTile(
            title: Text(jobs[i].title),
            subtitle: Text(jobs[i].company),
          ),
        ),
      ),
    );
  }
}
```

---

### Step 7 — Register the route

In `lib/src/utils/router.dart`, add inside the `routes` list:

```dart
GoRoute(
  path: JobsView.routePath,
  builder: (ctx, _) => const JobsView(),
),
```

No changes to `_authRoutes` needed — all non-auth routes are automatically protected by the redirect guard.

---

## Checklist

- [ ] `features/<name>/model/<name>_model.dart` — with `fromJson`
- [ ] `features/<name>/repository/endpoints.dart` — URL constants
- [ ] `features/<name>/repository/<name>_repository.dart` — `FutureEither` returns
- [ ] `features/<name>/provider/<name>_provider.dart` — `AsyncNotifier`
- [ ] `features/<name>/view/<name>_view.dart` — `ConsumerWidget` or `ConsumerStatefulWidget`
- [ ] `router.dart` — add `GoRoute` entry
- [ ] If needs its own arg class, define it alongside the view file

---

## Quick Decisions

| Situation | Use |
|---|---|
| Screen reads state, no local state | `ConsumerWidget` |
| Screen has form fields / loading bool | `ConsumerStatefulWidget` |
| Data is loaded once on mount | `AsyncNotifier.build()` |
| Data is loaded on user action | `AsyncNotifier` method returning `Future<String?>` |
| Navigate replacing stack | `context.go(path)` |
| Navigate pushing onto stack | `context.push(path)` |
| Pass args to next screen | `extra: MyArgs(...)`, cast in builder with `state.extra as MyArgs` |
| Error to user | `ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)))` |
