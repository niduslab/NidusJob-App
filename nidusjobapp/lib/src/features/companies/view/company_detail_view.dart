import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/companies/model/company_model.dart';
import 'package:nidusjob_mobile/src/features/companies/repository/company_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_card.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/utils/save_feedback.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';
import 'package:nidusjob_mobile/src/widgets/report_sheet.dart';
import 'package:nidusjob_mobile/src/widgets/verified_badge.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

// Social networks keep their own colours, on the "Connect" row only
// (design system: brand marks).
const _kLinkedIn = Color(0xFF0A66C2);
const _kFacebook = Color(0xFF1877F2);
const _kX = Color(0xFF000000);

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

  /// The company's real id. Pages opened from a job may pass id 0 (some job
  /// sources have no company_id), so prefer the id from the detail response,
  /// which always has it — the web also uses the detail's company_id.
  int get _companyId => _profile?.id ?? widget.company.id;

  @override
  void initState() {
    super.initState();
    _isSaved = widget.company.isSaved;
    _isFollowing = false;
    _followersCount = 0;
    _tabCtrl = TabController(length: 3, vsync: this);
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
          employerId: _companyId,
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
    final result = await repo.toggleSaveCompany(_companyId);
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
      backgroundColor: AppColors.canvas,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            expandedHeight: 236,
            pinned: true,
            backgroundColor: AppColors.brand950,
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false,
            leading: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.s8),
              child: _GlassButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Back',
                onTap: () => context.pop(),
              ),
            ),
            // Name appears in the bar once the header collapses.
            title: AnimatedOpacity(
              opacity: innerBoxIsScrolled ? 1 : 0,
              duration: AppMotion.base,
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.subtitle.copyWith(color: AppColors.surface),
              ),
            ),
            actions: [
              _GlassButton(
                icon: Icons.outlined_flag_rounded,
                tooltip: 'Report company',
                onTap: _report,
              ),
              const SizedBox(width: AppSpacing.s8),
              _GlassButton(
                icon: _isSaved
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                tooltip: _isSaved ? 'Saved' : 'Save company',
                onTap: _toggleSave,
              ),
              const SizedBox(width: AppSpacing.s12),
            ],
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.pin,
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Flat brand teal; a cover photo only when the company
                  // uploaded one, under a scrim so the name stays readable.
                  const ColoredBox(color: AppColors.brand950),
                  if (_profile?.coverImageUrl != null) ...[
                    Image.network(
                      _profile!.coverImageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) =>
                          const SizedBox.shrink(),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0, 0.45, 1],
                          colors: [
                            AppColors.brandHover.withValues(alpha: 0.35),
                            AppColors.brand950.withValues(alpha: 0.45),
                            AppColors.brand950.withValues(alpha: 0.94),
                          ],
                        ),
                      ),
                    ),
                  ],
                  Positioned(
                    left: AppSpacing.s16,
                    right: AppSpacing.s16,
                    bottom: 64,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        DecoratedBox(
                          decoration: const BoxDecoration(
                            borderRadius: AppRadius.mdAll,
                            boxShadow: AppShadows.float,
                          ),
                          child: JobCompanyLogo(
                            url: logoUrl,
                            name: name,
                            size: 72,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s12),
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
                                      style: AppText.headline.copyWith(
                                        color: AppColors.surface,
                                      ),
                                    ),
                                  ),
                                  if (company.isVerified)
                                    Container(
                                      // White disc so the green seal reads
                                      // on the dark cover.
                                      margin: const EdgeInsets.only(
                                          left: AppSpacing.s4, top: 4),
                                      padding: const EdgeInsets.all(1.5),
                                      decoration: const BoxDecoration(
                                        color: AppColors.surface,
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
                                const SizedBox(height: AppSpacing.s4),
                                Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.label.copyWith(
                                    color: AppColors.mint200,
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
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s16, 0, AppSpacing.s16, AppSpacing.s8),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.12),
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: TabBar(
                    controller: _tabCtrl,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: const BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.smAll,
                    ),
                    indicatorPadding: const EdgeInsets.all(3),
                    dividerColor: Colors.transparent,
                    labelColor: AppColors.brand950,
                    unselectedLabelColor:
                        AppColors.surface.withValues(alpha: 0.85),
                    labelStyle:
                        AppText.label.copyWith(fontWeight: FontWeight.w600),
                    unselectedLabelStyle: AppText.label,
                    tabs: [
                      const Tab(text: 'About'),
                      Tab(
                        text: company.openPositions > 0
                            ? 'Jobs (${company.openPositions})'
                            : 'Jobs',
                      ),
                      const Tab(text: 'Contact'),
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
            // Wait for the real id rather than asking for company 0's jobs;
            // the key reloads the list when the id arrives.
            _companyId == 0 && _loadingDetail
                ? const JobListSkeleton(
                    count: 3,
                    padding: EdgeInsets.fromLTRB(
                        AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, 0),
                  )
                : _JobsTab(key: ValueKey(_companyId), companyId: _companyId),
            _ContactTab(profile: _profile, loading: _loadingDetail),
          ],
        ),
      ),
    );
  }
}

