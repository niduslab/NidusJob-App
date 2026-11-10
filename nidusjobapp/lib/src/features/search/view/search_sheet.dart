import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/search/provider/search_provider.dart';
import 'package:nidusjob_mobile/src/features/search/repository/search_repository.dart';
import 'package:nidusjob_mobile/src/features/search/view/search_results_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';

// ── Popular & autocomplete data ───────────────────────────────────────────────

const _kPopularSearches = [
  'UI/UX Designer', 'Product Manager', 'Flutter Developer', 'Data Scientist',
  'DevOps Engineer', 'AI Engineer', 'Frontend Developer', 'Marketing Lead',
  'Business Analyst', 'iOS Developer',
];

const _kAutocompletePool = [
  'UI/UX Designer', 'UX Researcher', 'Product Designer', 'Product Manager',
  'Flutter Developer', 'Mobile Developer', 'iOS Developer', 'Android Developer',
  'Data Scientist', 'Data Analyst', 'Machine Learning Engineer', 'AI Engineer',
  'DevOps Engineer', 'Backend Developer', 'Frontend Developer',
  'Full Stack Developer', 'Web Developer', 'Marketing Lead', 'Content Writer',
  'Business Analyst', 'Sales Executive', 'QA Engineer', 'Project Manager',
  'Python Developer', 'React Developer', 'Node.js Developer', 'Cloud Engineer',
  'Cybersecurity Analyst', 'Graphic Designer', 'Motion Designer',
];

// ── Filter label → API value maps ─────────────────────────────────────────────

const _kJobTypeMap = {
  'Full time': 'full_time',
  'Part time': 'part_time',
  'Internship': 'internship',
  'Freelance': 'freelance',
  'Temporary': 'temporary',
};

const _kExperienceMap = {
  '0-1 yr': '0_1_years',
  '1-2 yrs': '1_2_years',
  '2-4 yrs': '2_4_years',
  '4-5 yrs': '4_5_years',
  '6-7 yrs': '6_7_years',
  '8-9 yrs': '8_9_years',
};

const _kEducationMap = {
  'High School': 'high_school',
  'Diploma': 'diploma',
  'Associate Degree': 'associate',
  'Bachelor Degree': 'bachelor',
  'Master Degree': 'master',
  'PhD': 'phd',
  'Certificate': 'certificate',
  'Professional Certification': 'professional',
  'Not Required': 'none',
};

/// Fallback only — the sheet loads the live list from `GET /jobs/categories/`
/// (sorted by open jobs) and uses this if that call fails.
const _kCategoryMap = {
  'Sales': 'sales',
  'Marketing': 'marketing',
  'Human Resources': 'human_resources',
  'Management': 'management',
  'Development': 'development',
  'AI': 'ai',
  'AI Engineer': 'ai-engineer',
  'Business': 'business',
  'Customer Service': 'customer_service',
  'Design': 'design',
  'HR & Recruiting': 'hr-recruiting',
  'IT & Software': 'it_software',
  'Law & Firm': 'law-firm',
  'Security': 'security',
};

/// Live categories (label → slug), loaded once per app run.
Map<String, String>? _cachedCategories;

/// Same as web: "Customer_Service" → "Customer Service".
String _categoryLabel(String name) => name
    .trim()
    .replaceAll(RegExp(r'[_-]'), ' ')
    .replaceAllMapped(RegExp(r'\b\w'), (m) => m[0]!.toUpperCase());

/// How many categories show before "+N more".
const _kCollapsedCategories = 12;

const _kPayRangeMap = {
  '0 – 10,000': '0_10000',
  '10,000 – 30,000': '10000_30000',
  '30,000 – 80,000': '30000_80000',
  '80,000 – 150,000': '80000_150000',
  '150,000 – 500,000': '150000_500000',
};

// In-memory recents (resets on app restart)
final List<String> _recents = [];

// ── RotatingSearchBar ─────────────────────────────────────────────────────────

