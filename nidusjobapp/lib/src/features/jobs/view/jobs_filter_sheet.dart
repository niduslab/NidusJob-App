import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/autopilot_provider.dart';
import 'package:nidusjob_mobile/src/features/search/model/job_filter_options.dart';
import 'package:nidusjob_mobile/src/features/search/provider/search_provider.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';

/// Opens the Jobs tab filters. Returns the new filters on "Show jobs", null
/// when dismissed.
Future<SearchFilters?> showJobsFilterSheet(
  BuildContext context, {
  required SearchFilters current,
}) => showModalBottomSheet<SearchFilters>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  // Above the tab bar, not inside the Jobs tab (it was drawn under the bar).
  useRootNavigator: true,
  backgroundColor: Colors.transparent,
  builder: (_) => JobsFilterSheet(initial: current),
);

/// Location, category, job type, experience, salary and education: the same
/// choices as the Home search and the web Jobs page. One choice per group;
/// tap a selected pill again to clear it.
class JobsFilterSheet extends ConsumerStatefulWidget {
  final SearchFilters initial;
  const JobsFilterSheet({super.key, required this.initial});

  @override
  ConsumerState<JobsFilterSheet> createState() => _JobsFilterSheetState();
}

class _JobsFilterSheetState extends ConsumerState<JobsFilterSheet> {
  late SearchFilters _f = widget.initial;
  late final _location = TextEditingController(text: _f.locationQuery);
  bool _allCategories = false;

  static const _collapsedCategories = 12;

  @override
  void dispose() {
    _location.dispose();
    super.dispose();
  }

  SearchFilters get _result =>
      _f.copyWith(locationQuery: _location.text.trim());

  void _clearAll() {
    _location.clear();
    setState(() => _f = SearchFilters.empty);
  }

  @override
  Widget build(BuildContext context) {
    final live = ref.watch(jobCategoryOptionsProvider).value;
    final categories = live == null || live.isEmpty
        ? kCategoryOptions
        : {for (final c in live) c.name: c.slug};
    final shownCategories = Map.fromEntries(
      _allCategories
          ? categories.entries
          : categories.entries.take(_collapsedCategories),
    );
    // Keep a chosen category visible even when it is past the first 12.
    if (_f.jobCategory.isNotEmpty &&
        !shownCategories.containsValue(_f.jobCategory)) {
      shownCategories[labelFor(categories, _f.jobCategory)] = _f.jobCategory;
    }
    final count = _result.activeCount + (_location.text.trim().isEmpty ? 0 : 1);

    // Room for the body = the space the sheet really gets (keyboard and safe
    // areas already taken off) minus the sheet's own handle, padding and
    // bottom inset — so the list scrolls instead of overflowing.
    const chrome = AppSpacing.s12 + 4 + AppSpacing.s16 + AppSpacing.s16;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: LayoutBuilder(
        builder: (context, box) => AppSheet(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s24,
            AppSpacing.s12,
            AppSpacing.s24,
            AppSpacing.s16,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: (box.maxHeight * 0.92 - chrome - bottomInset).clamp(
                160.0,
                double.infinity,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Filters', style: AppText.title)),
                    TextButton(
                      onPressed: count == 0 ? null : _clearAll,
                      child: const Text('Clear all'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s8),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _Heading('Location'),
                        TextField(
                          controller: _location,
                          textInputAction: TextInputAction.done,
                          onChanged: (_) => setState(() {}),
                          style: AppText.body.copyWith(color: AppColors.title),
                          decoration: const InputDecoration(
                            hintText: 'City or area, e.g. Dhaka',
                            prefixIcon: Icon(
                              Icons.location_on_outlined,
                              size: 20,
                            ),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: AppSpacing.s16,
                              vertical: AppSpacing.s12,
                            ),
                          ),
                        ),
                        _Group(
                          title: 'Category',
                          options: shownCategories,
                          value: _f.jobCategory,
                          onChanged: (v) =>
                              setState(() => _f = _f.copyWith(jobCategory: v)),
                          more: categories.length > _collapsedCategories
                              ? TextButton(
                                  onPressed: () => setState(
                                    () => _allCategories = !_allCategories,
                                  ),
                                  child: Text(
                                    _allCategories
                                        ? 'Show fewer'
                                        : 'Show all ${categories.length}',
                                  ),
                                )
                              : null,
                        ),
                        _Group(
                          title: 'Job type',
                          options: kJobTypeOptions,
                          value: _f.jobType,
                          onChanged: (v) =>
                              setState(() => _f = _f.copyWith(jobType: v)),
                        ),
                        _Group(
                          title: 'Experience',
                          options: kExperienceOptions,
                          value: _f.experienceLevel,
                          onChanged: (v) => setState(
                            () => _f = _f.copyWith(experienceLevel: v),
                          ),
                        ),
                        _Group(
                          title: 'Salary (BDT / month)',
                          options: kPayRangeOptions,
                          value: _f.payRange,
                          onChanged: (v) =>
                              setState(() => _f = _f.copyWith(payRange: v)),
                        ),
                        _Group(
                          title: 'Education',
                          options: kEducationOptions,
                          value: _f.education,
                          onChanged: (v) =>
                              setState(() => _f = _f.copyWith(education: v)),
                        ),
                        const SizedBox(height: AppSpacing.s16),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s12),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, _result),
                    child: Text(count == 0 ? 'Show all jobs' : 'Show jobs'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  final String text;
  const _Heading(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.s16, bottom: AppSpacing.s8),
    child: Text(
      text,
      style: AppText.label.copyWith(
        color: AppColors.title,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// One filter group: heading + single-choice pills.
class _Group extends StatelessWidget {
  final String title;
  final Map<String, String> options;
  final String value;
  final ValueChanged<String> onChanged;
  final Widget? more;

  const _Group({
    required this.title,
    required this.options,
    required this.value,
    required this.onChanged,
    this.more,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Heading(title),
        Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: [
            for (final e in options.entries)
              FilterPill(
                label: e.key,
                selected: e.value == value,
                onTap: () => onChanged(e.value == value ? '' : e.value),
              ),
          ],
        ),
        ?more,
      ],
    );
  }
}
