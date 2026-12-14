import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/features/companies/view/saved_companies_view.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/companies/model/company_model.dart';
import 'package:nidusjob_mobile/src/features/companies/provider/company_provider.dart';
import 'package:nidusjob_mobile/src/features/companies/view/company_detail_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_card.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/utils/save_feedback.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';
import 'package:nidusjob_mobile/src/widgets/save_icon_button.dart';
import 'package:nidusjob_mobile/src/widgets/search_app_header.dart';
import 'package:nidusjob_mobile/src/widgets/verified_badge.dart';

class CompaniesView extends ConsumerStatefulWidget {
  static const routePath = '/companies';

  const CompaniesView({super.key});

  @override
  ConsumerState<CompaniesView> createState() => _CompaniesViewState();
}

class _CompaniesViewState extends ConsumerState<CompaniesView> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _stagger = FirstLoadStagger();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(companiesProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      ref.read(companiesProvider.notifier).loadMore();
    }
  }

  Future<void> _onToggleSave(int companyId) async {
    final err =
        await ref.read(companiesProvider.notifier).toggleSave(companyId);
    if (!mounted) return;
    if (err != null) return context.showErrorSnackBar(err);
    final saved = ref
        .read(companiesProvider)
        .items
        .where((c) => c.id == companyId)
        .firstOrNull
        ?.isSaved;
    if (saved == null) return;
    context.showSaveToast(
      thing: SavedThing.company,
      saved: saved,
      onUndo: () => _onToggleSave(companyId),
    );
  }

  String _countLabel(BackendPaginatedState<CompanyModel> state) {
    final total = ref.read(companiesProvider.notifier).total;
    final n = total ?? state.items.length;
    if (state.search.isNotEmpty) {
      return n == 1 ? '1 result for "${state.search}"' : '$n results for "${state.search}"';
    }
    return n == 1 ? '1 company hiring on NidusJob' : '$n companies hiring on NidusJob';
  }

  void _setSearch(String v) {
    _stagger.reset();
    ref.read(companiesProvider.notifier).setSearch(v);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<BackendPaginatedState<CompanyModel>>(companiesProvider,
        (prev, next) {
      if (next.error != null &&
          next.error != prev?.error &&
          next.items.isNotEmpty) {
        context.showErrorSnackBar(next.error!);
      }
    });

    final state = ref.watch(companiesProvider);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: SearchAppHeader(
        title: 'Hiring companies',
        actions: [
          IconButton(
            tooltip: 'Saved companies',
            icon: const Icon(Icons.bookmark_border_rounded,
                color: AppColors.title),
            onPressed: () => context.push(SavedCompaniesView.routePath),
          ),
          const SizedBox(width: 4),
        ],
        hintText: 'Search companies…',
        controller: _searchCtrl,
        onChanged: _setSearch,
        onClear: () {
          _searchCtrl.clear();
          _setSearch('');
        },
      ),
      body: Column(
        children: [
          // ── Result count ───────────────────────────────────────
          if (!state.isLoading && (state.error == null || state.items.isNotEmpty))
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _countLabel(state),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption,
                ),
              ),
            ),
          Expanded(child: _buildBody(state)),
        ],
      ),
    );
  }

  Widget _buildBody(BackendPaginatedState<CompanyModel> state) {
    // Clear the floating nav bar + the system gesture bar.
    final bottomPad = 120 + MediaQuery.paddingOf(context).bottom;

    if (state.isLoading) return const CompanyListSkeleton();

    if (state.error != null && state.items.isEmpty) {
      return AppErrorState(
        message: state.error!,
        onRetry: () => ref.read(companiesProvider.notifier).refresh(),
      );
    }

    if (state.items.isEmpty) {
      final searching = state.search.isNotEmpty;
      return AppEmptyState(
        icon: searching ? Icons.search_off_rounded : Icons.business_rounded,
        title: searching
            ? 'No companies match "${state.search}"'
            : 'No companies found',
        message: searching
            ? 'Try a different name or a shorter search.'
            : 'New companies join every week. Pull down to refresh.',
      );
    }

    return RefreshIndicator(
      color: AppColors.brand950,
      onRefresh: () {
        _searchCtrl.clear();
        _stagger.reset();
        return ref.read(companiesProvider.notifier).refresh();
      },
      child: ListView.builder(
        controller: _scrollCtrl,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
            AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, bottomPad),
        itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == state.items.length) return const CompanyCardSkeleton();
          final company = state.items[index];
          return _stagger.wrap(
            context,
            company.id,
            index,
            CompanyCard(
              company: company,
              onTap: () =>
                  context.push(CompanyDetailView.routePath, extra: company),
              onToggleSave: () => _onToggleSave(company.id),
            ),
          );
        },
      ),
    );
  }
}

/// Company row card (design system: company card): logo tile, name +
/// verified seal, industry, location; team-size and open-jobs chips; save
/// toggle top-right. The whole card is the tap target.
class CompanyCard extends StatelessWidget {
  final CompanyModel company;
  final VoidCallback onTap;
  final VoidCallback? onToggleSave;

