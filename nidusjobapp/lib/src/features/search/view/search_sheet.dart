import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/search/model/job_filter_options.dart';
import 'package:nidusjob_mobile/src/features/search/provider/search_provider.dart';
import 'package:nidusjob_mobile/src/features/search/repository/search_repository.dart';
import 'package:nidusjob_mobile/src/features/search/view/job_filter_panel.dart';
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

// ── Categories ───────────────────────────────────────────────────────────────

/// Fallback only — the sheet loads the live list from `GET /jobs/categories/`
/// (sorted by open jobs) and uses this if that call fails.
const _kCategoryMap = kCategoryOptions;

/// Live categories (label → slug), loaded once per app run.
Map<String, String>? _cachedCategories;

/// Same as web: "Customer_Service" → "Customer Service".
String _categoryLabel(String name) => labelFromSlug(name);

// In-memory recents (resets on app restart)
final List<String> _recents = [];

// ── Home search bar (web Hero) ────────────────────────────────────────────────

/// Job tags under the Home search bar (web Hero `jobTags`).
const kHeroSearchTags = [
  'AI Engineer',
  'Product Designer',
  'UI/UX Designer',
  'Sales Executive',
  'Web Developer',
  'Designer',
  'Project Manager',
  'Marketing Intern',
  'Python Developer',
];

/// Runs a job search for [term] (no filters) and opens the results, like
/// tapping a web Hero tag.
void searchJobsNow(BuildContext context, WidgetRef ref, String term) {
  final q = term.trim();
  if (q.isEmpty) return;
  _recents.remove(q);
  _recents.insert(0, q);
  if (_recents.length > 8) _recents.removeLast();
  ref
      .read(searchProvider.notifier)
      .search(query: q, filters: SearchFilters.empty);
  context.push(SearchResultsView.routePath);
}

/// The Home search bar, as on the web Hero: a 2px green ↔ orange border
/// that slowly moves, a sparkle-search icon, a placeholder typed letter by
/// letter with a blinking cursor, and a dark "Search" button inside. Tapping
/// anywhere opens the search sheet. With reduced motion the border and the
/// placeholder stand still.
class RotatingSearchBar extends StatefulWidget {
  final VoidCallback onTap;
  const RotatingSearchBar({super.key, required this.onTap});

  @override
  State<RotatingSearchBar> createState() => _RotatingSearchBarState();
}

