import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/autopilot_provider.dart';
import 'package:nidusjob_mobile/src/features/search/model/job_filter_options.dart';
import 'package:nidusjob_mobile/src/features/search/provider/search_provider.dart';
import 'package:nidusjob_mobile/src/features/search/view/job_filter_panel.dart';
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

/// Location + the shared [JobFilterPanel] (web Jobs page groups), "Reset
/// Filters" and "Show jobs".
class JobsFilterSheet extends ConsumerStatefulWidget {
  final SearchFilters initial;
  const JobsFilterSheet({super.key, required this.initial});

  @override
  ConsumerState<JobsFilterSheet> createState() => _JobsFilterSheetState();
}

class _JobsFilterSheetState extends ConsumerState<JobsFilterSheet> {
  late SearchFilters _f = widget.initial;
  late final _location = TextEditingController(text: _f.locationQuery);

  @override
  void dispose() {
    _location.dispose();
    super.dispose();
  }

  SearchFilters get _result =>
      _f.copyWith(locationQuery: _location.text.trim());

  void _reset() {
    _location.clear();
    setState(() => _f = SearchFilters.empty);
  }

  @override
  Widget build(BuildContext context) {
    final live = ref.watch(jobCategoryOptionsProvider).value;
    final categories = live == null || live.isEmpty
        ? kCategoryOptions
        : {for (final c in live) c.name: c.slug};
    final any = _result.hasAny;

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
                      onPressed: any ? _reset : null,
                      child: const Text('Reset Filters'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s8),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _location,
                          textInputAction: TextInputAction.done,
                          onChanged: (_) => setState(() {}),
                          style: AppText.body.copyWith(color: AppColors.title),
                          decoration: searchFieldDecoration(
                            hint: 'City, country, or "Remote"',
                            icon: Icons.location_on_outlined,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.s12),
                        JobFilterPanel(
                          filters: _f,
                          categories: categories,
                          onChanged: (f) => setState(() => _f = f),
                        ),
                        const SizedBox(height: AppSpacing.s8),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s12),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, _result),
                    child: Text(any ? 'Show jobs' : 'Show all jobs'),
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