  /// Overrides [CompanyModel.isSaved] (the Saved list knows every row is).
  final bool? saved;

  /// Replaces "View ›" in the footer (e.g. "Unfollow" on the Following
  /// list), so the name keeps the full width.
  final Widget? footerAction;

  const CompanyCard({
    super.key,
    required this.company,
    required this.onTap,
    this.onToggleSave,
    this.saved,
    this.footerAction,
  });

  @override
  Widget build(BuildContext context) {
    final hasJobs = company.openPositions > 0;
    final location = _shortLocation(company.location);
    final industry = company.industry;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: AppRadius.lgAll,
          boxShadow: AppShadows.card,
        ),
        child: Material(
          color: AppColors.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.lgAll,
            side: BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s16, AppSpacing.s16, AppSpacing.s8, AppSpacing.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      JobCompanyLogo(url: company.logoUrl, name: company.name),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    company.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.subtitle,
                                  ),
                                ),
                                if (company.isVerified) ...[
                                  const SizedBox(width: AppSpacing.s4),
                                  const VerifiedBadge(
                                    size: 16,
                                    tooltip: 'Verified Company',
                                  ),
                                ],
                              ],
                            ),
                            if (industry != null && industry.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                _titleCase(industry),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.label,
                              ),
                            ],
                            if (location != null) ...[
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Icon(Icons.location_on_outlined,
                                      size: 15, color: AppColors.muted),
                                  const SizedBox(width: AppSpacing.s4),
                                  Expanded(
                                    child: Text(
                                      location,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.caption,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (onToggleSave != null)
                        SaveIconButton(
                          saved: saved ?? company.isSaved,
                          onTap: onToggleSave!,
                          thing: 'company',
                        )
                      else
                        const SizedBox(width: AppSpacing.s8),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.s8),
                    child: Row(
                      children: [
                        // Wrap, not Row: with large system text the chips
                        // move to a second line instead of overflowing.
                        Expanded(
                          child: Wrap(
                            spacing: AppSpacing.s8,
                            runSpacing: AppSpacing.s8,
                            children: [
                              if (company.size != null &&
                                  company.size!.isNotEmpty)
                                _InfoChip(
                                  icon: Icons.groups_2_outlined,
                                  label: company.size!,
                                ),
                              _InfoChip(
                                icon: Icons.work_outline_rounded,
                                label: hasJobs
                                    ? '${company.openPositions} open '
                                        '${company.openPositions == 1 ? 'job' : 'jobs'}'
                                    : 'No open jobs',
                                highlight: hasJobs,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s8),
                        if (footerAction != null)
                          footerAction!
                        else ...[
                          Text(
                            'View',
                            style: AppText.label.copyWith(
                              color: AppColors.brand700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded,
                              size: 20, color: AppColors.brand700),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Fact chip on a company card. Neutral (`sunken` / `body`); the open-jobs
/// chip is `brand50` / `brand950` when the company is hiring.
class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlight;

  const _InfoChip({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = highlight ? AppColors.brand950 : AppColors.body;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: highlight ? AppColors.brand50 : AppColors.sunken,
        borderRadius: AppRadius.smAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: highlight ? AppColors.brand950 : AppColors.muted),
          const SizedBox(width: AppSpacing.s4),
          Text(
            label,
            maxLines: 1,
            style: AppText.label.copyWith(
              color: fg,
              fontWeight: highlight ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Skeleton shaped like [CompanyCard].
class CompanyCardSkeleton extends StatelessWidget {
  const CompanyCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SkeletonBox(width: 48, height: 48),
              SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 160, height: 14),
                    SizedBox(height: AppSpacing.s8),
                    SkeletonBox(width: 110, height: 12),
                    SizedBox(height: AppSpacing.s8),
                    SkeletonBox(width: 130, height: 12),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.s16),
          Row(
            children: [
              SkeletonBox(width: 72, height: 24),
              SizedBox(width: AppSpacing.s8),
              SkeletonBox(width: 96, height: 24),
            ],
          ),
        ],
      ),
    );
  }
}

/// A list of company-card skeletons with the screen's padding.
class CompanyListSkeleton extends StatelessWidget {
  const CompanyListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, 0),
      itemCount: 4,
      itemBuilder: (_, _) => const CompanyCardSkeleton(),
    );
  }
}

/// "Dhaka, Dhaka Division, 1212, Bangladesh" → "Dhaka, Bangladesh".
String? _shortLocation(String? location) {
  if (location == null) return null;
  final parts = location
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty && int.tryParse(s) == null)
      .toList();
  if (parts.isEmpty) return null;
  if (parts.length == 1 || parts.first == parts.last) return parts.first;
  return '${parts.first}, ${parts.last}';
}

/// "it_software" → "IT Software".
String _titleCase(String s) => s
    .replaceAll('_', ' ')
    .split(' ')
    .map((w) => const {'it', 'ai', 'hr', 'ui', 'ux', 'ngo', 'rmg'}
            .contains(w.toLowerCase())
        ? w.toUpperCase()
        : w.isEmpty
            ? ''
            : '${w[0].toUpperCase()}${w.substring(1)}')
    .join(' ');