// ── Contact tab ───────────────────────────────────────────────────────────────

/// The head office and HR contacts the company chose to make public
/// (web: CompanyContactTab). Tap a number to call, an email to write.
class _ContactTab extends StatelessWidget {
  final CompanyProfile? profile;
  final bool loading;
  const _ContactTab({required this.profile, required this.loading});

  @override
  Widget build(BuildContext context) {
    final p = profile;
    if (p == null) {
      return loading
          ? const Center(child: CircularProgressIndicator())
          : const AppEmptyState(
              icon: Icons.contact_phone_outlined,
              title: 'No contact details',
              message: "This company hasn't shared any public contact "
                  'information.',
            );
    }
    final contacts = [
      if (p.ownerContact case final c? when c.hasWayToReach)
        ('Head Office Contact', 'Leadership', c),
      if (p.hrContact case final c? when c.hasWayToReach)
        ('HR Contact', 'HR', c),
    ];
    if (contacts.isEmpty) {
      return const AppEmptyState(
        icon: Icons.contact_phone_outlined,
        title: 'No contact details',
        message: "This company hasn't shared any public contact information.",
      );
    }
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.s16),
      children: [
        for (final (role, department, c) in contacts)
          _ContactCard(role: role, department: department, contact: c),
        const SizedBox(height: AppSpacing.s8),
        Text('Contact information is publicly shared by the company.',
            style: AppText.caption.copyWith(
                color: AppColors.muted, fontStyle: FontStyle.italic)),
      ],
    );
  }
}

class _ContactCard extends StatelessWidget {
  final String role;
  final String department;
  final HrContact contact;
  const _ContactCard(
      {required this.role, required this.department, required this.contact});

