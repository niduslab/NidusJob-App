import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/auth/view/login_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingView extends StatefulWidget {
  static const routePath = '/onboarding';

  const OnboardingView({super.key});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView> {
  int _currentPage = 0;
  bool _autoSwiping = false;
  bool _isNavigating = false;

  Timer? _idleTimer;
  Timer? _autoSwipeTimer;
  late final PageController _pageController;

  static const _idleThreshold = Duration(seconds: 4);
  static const _autoSwipeInterval = Duration(seconds: 3);

  static const _pages = [
    _OnboardingData(
      icon: Icons.smart_toy_outlined,
      title: 'AI-powered\njob matching',
      subtitle:
          'Get matched with verified jobs that fit your real skills and career goals.',
    ),
    _OnboardingData(
      icon: Icons.auto_awesome_outlined,
      title: 'Instant AI\nprofile setup',
      subtitle:
          'Turn your basic info into a polished professional profile in seconds.',
    ),
    _OnboardingData(
      icon: Icons.workspace_premium_outlined,
      title: 'Land your\ndream role',
      subtitle:
          'Smart insights, verified employers, and AI that handles the hunt.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _resetIdleTimer();
  }

  void _onUserInteraction() {
    _autoSwipeTimer?.cancel();
    if (_autoSwiping) setState(() => _autoSwiping = false);
    _resetIdleTimer();
  }

  void _resetIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = Timer(_idleThreshold, _startAutoSwipe);
  }

  void _startAutoSwipe() {
    if (!mounted) return;
    setState(() => _autoSwiping = true);
    _autoSwipeTimer?.cancel();
    _autoSwipeTimer = Timer.periodic(_autoSwipeInterval, (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_currentPage < _pages.length - 1) {
        _pageController.animateToPage(
          _currentPage + 1,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
        );
      } else {
        timer.cancel();
        setState(() => _autoSwiping = false);
        Future.delayed(const Duration(milliseconds: 800), _navigateToLogin);
      }
    });
  }

  Future<void> _navigateToLogin() async {
    if (_isNavigating) return;
    _isNavigating = true;
    _idleTimer?.cancel();
    _autoSwipeTimer?.cancel();
    if (!mounted) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('nidus_onboarding_seen', true);
    if (!mounted) return;
    context.go(LoginView.routePath);
  }

  void _goToPage(int page) {
    _onUserInteraction();
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    _autoSwipeTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => _onUserInteraction(),
        onPointerMove: (_) => _onUserInteraction(),
        child: Scaffold(
          backgroundColor: AppColors.surface,
          body: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (index) =>
                    setState(() => _currentPage = index),
                itemBuilder: (_, index) => _buildPage(_pages[index], index),
              ),
              if (_autoSwiping)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                          AppSpacing.s24, AppSpacing.s4, AppSpacing.s24, 0),
                      child: _AutoSwipeProgressBar(
                        key: ValueKey(_currentPage),
                        duration: _autoSwipeInterval,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPage(_OnboardingData data, int index) {
    final last = index == _pages.length - 1;
    return SafeArea(
      child: Column(
        children: [
          // Top bar: logo + skip
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.s24, AppSpacing.s12, AppSpacing.s12, 0),
            child: Row(
              children: [
                Image.asset(
                  'assets/images/logomini.png',
                  width: 32,
                  height: 32,
                  errorBuilder: (_, _, _) => const Icon(
                      Icons.work_outline_rounded,
                      color: AppColors.brand950,
                      size: 28),
                ),
                const SizedBox(width: AppSpacing.s8),
                Text('NidusJob',
                    style: AppText.title.copyWith(color: AppColors.brand950)),
                const Spacer(),
                TextButton(
                  onPressed: _navigateToLogin,
                  style: TextButton.styleFrom(foregroundColor: AppColors.muted),
                  child: const Text('Skip'),
                ),
              ],
            ),
          ),

          const Spacer(flex: 2),
          _Illustration(icon: data.icon),
          const Spacer(flex: 2),

          // Title + subtitle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s32),
            child: Column(
              children: [
                Text(
                  data.title,
                  textAlign: TextAlign.center,
                  style: AppText.display,
                ),
                const SizedBox(height: AppSpacing.s12),
                Text(
                  data.subtitle,
                  textAlign: TextAlign.center,
                  style: AppText.body,
                ),
              ],
            ),
          ),

          const Spacer(flex: 3),

          // Dots + navigation button
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.s24, 0, AppSpacing.s24, AppSpacing.s32),
            child: Row(
              children: [
                Row(
                  children: List.generate(_pages.length, (i) {
                    final isActive = i == _currentPage;
                    return GestureDetector(
                      onTap: () => _goToPage(i),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.s16),
                        child: AnimatedContainer(
                          duration: AppMotion.base,
                          curve: AppMotion.enter,
                          margin: const EdgeInsets.only(right: AppSpacing.s8),
                          width: isActive ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: isActive
                                ? AppColors.brand950
                                : AppColors.borderStrong,
                            borderRadius: AppRadius.fullAll,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const Spacer(),
                AnimatedSwitcher(
                  duration: AppMotion.base,
                  child: FilledButton(
                    key: ValueKey(last),
                    onPressed:
                        last ? _navigateToLogin : () => _goToPage(index + 1),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(last ? 'Get started' : 'Next'),
                        const SizedBox(width: AppSpacing.s8),
                        const Icon(Icons.arrow_forward_rounded, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Data model ────────────────────────────────────────────────────────────────

class _OnboardingData {
  final IconData icon;
  final String title;
  final String subtitle;

  const _OnboardingData({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
}

// ── Illustration ──────────────────────────────────────────────────────────────

/// Calm, static mark for each page: the page icon on a white disc inside
/// two soft teal-tinted circles (no glow, no endless pulse).
class _Illustration extends StatelessWidget {
  final IconData icon;

  const _Illustration({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      height: 200,
      decoration: const BoxDecoration(
        color: AppColors.heroWash,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Container(
        width: 136,
        height: 136,
        decoration: const BoxDecoration(
          color: AppColors.heroWashDeep,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.card,
          ),
          child: Icon(icon, color: AppColors.brand950, size: 40),
        ),
      ),
    );
  }
}

// ── Auto-swipe progress bar ───────────────────────────────────────────────────

class _AutoSwipeProgressBar extends StatefulWidget {
  final Duration duration;

  const _AutoSwipeProgressBar({super.key, required this.duration});

  @override
  State<_AutoSwipeProgressBar> createState() => _AutoSwipeProgressBarState();
}

class _AutoSwipeProgressBarState extends State<_AutoSwipeProgressBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration)
      ..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) => ClipRRect(
        borderRadius: AppRadius.fullAll,
        child: LinearProgressIndicator(
          value: _ctrl.value,
          minHeight: 2,
          backgroundColor: AppColors.sunken,
          valueColor:
              const AlwaysStoppedAnimation<Color>(AppColors.brand600),
        ),
      ),
    );
  }
}
