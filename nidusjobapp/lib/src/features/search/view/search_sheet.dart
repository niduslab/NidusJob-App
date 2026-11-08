import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/search/provider/search_provider.dart';
import 'package:nidusjob_mobile/src/features/search/repository/search_repository.dart';
import 'package:nidusjob_mobile/src/features/search/view/search_results_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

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
    .replaceAllMapped(RegExp(r'\w'), (m) => m[0]!.toUpperCase());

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
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.grey300, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.search, color: AppColors.grey600, size: 24),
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
                  style: TextStyle(color: AppColors.grey500, fontSize: 15),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            Icon(Icons.tune_rounded, color: AppColors.grey500, size: 20),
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
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Stack(
            children: [
              AnimatedPadding(
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOut,
                padding: EdgeInsets.only(bottom: bottomInset),
                child: Column(
                children: [
                // Handle
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.grey300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 16, 0),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.accent, AppColors.primary],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.auto_awesome,
                            color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('AI Job Search',
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.black87)),
                            Text('Find your perfect role',
                                style:
                                    TextStyle(color: Colors.grey, fontSize: 13)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon:
                            const Icon(Icons.close, color: AppColors.black54),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Search input
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppColors.grey50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.4),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search,
                            color: AppColors.primary, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            focusNode: _focusNode,
                            textInputAction: TextInputAction.search,
                            onSubmitted: _submit,
                            decoration: const InputDecoration(
                              hintText: 'Job title, keyword, or company',
                              border: InputBorder.none,
                              contentPadding:
                                  EdgeInsets.symmetric(vertical: 16),
                            ),
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                        if (_query.isNotEmpty)
                          GestureDetector(
                            onTap: () => _searchCtrl.clear(),
                            child: Icon(Icons.cancel,
                                color: AppColors.grey400, size: 20),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Location input
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppColors.grey50,
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: AppColors.grey200, width: 1.5),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.location_on_outlined,
                            color: AppColors.grey500, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _locationCtrl,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              hintText: 'City, country, or "Remote"',
                              border: InputBorder.none,
                              contentPadding:
                                  EdgeInsets.symmetric(vertical: 14),
                            ),
                            style: const TextStyle(fontSize: 15),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                // Filter toggle row
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          setState(() => _filtersOpen = !_filtersOpen);
                          if (!_filtersOpen) FocusScope.of(context).unfocus();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 9),
                          decoration: BoxDecoration(
                            color: _filtersOpen
                                ? AppColors.primaryDark
                                : AppColors.grey100,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _filtersOpen
                                  ? AppColors.primaryDark
                                  : AppColors.grey300,
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.tune_rounded,
                                  size: 15,
                                  color: _filtersOpen
                                      ? Colors.white
                                      : AppColors.black87),
                              const SizedBox(width: 6),
                              Text('Filters',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _filtersOpen
                                        ? Colors.white
                                        : AppColors.black87,
                                  )),
                              if (_activeFilterCount > 0) ...[
                                const SizedBox(width: 6),
                                Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: _filtersOpen
                                        ? Colors.white
                                        : AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '$_activeFilterCount',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: _filtersOpen
                                            ? AppColors.primaryDark
                                            : Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(width: 4),
                              AnimatedRotation(
                                turns: _filtersOpen ? 0.5 : 0,
                                duration: const Duration(milliseconds: 250),
                                child: Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 16,
                                    color: _filtersOpen
                                        ? Colors.white
                                        : AppColors.black54),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Active filter pills
                      if (_activeFilterCount > 0 && !_filtersOpen) ...[
                        const SizedBox(width: 8),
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
                                      onRemove: () =>
                                          setState(() => _experience = '')),
                                if (_education.isNotEmpty)
                                  _FilterPill(
                                      label: _education,
                                      onRemove: () =>
                                          setState(() => _education = '')),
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
                    padding: EdgeInsets.fromLTRB(24, 8, 24, 100 + sysBar),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedSize(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          child: _filtersOpen
                              ? _buildFilterPanel()
                              : const SizedBox.shrink(),
                        ),
                        if (_filtersOpen) const SizedBox(height: 8),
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
            bottom: bottomInset + sysBar + 16,
            right: 16,
            child: FloatingActionButton.extended(
              heroTag: 'search_show_jobs',
              onPressed: () => _submit(_searchCtrl.text),
              backgroundColor: AppColors.primary,
              elevation: 4,
              label: const Row(
                children: [
                  Text('Show Jobs',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.bold)),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward, color: Colors.white, size: 18),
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

  Widget _buildFilterPanel() {
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 10, 24, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey200, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_activeFilterCount > 0)
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: _clearFilters,
                child: Text('Clear all',
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.red.shade400,
                        fontWeight: FontWeight.w600)),
              ),
            ),
          const SizedBox(height: 4),
          _filterChips(
            'Pay Range (BDT)',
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
            'Job Type',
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
          ),
        ],
      ),
    );
  }

  Widget _moreChip(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColors.primary.withValues(alpha: 0.35),
            width: 1.2,
          ),
        ),
        child: Text(label,
            style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 12)),
      ),
    );
  }

  Widget _filterChips(String title, List<String> options, String selected,
      void Function(String) onSelect, {Widget? trailing}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.black87)),
        const SizedBox(height: 7),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: options.map<Widget>((opt) {
            final sel = selected == opt;
            return GestureDetector(
              onTap: () => onSelect(sel ? '' : opt),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                decoration: BoxDecoration(
                  color: sel ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color:
                        sel ? AppColors.primary : AppColors.grey300,
                    width: 1.2,
                  ),
                ),
                child: Text(opt,
                    style: TextStyle(
                        color: sel ? Colors.white : AppColors.black87,
                        fontWeight:
                            sel ? FontWeight.w600 : FontWeight.w500,
                        fontSize: 12)),
              ),
            );
          }).followedBy([?trailing]).toList(),
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  Widget _buildAutocomplete() {
    if (_autocomplete.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.only(top: 32),
          child: Column(
            children: [
              Icon(Icons.search_off_rounded,
                  size: 38, color: AppColors.grey300),
              const SizedBox(height: 10),
              Text('No suggestions for "$_query"',
                  style:
                      TextStyle(color: AppColors.grey400, fontSize: 13)),
              const SizedBox(height: 4),
              Text('Press Show Jobs to search anyway',
                  style:
                      TextStyle(color: AppColors.grey400, fontSize: 12)),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('SUGGESTIONS',
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.grey500,
                letterSpacing: 0.6)),
        const SizedBox(height: 10),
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('RECENT',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.grey500,
                      letterSpacing: 0.6)),
              if (_recents.isNotEmpty)
                GestureDetector(
                  onTap: () => setState(() => _recents.clear()),
                  child: Text('Clear',
                      style: TextStyle(
                          fontSize: 12,
                          color: AppColors.grey400,
                          fontWeight: FontWeight.w500)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ...combinedHistory.map((term) => _RecentRow(
                term: term,
                onTap: () => _submit(term),
                onFill: () => _fillQuery(term),
                onDelete: () => setState(() {
                  _recents.remove(term);
                  _apiHistory.remove(term);
                }),
              )),
          const SizedBox(height: 22),
        ],
        Text('POPULAR',
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.grey500,
                letterSpacing: 0.6)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          border:
              Border(bottom: BorderSide(color: AppColors.grey100)),
        ),
        child: Row(
          children: [
            Icon(Icons.history_rounded,
                size: 17, color: AppColors.grey400),
            const SizedBox(width: 12),
            Expanded(
              child: Text(term,
                  style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.black87,
                      fontWeight: FontWeight.w500)),
            ),
            GestureDetector(
              onTap: onFill,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.only(right: 10, left: 8),
                child: Icon(Icons.north_west_rounded,
                    size: 15, color: AppColors.grey400),
              ),
            ),
            GestureDetector(
              onTap: onDelete,
              behavior: HitTestBehavior.opaque,
              child: Icon(Icons.close_rounded,
                  size: 17, color: AppColors.grey400),
            ),
          ],
        ),
      ),
    );
  }
}

