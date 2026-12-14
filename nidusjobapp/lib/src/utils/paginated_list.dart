import 'package:flutter_riverpod/flutter_riverpod.dart';

class _Sentinel {
  const _Sentinel();
}

const _kSentinel = _Sentinel();

class PaginatedListState<T> {
  final List<T> allItems;
  final int displayCount;
  final bool isLoading;
  final String search;
  final String? filter;
  final String? error;

  const PaginatedListState({
    this.allItems = const [],
    this.displayCount = pageSize,
    this.isLoading = true,
    this.search = '',
    this.filter,
    this.error,
  });

  static const int pageSize = 10;

  PaginatedListState<T> copyWith({
    List<T>? allItems,
    int? displayCount,
    bool? isLoading,
    String? search,
    Object? filter = _kSentinel,
    Object? error = _kSentinel,
  }) =>
      PaginatedListState<T>(
        allItems: allItems ?? this.allItems,
        displayCount: displayCount ?? this.displayCount,
        isLoading: isLoading ?? this.isLoading,
        search: search ?? this.search,
        filter: identical(filter, _kSentinel) ? this.filter : filter as String?,
        error: identical(error, _kSentinel) ? this.error : error as String?,
      );
}

abstract class PaginatedListNotifier<T>
    extends Notifier<PaginatedListState<T>> {
  Future<List<T>> fetchItems();

  bool matchesSearch(T item, String query);

  bool matchesFilter(T item, String filter) => true;

  void onItemsLoaded(List<T> items) {}

  void init() {}

  @override
  PaginatedListState<T> build() {
    init();
    _load();
    return PaginatedListState<T>(isLoading: true);
  }

  List<T> filteredItems() {
    var items = state.allItems;
    final f = state.filter;
    if (f != null && f.isNotEmpty) {
      items = items.where((i) => matchesFilter(i, f)).toList();
    }
    if (state.search.isNotEmpty) {
      items = items.where((i) => matchesSearch(i, state.search)).toList();
    }
    return items;
  }

  List<T> displayedItems() =>
      filteredItems().take(state.displayCount).toList();

  bool get hasMore => filteredItems().length > state.displayCount;

  Future<void> refresh() async {
    state = state.copyWith(
      search: '',
      isLoading: true,
      displayCount: PaginatedListState.pageSize,
      error: null,
    );
    await _load();
  }

  void setSearch(String query) {
    state = state.copyWith(
      search: query,
      displayCount: PaginatedListState.pageSize,
    );
  }

  void setFilter(String? filter) {
    state = state.copyWith(
      filter: filter,
      displayCount: PaginatedListState.pageSize,
    );
  }

  void loadMore() {
    if (!hasMore) return;
    final next = state.displayCount + PaginatedListState.pageSize;
    state = state.copyWith(displayCount: next);
  }

  void replaceAll(List<T> items) {
    onItemsLoaded(items);
    state = state.copyWith(allItems: items);
  }

  Future<void> _load() async {
    try {
      final items = await fetchItems();
      onItemsLoaded(items);
      state = state.copyWith(
        allItems: items,
        isLoading: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}

// ── Backend-paginated (server-side) variant ──────────────────────────────────

class BackendPaginatedState<T> {
  final List<T> items;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final String search;
  final String? filter;
  final String? error;

  const BackendPaginatedState({
    this.items = const [],
    this.isLoading = true,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.search = '',
    this.filter,
    this.error,
  });

  BackendPaginatedState<T> copyWith({
    List<T>? items,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    String? search,
    Object? filter = _kSentinel,
    Object? error = _kSentinel,
  }) =>
      BackendPaginatedState<T>(
        items: items ?? this.items,
        isLoading: isLoading ?? this.isLoading,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        hasMore: hasMore ?? this.hasMore,
        search: search ?? this.search,
        filter:
            identical(filter, _kSentinel) ? this.filter : filter as String?,
        error: identical(error, _kSentinel) ? this.error : error as String?,
      );
}

abstract class BackendPaginatedNotifier<T>
    extends Notifier<BackendPaginatedState<T>> {
  int _page = 1;

  /// Bumped whenever the list is reset (search, filter, refresh). A page
  /// that arrives for an older generation is dropped, so a slow earlier
  /// request can't overwrite the results of a newer one.
  int _generation = 0;

  /// Fetch a single page from the backend. Throw on error.
  Future<({List<T> items, bool hasMore})> fetchPage({
    required int page,
    String? search,
    String? filter,
  });

  void init() {}

  @override
  BackendPaginatedState<T> build() {
    init();
    _load(append: false);
    // Use <T>[] not const [] — const [] has runtime type List<Never>, which
    // causes runtime type errors on firstWhere(orElse:) at call sites.
    return BackendPaginatedState<T>(isLoading: true, items: <T>[]);
  }

  Future<void> setSearch(String query) async {
    _page = 1;
    _generation++;
    state = state.copyWith(
      search: query,
      isLoading: true,
      items: <T>[],
      hasMore: true,
      error: null,
    );
    await _load(append: false);
  }

  Future<void> setFilter(String? filter) async {
    _page = 1;
    _generation++;
    state = state.copyWith(
      filter: filter,
      isLoading: true,
      items: <T>[],
      hasMore: true,
      error: null,
    );
    await _load(append: false);
  }

  Future<void> refresh() async {
    _page = 1;
    _generation++;
    state = state.copyWith(
      search: '',
      isLoading: true,
      items: <T>[],
      hasMore: true,
      error: null,
    );
    await _load(append: false);
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore || state.isLoading) return;
    _page++;
    state = state.copyWith(isLoadingMore: true);
    await _load(append: true);
  }

  /// Replace the current item list (for optimistic mutations).
  void replaceItems(List<T> items) {
    state = state.copyWith(items: items);
  }

  Future<void> _load({required bool append}) async {
    // Yield one microtask so build() can return and initialize the provider
    // state before we access `state`. Without this, reading state.search here
    // throws "Bad state: Tried to read the state of an uninitialized provider"
    // when _load() is called synchronously from build().
    await Future<void>.value();
    final generation = _generation;
    try {
      final search = state.search.isEmpty ? null : state.search;
      final filter =
          (state.filter == null || state.filter!.isEmpty) ? null : state.filter;
      final result =
          await fetchPage(page: _page, search: search, filter: filter);
      if (generation != _generation) return;
      state = state.copyWith(
        items: append ? [...state.items, ...result.items] : result.items,
        isLoading: false,
        isLoadingMore: false,
        hasMore: result.hasMore,
        error: null,
      );
    } catch (e) {
      if (generation != _generation) return;
      state = state.copyWith(
        isLoading: false,
        isLoadingMore: false,
        hasMore: false,
        error: e.toString(),
      );
    }
  }
}
