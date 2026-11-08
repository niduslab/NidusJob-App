import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import 'package:nidusjob_mobile/src/widgets/marquee_text.dart';
import 'package:nidusjob_mobile/src/widgets/report_sheet.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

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
      (_) {},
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

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F6),
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: AppColors.primaryDark,
            leading: GestureDetector(
              onTap: () => context.pop(),
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.arrow_back,
                    color: Colors.white, size: 20),
              ),
            ),
            actions: [
              GestureDetector(
                onTap: _report,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Tooltip(
                      message: 'Report company',
                      child: Icon(Icons.outlined_flag_rounded,
                          color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ),
              GestureDetector(
                onTap: _toggleSave,
                child: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      _isSaved ? Icons.bookmark : Icons.bookmark_border,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
              if (_loadingDetail)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  ),
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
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
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AppColors.primaryDarkest.withValues(alpha: 0.7),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: -40,
                    right: -40,
                    child: Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary.withValues(alpha: 0.1),
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 48, 24, 60),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.2),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(18),
                                  child: Padding(
                                    padding: const EdgeInsets.all(8),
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
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.3,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    if (company.industry != null)
                                      Text(
                                        _formatIndustry(company.industry!),
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.7),
                                          fontSize: 13,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            bottom: TabBar(
              controller: _tabCtrl,
              indicatorColor: AppColors.primary,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white.withValues(alpha: 0.55),
              labelStyle: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 14),
              tabs: const [
                Tab(text: 'About'),
                Tab(text: 'Jobs'),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabCtrl,
          children: [
            _AboutTab(
              company: company,
              profile: _profile,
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

  Widget get _defaultBanner => Container(
        decoration: const BoxDecoration(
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
  final bool isFollowing;
  final int followersCount;
  final VoidCallback onFollow;

  const _AboutTab({
    required this.company,
    required this.profile,
    required this.isFollowing,
    required this.followersCount,
    required this.onFollow,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Stats pills ──
          Row(
            children: [
              if (company.size != null)
                _StatPill(icon: Icons.people_outline, label: company.size!),
              if (company.size != null) const SizedBox(width: 8),
              if (company.location != null)
                Expanded(
                  child: _StatPill(
                      icon: Icons.location_on_outlined,
                      label: company.location!),
                ),
              if (company.location != null) const SizedBox(width: 8),
              _StatPill(
                icon: Icons.work_outline,
                label: '${company.openPositions} Jobs',
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Follow / Share / Website row ──
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: onFollow,
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: isFollowing
                          ? Colors.grey.shade200
                          : AppColors.primaryDark,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isFollowing
                              ? Icons.check
                              : Icons.add,
                          color: isFollowing
                              ? AppColors.primaryDark
                              : Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isFollowing ? 'Following' : 'Follow',
                          style: TextStyle(
                            color: isFollowing
                                ? AppColors.primaryDark
                                : Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        if (followersCount > 0) ...[
                          const SizedBox(width: 6),
                          Text(
                            '($followersCount)',
                            style: TextStyle(
                              color: isFollowing
                                  ? AppColors.primaryDark.withValues(alpha: 0.6)
                                  : Colors.white.withValues(alpha: 0.7),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              if (company.websiteUrl != null)
                GestureDetector(
                  onTap: () async {
                    final uri = Uri.tryParse(company.websiteUrl!);
                    if (uri != null && await canLaunchUrl(uri)) {
                      await launchUrl(uri,
                          mode: LaunchMode.externalApplication);
                    }
                  },
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.3)),
                    ),
                    child: const Icon(Icons.open_in_new,
                        size: 20, color: AppColors.primaryDark),
                  ),
                ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () {
                  final url = 'https://nidusjob.com/companies/${company.slug}';
                  Share.share(url, subject: '${company.name} on NidusJob');
                },
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: const Icon(Icons.share_outlined,
                      size: 20, color: Colors.black87),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ── Stat cards row ──
          if (profile != null)
            Row(
              children: [
                if (profile!.founded != null)
                  Expanded(
                    child: _StatCard(
                      title: 'Founded',
                      value: '${profile!.founded}',
                      icon: Icons.calendar_today_outlined,
                    ),
                  ),
                if (profile!.founded != null) const SizedBox(width: 12),
                if (company.size != null)
                  Expanded(
                    child: _StatCard(
                      title: 'Size',
                      value: company.size!.split('-')[0],
                      icon: Icons.people_outline,
                    ),
                  ),
                if (company.size != null) const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    title: 'Open Jobs',
                    value: '${company.openPositions}',
                    icon: Icons.work_outline,
                  ),
                ),
              ],
            ),
          if (profile != null) const SizedBox(height: 24),

          // ── Mission ──
          if (profile?.mission != null &&
              profile!.mission!.isNotEmpty) ...[
            _SectionLabel(label: 'Mission'),
            _ContentBlock(
              child: Text(
                _stripHtml(profile!.mission!),
                style: const TextStyle(
                    color: Color(0xFF444D56), height: 1.65, fontSize: 14.5),
              ),
            ),
          ],

          // ── About ──
          if (profile?.description != null &&
              profile!.description!.isNotEmpty) ...[
            _SectionLabel(label: 'About'),
            _ContentBlock(
              child: Text(
                _stripHtml(profile!.description!),
                style: const TextStyle(
                    color: Color(0xFF444D56), height: 1.65, fontSize: 14.5),
              ),
            ),
          ],

          // ── Benefits ──
          if (profile != null && profile!.benefitsList.isNotEmpty) ...[
            _SectionLabel(label: 'Benefits'),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: profile!.benefitsList
                  .map((b) => _BenefitChip(label: b))
                  .toList(),
            ),
            const SizedBox(height: 24),
          ],

          // ── Applicant instructions ──
          if (profile?.applicantInstructions != null &&
              profile!.applicantInstructions!.isNotEmpty) ...[
            _SectionLabel(label: 'Application Instructions'),
            _ContentBlock(
              child: Text(
                _stripHtml(profile!.applicantInstructions!),
                style: const TextStyle(
                    color: Color(0xFF444D56), height: 1.65, fontSize: 14.5),
              ),
            ),
          ],

          // ── Achievements ──
          if (profile?.majorAchievements != null &&
              profile!.majorAchievements!.isNotEmpty) ...[
            _SectionLabel(label: 'Major Achievements'),
            _ContentBlock(
              child: Text(
                _stripHtml(profile!.majorAchievements!),
                style: const TextStyle(
                    color: Color(0xFF444D56), height: 1.65, fontSize: 14.5),
              ),
            ),
          ],

          // ── Memberships ──
          if (profile?.memberships != null &&
              profile!.memberships!.isNotEmpty) ...[
            _SectionLabel(label: 'Memberships'),
            _ContentBlock(
              child: Text(
                _stripHtml(profile!.memberships!),
                style: const TextStyle(
                    color: Color(0xFF444D56), height: 1.65, fontSize: 14.5),
              ),
            ),
          ],

          // ── Social links ──
          if (profile != null &&
              (profile!.linkedinUrl != null ||
                  profile!.facebookUrl != null ||
                  profile!.twitterUrl != null)) ...[
            _SectionLabel(label: 'Connect'),
            Row(
              children: [
                if (profile!.linkedinUrl != null)
                  _SocialButton(
                      url: profile!.linkedinUrl!,
                      label: 'LinkedIn',
                      icon: Icons.work_outline),
                if (profile!.linkedinUrl != null) const SizedBox(width: 10),
                if (profile!.facebookUrl != null)
                  _SocialButton(
                      url: profile!.facebookUrl!,
                      label: 'Facebook',
                      icon: Icons.people_outline),
                if (profile!.facebookUrl != null) const SizedBox(width: 10),
                if (profile!.twitterUrl != null)
                  _SocialButton(
                      url: profile!.twitterUrl!,
                      label: 'Twitter/X',
                      icon: Icons.tag),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ],
      ),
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
      (_) {},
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
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.work_outline, size: 48, color: AppColors.primary),
              SizedBox(height: 16),
              Text(
                'No open positions at this time',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: Colors.black54),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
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

// ── Helper widgets ────────────────────────────────────────────────────────────

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StatPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.primary),
          const SizedBox(width: 5),
          Flexible(
            child: MarqueeText(
              label,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title, value;
  final IconData icon;

  const _StatCard(
      {required this.title, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: AppColors.primaryDark),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade500,
                fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContentBlock extends StatelessWidget {
  final Widget child;

  const _ContentBlock({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: child,
    );
  }
}

class _BenefitChip extends StatelessWidget {
  final String label;

  const _BenefitChip({required this.label});

  static IconData _icon(String label) {
    final l = label.toLowerCase();
    if (l.contains('salary') || l.contains('pay')) return Icons.attach_money;
    if (l.contains('remote') || l.contains('work from')) return Icons.home_work_outlined;
    if (l.contains('health') || l.contains('medical')) return Icons.medical_services_outlined;
    if (l.contains('leave') || l.contains('holiday')) return Icons.flight_takeoff;
    if (l.contains('bonus')) return Icons.workspace_premium;
    if (l.contains('food') || l.contains('lunch')) return Icons.restaurant_outlined;
    if (l.contains('learn') || l.contains('training')) return Icons.school_outlined;
    return Icons.star_outline;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon(label), size: 14, color: AppColors.primaryDark),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String url;
  final String label;
  final IconData icon;

  const _SocialButton(
      {required this.url, required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        final uri = Uri.tryParse(url);
        if (uri != null && await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.primaryDark),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _formatIndustry(String industry) {
  return industry
      .replaceAll('_', ' ')
      .split(' ')
      .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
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