class _PopularChip extends StatelessWidget {
  final String term;
  final VoidCallback onTap;

  const _PopularChip({required this.term, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Text(term,
            style: const TextStyle(
                fontSize: 13,
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w500)),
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

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          border:
              Border(bottom: BorderSide(color: AppColors.grey100)),
        ),
        child: Row(
          children: [
            Icon(Icons.search, size: 17, color: AppColors.grey400),
            const SizedBox(width: 12),
            Expanded(
              child: idx < 0
                  ? Text(term,
                      style: const TextStyle(fontSize: 15, color: AppColors.black87))
                  : Text.rich(TextSpan(children: [
                      if (idx > 0)
                        TextSpan(
                            text: term.substring(0, idx),
                            style: const TextStyle(
                                fontSize: 15, color: AppColors.black87)),
                      TextSpan(
                          text: term.substring(idx, idx + query.length),
                          style: const TextStyle(
                              fontSize: 15,
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold)),
                      TextSpan(
                          text: term.substring(idx + query.length),
                          style: const TextStyle(
                              fontSize: 15, color: AppColors.black87)),
                    ])),
            ),
            GestureDetector(
              onTap: onFill,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Icon(Icons.north_west_rounded,
                    size: 15, color: AppColors.grey400),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _FilterPill({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onRemove,
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w500)),
            const SizedBox(width: 4),
            Icon(Icons.close_rounded, size: 13, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}