class _RotatingSearchBarState extends State<RotatingSearchBar>
    with TickerProviderStateMixin {
  // Web Hero, phone texts (`heroSearchPlaceholderTitlesMobile`) + one more.
  static const _placeholders = [
    'Find anything…',
    'Find jobs by title…',
    'Find any jobs…',
    'Find remote or onsite roles…',
  ];

  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );
  Timer? _typer;
  int _phrase = 0;
  int _chars = 0;
  bool _deleting = false;
  bool _reduced = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  // Hot reload keeps this State without calling didChangeDependencies, so
  // the placeholder never started typing after a reload.
  @override
  void reassemble() {
    super.reassemble();
    _started = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sync();
    });
  }

  /// Starts (or switches) the motion to match the reduced-motion setting.
  void _sync() {
    final reduced = AppMotion.reduced(context);
    if (_started && reduced == _reduced) return;
    _started = true;
    _reduced = reduced;
    _typer?.cancel();
    if (reduced) {
      // No movement: the border stands still and whole phrases swap every
      // 3 s (no typing, no cursor).
      _glow.stop();
      _blink.stop();
      _deleting = false;
      _chars = _placeholders[_phrase].length;
      _typer = Timer.periodic(const Duration(seconds: 3), (_) {
        if (!mounted) return;
        setState(() {
          _phrase = (_phrase + 1) % _placeholders.length;
          _chars = _placeholders[_phrase].length;
        });
      });
      if (mounted) setState(() {});
    } else {
      _glow.repeat();
      _blink.repeat();
      _tick();
    }
  }

  void _tick() {
    _typer?.cancel();
    final text = _placeholders[_phrase];
    Duration next;
    if (!_deleting && _chars < text.length) {
      _chars++;
      next = const Duration(milliseconds: 70);
    } else if (!_deleting) {
      _deleting = true;
      next = const Duration(milliseconds: 1100); // web pause after typing
    } else if (_chars > 0) {
      _chars--;
      next = const Duration(milliseconds: 35);
    } else {
      _deleting = false;
      _phrase = (_phrase + 1) % _placeholders.length;
      next = const Duration(milliseconds: 300);
    }
    if (mounted) setState(() {});
    _typer = Timer(next, _tick);
  }

  @override
  void dispose() {
    _typer?.cancel();
    _glow.dispose();
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final typed = _placeholders[_phrase].substring(0, _chars);
    return Semantics(
      button: true,
      label: 'Search jobs',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _glow,
          builder: (_, child) => DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: AppRadius.mdAll,
              boxShadow: AppShadows.card,
              gradient: LinearGradient(
                colors: const [AppColors.aiGlowGreen, AppColors.aiGlowOrange],
                tileMode: TileMode.mirror,
                transform: _SlideGradient(_glow.value),
              ),
            ),
            child: child,
          ),
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s12, 6, 6, 6),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.all(Radius.circular(10)),
              ),
              child: Row(
                children: [
                  const _SparkleSearchIcon(),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            typed,
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            softWrap: false,
                            style: AppText.body.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                        // Blinking cursor after the typed text.
                        FadeTransition(
                          opacity: _reduced
                              ? const AlwaysStoppedAnimation(0)
                              : _blink.drive(
                                  TweenSequence([
                                    TweenSequenceItem(
                                        tween: ConstantTween(1.0), weight: 1),
                                    TweenSequenceItem(
                                        tween: ConstantTween(0.0), weight: 1),
                                  ]),
                                ),
                          child: Container(
                            width: 1.5,
                            height: 18,
                            margin: const EdgeInsets.only(left: 1),
                            color: AppColors.title,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Material(
                    color: AppColors.brand950,
                    borderRadius: AppRadius.smAll,
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: widget.onTap,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s12,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.auto_awesome_outlined,
                                size: 16, color: AppColors.mint200),
                            const SizedBox(width: 6),
                            Text(
                              'Search',
                              style: AppText.label.copyWith(
                                color: AppColors.mint200,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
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

/// Slides the mirrored gradient one full period per turn (web
/// `borderGradient`, background-position over 300%).
class _SlideGradient extends GradientTransform {
  final double t;
  const _SlideGradient(this.t);

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * 2 * t, 0, 0);
}

/// The web Hero search icon: a magnifier with a sparkle, filled with a
/// light-to-dark green gradient (same 20x20 SVG path as the web).
class _SparkleSearchIcon extends StatelessWidget {
  const _SparkleSearchIcon();

  @override
  Widget build(BuildContext context) => const CustomPaint(
        size: Size(22, 22),
        painter: _SparkleSearchPainter(),
      );
}

class _SparkleSearchPainter extends CustomPainter {
  const _SparkleSearchPainter();

  // Web Hero SVG path, viewBox 0 0 20 20.
  static final Path _icon = Path()
    ..moveTo(9.16699, 1.66635)
    ..cubicTo(9.38691, 1.66635, 9.60449, 1.67788, 9.81966, 1.69646)
    ..cubicTo(9.53566, 2.1952, 9.33533, 2.74761, 9.23699, 3.33465)
    ..cubicTo(9.21366, 3.33437, 9.19033, 3.33302, 9.16699, 3.33302)
    ..cubicTo(5.94418, 3.33302, 3.33383, 5.94359, 3.33366, 9.1664)
    ..cubicTo(3.33366, 12.3893, 5.94408, 14.9997, 9.16699, 14.9997)
    ..cubicTo(10.7467, 14.9997, 12.1793, 14.3723, 13.2295, 13.3534)
    ..lineTo(13.354, 13.2289)
    ..cubicTo(14.3728, 12.1787, 15.0003, 10.7459, 15.0003, 9.1664)
    ..cubicTo(15.0003, 9.14281, 14.9982, 9.11906, 14.9979, 9.09556)
    ..cubicTo(15.5852, 8.99731, 16.1372, 8.7969, 16.6361, 8.5129)
    ..cubicTo(16.6547, 8.72823, 16.667, 8.94623, 16.667, 9.1664)
    ..cubicTo(16.667, 10.9362, 16.053, 12.5641, 15.0263, 13.8474)
    ..lineTo(18.5949, 17.4159)
    ..lineTo(17.4165, 18.5943)
    ..lineTo(13.848, 15.0257)
    ..cubicTo(12.5647, 16.0525, 10.937, 16.6664, 9.16699, 16.6664)
    ..cubicTo(5.02699, 16.6664, 1.66699, 13.3064, 1.66699, 9.1664)
    ..cubicTo(1.66717, 5.0265, 5.0271, 1.66635, 9.16699, 1.66635)
    ..close()
    ..moveTo(13.7747, 1.09913)
    ..cubicTo(13.9219, 0.744306, 14.4122, 0.744296, 14.5592, 1.09913)
    ..lineTo(14.77, 1.60857)
    ..cubicTo(15.13, 2.47756, 15.8017, 3.1715, 16.6458, 3.54705)
    ..lineTo(17.244, 3.81316)
    ..cubicTo(17.5858, 3.96551, 17.5858, 4.46318, 17.244, 4.61557)
    ..lineTo(16.6108, 4.89715)
    ..cubicTo(15.7877, 5.26321, 15.1282, 5.93257, 14.7619, 6.77296)
    ..lineTo(14.556, 7.24416)
    ..cubicTo(14.4057, 7.58927, 13.9284, 7.58927, 13.778, 7.24416)
    ..lineTo(13.5729, 6.77296)
    ..cubicTo(13.2067, 5.93244, 12.5463, 5.26325, 11.7232, 4.89715)
    ..lineTo(11.09, 4.61557)
    ..cubicTo(10.7482, 4.46319, 10.7482, 3.9655, 11.09, 3.81316)
    ..lineTo(11.6882, 3.54705)
    ..cubicTo(12.5324, 3.1715, 13.2041, 2.47758, 13.564, 1.60857)
    ..lineTo(13.7747, 1.09913)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 20, size.height / 20);
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.aiIconLight, AppColors.aiIconDark],
      ).createShader(const Rect.fromLTRB(0, 0.833, 20, 18.594));
    canvas.drawPath(_icon, paint);
  }

  @override
  bool shouldRepaint(_SparkleSearchPainter oldDelegate) => false;
}

/// White round tag with a border (web Hero tags): the job tags on Home and
/// the "Popular" searches in the sheet.
class SearchTagChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const SearchTagChip({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.fullAll,
        side: BorderSide(color: AppColors.borderStrong, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s16, vertical: AppSpacing.s8),
          child: Text(
            label,
            style: AppText.label.copyWith(
              color: AppColors.title,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

/// One scrolling row of [kHeroSearchTags] under the Home search bar; a tap
/// searches right away.
class HeroSearchTags extends ConsumerWidget {
  const HeroSearchTags({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: kHeroSearchTags.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.s8),
        itemBuilder: (_, i) => Center(
          child: SearchTagChip(
            label: kHeroSearchTags[i],
            onTap: () => searchJobsNow(context, ref, kHeroSearchTags[i]),
          ),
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

  // Chosen filters as API values (location comes from its own field).
  SearchFilters _filters = SearchFilters.empty;

  /// A category label from Home that isn't in the built-in list: matched
  /// again once the live categories arrive.
  String? _pendingCategory;

  // Category label → slug: live list once loaded, built-in list until then.
  Map<String, String> _categories = _cachedCategories ?? _kCategoryMap;

  int get _activeFilterCount => _filters.activeCount;

  void _preselectCategory(String label) {
    final slug = _categories[label] ?? _kCategoryMap[label];
    if (slug == null) {
      _pendingCategory = label;
      return;
    }
    _pendingCategory = null;
    _filters = _filters.copyWith(jobCategory: slug);
  }

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: widget.prefill ?? '');
    _query = widget.prefill ?? '';
    _locationCtrl = TextEditingController();
    if (widget.preselectedCategory != null) {
      _preselectCategory(widget.preselectedCategory!);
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
    if (!mounted) return;
    setState(() {
      _categories = live;
      if (_pendingCategory != null) _preselectCategory(_pendingCategory!);
    });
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

    final filters = _filters.copyWith(locationQuery: _locationCtrl.text.trim());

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
    setState(() => _filters = SearchFilters.empty);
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
                        decoration: searchFieldDecoration(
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
                        decoration: searchFieldDecoration(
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
                                    for (final (label, without)
                                        in activeFilterChips(_filters,
                                            categories: _categories))
                                      Padding(
                                        padding: const EdgeInsets.only(
                                            right: AppSpacing.s8),
                                        child: ActiveFilterChip(
                                          label: label,
                                          onRemove: () => setState(
                                              () => _filters = without),
                                        ),
                                      ),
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

  /// The shared web-style filter groups (same widget as the Jobs tab).
  Widget _buildFilterPanel() {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_activeFilterCount > 0)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _clearFilters,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
                ),
                child: const Text('Reset Filters'),
              ),
            ),
          JobFilterPanel(
            filters: _filters,
            categories: _categories,
            onChanged: (f) => setState(() => _filters = f),
          ),
        ],
      ),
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
              .map((term) => SearchTagChip(
                    label: term,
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
