import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/companies/model/company_model.dart';
import 'package:nidusjob_mobile/src/features/companies/provider/saved_companies_provider.dart';
import 'package:nidusjob_mobile/src/features/companies/view/company_detail_view.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/search_debounce.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/utils/save_feedback.dart';
import 'package:nidusjob_mobile/src/features/companies/repository/company_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/widgets/search_app_header.dart';

class SavedCompaniesView extends ConsumerStatefulWidget {
  const SavedCompaniesView({super.key});

  static const routePath = '/companies/saved';

  @override
  ConsumerState<SavedCompaniesView> createState() => _SavedCompaniesViewState();
}

class _SavedCompaniesViewState extends ConsumerState<SavedCompaniesView>
    with SearchDebounceMixin {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(savedCompaniesProvider.notifier).refresh();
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
      ref.read(savedCompaniesProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    debounceSearch(value, ref.read(savedCompaniesProvider.notifier).setSearch);
  }

  Future<void> _onUnsave(CompanyModel company) async {
    final err =
        await ref.read(savedCompaniesProvider.notifier).unsave(company.id);
    if (!mounted) return;
    if (err != null) return context.showErrorSnackBar(err);
    context.showSaveToast(
      thing: SavedThing.company,
      saved: false,
      onUndo: () => _undoUnsave(company),
    );
  }

  /// Undo = save it again (same toggle endpoint), then reload the list.
  Future<void> _undoUnsave(CompanyModel company) async {
    final result = await CompanyRepository(dio: ref.read(dioProvider))
        .toggleSaveCompany(company.id);
    if (!mounted) return;
    result.fold(
      (f) => context.showErrorSnackBar(f.message),
      (_) => ref.read(savedCompaniesProvider.notifier).refresh(),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<PaginatedListState<CompanyModel>>(savedCompaniesProvider,
        (prev, next) {
      if (next.error != null &&
          next.error != prev?.error &&
          next.allItems.isNotEmpty) {
        context.showErrorSnackBar(next.error!);
      }
    });

    final state = ref.watch(savedCompaniesProvider);
    final notifier = ref.read(savedCompaniesProvider.notifier);
    final companies = notifier.displayedItems();
    final filtered = notifier.filteredItems();
    final hasMore = notifier.hasMore;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: SearchAppHeader(
        title: 'Saved Companies',
        hintText: 'Search companies…',
        controller: _searchCtrl,
        onChanged: _onSearchChanged,
        onClear: () {
          _searchCtrl.clear();
          ref.read(savedCompaniesProvider.notifier).setSearch('');
        },
      ),
      body: _buildBody(state, notifier, companies, filtered, hasMore),
    );
  }

  Widget _buildBody(
    PaginatedListState<CompanyModel> state,
    SavedCompaniesNotifier notifier,
    List<CompanyModel> companies,
    List<CompanyModel> filtered,
    bool hasMore,
  ) {
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (state.error != null && state.allItems.isEmpty) {
      return _ErrorState(onRetry: notifier.refresh, message: state.error!);
    }
    if (state.allItems.isEmpty) {
      return const _EmptyState();
    }
    if (filtered.isEmpty) {
      return _NoResultsState(query: state.search);
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: notifier.refresh,
      child: ListView.builder(
        controller: _scrollCtrl,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        itemCount: companies.length + (hasMore ? 1 : 0),
        itemBuilder: (ctx, i) {
          if (i == companies.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator(
                    color: AppColors.primary, strokeWidth: 2),
              ),
            );
          }
          return _SavedCompanyCard(
            company: companies[i],
            onTap: () =>
                context.push(CompanyDetailView.routePath, extra: companies[i]),
            onUnsave: () => _onUnsave(companies[i]),
          );
        },
      ),
    );
  }
}

// ── Company card ──────────────────────────────────────────────────────────────

class _SavedCompanyCard extends StatelessWidget {
  final CompanyModel company;
  final VoidCallback onTap;
  final VoidCallback onUnsave;

  const _SavedCompanyCard({
    required this.company,
    required this.onTap,
    required this.onUnsave,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.grey200, width: 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _CompanyLogo(url: company.logoUrl, name: company.name),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    company.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0A1F24),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _meta,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.grey500,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (company.openPositions > 0) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${company.openPositions} open position${company.openPositions == 1 ? '' : 's'}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: onUnsave,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: AppColors.grey100,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.grey200),
                ),
                child: Text(
                  'Unsave',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.grey600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String get _meta {
    final parts = <String>[];
    if (company.industry != null && company.industry!.isNotEmpty) {
      parts.add(company.industry!
          .replaceAll('_', ' ')
          .split(' ')
          .map((w) =>
              w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
          .join(' '));
    }
    if (company.location != null && company.location!.isNotEmpty) {
      parts.add(company.location!);
    }
    return parts.join(' · ');
  }
}

class _CompanyLogo extends StatelessWidget {
  final String? url;
  final String name;

  const _CompanyLogo({required this.url, required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: AppColors.grey100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: url != null
            ? Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallback(),
              )
            : _fallback(),
      ),
    );
  }

  Widget _fallback() => Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryDark,
          ),
        ),
      );
}

// ── State widgets ─────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bookmark_border_rounded, size: 72, color: AppColors.grey200),
          const SizedBox(height: 16),
          Text(
            'No saved companies',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.grey400,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Companies you save will appear here',
            style: TextStyle(fontSize: 14, color: AppColors.grey400),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _NoResultsState extends StatelessWidget {
  final String query;
  const _NoResultsState({required this.query});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded, size: 56, color: AppColors.grey300),
            const SizedBox(height: 16),
            Text(
              'No results for "$query"',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.grey600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try a different search term.',
              style: TextStyle(fontSize: 13, color: AppColors.grey400),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 48, color: AppColors.grey300),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.grey500),
            ),
            const SizedBox(height: 20),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
