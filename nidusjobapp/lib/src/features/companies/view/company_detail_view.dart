import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/companies/model/company_model.dart';
import 'package:nidusjob_mobile/src/features/companies/repository/company_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_card.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/utils/save_feedback.dart';
import 'package:nidusjob_mobile/src/widgets/report_sheet.dart';
import 'package:nidusjob_mobile/src/widgets/verified_badge.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

// Page palette — soft neutral canvas, white cards, brand green accents.
const _kCanvas = Color(0xFFF4F6F5);
const _kCardBorder = Color(0xFFE9EDEB);
const _kBody = Color(0xFF475467);

class CompanyDetailView extends ConsumerStatefulWidget {
  static const routePath = '/companies/detail';

  final CompanyModel company;

  const CompanyDetailView({super.key, required this.company});

  @override
  ConsumerState<CompanyDetailView> createState() => _CompanyDetailViewState();
}

class _CompanyDetailViewState extends ConsumerState<CompanyDetailView>
    with SingleTickerProviderStateMixin {
  CompanyProfile? _profile;
  bool _loadingDetail = false;
  late bool _isSaved;
  late bool _isFollowing;
  late int _followersCount;
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _isSaved = widget.company.isSaved;
    _isFollowing = false;
    _followersCount = 0;
    _tabCtrl = TabController(length: 2, vsync: this);
    _fetchDetail();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchDetail() async {
    setState(() => _loadingDetail = true);
    final repo = CompanyRepository(dio: ref.read(dioProvider));
    final result = await repo.getCompanyDetail(widget.company.slug);
    if (!mounted) return;
    result.fold(
      (f) {
        setState(() => _loadingDetail = false);
        context.showErrorSnackBar(f.message);
      },
      (profile) => setState(() {
        _profile = profile;
        _isSaved = profile.isSaved;
        _isFollowing = profile.isFollowing;
        _followersCount = profile.followersCount;
        _loadingDetail = false;
      }),
    );
  }

  Future<void> _report() async {
    final sent = await ReportSheet.show(
      context,
      title: 'Report Company',
      onSubmit: (reason, description) async {
        final result = await JobRepository(dio: ref.read(dioProvider))
            .reportEmployer(
          employerId: widget.company.id,
          reason: reason,
          description: description,
        );
        return result.fold((f) => f.message, (_) => null);
      },
    );
    if (sent && mounted) {
      context.showSuccessSnackBar(
          'Report submitted. Thank you — we will review it shortly.');
    }
  }

  Future<void> _toggleSave() async {
    setState(() => _isSaved = !_isSaved);
    final repo = CompanyRepository(dio: ref.read(dioProvider));
    final result = await repo.toggleSaveCompany(widget.company.id);
    if (!mounted) return;
    result.fold(
      (f) {
        setState(() => _isSaved = !_isSaved);
        context.showErrorSnackBar(f.message);
      },
      (_) => context.showSaveToast(
        thing: SavedThing.company,
        saved: _isSaved,
        onUndo: _toggleSave,
      ),
    );
  }

  Future<void> _toggleFollow() async {
    final wasFollowing = _isFollowing;
    setState(() {
      _isFollowing = !_isFollowing;
      _followersCount += _isFollowing ? 1 : -1;
    });
    final repo = CompanyRepository(dio: ref.read(dioProvider));
    final result = await repo.followCompany(
      widget.company.slug,
      follow: !wasFollowing,
    );
    if (!mounted) return;
    result.fold(
      (f) {
        setState(() {
          _isFollowing = wasFollowing;
          _followersCount += wasFollowing ? 1 : -1;
        });
        context.showErrorSnackBar(f.message);
      },
      // Use the server's count — the +1/−1 above is only a guess.
      (count) {
        if (count != null) setState(() => _followersCount = count);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final company = _profile ?? widget.company;
    final name = company.name;
    final logoUrl = company.logoUrl;
    final subtitle = [
      if (company.industry != null && company.industry!.isNotEmpty)
        _titleCase(company.industry!),
      if (_city(company.location) != null) _city(company.location)!,
    ].join('  ·  ');

    return Scaffold(
      backgroundColor: _kCanvas,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            expandedHeight: 236,
            pinned: true,
            backgroundColor: AppColors.primaryDark,
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false,
            leading: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _GlassButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Back',
                onTap: () => context.pop(),
              ),
            ),
            // Name appears in the bar once the header collapses.
            title: AnimatedOpacity(
              opacity: innerBoxIsScrolled ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            actions: [
              _GlassButton(
                icon: Icons.outlined_flag_rounded,
                tooltip: 'Report company',
                onTap: _report,
              ),
              const SizedBox(width: 8),
              _GlassButton(
                icon: _isSaved
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                tooltip: _isSaved ? 'Saved' : 'Save company',
                onTap: _toggleSave,
              ),
              const SizedBox(width: 12),
            ],
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.pin,
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (_profile?.coverImageUrl != null)
                    Image.network(
                      _profile!.coverImageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) => _defaultBanner,
                    )
                  else
                    _defaultBanner,
                  // Readability scrim: light at the top, deep at the bottom.
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0, 0.45, 1],
                        colors: [
                          Colors.black.withValues(alpha: 0.25),
                          AppColors.primaryDarkest.withValues(alpha: 0.35),
                          AppColors.primaryDarkest.withValues(alpha: 0.92),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 64,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.25),
                                blurRadius: 18,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(17),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: logoUrl != null
                                  ? Image.network(
                                      logoUrl,
                                      fit: BoxFit.contain,
                                      errorBuilder: (ctx, e, s) =>
                                          _logoFallback(name),
                                    )
                                  : _logoFallback(name),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Badge sits outside the Text so a long,
                              // ellipsized name can't push it out of view.
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Flexible(
                                    child: Text(
                                      name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        height: 1.2,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                  ),
                                  if (company.isVerified)
                                    Container(
                                      // White disc so the green seal reads
                                      // on the dark cover.
                                      margin:
                                          const EdgeInsets.only(left: 6, top: 3),
                                      padding: const EdgeInsets.all(1.5),
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const VerifiedBadge(
                                        size: 18,
                                        tooltip: 'Verified Company',
                                      ),
                                    ),
                                ],
                              ),
                              if (subtitle.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(52),
              child: Container(
                height: 52,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: TabBar(
                    controller: _tabCtrl,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    indicatorPadding: const EdgeInsets.all(3),
                    dividerColor: Colors.transparent,
                    labelColor: AppColors.primaryDark,
                    unselectedLabelColor: Colors.white.withValues(alpha: 0.8),
                    labelStyle: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 14),
                    unselectedLabelStyle: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14),
                    tabs: [
                      const Tab(text: 'About'),
                      Tab(
                        text: company.openPositions > 0
                            ? 'Jobs (${company.openPositions})'
                            : 'Jobs',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            _AboutTab(
              company: company,
              profile: _profile,
              loading: _loadingDetail,
              isFollowing: _isFollowing,
              followersCount: _followersCount,
              onFollow: _toggleFollow,
            ),
            _JobsTab(companyId: widget.company.id),
          ],
        ),
      ),
    );
  }

  Widget get _defaultBanner => Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primaryDarkest,
                  AppColors.primaryDark,
                  AppColors.primaryLight,
                ],
              ),
            ),
          ),
          Positioned(
            top: -60,
            right: -50,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.14),
              ),
            ),
          ),
          Positioned(
            bottom: -80,
            left: -40,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accent.withValues(alpha: 0.08),
              ),
            ),
          ),
        ],
      );

  Widget _logoFallback(String name) => Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : 'C',
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 28,
            fontWeight: FontWeight.w900,
          ),
        ),
      );
}