  @override
  Widget build(BuildContext context) {
    Widget line(IconData icon, String text, Uri uri, String action) =>
        Semantics(
          link: true,
          label: '$action $text',
          excludeSemantics: true,
          child: InkWell(
            onTap: () async {
              final ok = await launchUrl(uri);
              if (!ok && context.mounted) {
                context.showErrorSnackBar("Couldn't open that on this phone");
              }
            },
            borderRadius: AppRadius.smAll,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  Icon(icon, size: 18, color: AppColors.muted),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Text(text,
                        style: AppText.label.copyWith(color: AppColors.brand700)),
                  ),
                ],
              ),
            ),
          ),
        );

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, AppSpacing.s8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(role, style: AppText.subtitle),
          const SizedBox(height: AppSpacing.s4),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s8, vertical: 2),
            decoration: const BoxDecoration(
              color: AppColors.brand50,
              borderRadius: AppRadius.smAll,
            ),
            child: Text(department,
                style: AppText.caption.copyWith(
                    color: AppColors.brand950, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: AppSpacing.s8),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppSpacing.s4),
          if (contact.phone case final phone?)
            line(Icons.phone_outlined, phone, Uri(scheme: 'tel', path: phone),
                'Call'),
          if (contact.email case final email?)
            line(Icons.mail_outline_rounded, email,
                Uri(scheme: 'mailto', path: email), 'Email'),
        ],
      ),
    );
  }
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
          AppColors.title,
          company.websiteUrl!,
        ),
      if (p?.linkedinUrl != null)
        (
          'LinkedIn',
          const FaIcon(FontAwesomeIcons.linkedin),
          _kLinkedIn,
          p!.linkedinUrl!,
        ),
      if (p?.facebookUrl != null)
        (
          'Facebook',
          const FaIcon(FontAwesomeIcons.facebook),
          _kFacebook,
          p!.facebookUrl!,
        ),
      if (p?.twitterUrl != null)
        (
          'Twitter',
          const FaIcon(FontAwesomeIcons.xTwitter),
          _kX,
          p!.twitterUrl!,
        ),
    ];

    return ListView(
      padding: EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, bottomPad),
      children: [
        // ── Quick facts ──
        _Card(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s16),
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
        const SizedBox(height: AppSpacing.s12),

        // ── Actions ──
        Row(
          children: [
            Expanded(
              child: _FollowButton(
                isFollowing: isFollowing,
                onTap: onFollow,
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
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
        const SizedBox(height: AppSpacing.s24),

        if (p == null && loading) const _AboutSkeleton(),

        // ── Overview ──
        if (overview.isNotEmpty)
          _Section(
            icon: Icons.business_rounded,
            title: 'Overview',
            child: Column(
              children: [
                for (var i = 0; i < overview.length; i++) ...[
                  if (i > 0)
                    const Divider(height: AppSpacing.s24),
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
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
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
                    spacing: AppSpacing.s8,
                    runSpacing: AppSpacing.s8,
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
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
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

  const _JobsTab({super.key, required this.companyId});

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
      return const JobListSkeleton(
        count: 3,
        padding: EdgeInsets.fromLTRB(
            AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, 0),
      );
    }

    if (_error != null && _jobs.isEmpty) {
      return AppErrorState(message: _error!, onRetry: _fetchJobs);
    }

    if (_jobs.isEmpty) {
      return const AppEmptyState(
        icon: Icons.work_outline_rounded,
        title: 'No open positions right now',
        message: 'Follow this company to hear when they post a new job.',
      );
    }

    return ListView.builder(
      padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s16,
          AppSpacing.s16, 112 + MediaQuery.paddingOf(context).bottom),
      itemCount: _jobs.length + (_hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _jobs.length) {
          return _loadingMore
              ? const JobCardSkeleton()
              : Center(
                  child: TextButton(
                    onPressed: () {
                      _page++;
                      _fetchJobs(loadMore: true);
                    },
                    child: const Text('Load more jobs'),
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

/// Round translucent button over the dark cover.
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
          color: AppColors.surface.withValues(alpha: 0.14),
          shape: CircleBorder(
            side: BorderSide(color: AppColors.surface.withValues(alpha: 0.2)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(icon, color: AppColors.surface, size: 20),
            ),
          ),
        ),
      ),
    );
  }
}

/// Design-system card: `surface` + border + `shadow-card`, `radius-lg`.
class _Card extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _Card({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.s16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: child,
    );
  }
}

/// Card with a small icon tile + section title.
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
      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: AppColors.sunken,
                    borderRadius: AppRadius.smAll,
                  ),
                  child: Icon(icon, size: 18, color: AppColors.brand950),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(child: Text(title, style: AppText.title)),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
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
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: AppText.title.copyWith(color: AppColors.brand950),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption,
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
      const VerticalDivider(width: 1, thickness: 1, color: AppColors.border);
}

/// Primary "Follow company" (filled) ↔ secondary "Following" (outlined).
class _FollowButton extends StatelessWidget {
  final bool isFollowing;
  final VoidCallback onTap;

  const _FollowButton({required this.isFollowing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppMotion.fast,
      child: SizedBox(
        key: ValueKey(isFollowing),
        width: double.infinity,
        child: isFollowing
            ? OutlinedButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.check_rounded, size: 20),
                label: const Text('Following'),
              )
            : FilledButton.icon(
                onPressed: onTap,
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('Follow company'),
              ),
      ),
    );
  }
}

/// 48×48 secondary icon button beside the primary action.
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
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          maximumSize: const Size(48, 48),
          padding: EdgeInsets.zero,
        ),
        child: Icon(icon, size: 20, color: AppColors.title),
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
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 20, color: AppColors.muted),
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppText.caption),
              Text(
                value,
                style: AppText.body.copyWith(
                  color: AppColors.title,
                  fontWeight: FontWeight.w500,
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

  static const style = AppText.body;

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
              duration: AppMotion.base,
              curve: AppMotion.enter,
              alignment: Alignment.topCenter,
              child: _BodyText(
                widget.text,
                maxLines: _expanded ? null : widget.collapsedLines,
              ),
            ),
            if (overflows) ...[
              const SizedBox(height: AppSpacing.s4),
              GestureDetector(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _expanded ? 'Show less' : 'Read more',
                        style: AppText.label.copyWith(
                          color: AppColors.brand700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Icon(
                        _expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: AppColors.brand700,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The company's mission as a quiet quote block (no stripe, no gradient).
class _MissionQuote extends StatelessWidget {
  final String text;

  const _MissionQuote(this.text);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        borderRadius: AppRadius.mdAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.format_quote_rounded,
              size: 24, color: AppColors.brand600),
          const SizedBox(height: AppSpacing.s4),
          Text(
            text,
            style: AppText.body.copyWith(
              color: AppColors.title,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

/// Neutral chip with an icon picked from the perk's wording.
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
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        borderRadius: AppRadius.smAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon(label), size: 16, color: AppColors.brand700),
          const SizedBox(width: AppSpacing.s8),
          Flexible(child: Text(label, style: AppText.label)),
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
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.only(top: 8, left: 2),
            decoration: const BoxDecoration(
              color: AppColors.brand600,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Text(
              text,
              style: AppText.body.copyWith(color: AppColors.title),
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
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.smAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.verified_outlined,
              size: 16, color: AppColors.brand700),
          const SizedBox(width: AppSpacing.s8),
          Flexible(child: Text(label, style: AppText.label)),
        ],
      ),
    );
  }
}

/// Secondary outlined pill that opens the company's site or social page.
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
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.mdAll,
        side: BorderSide(color: AppColors.borderStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          final uri = Uri.tryParse(url);
          if (uri != null && await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconTheme(
                  data: IconThemeData(size: 18, color: color),
                  child: icon,
                ),
                const SizedBox(width: AppSpacing.s8),
                Text(
                  label,
                  style: AppText.label.copyWith(
                    color: AppColors.title,
                    fontWeight: FontWeight.w600,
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

/// Placeholder cards while the company profile loads.
class _AboutSkeleton extends StatelessWidget {
  const _AboutSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget card(List<Widget> rows) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s12),
          child: _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: rows,
            ),
          ),
        );
    return Column(
      children: [
        card(const [
          Row(children: [
            SkeletonBox(width: 32, height: 32),
            SizedBox(width: AppSpacing.s12),
            SkeletonBox(width: 110, height: 16),
          ]),
          SizedBox(height: AppSpacing.s16),
          SkeletonBox(width: 220, height: 12),
          SizedBox(height: AppSpacing.s12),
          SkeletonBox(width: 180, height: 12),
          SizedBox(height: AppSpacing.s12),
          SkeletonBox(width: 240, height: 12),
        ]),
        card(const [
          Row(children: [
            SkeletonBox(width: 32, height: 32),
            SizedBox(width: AppSpacing.s12),
            SkeletonBox(width: 80, height: 16),
          ]),
          SizedBox(height: AppSpacing.s16),
          SkeletonBox(height: 12),
          SizedBox(height: AppSpacing.s8),
          SkeletonBox(height: 12),
          SizedBox(height: AppSpacing.s8),
          SkeletonBox(width: 200, height: 12),
        ]),
      ],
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
