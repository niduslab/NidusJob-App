import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/companies/model/company_model.dart';
import 'package:nidusjob_mobile/src/features/companies/provider/company_provider.dart';
import 'package:nidusjob_mobile/src/features/companies/view/company_detail_view.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/utils/save_feedback.dart';
import 'package:nidusjob_mobile/src/widgets/verified_badge.dart';

const _kCanvas = Color(0xFFF4F6F5);
const _kCardBorder = Color(0xFFE9EDEB);

class CompaniesView extends ConsumerStatefulWidget {
  static const routePath = '/companies';

  const CompaniesView({super.key});

  @override
  ConsumerState<CompaniesView> createState() => _CompaniesViewState();
}

class _CompaniesViewState extends ConsumerState<CompaniesView> {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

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
    if (state.isLoading) return 'Loading companies…';
    final total = ref.read(companiesProvider.notifier).total;
    final n = total ?? state.items.length;
    if (state.search.isNotEmpty) {
      return n == 1 ? '1 result for "${state.search}"' : '$n results for "${state.search}"';
    }
    return n == 1 ? '1 company hiring on NidusJob' : '$n companies hiring on NidusJob';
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
    // Clear the floating nav bar + the system gesture bar.
    final bottomPad = 120 + MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),
                  const Text(
                    'Hiring Companies',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _countLabel(state),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.15), width: 1),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.search_rounded,
                            color: Colors.white.withValues(alpha: 0.6),
                            size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            textInputAction: TextInputAction.search,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 15),
                            decoration: InputDecoration(
                              hintText: 'Search companies…',
                              hintStyle: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.4),
                                  fontSize: 15),
                              border: InputBorder.none,
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onChanged: (v) =>
                                ref.read(companiesProvider.notifier).setSearch(v),
                          ),
                        ),
                        if (_searchCtrl.text.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _searchCtrl.clear();
                              ref
                                  .read(companiesProvider.notifier)
                                  .setSearch('');
                            },
                            child: Icon(Icons.close_rounded,
                                color: Colors.white.withValues(alpha: 0.6),
                                size: 18),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: _kCanvas,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
                child: state.isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                            color: AppColors.primary),
                      )
                    : state.error != null && state.items.isEmpty
                        ? _ErrorView(
                            message: state.error!,
                            onRetry: () =>
                                ref.read(companiesProvider.notifier).refresh(),
                          )
                        : state.items.isEmpty
                            ? _EmptyView(searching: state.search.isNotEmpty)
                            : RefreshIndicator(
                                color: AppColors.primary,
                                onRefresh: () {
                                  _searchCtrl.clear();
                                  return ref
                                      .read(companiesProvider.notifier)
                                      .refresh();
                                },
                                child: ListView.builder(
                                  controller: _scrollCtrl,
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: EdgeInsets.fromLTRB(
                                      16, 20, 16, bottomPad),
                                  itemCount: state.items.length +
                                      (state.isLoadingMore ? 1 : 0),
                                  itemBuilder: (context, index) {
                                    if (index == state.items.length) {
                                      return const Padding(
                                        padding:
                                            EdgeInsets.symmetric(vertical: 16),
                                        child: Center(
                                          child: CircularProgressIndicator(
                                              color: AppColors.primary),
                                        ),
                                      );
                                    }
                                    final company = state.items[index];
                                    return CompanyCard(
                                      company: company,
                                      onTap: () => context.push(
                                        CompanyDetailView.routePath,
                                        extra: company,
                                      ),
                                      onToggleSave: () =>
                                          _onToggleSave(company.id),
                                    );
                                  },
                                ),
                              ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Company row card: logo, name + verified seal, industry, location,
/// team size + open-jobs chips, save toggle.
class CompanyCard extends StatelessWidget {
  final CompanyModel company;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;

  const CompanyCard({
    super.key,
    required this.company,
    required this.onTap,
    required this.onToggleSave,
  });

  @override
  Widget build(BuildContext context) {
    final hasJobs = company.openPositions > 0;
    final location = _shortLocation(company.location);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: _kCardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CompanyLogo(logoUrl: company.logoUrl, name: company.name),
                    const SizedBox(width: 12),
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
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              if (company.isVerified) ...[
                                const SizedBox(width: 4),
                                const VerifiedBadge(
                                  size: 16,
                                  tooltip: 'Verified Company',
                                ),
                              ],
                            ],
                          ),
                          if (company.industry != null &&
                              company.industry!.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              _titleCase(company.industry!),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                          if (location != null) ...[
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.location_on_outlined,
                                    size: 14, color: AppColors.textMuted),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    location,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    _SaveButton(saved: company.isSaved, onTap: onToggleSave),
                  ],
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Row(
                    children: [
                      // Wrap, not Row: with large system text the chips
                      // move to a second line instead of overflowing.
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 6,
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
                      const SizedBox(width: 8),
                      const Text(
                        'View',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          size: 20, color: AppColors.primaryDark),
                    ],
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

class _SaveButton extends StatelessWidget {
  final bool saved;
  final VoidCallback onTap;

  const _SaveButton({required this.saved, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: saved ? 'Saved' : 'Save company',
      child: Material(
        color: saved ? AppColors.accentLight : const Color(0xFFF4F6F5),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(
              saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              size: 19,
              color: saved ? AppColors.primaryDark : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _CompanyLogo extends StatelessWidget {
  final String? logoUrl;
  final String name;

  const _CompanyLogo({this.logoUrl, required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kCardBorder),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: logoUrl != null
              ? Image.network(
                  logoUrl!,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stack) => _fallback,
                )
              : _fallback,
        ),
      ),
    );
  }

  Widget get _fallback => Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : 'C',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 22,
            color: AppColors.primary,
          ),
        ),
      );
}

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
    final fg = highlight ? AppColors.primaryDark : const Color(0xFF5B6472);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: highlight ? AppColors.accentLight : const Color(0xFFF2F4F3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: highlight ? AppColors.primary : fg),
          const SizedBox(width: 5),
          Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline,
                color: AppColors.primary, size: 48),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.black54),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryDark),
              child: const Text('Retry',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final bool searching;

  const _EmptyView({required this.searching});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.accentLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.business_rounded,
                  size: 32, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            const Text(
              'No companies found',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            if (searching) ...[
              const SizedBox(height: 6),
              const Text(
                'Try a different name or a shorter search.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: AppColors.textMuted),
              ),
            ],
          ],
        ),
      ),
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