// ── About tab ─────────────────────────────────────────────────────────────────

class _AboutTab extends StatelessWidget {
  final CompanyModel company;
  final CompanyProfile? profile;
  final bool loading;
  final bool isFollowing;
  final int followersCount;
  final VoidCallback onFollow;

  const _AboutTab({
    required this.company,
    required this.profile,
    required this.loading,
    required this.isFollowing,
    required this.followersCount,
    required this.onFollow,
  });

  @override
  Widget build(BuildContext context) {
    final p = profile;
    // Clear the floating chat button + the system gesture bar.
    final bottomPad = 112 + MediaQuery.paddingOf(context).bottom;

    final achievements =
        p?.majorAchievements != null ? _splitList(p!.majorAchievements!) : <String>[];
    final memberships =
        p?.memberships != null ? _splitCommaList(p!.memberships!) : <String>[];

    final overview = <(IconData, String, String)>[
      if (company.industry != null && company.industry!.isNotEmpty)
        (Icons.category_outlined, 'Industry', _titleCase(company.industry!)),
      if (p?.companyType != null && p!.companyType!.isNotEmpty)
        (Icons.apartment_rounded, 'Company type', _titleCase(p.companyType!)),
      if ((p?.headquartersLocation ?? company.location) != null)
        (
          Icons.location_on_outlined,
          'Headquarters',
          p?.headquartersLocation ?? company.location!,
        ),
    ];

    final socials = <(String, Widget, Color, String)>[
      if (company.websiteUrl != null && company.websiteUrl!.isNotEmpty)
        (
          'Website',
          const Icon(Icons.language_rounded),
          AppColors.primaryDark,
          company.websiteUrl!,
        ),
      if (p?.linkedinUrl != null)
        (
          'LinkedIn',
          const FaIcon(FontAwesomeIcons.linkedin),
          const Color(0xFF0A66C2),
          p!.linkedinUrl!,
        ),
      if (p?.facebookUrl != null)
        (
          'Facebook',
          const FaIcon(FontAwesomeIcons.facebook),
          const Color(0xFF1877F2),
          p!.facebookUrl!,
        ),
      if (p?.twitterUrl != null)
        (
          'Twitter',
          const FaIcon(FontAwesomeIcons.xTwitter),
          const Color(0xFF000000),
          p!.twitterUrl!,
        ),
    ];

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPad),
      children: [
        // ── Quick facts ──
        _Card(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: IntrinsicHeight(
            child: Row(
              children: [
                _Fact(
                  value: p == null ? '–' : _compact(followersCount),
                  label: followersCount == 1 ? 'Follower' : 'Followers',
                ),
                const _FactDivider(),
                _Fact(
                  value: '${company.openPositions}',
                  label: 'Open jobs',
                ),
                if (company.size != null && company.size!.isNotEmpty) ...[
                  const _FactDivider(),
                  _Fact(value: company.size!, label: 'Team size'),
                ],
                if (p?.founded != null) ...[
                  const _FactDivider(),
                  _Fact(value: '${p!.founded}', label: 'Founded'),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // ── Actions ──
        Row(
          children: [
            Expanded(
              child: _FollowButton(
                isFollowing: isFollowing,
                onTap: onFollow,
              ),
            ),
            const SizedBox(width: 10),
            _SquareAction(
              icon: Icons.ios_share_rounded,
              tooltip: 'Share',
              onTap: () {
                final url = 'https://nidusjob.com/companies/${company.slug}';
                Share.share(url, subject: '${company.name} on NidusJob');
              },
            ),
          ],
        ),
        const SizedBox(height: 18),

        if (p == null && loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: AppColors.primary),
              ),
            ),
          ),

        // ── Overview ──
        if (overview.isNotEmpty)
          _Section(
            icon: Icons.business_rounded,
            title: 'Overview',
            child: Column(
              children: [
                for (var i = 0; i < overview.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 20, color: _kCardBorder),
                  _InfoRow(
                    icon: overview[i].$1,
                    label: overview[i].$2,
                    value: overview[i].$3,
                  ),
                ],
              ],
            ),
          ),

        // ── About ──
        if (_hasText(p?.description))
          _Section(
            icon: Icons.info_outline_rounded,
            title: 'About',
            child: _ExpandableText(_stripHtml(p!.description!)),
          ),

        // ── Mission ──
        if (_hasText(p?.mission))
          _Section(
            icon: Icons.flag_outlined,
            title: 'Mission',
            child: _MissionQuote(_stripHtml(p!.mission!)),
          ),

        // ── Benefits ──
        if (p != null && p.benefitsList.isNotEmpty)
          _Section(
            icon: Icons.card_giftcard_rounded,
            title: 'Perks & benefits',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  p.benefitsList.map((b) => _BenefitChip(label: b)).toList(),
            ),
          ),

        // ── Achievements ──
        if (achievements.isNotEmpty)
          _Section(
            icon: Icons.emoji_events_outlined,
            title: 'Major achievements',
            child: achievements.length == 1
                ? _BodyText(achievements.first)
                : Column(
                    children: [
                      for (final a in achievements) _AchievementRow(a),
                    ],
                  ),
          ),

        // ── Memberships ──
        if (memberships.isNotEmpty)
          _Section(
            icon: Icons.handshake_outlined,
            title: 'Memberships',
            child: memberships.length == 1
                ? _BodyText(memberships.first)
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final m in memberships) _MembershipChip(m),
                    ],
                  ),
          ),

        // ── How to apply ──
        if (_hasText(p?.applicantInstructions))
          _Section(
            icon: Icons.assignment_outlined,
            title: 'How to apply',
            child: _BodyText(_stripHtml(p!.applicantInstructions!)),
          ),

        // ── Connect ──
        if (socials.isNotEmpty)
          _Section(
            icon: Icons.link_rounded,
            title: 'Connect',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in socials)
                  _SocialButton(
                    label: s.$1,
                    icon: s.$2,
                    color: s.$3,
                    url: s.$4,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

// ── Jobs tab ──────────────────────────────────────────────────────────────────

class _JobsTab extends ConsumerStatefulWidget {
  final int companyId;

  const _JobsTab({required this.companyId});

  @override
  ConsumerState<_JobsTab> createState() => _JobsTabState();
}

class _JobsTabState extends ConsumerState<_JobsTab> {
  List<JobModel> _jobs = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  int _page = 1;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchJobs();
  }

  Future<void> _fetchJobs({bool loadMore = false}) async {
    if (loadMore) {
      setState(() => _loadingMore = true);
    } else {
      setState(() {
        _loading = true;
        _error = null;
        _page = 1;
        _jobs = [];
      });
    }
    final repo = JobRepository(dio: ref.read(dioProvider));
    final result = await repo.getJobsByCompany(
      companyId: widget.companyId,
      page: _page,
    );
    if (!mounted) return;
    result.fold(
      (f) => setState(() {
        _loading = false;
        _loadingMore = false;
        _error = f.message;
      }),
      (r) => setState(() {
        _loading = false;
        _loadingMore = false;
        _hasMore = r.hasMore;
        _jobs = loadMore ? [..._jobs, ...r.jobs] : r.jobs;
      }),
    );
  }

  Future<void> _toggleSave(JobModel job) async {
    final repo = JobRepository(dio: ref.read(dioProvider));
    setState(() {
      _jobs = _jobs
          .map((j) => j.id == job.id ? (j..isSaved = !j.isSaved) : j)
          .toList();
    });
    final result = await repo.toggleSaveJob(job.id);
    if (!mounted) return;
    result.fold(
      (f) {
        setState(() {
          _jobs = _jobs
              .map((j) => j.id == job.id ? (j..isSaved = !j.isSaved) : j)
              .toList();
        });
        context.showErrorSnackBar(f.message);
      },
      (_) => context.showSaveToast(
        thing: SavedThing.job,
        saved: job.isSaved,
        onUndo: () => _toggleSave(job),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_error != null && _jobs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.wifi_off_rounded, size: 48, color: Colors.grey.shade400),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: Colors.black54),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _fetchJobs,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_jobs.isEmpty) {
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
                child: const Icon(Icons.work_outline_rounded,
                    size: 32, color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              const Text(
                'No open positions right now',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Follow this company to hear when they post a new job.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, 112 + MediaQuery.paddingOf(context).bottom),
      itemCount: _jobs.length + (_hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _jobs.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: _loadingMore
                ? const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.primary),
                    ),
                  )
                : TextButton(
                    onPressed: () {
                      _page++;
                      _fetchJobs(loadMore: true);
                    },
                    child: const Text('Load more'),
                  ),
          );
        }
        final job = _jobs[index];
        return JobCard(
          job: job,
          onTap: () => context.push(JobDetailView.routePath, extra: job),
          onSave: () => _toggleSave(job),
        );
      },
    );
  }
}

