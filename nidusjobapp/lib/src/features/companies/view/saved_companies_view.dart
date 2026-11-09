import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/companies/model/company_model.dart';
import 'package:nidusjob_mobile/src/features/companies/provider/saved_companies_provider.dart';
import 'package:nidusjob_mobile/src/features/companies/view/companies_view.dart';
import 'package:nidusjob_mobile/src/features/companies/view/company_detail_view.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/search_debounce.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/utils/save_feedback.dart';
import 'package:nidusjob_mobile/src/features/companies/repository/company_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';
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
      backgroundColor: AppColors.canvas,
      appBar: SearchAppHeader(
        title: 'Saved companies',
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
    if (state.isLoading) return const CompanyListSkeleton();
    if (state.error != null && state.allItems.isEmpty) {
      return AppErrorState(message: state.error!, onRetry: notifier.refresh);
    }
    if (state.allItems.isEmpty) {
      return AppEmptyState(
        icon: Icons.bookmark_border_rounded,
        title: 'No saved companies',
        message: 'Tap the bookmark on any company to keep it here.',
        actionLabel: 'Browse companies',
        onAction: () => context.go(CompaniesView.routePath),
      );
    }
    if (filtered.isEmpty) {
      return AppEmptyState(
        icon: Icons.search_off_rounded,
        title: state.search.isEmpty
            ? 'No matches'
            : 'No results for "${state.search}"',
        message: 'Try a different search term.',
      );
    }

    return RefreshIndicator(
      color: AppColors.brand950,
      onRefresh: notifier.refresh,
      child: ListView.builder(
        controller: _scrollCtrl,
        padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s12,
            AppSpacing.s16, AppSpacing.s32 + MediaQuery.paddingOf(context).bottom),
        itemCount: companies.length + (hasMore ? 1 : 0),
        itemBuilder: (ctx, i) {
          if (i == companies.length) return const CompanyCardSkeleton();
          final company = companies[i];
          return CompanyCard(
            company: company,
            onTap: () =>
                context.push(CompanyDetailView.routePath, extra: company),
            saved: true,
            onToggleSave: () => _onUnsave(company),
          );
        },
      ),
    );
  }
}