class RotatingSearchBar extends StatefulWidget {
  final VoidCallback onTap;
  const RotatingSearchBar({super.key, required this.onTap});

  @override
  State<RotatingSearchBar> createState() => _RotatingSearchBarState();
}

class _RotatingSearchBarState extends State<RotatingSearchBar> {
  static const _placeholders = [
    'Find jobs by title, skill, or company…',
    'Find your dream job',
    'Onsite, hybrid or remote — anywhere',
    'Discover roles that match you',
    'AI handles the hunt — just type',
  ];

  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 4500), (_) {
      if (mounted) setState(() => _index = (_index + 1) % _placeholders.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.mdAll,
          border: Border.all(color: AppColors.borderStrong),
          boxShadow: AppShadows.card,
        ),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, color: AppColors.muted, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                transitionBuilder: (child, anim) => SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.6),
                    end: Offset.zero,
                  ).animate(anim),
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: Text(
                  _placeholders[_index],
                  key: ValueKey(_index),
                  style: AppText.body.copyWith(color: AppColors.muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const Icon(Icons.tune_rounded, color: AppColors.brand950, size: 20),
          ],
        ),
      ),
    );
  }
}

// ── SearchSheet ───────────────────────────────────────────────────────────────

class SearchSheet extends ConsumerStatefulWidget {
  final String? prefill;
  final String? preselectedCategory;
  final BuildContext outerContext;

  const SearchSheet({
    super.key,
    this.prefill,
    this.preselectedCategory,
    required this.outerContext,
  });

  static void show(
    BuildContext context, {
    String? prefill,
    String? preselectedCategory,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => UncontrolledProviderScope(
        container: ProviderScope.containerOf(context),
        child: SearchSheet(
          prefill: prefill,
          preselectedCategory: preselectedCategory,
          outerContext: context,
        ),
      ),
    );
  }

  @override
  ConsumerState<SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends ConsumerState<SearchSheet> {
  late final TextEditingController _searchCtrl;
  late final TextEditingController _locationCtrl;
  final FocusNode _focusNode = FocusNode();

  String _query = '';
  List<String> _autocomplete = [];
  bool _filtersOpen = false;

  // API-loaded data (fall back to hardcoded if unavailable)
  List<String> _apiHistory = [];
  List<String> _apiPopular = [];

  // Filter display labels (converted to API values on submit)
  String _jobType = '';
  String _experience = '';
  String _education = '';
  String _category = '';
  String _payRange = '';

  // Category label → slug: live list once loaded, built-in list until then.
  Map<String, String> _categories = _cachedCategories ?? _kCategoryMap;
  bool _showAllCategories = false;

  int get _activeFilterCount {
    int n = 0;
    if (_jobType.isNotEmpty) n++;
    if (_experience.isNotEmpty) n++;
    if (_education.isNotEmpty) n++;
    if (_category.isNotEmpty) n++;
    if (_payRange.isNotEmpty) n++;
    return n;
  }

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: widget.prefill ?? '');
    _query = widget.prefill ?? '';
    _locationCtrl = TextEditingController();
    if (widget.preselectedCategory != null) {
      _category = widget.preselectedCategory!;
      _filtersOpen = true;
    }