// ── Building blocks ───────────────────────────────────────────────────────────

/// Round translucent button on the cover image.
class _GlassButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _GlassButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.black.withValues(alpha: 0.22),
          shape: CircleBorder(
            side: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(icon, color: Colors.white, size: 20),
            ),
          ),
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _Card({required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kCardBorder),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// White card with an icon + title header.
class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget child;

  const _Section({
    required this.icon,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.accentLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: AppColors.primaryDark),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDark,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  final String value;
  final String label;

  const _Fact({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FactDivider extends StatelessWidget {
  const _FactDivider();

  @override
  Widget build(BuildContext context) =>
      const VerticalDivider(width: 1, thickness: 1, color: _kCardBorder);
}

class _FollowButton extends StatelessWidget {
  final bool isFollowing;
  final VoidCallback onTap;

  const _FollowButton({required this.isFollowing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fg = isFollowing ? AppColors.primaryDark : Colors.white;
    return Material(
      color: Colors.transparent,
      child: Ink(
        height: 50,
        decoration: BoxDecoration(
          gradient: isFollowing
              ? null
              : const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF1E9E63)],
                ),
          color: isFollowing ? Colors.white : null,
          borderRadius: BorderRadius.circular(14),
          border: isFollowing
              ? Border.all(color: AppColors.cardBorder, width: 1.4)
              : null,
          boxShadow: isFollowing
              ? null
              : [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Row(
              key: ValueKey(isFollowing),
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isFollowing ? Icons.check_rounded : Icons.add_rounded,
                  color: fg,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  isFollowing ? 'Following' : 'Follow company',
                  style: TextStyle(
                    color: fg,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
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

class _SquareAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _SquareAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.cardBorder, width: 1.4),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 50,
            height: 50,
            child: Icon(icon, size: 21, color: AppColors.primaryDark),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BodyText extends StatelessWidget {
  final String text;
  final int? maxLines;

  const _BodyText(this.text, {this.maxLines});

  static const style = TextStyle(color: _kBody, height: 1.6, fontSize: 14.5);

  @override
  Widget build(BuildContext context) => Text(
        text,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
        style: style,
      );
}

/// Long text collapsed to [collapsedLines] with a "Read more" toggle.
class _ExpandableText extends StatefulWidget {
  final String text;
  final int collapsedLines;

  const _ExpandableText(this.text) : collapsedLines = 6;

  @override
  State<_ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<_ExpandableText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: _BodyText.style),
          maxLines: widget.collapsedLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final overflows = painter.didExceedMaxLines;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _BodyText(
                widget.text,
                maxLines: _expanded ? null : widget.collapsedLines,
              ),
            ),
            if (overflows) ...[
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _expanded ? 'Show less' : 'Read more',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    Icon(
                      _expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _MissionQuote extends StatelessWidget {
  final String text;

  const _MissionQuote(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.accentLight,
            AppColors.accentLight.withValues(alpha: 0.35),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: const Border(
          left: BorderSide(color: AppColors.primary, width: 3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.format_quote_rounded,
              size: 26, color: AppColors.primary),
          const SizedBox(height: 4),
          Text(
            text,
            style: const TextStyle(
              color: AppColors.primaryDark,
              height: 1.6,
              fontSize: 14.5,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitChip extends StatelessWidget {
  final String label;

  const _BenefitChip({required this.label});

  static IconData _icon(String label) {
    final l = label.toLowerCase();
    if (l.contains('salary') || l.contains('pay')) return Icons.payments_outlined;
    if (l.contains('remote') || l.contains('work from')) {
      return Icons.home_work_outlined;
    }
    if (l.contains('health') || l.contains('medical') || l.contains('sick')) {
      return Icons.medical_services_outlined;
    }
    if (l.contains('leave') || l.contains('holiday') || l.contains('vacation')) {
      return Icons.beach_access_outlined;
    }
    if (l.contains('bonus')) return Icons.workspace_premium_outlined;
    if (l.contains('food') || l.contains('lunch') || l.contains('meal')) {
      return Icons.restaurant_outlined;
    }
    if (l.contains('learn') ||
        l.contains('training') ||
        l.contains('growth') ||
        l.contains('career')) {
      return Icons.trending_up_rounded;
    }
    if (l.contains('environment') || l.contains('culture')) {
      return Icons.diversity_3_outlined;
    }
    return Icons.check_circle_outline_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF6FBF8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon(label), size: 16, color: AppColors.primary),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementRow extends StatelessWidget {
  final String text;

  const _AchievementRow(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 1),
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              color: Color(0xFFFFF4D6),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.star_rounded,
                size: 14, color: Color(0xFFD99A00)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: AppColors.textDark,
                height: 1.45,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MembershipChip extends StatelessWidget {
  final String label;

  const _MembershipChip(this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kCardBorder, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.verified_outlined,
              size: 16, color: AppColors.primary),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String label;
  final Widget icon;
  final Color color;
  final String url;

  const _SocialButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.url,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: _kCardBorder, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          final uri = Uri.tryParse(url);
          if (uri != null && await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconTheme(
                data: IconThemeData(size: 17, color: color),
                child: icon,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Text helpers ──────────────────────────────────────────────────────────────

bool _hasText(String? html) => html != null && _stripHtml(html).isNotEmpty;

/// "it_software" → "IT Software", "private" → "Private".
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

/// "Dhaka, Dhaka Division, 1212, Bangladesh" → "Dhaka".
String? _city(String? location) {
  if (location == null) return null;
  final first = location.split(',').first.trim();
  return first.isEmpty ? null : first;
}

/// 1234 → "1.2K".
String _compact(int n) {
  if (n < 1000) return '$n';
  final k = n / 1000;
  return '${k.toStringAsFixed(k >= 10 ? 0 : 1)}K';
}

/// Achievements arrive as one string ("A | B | C", or one per line/bullet).
List<String> _splitList(String html) {
  return _stripHtml(html)
      .split(RegExp(r'\s*(?:\||•|;|\n)+\s*'))
      .map((s) => s.replaceFirst(RegExp(r'^[-–*]\s*'), '').trim())
      .where((s) => s.isNotEmpty)
      .toList();
}

/// Memberships arrive comma-separated; commas inside "(…)" don't split.
List<String> _splitCommaList(String html) {
  final text = _stripHtml(html).replaceAll('\n', ', ');
  final out = <String>[];
  final seen = <String>{};
  final buf = StringBuffer();
  var depth = 0;
  void flush() {
    final item = buf.toString().trim();
    buf.clear();
    if (item.isNotEmpty && seen.add(item.toLowerCase())) out.add(item);
  }

  for (final ch in text.split('')) {
    if (ch == '(') depth++;
    if (ch == ')' && depth > 0) depth--;
    if ((ch == ',' || ch == '|' || ch == ';' || ch == '•') && depth == 0) {
      flush();
    } else {
      buf.write(ch);
    }
  }
  flush();
  return out;
}

String _stripHtml(String html) {
  return html
      // Turn block-level boundaries into line breaks before the tags
      // themselves are removed, otherwise adjacent blocks like
      // "<p>A</p><p>B</p>" collapse into a single run-on "AB".
      .replaceAll(RegExp(r'</(p|li|div|h[1-6])>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .join('\n\n')
      .trim();
}
