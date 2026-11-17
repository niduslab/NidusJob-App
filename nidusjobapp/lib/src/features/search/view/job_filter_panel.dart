import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/search/model/job_filter_options.dart';
import 'package:nidusjob_mobile/src/features/search/provider/search_provider.dart';

/// The job filters, one look for the Home search and the Jobs tab, following
/// the web Jobs page (`JobSearchBar.tsx`): five groups in the web's order
/// (Job Type, Experience Level, Education, Pay Range, Job Categories). Each
/// group is a button with a chevron; tapping it opens a radio list (one
/// choice). A chosen group turns mint with a green border and a "1" badge.
/// Only one group is open at a time; choosing an option closes it, choosing
/// the selected option again clears it.
class JobFilterPanel extends StatefulWidget {
  final SearchFilters filters;

  /// Category label → slug (live list, or [kCategoryOptions]).
  final Map<String, String> categories;
  final ValueChanged<SearchFilters> onChanged;

  const JobFilterPanel({
    super.key,
    required this.filters,
    required this.categories,
    required this.onChanged,
  });

  @override
  State<JobFilterPanel> createState() => _JobFilterPanelState();
}

class _JobFilterPanelState extends State<JobFilterPanel> {
  String? _open;

  @override
  Widget build(BuildContext context) {
    final f = widget.filters;
    final groups =
        <(String, Map<String, String>, String, SearchFilters Function(String))>[
          (
            'Job Type',
            kJobTypeOptions,
            f.jobType,
            (v) => f.copyWith(jobType: v),
          ),
          (
            'Experience Level',
            kExperienceOptions,
            f.experienceLevel,
            (v) => f.copyWith(experienceLevel: v),
          ),
          (
            'Education',
            kEducationOptions,
            f.education,
            (v) => f.copyWith(education: v),
          ),
          (
            'Pay Range',
            kPayRangeOptions,
            f.payRange,
            (v) => f.copyWith(payRange: v),
          ),
          (
            'Job Categories',
            widget.categories,
            f.jobCategory,
            (v) => f.copyWith(jobCategory: v),
          ),
        ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, (title, options, value, change)) in groups.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.s8),
          _FilterGroup(
            title: title,
            options: options,
            value: value,
            open: _open == title,
            onToggle: () =>
                setState(() => _open = _open == title ? null : title),
            onSelect: (v) {
              setState(() => _open = null);
              widget.onChanged(change(v == value ? '' : v));
            },
          ),
        ],
      ],
    );
  }
}

class _FilterGroup extends StatelessWidget {
  final String title;
  final Map<String, String> options;
  final String value;
  final bool open;
  final VoidCallback onToggle;
  final ValueChanged<String> onSelect;

