import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_home_card.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';
import 'package:nidusjob_mobile/src/features/auth/model/user_model.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/provider/job_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/recommended_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/profile/model/profile_model.dart';
import 'package:nidusjob_mobile/src/features/profile/provider/profile_provider.dart';
import 'package:nidusjob_mobile/src/features/profile/view/profile_view.dart';
import 'package:nidusjob_mobile/src/features/applications/view/applied_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/external_jobs/view/external_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/saved_jobs/view/saved_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/search/view/search_sheet.dart';
import 'package:nidusjob_mobile/src/features/companies/model/company_model.dart';
import 'package:nidusjob_mobile/src/features/companies/provider/company_provider.dart';
import 'package:nidusjob_mobile/src/features/companies/view/companies_view.dart';
import 'package:nidusjob_mobile/src/features/companies/view/company_detail_view.dart';
import 'package:nidusjob_mobile/src/features/dashboard/model/dashboard_model.dart';
import 'package:nidusjob_mobile/src/features/dashboard/provider/dashboard_provider.dart';
import 'package:nidusjob_mobile/src/features/dashboard/view/dashboard_insights_section.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/provider/interview_invitations_provider.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/pending_invitations_banner.dart';
import 'package:nidusjob_mobile/src/features/notifications/provider/notification_list_provider.dart';
import 'package:nidusjob_mobile/src/features/offers/provider/offer_provider.dart';
import 'package:nidusjob_mobile/src/features/offers/view/offer_widgets.dart';
import 'package:nidusjob_mobile/src/features/referrals/provider/referral_provider.dart';
import 'package:nidusjob_mobile/src/features/referrals/view/referral_promo.dart';
import 'package:nidusjob_mobile/src/features/notifications/view/notifications_list_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';
import 'package:nidusjob_mobile/src/widgets/verified_badge.dart';
import 'package:nidusjob_mobile/src/utils/save_feedback.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';

class FeedView extends ConsumerStatefulWidget {
  const FeedView({super.key});

  static const routePath = '/';

  @override
  ConsumerState<FeedView> createState() => _FeedViewState();
}

