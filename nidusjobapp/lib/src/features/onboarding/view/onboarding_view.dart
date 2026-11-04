import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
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
      title: 'AI-Powered\nJob Matching',
      subtitle:
          'Get matched with verified jobs that fit your real skills and career goals.',
      accentColor: AppColors.primary,
      bgColor: AppColors.primaryDarkest,
    ),
    _OnboardingData(
      icon: Icons.auto_awesome,
      title: 'Instant AI\nProfile Setup',
      subtitle:
          'Turn your basic info into a polished professional profile in seconds.',
      accentColor: Color(0xFFFFB84D),
      bgColor: AppColors.primaryDark,
    ),
    _OnboardingData(
      icon: Icons.workspace_premium_rounded,
      title: 'Land Your\nDream Role',
      subtitle:
          'Smart insights, verified employers, and AI that handles the hunt.',
      accentColor: AppColors.primary,
      bgColor: Color(0xFF0F1E1A),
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
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _onUserInteraction(),
      onPointerMove: (_) => _onUserInteraction(),
      child: Scaffold(
        backgroundColor: AppColors.primaryDarkest,
        body: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: _pages.length,
              onPageChanged: (index) => setState(() => _currentPage = index),
              itemBuilder: (_, index) => _buildPage(_pages[index], index),
            ),
            if (_autoSwiping)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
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
    );
  }

  Widget _buildPage(_OnboardingData data, int index) {
    return Container(
      color: data.bgColor,
      width: double.infinity,
      height: double.infinity,
      child: SafeArea(
        child: Column(
          children: [
            // Top bar: logo + skip
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/images/logomini.png',
                        width: 32,
                        height: 32,
                        errorBuilder: (_, _, _) => const Icon(
                            Icons.work_outline,
                            color: Colors.white,
                            size: 28),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'NidusJob',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: _navigateToLogin,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 8),
                      child: Text(
                        'Skip',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(flex: 2),
            _SplashIcon(icon: data.icon, accentColor: data.accentColor),
            const Spacer(flex: 2),

            // Title + subtitle
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  Text(
                    data.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 38,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    data.subtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 16,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(flex: 3),

            // Dots + navigation button
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Page dot indicators
                  Row(
                    children: List.generate(_pages.length, (i) {
                      final isActive = i == _currentPage;
                      return GestureDetector(
                        onTap: () => _goToPage(i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          margin: const EdgeInsets.only(right: 8),
                          width: isActive ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: isActive
                                ? _pages[_currentPage].accentColor
                                : Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      );
                    }),
                  ),

                  // Next / Get Started button
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: index == _pages.length - 1
                        ? GestureDetector(
                            key: const ValueKey('get_started'),
                            onTap: _navigateToLogin,
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 24, vertical: 14),
                              decoration: BoxDecoration(
                                color: data.accentColor,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        data.accentColor.withValues(alpha: 0.4),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'Get Started',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.25),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.arrow_forward_rounded,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : Padding(
                            key: const ValueKey('next'),
                            padding: const EdgeInsets.symmetric(
                                vertical: 8, horizontal: 8),
                            child: GestureDetector(
                              onTap: () => _goToPage(index + 1),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.2)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Next',
                                      style: TextStyle(
                                        color:
                                            Colors.white.withValues(alpha: 0.8),
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      color: Colors.white.withValues(alpha: 0.8),
                                      size: 18,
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
          ],
        ),
      ),
    );
  }
}

// ── Data model ────────────────────────────────────────────────────────────────

class _OnboardingData {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentColor;
  final Color bgColor;

  const _OnboardingData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.bgColor,
  });
}

// ── Animated pulsing icon ─────────────────────────────────────────────────────

class _SplashIcon extends StatefulWidget {
  final IconData icon;
  final Color accentColor;

  const _SplashIcon({required this.icon, required this.accentColor});

  @override
  State<_SplashIcon> createState() => _SplashIconState();
}

class _SplashIconState extends State<_SplashIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 3))
      ..repeat();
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
      builder: (_, _) => SizedBox(
        width: 200,
        height: 200,
        child: CustomPaint(
          painter: _RingPainter(_ctrl.value, widget.accentColor),
          child: Center(
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: widget.accentColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: widget.accentColor.withValues(alpha: 0.5),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Icon(widget.icon, color: Colors.black, size: 40),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;

  _RingPainter(this.progress, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    for (int i = 0; i < 3; i++) {
      final t = (progress + i / 3) % 1.0;
      canvas.drawCircle(
        center,
        50.0 + t * 50,
        Paint()
          ..color = color.withValues(alpha: (1.0 - t) * 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => true;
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
        borderRadius: BorderRadius.circular(2),
        child: LinearProgressIndicator(
          value: _ctrl.value,
          minHeight: 2,
          backgroundColor: Colors.white.withValues(alpha: 0.15),
          valueColor:
              AlwaysStoppedAnimation<Color>(Colors.white.withValues(alpha: 0.7)),
        ),
      ),
    );
  }
}
