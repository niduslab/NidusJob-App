import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text_styles.dart';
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
    final firstName = (profileData?.fullName ?? user?.name ?? '')
        .split(' ')
        .first
        .isNotEmpty
        ? (profileData?.fullName ?? user?.name ?? '').split(' ').first
        : 'there';
    final initial = _initial(user, profileData);

    final screenW = MediaQuery.sizeOf(context).width;
    // Scale orbit so leftmost chip stays at ≥45% of screen width on any device.
    // Formula derived from: leftChip = screenW + 80 - orbitSize/2 - orbitSize*0.7
    // and requiring leftChip ≥ screenW*0.45.
    final orbitSize = (screenW * 0.46 + 68).clamp(140.0, 250.0);

    return Scaffold(
      backgroundColor: Colors.white,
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
            // ── Dark green header background ──
            Container(
              height: orbitSize + 160 + MediaQuery.paddingOf(context).top,
              width: double.infinity,
              color: AppColors.primaryDark,
            ),
            // ── Decorative ellipse (UI reference: top:-50, right:-100) ──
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
                      color: AppColors.primaryLight,
                    ),
                  ),
                ),
              ),
            ),
            // ── SpinnerOrbit — rotating category ring ──
            Positioned(
              right: -220,
              top: MediaQuery.paddingOf(context).top + 24,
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
            // ── Bottom fade so chips dissolve into the white card ──
            Positioned(
              left: 0,
              right: 0,
              top: orbitSize + 90 + MediaQuery.paddingOf(context).top,
              height: 70,
              child: IgnorePointer(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.white],
                    ),
                  ),
                ),
              ),
            ),
            // ── Right-edge fade so chips dissolve naturally ──
            Positioned(
              right: 0,
              top: 0,
              bottom: 0,
              width: 60,
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        AppColors.primaryDark.withValues(alpha: 0),
                        AppColors.primaryDark,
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
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding:
                        const EdgeInsets.fromLTRB(24, 18, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  RichText(
                                    text: TextSpan(
                                      children: [
                                        TextSpan(
                                          text: 'Hi, ',
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.75),
                                            fontSize: 17,
                                          ),
                                        ),
                                        TextSpan(
                                          text: firstName,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 17,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        if (profileData?.isVerified == true)
                                          const WidgetSpan(
                                            alignment:
                                                PlaceholderAlignment.middle,
                                            child: Padding(
                                              padding:
                                                  EdgeInsets.only(left: 5),
                                              child: VerifiedBadge(size: 17),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Find your dream job',
                                    style: TextStyle(
                                      color: Colors.white
                                          .withValues(alpha: 0.5),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                _ProfileRingMenu(
                                  progress: completionFraction,
                                  profileLoaded: profileData != null,
                                  initial: initial,
                                  photoUrl: profileData?.profileImage,
                                  onTap: () =>
                                      context.push(ProfileView.routePath),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              height: 1.18,
                              letterSpacing: -0.5,
                            ),
                            children: [
                              const TextSpan(text: 'Job Hunting?\nLet '),
                              TextSpan(
                                text: 'AI',
                                style: TextStyle(
                                  color: const Color(0xFFBDFFDA),
                                  fontSize: 32,
                                  fontWeight: FontWeight.w600,
                                  shadows: [
                                    // white-hot core
                                    const Shadow(
                                      color: Colors.white,
                                      blurRadius: 4,
                                    ),
                                    // tight primary glow
                                    Shadow(
                                      color: AppColors.primary,
                                      blurRadius: 8,
                                    ),
                                    // mid spread
                                    Shadow(
                                      color: AppColors.primary,
                                      blurRadius: 18,
                                    ),
                                    // wide outer halo
                                    Shadow(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.7),
                                      blurRadius: 32,
                                    ),
                                    // diffuse ambient
                                    Shadow(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.35),
                                      blurRadius: 55,
                                    ),
                                  ],
                                ),
                              ),
                              const TextSpan(text: '\nHandle\nit.'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 80),
                      ],
                    ),
                  ),
                ),
                // ── White content card ──
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(32),
                      topRight: Radius.circular(32),
                    ),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.fromLTRB(20, 28, 20, 120),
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
                        const SizedBox(height: 28),
                        // ── Interview invitations waiting for a reply ──
                        const PendingInvitationsBanner(),
                        // ── Live promo offer (admin-managed) ──
                        const OfferBanner(),
                        // ── My Activity ──
                        const _MyActivitySection(),
                        const SizedBox(height: 24),
                        // ── Quick actions ──
                        const _QuickActionsSection(),
                        // ── Next steps / pipeline / weekly activity ──
                        const DashboardInsightsSection(),
                        // ── Refer & Earn (hidden when program is off) ──
                        const ReferEarnBanner(),
                        const SizedBox(height: 24),
                        // ── AI Resume promotional banner ──
                        GestureDetector(
                          onTap: () =>
                              context.push(ProfileView.routePath),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppColors.primaryDarkest,
                                  AppColors.primaryDark,
                                  AppColors.primary,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary
                                      .withValues(alpha: 0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Get 3x more interviews.',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          height: 1.2,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'AI analyzes your resume to match top employer criteria.',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.85),
                                          fontSize: 12,
                                          height: 1.5,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      Container(
                                        padding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 8),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.bolt,
                                                color:
                                                    AppColors.primaryDark,
                                                size: 14),
                                            SizedBox(width: 4),
                                            Text(
                                              'One Click Resume',
                                              style: TextStyle(
                                                color:
                                                    AppColors.primaryDark,
                                                fontWeight:
                                                    FontWeight.w800,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Icon(
                                  Icons.psychology_rounded,
                                  color:
                                      Colors.white.withValues(alpha: 0.25),
                                  size: 60,
                                ),
                              ],
                            ),
                          ),
                        ),
                        // ── Recommended Jobs section ──
                        const SizedBox(height: 32),
                        _RecommendedSection(),
                        // ── Hiring Companies ──
                        const SizedBox(height: 32),
                        const _CompaniesHiringSection(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
          ),
          // ── Sticky top nav (appears when search bar scrolls off screen) ──
          IgnorePointer(
            ignoring: !_stickyVisible && _stickyCtrl.isDismissed,
            child: SlideTransition(
              position: _barSlide,
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.primaryDark,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                ),
                padding: EdgeInsets.only(
                  top: MediaQuery.paddingOf(context).top + 8,
                  bottom: 14,
                  left: 16,
                  right: 16,
                ),
                child: AnimatedBuilder(
                  animation: _stickyCtrl,
                  builder: (_, _) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // ── Profile row ──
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
                                  color: Colors.white24,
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
                                                style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15)),
                                          ),
                                        ),
                                      )
                                    : Center(
                                        child: Text(initial,
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15)),
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Opacity(
                            opacity: _textOpacity.value,
                            child: GestureDetector(
                              onTap: () => context.push(ProfileView.routePath),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        profileData?.fullName ?? user?.name ?? 'User',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          height: 1.2,
                                        ),
                                      ),
                                      if (profileData?.isVerified == true) ...[
                                        const SizedBox(width: 4),
                                        const VerifiedBadge(size: 14),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    planLabel,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.6),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          Opacity(
                            opacity: _textOpacity.value,
                            child: GestureDetector(
                              onTap: () => context.push(NotificationsListView.routePath),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  const Icon(
                                    Icons.notifications_none_rounded,
                                    size: 26,
                                    color: Colors.white,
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
                                              color: AppColors.primaryDark,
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
                      // ── Glass search bar ──
                      Opacity(
                        opacity: _textOpacity.value,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: GestureDetector(
                            onTap: () => SearchSheet.show(context),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 13),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.15),
                                    width: 1),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.search,
                                      color: Colors.white.withValues(alpha: 0.6),
                                      size: 20),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Find jobs by title, skill or company...',
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.4),
                                      fontSize: 14,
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
              ),
            ),
          ),
        ],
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
      ? const Icon(Icons.check_rounded, color: AppColors.primary, size: 20)
      : Text(widget.initial,
          style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDark));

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
          final accent = _isComplete ? AppColors.primary : const Color(0xFFFFB84D);
          final percent = (widget.progress * 100).round();
          return Container(
            height: 52,
            padding: EdgeInsets.only(left: t * 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: t),
              borderRadius: BorderRadius.circular(26),
              boxShadow: t > 0.1
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12 * t),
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
                          const Text(
                            'Complete profile',
                            style: TextStyle(
                              color: AppColors.black87,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            softWrap: false,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$percent% — get better matches',
                            style: TextStyle(
                              color: AppColors.grey600,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              height: 1.1,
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
                          color: Colors.white,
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
        ..color = Colors.white.withValues(alpha: 0.2)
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
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.5),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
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
    const brandAccent = AppColors.accent;
    final pulseValue = (math.sin(progress * 2 * math.pi * 2) + 1) / 2;

    canvas.drawCircle(
      center,
      maxRadius * 0.4 + pulseValue * maxRadius * 0.15,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.15)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
    );

    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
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

    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.9);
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
        const Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0A1F24),
          ),
        ),
        const SizedBox(height: 16),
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
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFFF5F8F7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary, size: 28),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF6B7280),
                fontWeight: FontWeight.w500,
                height: 1.2,
              ),
            ),
          ],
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
      final cardH = (size.height * 0.28).clamp(100.0, 245.0);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recommended Jobs',
                  style: AppTextStyles.heading2),
              GestureDetector(
                onTap: () => context.push(RecommendedJobsView.routePath).then((_) {
                  if (context.mounted) ref.read(recommendedJobsProvider.notifier).refresh();
                }),
                child: Text('See All',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: AppColors.grey500)),
              ),
            ],
          ),
          const SizedBox(height: 16),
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: cardWidth,
        height: cardHeight,
        margin: const EdgeInsets.only(right: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.grey200, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.grey100,
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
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
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(Icons.location_on_outlined,
                              size: 13, color: AppColors.grey500),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(job.location,
                                style: AppTextStyles.captionSmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => _toggleSave(context),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: job.isSaved
                          ? AppColors.background
                          : AppColors.grey100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      job.isSaved
                          ? Icons.bookmark
                          : Icons.bookmark_border,
                      color: job.isSaved
                          ? AppColors.primaryDark
                          : AppColors.grey500,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(job.title,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.black87),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text(job.jobType,
                style: AppTextStyles.captionSmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            if (job.matchPercent != null) ...[
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('AI Match',
                      style: TextStyle(
                          fontSize: 10,
                          color: AppColors.grey500,
                          fontWeight: FontWeight.w600)),
                  Text('${job.matchPercent}%',
                      style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: job.matchPercent! / 100,
                  minHeight: 5,
                  backgroundColor: AppColors.grey100,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _fallback(String company) => Center(
        child: Text(
            company.isNotEmpty ? company[0].toUpperCase() : '?',
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: AppColors.primaryDark)),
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
        const Text(
          'My Activity',
          style: AppTextStyles.heading2,
        ),
        const SizedBox(height: 12),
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
                  const SizedBox(width: 10),
                  _StatCard(
                    label: 'Interviews',
                    item: dashboard.totalInterviews,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _StatCard(
                    label: 'Profile Views',
                    item: dashboard.profileViews,
                  ),
                  const SizedBox(width: 10),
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
        isDown ? AppColors.error : AppColors.success;
    final pct = item.percentageChange.abs();
    final trendText =
        '${isDown ? '-' : '+'}${pct.toStringAsFixed(pct == pct.roundToDouble() ? 0 : 1)}%';

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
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
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.black87,
                    height: 1.0,
                    letterSpacing: -0.5,
                  ),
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
                      style: TextStyle(
                        fontSize: 12,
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
              style: AppTextStyles.caption,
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
          const SizedBox(width: 10),
          _SkeletonCard(),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          _SkeletonCard(),
          const SizedBox(width: 10),
          _SkeletonCard(),
        ]),
      ],
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 72,
        decoration: BoxDecoration(
          color: AppColors.grey100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5E7EB), width: 1.2),
        ),
      ),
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
              child: Text(
                'Hiring Companies',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ),
            GestureDetector(
              onTap: () => context.go(CompaniesView.routePath),
              child: Text(
                'See All',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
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

    return GestureDetector(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: _kCompanyCardAspectRatio,
        child: Container(
          margin: const EdgeInsets.only(right: 16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200, width: 1.5),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: logoSize,
                height: logoSize,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: company.logoUrl != null
                      ? Image.network(
                          company.logoUrl!,
                          fit: BoxFit.contain,
                          errorBuilder: (ctx, e, s) => _fallback(company.name),
                        )
                      : _fallback(company.name),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                company.name,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
              if (company.openPositions > 0) ...[
                const SizedBox(height: 2),
                Text(
                  '${company.openPositions} jobs',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _fallback(String name) => Center(
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : 'C',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: AppColors.primaryDark,
          ),
        ),
      );
}

class _CompanyCardSkeleton extends StatelessWidget {
  const _CompanyCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: _kCompanyCardAspectRatio,
      child: Container(
        margin: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: AppColors.grey100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200, width: 1.5),
        ),
      ),
    );
  }
}