  const _FilterGroup({
    required this.title,
    required this.options,
    required this.value,
    required this.open,
    required this.onToggle,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final chosen = value.isNotEmpty;
    final reduceMotion = AppMotion.reduced(context);
    final duration = reduceMotion ? Duration.zero : AppMotion.base;

    final (bg, border) = open
        ? (AppColors.brand50, AppColors.brand950)
        : chosen
        ? (AppColors.mint50, AppColors.brand600)
        : (AppColors.surface, AppColors.borderStrong);

    final header = Semantics(
      button: true,
      expanded: open,
      label: chosen ? '$title, ${labelFor(options, value)}' : title,
      excludeSemantics: true,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.smAll,
          side: BorderSide(color: border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onToggle,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s16,
                vertical: AppSpacing.s8,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppText.label.copyWith(
                            color: open || chosen
                                ? AppColors.brand950
                                : AppColors.body,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (chosen)
                          Text(
                            labelFor(options, value),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption.copyWith(
                              color: AppColors.brand700,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (chosen) ...[
                    const _CountBadge(),
                    const SizedBox(width: AppSpacing.s8),
                  ],
                  AnimatedRotation(
                    turns: open ? 0.5 : 0,
                    duration: duration,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 22,
                      color: open || chosen
                          ? AppColors.brand950
                          : AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        AnimatedSize(
          duration: duration,
          curve: AppMotion.enter,
          alignment: Alignment.topCenter,
          child: open
              ? Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.smAll,
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppShadows.card,
                  ),
                  child: Column(
                    children: [
                      for (final e in options.entries)
                        _RadioRow(
                          label: e.key,
                          selected: e.value == value,
                          onTap: () => onSelect(e.value),
                        ),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// Web's "1" badge on a chosen filter button.
class _CountBadge extends StatelessWidget {
  const _CountBadge();

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      color: AppColors.brand950,
      shape: BoxShape.circle,
    ),
    child: Text(
      '1',
      style: AppText.micro.copyWith(
        color: AppColors.surface,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// One option: 18px ring (dot when chosen) + label; the whole row is the
/// 44px target.
class _RadioRow extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RadioRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12,
              vertical: AppSpacing.s8,
            ),
            child: Row(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surface,
                    border: Border.all(
                      color: selected
                          ? AppColors.brand950
                          : AppColors.borderStrong,
                      width: 2,
                    ),
                  ),
                  child: selected
                      ? Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.brand950,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Text(
                    label,
                    style: AppText.body.copyWith(
                      color: selected ? AppColors.title : AppColors.body,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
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

/// Search / location field in the filter sheets: `sunken` fill, no border,
/// `brand600` ring on focus.
InputDecoration searchFieldDecoration({
  required String hint,
  required IconData icon,
  Widget? suffix,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: AppText.body.copyWith(color: AppColors.subtle),
    prefixIcon: Icon(icon, size: 20, color: AppColors.muted),
    suffixIcon: suffix,
    filled: true,
    fillColor: AppColors.sunken,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(vertical: 14),
    border: const OutlineInputBorder(
      borderRadius: AppRadius.mdAll,
      borderSide: BorderSide.none,
    ),
    enabledBorder: const OutlineInputBorder(
      borderRadius: AppRadius.mdAll,
      borderSide: BorderSide.none,
    ),
    focusedBorder: const OutlineInputBorder(
      borderRadius: AppRadius.mdAll,
      borderSide: BorderSide(color: AppColors.brand600, width: 1.5),
    ),
  );
}

/// The chosen filters as (label, filters without it), in the web's order;
/// location first.
List<(String, SearchFilters)> activeFilterChips(
  SearchFilters f, {
  required Map<String, String> categories,
}) => [
  if (f.locationQuery.trim().isNotEmpty)
    (f.locationQuery.trim(), f.copyWith(locationQuery: '')),
  if (f.jobType.isNotEmpty)
    (labelFor(kJobTypeOptions, f.jobType), f.copyWith(jobType: '')),
  if (f.experienceLevel.isNotEmpty)
    (
      labelFor(kExperienceOptions, f.experienceLevel),
      f.copyWith(experienceLevel: ''),
    ),
  if (f.education.isNotEmpty)
    (labelFor(kEducationOptions, f.education), f.copyWith(education: '')),
  if (f.payRange.isNotEmpty)
    (labelFor(kPayRangeOptions, f.payRange), f.copyWith(payRange: '')),
  if (f.jobCategory.isNotEmpty)
    (labelFor(categories, f.jobCategory), f.copyWith(jobCategory: '')),
];

/// "Full Time ×" (web ActiveFilterChips): mint fill, `mint200` border,
/// `brand950` text; tapping anywhere removes it.
class ActiveFilterChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const ActiveFilterChip({
    super.key,
    required this.label,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Remove filter $label',
      excludeSemantics: true,
      child: Material(
        color: AppColors.brand50,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.fullAll,
          side: BorderSide(color: AppColors.mint200),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onRemove,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.s12,
              6,
              AppSpacing.s8,
              6,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: AppColors.brand950,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s4),
                const Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: AppColors.brand950,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
