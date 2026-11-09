import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/companies/model/company_model.dart';
import 'package:nidusjob_mobile/src/features/companies/provider/following_companies_provider.dart';
import 'package:nidusjob_mobile/src/features/companies/view/companies_view.dart';
import 'package:nidusjob_mobile/src/features/companies/view/company_detail_view.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/search_debounce.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';
import 'package:nidusjob_mobile/src/widgets/search_app_header.dart';

class FollowingCompaniesView extends ConsumerStatefulWidget {
  const FollowingCompaniesView({super.key});

  static const routePath = '/companies/following';

  @override
  ConsumerState<FollowingCompaniesView> createState() =>
      _FollowingCompaniesViewState();
}

class _FollowingCompaniesViewState extends ConsumerState<FollowingCompaniesView>
    with SearchDebounceMixin {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(followingCompaniesProvider.notifier).refresh();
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
      ref.read(followingCompaniesProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    debounceSearch(
        value, ref.read(followingCompaniesProvider.notifier).setSearch);
  }

  Future<void> _onUnfollow(CompanyModel company) async {
    final err = await ref
        .read(followingCompaniesProvider.notifier)
        .unfollow(company.slug);
    if (err != null && mounted) context.showErrorSnackBar(err);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<PaginatedListState<CompanyModel>>(followingCompaniesProvider,
        (prev, next) {
      if (next.error != null &&
          next.error != prev?.error &&
          next.allItems.isNotEmpty) {
        context.showErrorSnackBar(next.error!);
      }
    });

    final state = ref.watch(followingCompaniesProvider);
    final notifier = ref.read(followingCompaniesProvider.notifier);
    final companies = notifier.displayedItems();
    final filtered = notifier.filteredItems();
    final hasMore = notifier.hasMore;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: SearchAppHeader(
        title: 'Following',
        hintText: 'Search companies…',
        controller: _searchCtrl,
        onChanged: _onSearchChanged,
        onClear: () {
          _searchCtrl.clear();
          ref.read(followingCompaniesProvider.notifier).setSearch('');
        },
      ),
      body: _buildBody(state, notifier, companies, filtered, hasMore),
    );
  }

  Widget _buildBody(
    PaginatedListState<CompanyModel> state,
    FollowingCompaniesNotifier notifier,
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
        icon: Icons.business_outlined,
        title: 'Not following any companies',
        message: 'Follow companies to hear when they post new jobs.',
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
            footerAction: OutlinedButton(
              onPressed: () => _onUnfollow(company),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding:
                    const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
                textStyle: AppText.label.copyWith(fontWeight: FontWeight.w600),
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              child: const Text('Unfollow'),
            ),
          );
        },
      ),
    );
  }
}