    _searchCtrl.addListener(() {
      final q = _searchCtrl.text;
      setState(() {
        _query = q;
        if (q.length >= 3 && _filtersOpen) _filtersOpen = false;
        _autocomplete = q.length >= 3
            ? _kAutocompletePool
                .where((s) => s.toLowerCase().contains(q.toLowerCase()))
                .take(6)
                .toList()
            : [];
      });
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
      _loadApiData();
      _loadCategories();
    });
  }

  Future<void> _loadCategories() async {
    if (_cachedCategories != null) return;
    final res = await JobRepository(dio: ref.read(dioProvider)).getCategories();
    final live = res.fold((_) => <String, String>{}, (list) {
      final m = <String, String>{};
      for (final c in list) {
        final name = c['name'];
        final slug = c['slug'];
        if (name is! String || slug is! String || name.trim().isEmpty) continue;
        m.putIfAbsent(_categoryLabel(name), () => slug);
      }
      return m;
    });
    if (live.isEmpty) return;
    _cachedCategories = live;
    if (mounted) setState(() => _categories = live);
  }

  /// Top categories (most open jobs first) + the selected one, or all.
  List<String> get _visibleCategories {
    final all = _categories.keys.toList();
    if (_showAllCategories || all.length <= _kCollapsedCategories + 2) {
      return all;
    }
    final top = all.take(_kCollapsedCategories).toList();
    if (_category.isNotEmpty && !top.contains(_category)) top.add(_category);
    return top;
  }

  Future<void> _loadApiData() async {
    final repo = SearchRepository(dio: ref.read(dioProvider));
    final results = await Future.wait([
      repo.getSearchHistory(),
      repo.getPopularQueries(),
    ]);
    if (!mounted) return;
    setState(() {
      final history = results[0].fold((_) => <String>[], (l) => l);
      final popular = results[1].fold((_) => <String>[], (l) => l);
      if (history.isNotEmpty) _apiHistory = history;
      if (popular.isNotEmpty) _apiPopular = popular;
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _locationCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit(String term) {
    final q = term.trim();
    if (q.isEmpty) return;

    // Save to recents
    _recents.remove(q);
    _recents.insert(0, q);
    if (_recents.length > 8) _recents.removeLast();

    final filters = SearchFilters(
      locationQuery: _locationCtrl.text.trim(),
      jobType: _kJobTypeMap[_jobType] ?? '',
      experienceLevel: _kExperienceMap[_experience] ?? '',
      education: _kEducationMap[_education] ?? '',
      jobCategory: _categories[_category] ?? _kCategoryMap[_category] ?? '',
      payRange: _kPayRangeMap[_payRange] ?? '',
    );

    ref.read(searchProvider.notifier).search(query: q, filters: filters);
    Navigator.pop(context);
    widget.outerContext.push(SearchResultsView.routePath);
  }

  void _fillQuery(String term) {
    _searchCtrl.text = term;
    _searchCtrl.selection = TextSelection.collapsed(offset: term.length);
    _focusNode.requestFocus();
  }

  void _clearFilters() {
    setState(() {
      _jobType = '';
      _experience = '';
      _education = '';
      _category = '';
      _payRange = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollCtrl) {
        final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
        final sysBar = MediaQuery.viewPaddingOf(context).bottom;
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius:
                BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
          ),
          child: Stack(
            children: [
              AnimatedPadding(
                duration: AppMotion.fast,
                curve: AppMotion.enter,
                padding: EdgeInsets.only(bottom: bottomInset),
                child: Column(
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(
                          top: AppSpacing.s12, bottom: AppSpacing.s8),
                      child: AppSheetHandle(),
                    ),
                    // Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                          AppSpacing.s24, AppSpacing.s8, AppSpacing.s12, 0),
                      child: Row(
                        children: [
                          const AppIconTile(Icons.auto_awesome_rounded),
                          const SizedBox(width: AppSpacing.s12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('AI job search', style: AppText.title),
                                Text('Find your next role',
                                    style: AppText.caption),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close',
                            icon: const Icon(Icons.close_rounded,
                                color: AppColors.muted),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    // Search input
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s24),
                      child: TextField(
                        controller: _searchCtrl,
                        focusNode: _focusNode,
                        textInputAction: TextInputAction.search,
                        onSubmitted: _submit,
                        style: AppText.body.copyWith(color: AppColors.title),
                        decoration: _fieldDecoration(
                          hint: 'Job title, keyword, or company',
                          icon: Icons.search_rounded,
                          suffix: _query.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Clear',
                                  icon: const Icon(Icons.cancel_rounded,
                                      size: 20, color: AppColors.muted),
                                  onPressed: () => _searchCtrl.clear(),
                                )
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    // Location input
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s24),
                      child: TextField(
                        controller: _locationCtrl,
                        textInputAction: TextInputAction.next,
                        style: AppText.body.copyWith(color: AppColors.title),
                        decoration: _fieldDecoration(
                          hint: 'City, country, or "Remote"',
                          icon: Icons.location_on_outlined,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    // Filter toggle row
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s24),
                      child: Row(
                        children: [
                          FilterPill(
                            label: 'Filters',
                            icon: Icons.tune_rounded,
                            count:
                                _activeFilterCount > 0 ? _activeFilterCount : null,
                            selected: _filtersOpen,
                            onTap: () {
                              setState(() => _filtersOpen = !_filtersOpen);
                              if (!_filtersOpen) {
                                FocusScope.of(context).unfocus();
                              }
                            },
                          ),
                          // Active filter pills
                          if (_activeFilterCount > 0 && !_filtersOpen) ...[
                            const SizedBox(width: AppSpacing.s8),
                            Expanded(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    if (_payRange.isNotEmpty)
                                      _FilterPill(
                                          label: _payRange,
                                          onRemove: () =>
                                              setState(() => _payRange = '')),
                                    if (_jobType.isNotEmpty)
                                      _FilterPill(
                                          label: _jobType,
                                          onRemove: () =>
                                              setState(() => _jobType = '')),
                                    if (_category.isNotEmpty)
                                      _FilterPill(
                                          label: _category,
                                          onRemove: () =>
                                              setState(() => _category = '')),
                                    if (_experience.isNotEmpty)
                                      _FilterPill(
                                          label: _experience,
                                          onRemove: () => setState(
                                              () => _experience = '')),
                                    if (_education.isNotEmpty)
                                      _FilterPill(
                                          label: _education,
                                          onRemove: () => setState(
                                              () => _education = '')),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    // Content: filter panel + autocomplete or suggestions
                    Expanded(
                      child: SingleChildScrollView(
                        controller: scrollCtrl,
                        padding: EdgeInsets.fromLTRB(AppSpacing.s24,
                            AppSpacing.s8, AppSpacing.s24, 100 + sysBar),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AnimatedSize(
                              duration: AppMotion.slow,
                              curve: AppMotion.enter,
                              child: _filtersOpen
                                  ? _buildFilterPanel()
                                  : const SizedBox.shrink(),
                            ),
                            const SizedBox(height: AppSpacing.s16),
                            _query.length >= 3
                                ? _buildAutocomplete()
                                : _buildSuggestions(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                bottom: bottomInset + sysBar + AppSpacing.s16,
                right: AppSpacing.s16,
                child: FloatingActionButton.extended(
                  heroTag: 'search_show_jobs',
                  onPressed: () => _submit(_searchCtrl.text),
                  backgroundColor: AppColors.brand950,
                  foregroundColor: AppColors.surface,
                  label: Row(
                    children: [
                      Text('Show jobs',
                          style: AppText.label.copyWith(
                              color: AppColors.surface,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(width: AppSpacing.s8),
                      const Icon(Icons.arrow_forward_rounded,
                          color: AppColors.surface, size: 18),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Sheet search field: `sunken` fill, `radius-md`, `brand600` ring on
  /// focus.
  InputDecoration _fieldDecoration({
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

  Widget _buildFilterPanel() {
    return Container(
      // Only a top gap: the scroll view already applies the side gutter
      // (this used to add its own 24px, insetting the panel twice).
      margin: const EdgeInsets.only(top: AppSpacing.s8),
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_activeFilterCount > 0)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _clearFilters,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s8),
                ),
                child: const Text('Clear all'),
              ),
            ),
          _filterChips(
            'Pay range (BDT)',
            _kPayRangeMap.keys.toList(),
            _payRange,
            (v) => setState(() => _payRange = v),
          ),
          _filterChips(
            'Category',
            _visibleCategories,
            _category,
            (v) => setState(() => _category = v),
            trailing: _categories.length > _kCollapsedCategories + 2
                ? _moreChip(
                    _showAllCategories
                        ? 'Show less'
                        : '+${_categories.length - _kCollapsedCategories} more',
                    () => setState(
                        () => _showAllCategories = !_showAllCategories),
                  )
                : null,
          ),
          _filterChips(
            'Job type',
            _kJobTypeMap.keys.toList(),
            _jobType,
            (v) => setState(() => _jobType = v),
          ),
          _filterChips(
            'Experience',
            _kExperienceMap.keys.toList(),
            _experience,
            (v) => setState(() => _experience = v),
          ),
          _filterChips(
            'Education',
            _kEducationMap.keys.toList(),
            _education,
            (v) => setState(() => _education = v),
            last: true,
          ),
        ],
      ),
    );
  }

  /// "+28 more" / "Show less": an outlined chip with a `brand700` label.
  Widget _moreChip(String label, VoidCallback onTap) {
    return _OptionChip(
      label: label,
      selected: false,
      onTap: onTap,
      accent: true,
    );
  }

  Widget _filterChips(String title, List<String> options, String selected,
      void Function(String) onSelect,
      {Widget? trailing, bool last = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: AppText.label
                .copyWith(color: AppColors.title, fontWeight: FontWeight.w600)),
        const SizedBox(height: AppSpacing.s8),
        Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: options.map<Widget>((opt) {
            final sel = selected == opt;
            return _OptionChip(
              label: opt,
              selected: sel,
              onTap: () => onSelect(sel ? '' : opt),
            );
          }).followedBy([?trailing]).toList(),
        ),
        if (!last) const SizedBox(height: AppSpacing.s16),
      ],
    );
  }

  Widget _buildAutocomplete() {
    if (_autocomplete.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s24),
          child: Column(
            children: [
              const Icon(Icons.search_off_rounded,
                  size: 32, color: AppColors.muted),
              const SizedBox(height: AppSpacing.s8),
              Text('No suggestions for "$_query"',
                  textAlign: TextAlign.center,
                  style: AppText.label.copyWith(color: AppColors.title)),
              const SizedBox(height: AppSpacing.s4),
              const Text('Tap Show jobs to search anyway.',
                  style: AppText.caption),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Eyebrow('Suggestions'),
        const SizedBox(height: AppSpacing.s4),
        ..._autocomplete.map((term) => _AutocompleteRow(
              term: term,
              query: _query,
              onTap: () => _submit(term),
              onFill: () => _fillQuery(term),
            )),
      ],
    );
  }

  Widget _buildSuggestions() {
    // Merge in-memory recents with API history (dedup, recents first)
    final combinedHistory = [
      ..._recents,
      ..._apiHistory.where((h) => !_recents.contains(h)),
    ].take(8).toList();

    final popularList =
        _apiPopular.isNotEmpty ? _apiPopular : _kPopularSearches;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (combinedHistory.isNotEmpty) ...[
          Row(
            children: [
              const Expanded(child: _Eyebrow('Recent')),
              if (_recents.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => _recents.clear()),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.muted,
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s8),
                  ),
                  child: const Text('Clear'),
                ),
            ],
          ),
          ...combinedHistory.map((term) => _RecentRow(
                term: term,
                onTap: () => _submit(term),
                onFill: () => _fillQuery(term),
                onDelete: () => setState(() {
                  _recents.remove(term);
                  _apiHistory.remove(term);
                }),
              )),
          const SizedBox(height: AppSpacing.s24),
        ],
        const _Eyebrow('Popular'),
        const SizedBox(height: AppSpacing.s12),
        Wrap(
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s8,
          children: popularList
              .map((term) => _PopularChip(
                    term: term,
                    onTap: () => _fillQuery(term),
                  ))
              .toList(),
        ),
      ],
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

/// Tiny uppercase section label (`micro`, the one place for caps).
class _Eyebrow extends StatelessWidget {
  final String text;
  const _Eyebrow(this.text);

  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: AppText.micro.copyWith(letterSpacing: 0.6));
}

/// Selectable filter option (design system: Chip / selected filter):
/// selected = `brand50` + `brand600` border + `brand950` text; otherwise
/// `surface` + `borderStrong` + `body`. [accent] = the "+N more" toggle.
class _OptionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool accent;

  const _OptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? AppColors.brand950
        : accent
            ? AppColors.brand700
            : AppColors.body;
    return Material(
      color: selected ? AppColors.brand50 : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.smAll,
        side: BorderSide(
            color: selected ? AppColors.brand600 : AppColors.borderStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
          child: Text(
            label,
            style: AppText.label.copyWith(
              color: fg,
              fontWeight:
                  selected || accent ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

/// Small 40×40 icon action inside a suggestion row.
class _RowAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _RowAction(
      {required this.icon, required this.tooltip, required this.onTap});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 40, height: 40),
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: 18, color: AppColors.muted),
      );
}

class _RecentRow extends StatelessWidget {
  final String term;
  final VoidCallback onTap;
  final VoidCallback onFill;
  final VoidCallback onDelete;

  const _RecentRow({
    required this.term,
    required this.onTap,
    required this.onFill,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 2),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            const Icon(Icons.history_rounded, size: 18, color: AppColors.muted),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Text(term,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body.copyWith(color: AppColors.title)),
            ),
            _RowAction(
                icon: Icons.north_west_rounded,
                tooltip: 'Edit search',
                onTap: onFill),
            _RowAction(
                icon: Icons.close_rounded, tooltip: 'Remove', onTap: onDelete),
          ],
        ),
      ),
    );
  }
}

/// Popular search: neutral chip (`sunken`, `body`).
class _PopularChip extends StatelessWidget {
  final String term;
  final VoidCallback onTap;

  const _PopularChip({required this.term, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.sunken,
      borderRadius: AppRadius.smAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
          child: Text(term, style: AppText.label),
        ),
      ),
    );
  }
}

class _AutocompleteRow extends StatelessWidget {
  final String term;
  final String query;
  final VoidCallback onTap;
  final VoidCallback onFill;

  const _AutocompleteRow({
    required this.term,
    required this.query,
    required this.onTap,
    required this.onFill,
  });

  @override
  Widget build(BuildContext context) {
    final lower = term.toLowerCase();
    final idx = lower.indexOf(query.toLowerCase());
    final base = AppText.body.copyWith(color: AppColors.title);

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 2),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, size: 18, color: AppColors.muted),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: idx < 0
                  ? Text(term, style: base)
                  : Text.rich(
                      TextSpan(children: [
                        if (idx > 0) TextSpan(text: term.substring(0, idx)),
                        TextSpan(
                            text: term.substring(idx, idx + query.length),
                            style: const TextStyle(
                                color: AppColors.brand700,
                                fontWeight: FontWeight.w600)),
                        TextSpan(text: term.substring(idx + query.length)),
                      ]),
                      style: base,
                    ),
            ),
            _RowAction(
                icon: Icons.north_west_rounded,
                tooltip: 'Edit search',
                onTap: onFill),
          ],
        ),
      ),
    );
  }
}

/// Active filter, removable: selected-chip colours + a close icon.
class _FilterPill extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _FilterPill({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.s8),
      child: Material(
        color: AppColors.brand50,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.fullAll,
          side: BorderSide(color: AppColors.brand600),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onRemove,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.s12, AppSpacing.s8, AppSpacing.s8, AppSpacing.s8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label,
                    style: AppText.label.copyWith(
                        color: AppColors.brand950,
                        fontWeight: FontWeight.w600)),
                const SizedBox(width: AppSpacing.s4),
                const Icon(Icons.close_rounded,
                    size: 16, color: AppColors.brand950),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