class _FeedViewState extends ConsumerState<FeedView>
    with SingleTickerProviderStateMixin {
  static const _categories = [
    'AI Engineer', 'Product Designer', 'UI/UX Designer', 'Sales Executive',
    'Web Developer', 'Designer', 'Project Manager', 'Marketing Intern',
    'Python Developer', 'Data Scientist', 'DevOps Engineer', 'Mobile Developer',
    'QA Engineer', 'Content Writer', 'Business Analyst',
  ];

  // Maps spinner role labels to the Category filter labels used in SearchSheet.
  static const _categoryFilterMap = {
    'AI Engineer':       'AI Engineer',
    'Product Designer':  'Design',
    'UI/UX Designer':    'Design',
    'Sales Executive':   'Sales',
    'Web Developer':     'Development',
    'Designer':          'Design',
    'Project Manager':   'Management',
    'Marketing Intern':  'Marketing',
    'Python Developer':  'Development',
    'Data Scientist':    'AI',
    'DevOps Engineer':   'IT & Software',
    'Mobile Developer':  'Development',
    'QA Engineer':       'IT & Software',
    'Content Writer':    'Marketing',
    'Business Analyst':  'Business',
  };

  final _orbitKey = GlobalKey<SpinnerOrbitState>();
  final _searchBarKey = GlobalKey();
  final _scrollCtrl = ScrollController();
  bool _stickyVisible = false;
  late final AnimationController _stickyCtrl;
  late final Animation<Offset> _barSlide;
  late final Animation<double> _picOffsetX;
  late final Animation<double> _textOpacity;

  @override
  void initState() {
    super.initState();
    _stickyCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _barSlide = Tween<Offset>(begin: const Offset(0, -1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _stickyCtrl, curve: Curves.easeOutCubic));
    _picOffsetX = Tween<double>(begin: 120.0, end: 0.0)
        .animate(CurvedAnimation(parent: _stickyCtrl, curve: Curves.easeOutCubic));
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _stickyCtrl,
        curve: const Interval(0.25, 1.0, curve: Curves.easeOut),
      ),
    );
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(notificationListProvider.notifier).refresh();
      // subscriptionProvider is a non-autoDispose singleton (fetched once per
      // session). Refetch on every dashboard open so a plan bought moments
      // earlier — which may have activated server-side just after the one-shot
      // post-purchase refresh — shows the correct tier instead of the stale one.
      ref.read(subscriptionProvider.notifier).refresh();
      // Same singleton issue: recommendedJobsProvider only refetched when
      // returning from "See all". Refresh here too, so jobs deleted/expired
      // since app open don't linger as dead taps in this strip.
      ref.read(recommendedJobsProvider.notifier).refresh();
      // New invitations may have arrived since the last visit.
      ref.invalidate(interviewInvitationsProvider);
      ref.invalidate(dashboardInsightsProvider);
      ref.invalidate(activeOffersProvider);
      // Refer & Earn: banner data + throttled promo popup (web shows it
      // 1.5s after dashboard load).
      ref.invalidate(referralDashboardProvider);
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) maybeShowReferEarnPromo(context, ref);
      });
    });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _stickyCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    final ctx = _searchBarKey.currentContext;
    if (ctx == null) return;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null) return;
    final pos = box.localToGlobal(Offset.zero);
    final topPad = MediaQuery.paddingOf(context).top;
    final shouldShow = pos.dy + box.size.height < topPad + 56;
    if (shouldShow == _stickyVisible) return;
    setState(() => _stickyVisible = shouldShow);
    if (shouldShow) {
      _stickyCtrl.forward();
    } else {
      _stickyCtrl.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).whenOrNull(data: (u) => u);
    final profile = ref.watch(profileProvider);
    final profileData = profile.asData?.value;
    final sub = ref.watch(subscriptionProvider).asData?.value;
    final planLabel = sub?.subscription?.plan.tierDisplay.isNotEmpty == true
        ? sub!.subscription!.plan.tierDisplay
        : 'Free Plan';
    final unreadNotifs = ref.watch(notificationUnreadProvider);
    final completionFraction =
        ((profileData?.profileCompleted ?? 0) / 100.0).clamp(0.0, 1.0);
    final fullName = (profileData?.fullName ?? user?.name ?? '').trim();
    final initial = _initial(user, profileData);
    final topInset = MediaQuery.paddingOf(context).top;
    final screenW = MediaQuery.sizeOf(context).width;
    // Scale orbit so leftmost chip stays at ≥45% of screen width on any device.
    final orbitSize = (screenW * 0.46 + 68).clamp(140.0, 250.0);

    // Light hero → dark status-bar icons.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
      backgroundColor: AppColors.canvas,
      extendBody: true,
      body: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n is ScrollUpdateNotification) {
                _orbitKey.currentState?.resumeSpinFromOutside();
              }
              return false;
            },
            child: SingleChildScrollView(
              controller: _scrollCtrl,
              physics: const AlwaysScrollableScrollPhysics(),
              child: Stack(
                children: [
                  // ── Hero background: teal-tinted neutral (brand hue, ~5%) ──
                  Container(
                    height: orbitSize + 160 + topInset,
                    width: double.infinity,
                    color: AppColors.heroWash,
                  ),
                  // ── Soft circle behind the orbit ──
                  const Positioned(
                    top: -50,
                    right: -100,
                    child: IgnorePointer(
                      child: SizedBox(
                        width: 400,
                        height: 400,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.heroWashDeep,
                          ),
                        ),
                      ),
                    ),
                  ),
                  // ── SpinnerOrbit — rotating category ring ──
                  Positioned(
                    right: -220,
                    top: topInset + 24,
                    child: SpinnerOrbit(
                      key: _orbitKey,
                      size: orbitSize,
                      categories: _categories,
                      onCategorySelected: (cat) => SearchSheet.show(
                        context,
                        preselectedCategory: _categoryFilterMap[cat],
                      ),
                    ),
                  ),
                  // ── Bottom fade so chips dissolve into the content sheet ──
                  Positioned(
                    left: 0,
                    right: 0,
                    top: orbitSize + 90 + topInset,
                    height: 70,
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppColors.heroWash.withValues(alpha: 0),
                              AppColors.canvas,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // ── Right-edge fade so chips dissolve naturally ──
                  Positioned(
                    right: 0,
                    top: 0,
                    height: orbitSize + 160 + topInset,
                    width: 60,
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              AppColors.heroWash.withValues(alpha: 0),
                              AppColors.heroWash,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Header content ──
                      Padding(
                        padding: EdgeInsets.fromLTRB(AppSpacing.s16,
                            topInset + AppSpacing.s16, AppSpacing.s16, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Greeting + profile ring
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text.rich(
                                        TextSpan(
                                          children: [
                                            TextSpan(
                                              text: 'Hi, ',
                                              style: AppText.subtitle.copyWith(
                                                color: AppColors.body,
                                                fontWeight: FontWeight.w400,
                                              ),
                                            ),
                                            TextSpan(
                                              text: fullName.isNotEmpty
                                                  ? fullName
                                                  : 'there',
                                              style: AppText.subtitle,
                                            ),
                                            if (profileData?.isVerified == true)
                                              const WidgetSpan(
                                                alignment:
                                                    PlaceholderAlignment.middle,
                                                child: Padding(
                                                  padding: EdgeInsets.only(left: 5),
                                                  child: VerifiedBadge(size: 17),
                                                ),
                                              ),
                                          ],
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text('Find your next job',
                                          style: AppText.caption),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.s12),
                                _ProfileRingMenu(
                                  progress: completionFraction,
                                  profileLoaded: profileData != null,
                                  initial: initial,
                                  photoUrl: profileData?.profileImage,
                                  onTap: () => context.push(ProfileView.routePath),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.s12),
                            Text.rich(
                              const TextSpan(
                                children: [
                                  TextSpan(text: 'Job Hunting?\nLet '),
                                  TextSpan(
                                    text: 'AI',
                                    style:
                                        TextStyle(color: AppColors.brand700),
                                  ),
                                  TextSpan(text: '\nHandle\nit.'),
                                ],
                              ),
                              style: AppText.display.copyWith(
                                fontSize: 30,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 80),
                          ],
                        ),
                      ),
                      // ── Content sheet ──
                      Container(
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          color: AppColors.canvas,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(AppSpacing.s24),
                            topRight: Radius.circular(AppSpacing.s24),
                          ),
                        ),
                        padding: const EdgeInsets.fromLTRB(AppSpacing.s16,
                            AppSpacing.s24, AppSpacing.s16, 120),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ── Search bar ──
                            KeyedSubtree(
                              key: _searchBarKey,
                              child: RotatingSearchBar(
                                onTap: () => SearchSheet.show(context),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.s24),
                            // ── Interview invitations waiting for a reply ──
                            const PendingInvitationsBanner(),
                            // ── Live promo offer (admin-managed) ──
                            const OfferBanner(),
                            // ── Nijo, the AI assistant (hidden when off) ──
                            const AssistantHomeCard(),
                            // ── My Activity ──
                            const _MyActivitySection(),
                            const SizedBox(height: AppSpacing.s24),
                            // ── Quick actions ──
                            const _QuickActionsSection(),
                            // ── Next steps / pipeline / weekly activity ──
                            const DashboardInsightsSection(),
                            // ── Refer & Earn (hidden when program is off) ──
                            const ReferEarnBanner(),
                            const SizedBox(height: AppSpacing.s24),
                            // ── AI Resume promotional banner ──
                            Material(
                                color: AppColors.brand950,
                                borderRadius: AppRadius.lgAll,
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => context.push(ProfileView.routePath),
                                  child: Padding(
                                    padding: const EdgeInsets.all(AppSpacing.s16),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text.rich(
                                                const TextSpan(children: [
                                                  TextSpan(text: 'Get '),
                                                  TextSpan(
                                                    text: '3x',
                                                    style: TextStyle(
                                                        color: AppColors.mint200),
                                                  ),
                                                  TextSpan(
                                                      text: ' more interviews.'),
                                                ]),
                                                style: AppText.title.copyWith(
                                                    color: AppColors.surface),
                                              ),
                                              const SizedBox(height: AppSpacing.s4),
                                              Text(
                                                'AI analyzes your resume to match top employer criteria.',
                                                style: AppText.label.copyWith(
                                                  color: AppColors.surface
                                                      .withValues(alpha: 0.8),
                                                  fontWeight: FontWeight.w400,
                                                ),
                                              ),
                                              const SizedBox(height: AppSpacing.s12),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: AppSpacing.s12,
                                                    vertical: 6),
                                                decoration: const BoxDecoration(
                                                  color: AppColors.surface,
                                                  borderRadius: AppRadius.fullAll,
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    const Icon(Icons.bolt_rounded,
                                                        color: AppColors.brand950,
                                                        size: 16),
                                                    const SizedBox(
                                                        width: AppSpacing.s4),
                                                    Text(
                                                      'One Click Resume',
                                                      style: AppText.label.copyWith(
                                                        color: AppColors.brand950,
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.s12),
                                        const Icon(
                                          Icons.description_outlined,
                                          color: AppColors.mint200,
                                          size: 44,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            // ── Recommended Jobs section ──
                            const SizedBox(height: AppSpacing.s32),
                            _RecommendedSection(),
                            // ── Hiring Companies ──
                            const SizedBox(height: AppSpacing.s32),
                            const _CompaniesHiringSection(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Sticky top bar (appears once the hero search scrolls away) ──
          IgnorePointer(
            ignoring: !_stickyVisible && _stickyCtrl.isDismissed,
            child: SlideTransition(
              position: _barSlide,
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                  boxShadow: AppShadows.card,
                ),
                padding: EdgeInsets.fromLTRB(AppSpacing.s16, topInset + 8,
                    AppSpacing.s16, AppSpacing.s12),
                child: AnimatedBuilder(
                  animation: _stickyCtrl,
                  builder: (_, _) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => context.push(ProfileView.routePath),
                            child: Transform.translate(
                              offset: Offset(_picOffsetX.value, 0),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: const BoxDecoration(
                                  color: AppColors.sunken,
                                  shape: BoxShape.circle,
                                ),
                                child: profileData?.profileImage != null
                                    ? ClipOval(
                                        child: Image.network(
                                          profileData!.profileImage!,
                                          width: 38,
                                          height: 38,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => Center(
                                            child: Text(initial,
                                                style: AppText.subtitle.copyWith(
                                                    color: AppColors.brand950)),
                                          ),
                                        ),
                                      )
                                    : Center(
                                        child: Text(initial,
                                            style: AppText.subtitle.copyWith(
                                                color: AppColors.brand950)),
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Opacity(
                              opacity: _textOpacity.value,
                              child: GestureDetector(
                                onTap: () =>
                                    context.push(ProfileView.routePath),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            fullName.isNotEmpty
                                                ? fullName
                                                : 'User',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppText.label.copyWith(
                                              color: AppColors.title,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        if (profileData?.isVerified == true) ...[
                                          const SizedBox(width: 4),
                                          const VerifiedBadge(size: 14),
                                        ],
                                      ],
                                    ),
                                    Text(planLabel,
                                        style: AppText.micro.copyWith(
                                            fontWeight: FontWeight.w500)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Opacity(
                            opacity: _textOpacity.value,
                            child: IconButton(
                              tooltip: 'Notifications',
                              onPressed: () => context
                                  .push(NotificationsListView.routePath),
                              icon: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  const Icon(
                                    Icons.notifications_none_rounded,
                                    size: 26,
                                    color: AppColors.title,
                                  ),
                                  if (unreadNotifs > 0)
                                    Positioned(
                                      top: 0,
                                      right: 0,
                                      child: Container(
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          color: AppColors.error,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: AppColors.surface,
                                              width: 1.5),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      Opacity(
                        opacity: _textOpacity.value,
                        child: Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.s8),
                          child: Material(
                            color: AppColors.sunken,
                            borderRadius: AppRadius.mdAll,
                            child: InkWell(
                              borderRadius: AppRadius.mdAll,
                              onTap: () => SearchSheet.show(context),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                child: Row(
                                  children: [
                                    const Icon(Icons.search_rounded,
                                        color: AppColors.muted, size: 20),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Find jobs by title, skill or company…',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppText.body
                                            .copyWith(color: AppColors.subtle),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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
        ],
      ),
    ),
    );
  }

  static String _initial(UserModel? user, ProfileModel? profile) {
    final name = profile?.fullName ?? user?.name ?? '';
    return name.isNotEmpty ? name[0].toUpperCase() : 'U';
  }
}

// ── Profile ring menu (auto-expanding) ───────────────────────────────────────

class _ProfileRingMenu extends StatefulWidget {
  final double progress;
  final bool profileLoaded;
  final String initial;
  final String? photoUrl;
  final VoidCallback onTap;

  const _ProfileRingMenu({
    required this.progress,
    required this.profileLoaded,
    required this.initial,
    this.photoUrl,
    required this.onTap,
  });

  @override
  State<_ProfileRingMenu> createState() => _ProfileRingMenuState();
}

class _ProfileRingMenuState extends State<_ProfileRingMenu>
    with TickerProviderStateMixin {
  late AnimationController _fillCtrl;
  late Animation<double> _fillAnim;
  late AnimationController _expandCtrl;
  late Animation<double> _expandAnim;
  // Stable merged listenable — must NOT be created inside build() because a
  // new _MergingListenable on every build causes AnimatedBuilder to swap
  // listeners every parent rebuild, which can fire CurvedAnimation
  // notifications mid-tick and produce a recursive rebuild loop.
  late final Listenable _mergedAnim;

  bool get _isComplete => widget.progress >= 1.0;

  Widget get _fallbackChild => _isComplete
      ? const Icon(Icons.check_rounded, color: AppColors.brand600, size: 20)
      : Text(widget.initial,
          style: AppText.subtitle.copyWith(color: AppColors.brand950));

  @override
  void initState() {
    super.initState();
    _fillCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400));
    _fillAnim = CurvedAnimation(parent: _fillCtrl, curve: Curves.easeOutCubic);

    _expandCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450));
    _expandAnim =
        CurvedAnimation(parent: _expandCtrl, curve: Curves.easeOutCubic);

    _mergedAnim = Listenable.merge([_fillAnim, _expandAnim]);

    // Only start if profile data is already loaded (e.g. cached from a prior session)
    if (widget.profileLoaded) {
      _startAnimations();
    }
  }

  @override
  void didUpdateWidget(_ProfileRingMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Profile API just responded — kick off animations now
    if (!oldWidget.profileLoaded && widget.profileLoaded) {
      _startAnimations();
    }
  }

  void _startAnimations() {
    _fillCtrl.forward(from: 0);
    if (!_isComplete) {
      Future.delayed(const Duration(milliseconds: 800), () async {
        if (!mounted) return;
        await _expandCtrl.forward();
        await Future.delayed(const Duration(seconds: 4));
        if (!mounted) return;
        await _expandCtrl.reverse();
      });
    }
  }

  @override
  void dispose() {
    _fillCtrl.dispose();
    _expandCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _mergedAnim,
        builder: (context, child) {
          final t = _expandAnim.value;
          final accent = _isComplete ? AppColors.brand600 : AppColors.warning;
          final percent = (widget.progress * 100).round();
          return Container(
            height: 52,
            padding: EdgeInsets.only(left: t * 16),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: t),
              borderRadius: BorderRadius.circular(26),
              boxShadow: t > 0.1
                  ? [
                      BoxShadow(
                        color: AppColors.title.withValues(alpha: 0.12 * t),
                        blurRadius: 16 * t,
                        offset: Offset(0, 4 * t),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Text panel expands leftward — no collision with logout
                ClipRect(
                  child: Align(
                    alignment: Alignment.centerRight,
                    widthFactor: t,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4, right: 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Complete profile',
                            style: AppText.label.copyWith(
                              color: AppColors.title,
                              fontWeight: FontWeight.w600,
                              height: 1.1,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            softWrap: false,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$percent% — get better matches',
                            style: AppText.micro.copyWith(
                              color: AppColors.muted,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            softWrap: false,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 52,
                  height: 52,
                  child: CustomPaint(
                    painter: _RingProgressPainter(
                      progress: _fillAnim.value * widget.progress,
                      ringColor: accent,
                    ),
                    child: Center(
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                        ),
                        child: widget.photoUrl != null
                            ? ClipOval(
                                child: Image.network(
                                  widget.photoUrl!,
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => _fallbackChild,
                                ),
                              )
                            : Center(child: _fallbackChild),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _RingProgressPainter extends CustomPainter {
  final double progress;
  final Color ringColor;

  _RingProgressPainter({required this.progress, required this.ringColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;
    const strokeW = 3.0;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW,
    );

    if (progress <= 0) return;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final sweepAngle = 2 * math.pi * progress;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweepAngle,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..color = ringColor,
    );
  }

  @override
  bool shouldRepaint(_RingProgressPainter old) =>
      progress != old.progress || ringColor != old.ringColor;
}

// ── Spinner orbit (rotating category ring) ───────────────────────────────────

class SpinnerOrbit extends StatefulWidget {
  final double size;
  final List<String> categories;
  final ValueChanged<String> onCategorySelected;

  const SpinnerOrbit({
    super.key,
    required this.size,
    required this.categories,
    required this.onCategorySelected,
  });

  @override
  State<SpinnerOrbit> createState() => SpinnerOrbitState();
}

class SpinnerOrbitState extends State<SpinnerOrbit>
    with SingleTickerProviderStateMixin {
  late AnimationController _rotCtrl;
  bool _userDragging = false;

  static const _selectedSlotAngle = math.pi;

  @override
  void initState() {
    super.initState();
    _rotCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 28),
    )..repeat();
  }

  @override
  void dispose() {
    _rotCtrl.dispose();
    super.dispose();
  }

  void resumeSpinFromOutside() {
    if (_userDragging) return;
    if (!_rotCtrl.isAnimating) _rotCtrl.repeat();
  }

  double _totalAngle() => _rotCtrl.value * 2 * math.pi;

  double _currentAngleOf(int i) {
    final n = widget.categories.length;
    return (i / n) * 2 * math.pi - _totalAngle();
  }

  void _onDragStart(DragStartDetails _) {
    _userDragging = true;
    _rotCtrl.stop();
  }

  void _onDragUpdate(DragUpdateDetails d) {
    // Map vertical pixel drag onto arc length at the chip's circle:
    //   deltaAngle = dy / orbitRadius  (radians)
    // then convert radians to controller units (1.0 == full rotation).
    final orbitRadius = widget.size * 0.7;
    final delta = (d.delta.dy / orbitRadius) / (2 * math.pi);
    double next = _rotCtrl.value + delta;
    next = next - next.floorToDouble();
    _rotCtrl.value = next;
  }

  void _onDragEnd(DragEndDetails _) {
    _userDragging = false;
    if (!_rotCtrl.isAnimating) _rotCtrl.repeat();
  }

  void _onDragCancel() {
    _userDragging = false;
    if (!_rotCtrl.isAnimating) _rotCtrl.repeat();
  }

  @override
  Widget build(BuildContext context) {
    final orbitSize = widget.size + 280;
    final orbitRadius = widget.size * 0.7;

    return SizedBox(
      width: orbitSize,
      height: orbitSize,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: _onDragStart,
        onVerticalDragUpdate: _onDragUpdate,
        onVerticalDragEnd: _onDragEnd,
        onVerticalDragCancel: _onDragCancel,
        child: AnimatedBuilder(
          animation: _rotCtrl,
          builder: (_, _) {
            final n = widget.categories.length;
            return Stack(
              alignment: Alignment.center,
              children: [
                // ── AI node vector ──
                SizedBox(
                  width: widget.size,
                  height: widget.size,
                  child: Transform.rotate(
                    angle: _totalAngle() * 0.4,
                    child: CustomPaint(
                      painter: _AiNodePainter(_rotCtrl.value),
                    ),
                  ),
                ),
                // ── Category chips ──
                SizedBox(
                  width: orbitSize,
                  height: orbitSize,
                  child: Stack(
                    alignment: Alignment.center,
                    children: List.generate(n, (i) {
                      final angle = _currentAngleOf(i);
                      final dx = math.cos(angle) * orbitRadius;
                      final dy = math.sin(angle) * orbitRadius;
                      double alignment =
                          math.cos(angle - _selectedSlotAngle);
                      alignment = (alignment + 1) / 2;
                      final visibility =
                          math.pow(alignment, 2.5).toDouble();
                      final scale = 0.6 + visibility * 0.4;
                      final opacity =
                          (0.15 + visibility * 0.85).clamp(0.0, 1.0);
                      // GestureDetector lives OUTSIDE Transform.scale so the
                      // tap target doesn't shrink with the chip's visual scale.
                      return Transform.translate(
                        offset: Offset(dx, dy),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => widget.onCategorySelected(
                              widget.categories[i]),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 12),
                            child: Opacity(
                              opacity: opacity,
                              child: Transform.scale(
                                scale: scale,
                                child: _CategoryChip(
                                    label: widget.categories[i]),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;

  const _CategoryChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.smAll,
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Text(
        label,
        style: AppText.label.copyWith(
          color: AppColors.title,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _AiNodePainter extends CustomPainter {
  final double progress;

  _AiNodePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;
    const brandAccent = AppColors.brand600;
    final pulseValue = (math.sin(progress * 2 * math.pi * 2) + 1) / 2;

    canvas.drawCircle(
      center,
      maxRadius * 0.4 + pulseValue * maxRadius * 0.15,
      Paint()
        ..color = AppColors.brand600.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
    );

    final ringPaint = Paint()
      ..color = AppColors.brand950.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    const dashCount = 40;
    const sweepAngle = (2 * math.pi) / (dashCount * 2);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(progress * 2 * math.pi);
    for (int i = 0; i < dashCount * 2; i++) {
      if (i % 2 == 0) {
        canvas.drawArc(
          Rect.fromCircle(center: Offset.zero, radius: maxRadius * 0.65),
          i * sweepAngle,
          sweepAngle,
          false,
          ringPaint,
        );
      }
    }
    canvas.restore();

    final innerPaint = Paint()
      ..color = brandAccent.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-progress * 4 * math.pi);
    for (int i = 0; i < 3; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: maxRadius * 0.45),
        i * ((2 * math.pi) / 3),
        math.pi / 2.5,
        false,
        innerPaint,
      );
    }
    canvas.restore();

    final dotPaint = Paint()..color = AppColors.brand950.withValues(alpha: 0.55);
    for (int i = 0; i < 4; i++) {
      final angle = (i * math.pi / 2) + (progress * 2 * math.pi);
      final r = maxRadius * 0.8 + math.sin(progress * math.pi * 6 + i) * 8;
      canvas.drawCircle(
        Offset(center.dx + math.cos(angle) * r,
            center.dy + math.sin(angle) * r),
        3.5,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

// ── Quick actions section ─────────────────────────────────────────────────────

class _QuickActionsSection extends ConsumerWidget {
  const _QuickActionsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Quick actions', style: AppText.title),
        const SizedBox(height: AppSpacing.s12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ActionItem(
              icon: Icons.star_outline_rounded,
              label: 'Suggest\nJobs',
              onTap: () => context.push(RecommendedJobsView.routePath).then((_) {
                if (context.mounted) ref.read(recommendedJobsProvider.notifier).refresh();
              }),
            ),
            _ActionItem(
              icon: Icons.bookmark_border_rounded,
              label: 'Saved\nJobs',
              onTap: () => context.push(SavedJobsView.routePath),
            ),
            _ActionItem(
              icon: Icons.assignment_turned_in_outlined,
              label: 'Applied\nJobs',
              onTap: () => context.push(AppliedJobsView.routePath),
            ),
            _ActionItem(
              icon: Icons.open_in_new_rounded,
              label: 'External\nJobs',
              onTap: () => context.push(ExternalJobsView.routePath),
            ),
          ],
        ),
      ],
    );
  }
}

class _ActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.lgAll,
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppShadows.card,
                ),
                child: Icon(icon, color: AppColors.brand950, size: 26),
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(
                  color: AppColors.body,
                  fontWeight: FontWeight.w500,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Recommended Jobs section ───────────────────────────────────────────────

class _RecommendedSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(recommendedJobsProvider);
    final jobs = state.items;
    if (state.isLoading || jobs.isEmpty) return const SizedBox.shrink();

    return Builder(builder: (ctx) {
      final size = MediaQuery.sizeOf(ctx);
      final cardW = (size.width * 0.68).clamp(200.0, 270.0);
      // Height from the CONTENT (padding + logo row + 2-line title + type +
      // match bar), scaled with the user's text size — not a share of the
      // screen height, which left a big empty gap on tall phones.
      final ts = MediaQuery.textScalerOf(ctx).scale(1).clamp(1.0, 1.3);
      final cardH = 79 + 112 * ts;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recommended jobs', style: AppText.title),
              TextButton(
                onPressed: () => context.push(RecommendedJobsView.routePath).then((_) {
                  if (context.mounted) ref.read(recommendedJobsProvider.notifier).refresh();
                }),
                child: const Text('See all'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          SizedBox(
            height: cardH,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: jobs.length,
              itemBuilder: (ctx, i) => _FeedJobCard(
                job: jobs[i],
                ref: ref,
                cardWidth: cardW,
                cardHeight: cardH,
                onTap: () => context.push(
                  JobDetailView.routePath,
                  extra: jobs[i],
                ),
              ),
            ),
          ),
        ],
      );
    });
  }
}

// ── Horizontal job card (feed) ────────────────────────────────────────────────

class _FeedJobCard extends StatelessWidget {
  final JobModel job;
  final WidgetRef ref;
  final VoidCallback onTap;
  final double cardWidth;
  final double cardHeight;

  const _FeedJobCard({
    required this.job,
    required this.ref,
    required this.onTap,
    required this.cardWidth,
    required this.cardHeight,
  });

  Future<void> _toggleSave(BuildContext context) async {
    final err =
        await ref.read(recommendedJobsProvider.notifier).toggleSave(job.id);
    if (!context.mounted) return;
    if (err != null) return context.showErrorSnackBar(err);
    context.showSaveToast(
      thing: SavedThing.job,
      saved: job.isSaved, // provider flips this object in place
      onUndo: () => _toggleSave(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: cardWidth,
      height: cardHeight,
      margin: const EdgeInsets.only(right: AppSpacing.s12),
      decoration: const BoxDecoration(
        borderRadius: AppRadius.lgAll,
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
        onTap: onTap,
        child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.sunken,
                    borderRadius: AppRadius.smAll,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: ClipRRect(
                    borderRadius: AppRadius.smAll,
                    child: job.companyLogoUrl != null
                        ? Image.network(
                            job.companyLogoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                _fallback(job.company),
                          )
                        : _fallback(job.company),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(job.company,
                          style: AppText.label.copyWith(
                              color: AppColors.title,
                              fontWeight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined,
                              size: 14, color: AppColors.muted),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(job.location,
                                style: AppText.caption,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _toggleSave(context),
                  tooltip: job.isSaved ? 'Saved' : 'Save job',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints.tightFor(width: 36, height: 36),
                  icon: Icon(
                    job.isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color:
                        job.isSaved ? AppColors.brand950 : AppColors.muted,
                    size: 22,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            Text(job.title,
                style: AppText.subtitle.copyWith(fontSize: 15, height: 20 / 15),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(job.jobType,
                style: AppText.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            if (job.matchPercent != null) ...[
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Match', style: AppText.micro),
                  Text('${job.matchPercent}%',
                      style: AppText.micro.copyWith(
                          color: AppColors.brand950,
                          fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: AppSpacing.s4),
              ClipRRect(
                borderRadius: AppRadius.fullAll,
                child: LinearProgressIndicator(
                  value: job.matchPercent! / 100,
                  minHeight: 4,
                  backgroundColor: AppColors.sunken,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.brand600),
                ),
              ),
            ],
          ],
        ),
        ),
        ),
      ),
    );
  }

  Widget _fallback(String company) => Center(
        child: Text(
            company.isNotEmpty ? company[0].toUpperCase() : '?',
            style: AppText.title.copyWith(color: AppColors.brand950)),
      );
}

// ── My Activity section ────────────────────────────────────────────────────

class _MyActivitySection extends ConsumerWidget {
  const _MyActivitySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(dashboardProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('My activity', style: AppText.title),
        const SizedBox(height: AppSpacing.s12),
        async.when(
          loading: () => const _ActivitySkeleton(),
          error: (e, _) => const _ActivitySkeleton(),
          data: (dashboard) => Column(
            children: [
              Row(
                children: [
                  _StatCard(
                    label: 'Total Applications',
                    item: dashboard.totalApplications,
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  _StatCard(
                    label: 'Interviews',
                    item: dashboard.totalInterviews,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s12),
              Row(
                children: [
                  _StatCard(
                    label: 'Profile Views',
                    item: dashboard.profileViews,
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  _StatCard(
                    label: 'Rejected',
                    item: dashboard.rejectedApplications,
                    forceDown: true,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final StatItem item;
  final bool forceDown;

  const _StatCard({
    required this.label,
    required this.item,
    this.forceDown = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDown = forceDown ||
        item.trend == 'down' ||
        (item.trend == 'neutral' && item.percentageChange < 0);
    final trendColor =
        isDown ? AppColors.errorText : AppColors.successText;
    final pct = item.percentageChange.abs();
    final trendText =
        '${isDown ? '-' : '+'}${pct.toStringAsFixed(pct == pct.roundToDouble() ? 0 : 1)}%';

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.s16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadows.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  '${item.total}',
                  style: AppText.headline.copyWith(height: 1.0),
                ),
                const Spacer(),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isDown
                          ? Icons.arrow_downward_rounded
                          : Icons.arrow_upward_rounded,
                      size: 11,
                      color: trendColor,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      trendText,
                      style: AppText.caption.copyWith(
                        fontWeight: FontWeight.w600,
                        color: trendColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppText.caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivitySkeleton extends StatelessWidget {
  const _ActivitySkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(children: [
          _SkeletonCard(),
          const SizedBox(width: AppSpacing.s12),
          _SkeletonCard(),
        ]),
        const SizedBox(height: AppSpacing.s12),
        Row(children: [
          _SkeletonCard(),
          const SizedBox(width: AppSpacing.s12),
          _SkeletonCard(),
        ]),
      ],
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Expanded(
      child: SkeletonBox(height: 84, radius: AppRadius.lgAll),
    );
  }
}

// ── Hiring Companies (feed section) ──────────────────────────────────────

// Card is square; height is always derived as cardWidth / this ratio — never hardcoded.
const double _kCompanyCardAspectRatio = 1.0;
// Card occupies 33% of screen width, giving ~2.5 visible cards on any phone.
const double _kCompanyCardWidthFraction = 0.33;

class _CompaniesHiringSection extends ConsumerWidget {
  const _CompaniesHiringSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(companiesPreviewProvider);
    final cardWidth =
        MediaQuery.sizeOf(context).width * _kCompanyCardWidthFraction;
    final listHeight = cardWidth / _kCompanyCardAspectRatio;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text('Hiring companies', style: AppText.title),
            ),
            TextButton(
              onPressed: () => context.go(CompaniesView.routePath),
              child: const Text('See all'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        async.when(
          loading: () => SizedBox(
            height: listHeight,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 5,
              itemBuilder: (context, index) => const _CompanyCardSkeleton(),
            ),
          ),
          error: (e, s) => const SizedBox.shrink(),
          data: (companies) => companies.isEmpty
              ? const SizedBox.shrink()
              : SizedBox(
                  height: listHeight,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    itemCount: companies.length,
                    itemBuilder: (context, index) {
                      final company = companies[index];
                      return _CompanyFeedCard(
                        company: company,
                        cardWidth: cardWidth,
                        onTap: () => context.push(
                          CompanyDetailView.routePath,
                          extra: company,
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _CompanyFeedCard extends StatelessWidget {
  final CompanyModel company;
  final double cardWidth;
  final VoidCallback onTap;

  const _CompanyFeedCard({
    required this.company,
    required this.cardWidth,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final logoSize = cardWidth * 0.38;

    return AspectRatio(
      aspectRatio: _kCompanyCardAspectRatio,
      child: Container(
        margin: const EdgeInsets.only(right: AppSpacing.s12),
        decoration: const BoxDecoration(
          borderRadius: AppRadius.lgAll,
          boxShadow: AppShadows.card,
        ),
        child: Material(
          color: AppColors.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.lgAll,
            side: BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
          onTap: onTap,
          child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: logoSize,
                height: logoSize,
                decoration: const BoxDecoration(
                  color: AppColors.sunken,
                  borderRadius: AppRadius.mdAll,
                ),
                child: ClipRRect(
                  borderRadius: AppRadius.mdAll,
                  child: company.logoUrl != null
                      ? Image.network(
                          company.logoUrl!,
                          fit: BoxFit.contain,
                          errorBuilder: (ctx, e, s) => _fallback(company.name),
                        )
                      : _fallback(company.name),
                ),
              ),
              const SizedBox(height: AppSpacing.s8),
              Text(
                company.name,
                style: AppText.caption.copyWith(
                  color: AppColors.title,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              if (company.openPositions > 0) ...[
                const SizedBox(height: 2),
                Text(
                  '${company.openPositions} jobs',
                  style: AppText.micro.copyWith(color: AppColors.brand700),
                ),
              ],
            ],
          ),
          ),
          ),
        ),
      ),
    );
  }

  Widget _fallback(String name) => Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : 'C',
          style: AppText.title.copyWith(color: AppColors.brand950),
        ),
      );
}

class _CompanyCardSkeleton extends StatelessWidget {
  const _CompanyCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const AspectRatio(
      aspectRatio: _kCompanyCardAspectRatio,
      child: Padding(
        padding: EdgeInsets.only(right: AppSpacing.s12),
        child: SkeletonBox(height: double.infinity, radius: AppRadius.lgAll),
      ),
    );
  }
}

