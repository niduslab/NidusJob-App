// ======================================================================

// NIDUSJOB MOBILE — COMPLETE UPDATED main.dart
// After robust fix this file exists

// ======================================================================

import 'package:flutter/material.dart';

import 'dart:async';

import 'dart:math' as math;

import 'package:url_launcher/url_launcher.dart';

import 'package:flutter/scheduler.dart';

import 'package:flutter_quill/flutter_quill.dart' as quill;

import 'package:flutter_localizations/flutter_localizations.dart';

// ======================================================================

// CENTRAL COLOR THEME REGISTRY

// ======================================================================

class AppColors {
  static const Color primary = Color(0xFF2CB977);

  static const Color primaryLight = Color(0xFF20564C);

  static const Color primaryDark = Color(0xFF184840);

  static const Color primaryDarkest = Color(0xFF112823);

  static const Color background = Color(0xFFE8F7EE);

  static const Color white = Color(0xFFFFFFFF);

  static const Color textMuted = Color(0xFF6B7280);

  static const Color cardBorder = Color(0xFFD1E8DC);

  static const Color accent = Color(0xFF2CB977);

  static const Color accentLight = Color(0xFFE8F7EE);

  static const Color floatingBarBg = Color(0xFFC6F0DC);

  static const Color grey400 = Color(0xFFBDBDBD);

  static const Color black87 = Color(0xDD000000);
}

// ── Static data for AISearchSheet ───────────────────────────────────

const List<String> _kPopularSearches = [
  'UI/UX Designer',

  'Product Manager',

  'Flutter Developer',

  'Data Scientist',

  'DevOps Engineer',

  'AI Engineer',

  'Frontend Developer',

  'Marketing Lead',

  'Business Analyst',

  'iOS Developer',
];

const List<String> _kAutocompletePool = [
  'UI/UX Designer',

  'UX Researcher',

  'Product Designer',

  'Product Manager',

  'Flutter Developer',

  'Mobile Developer',

  'iOS Developer',

  'Android Developer',

  'Data Scientist',

  'Data Analyst',

  'Machine Learning Engineer',

  'AI Engineer',

  'DevOps Engineer',

  'Backend Developer',

  'Frontend Developer',

  'Full Stack Developer',

  'Web Developer',

  'Marketing Lead',

  'Content Writer',

  'Business Analyst',

  'Sales Executive',

  'QA Engineer',

  'Project Manager',

  'Python Developer',

  'React Developer',

  'Node.js Developer',

  'Cloud Engineer',

  'Cybersecurity Analyst',

  'Graphic Designer',

  'Motion Designer',
];

// ── In-memory recents store (survives hot reload, resets on app restart) ─

final List<String> _recentSearchesStore = [];

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NidusJob UI',
      theme: ThemeData(fontFamily: 'Roboto', primaryColor: AppColors.primary),

      // --- ADD THESE LINES TO FIX THE QUILL ERROR ---
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        quill
            .FlutterQuillLocalizations
            .delegate, // <--- Quill's specific delegate
      ],
      supportedLocales: const [
        Locale('en', 'US'), // Add other locales here if you support them
      ],
      // ----------------------------------------------

      home: const SplashScreen(),
    );
  }
}

// ======================================================================

// SPLASH SCREEN

// ======================================================================

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  late Animation<double> _logoScale;

  late Animation<double> _logoFade;

  late Animation<double> _textFade;

  late Animation<Offset> _textSlide;

  late Animation<double> _ringExpand;

  @override
  void initState() {
    super.initState();

    _ctrl = AnimationController(
      vsync: this,

      duration: const Duration(milliseconds: 2200),
    );

    _logoScale = Tween<double>(begin: 0.55, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.5, curve: Curves.elasticOut),
      ),
    );

    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
      ),
    );

    _textFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.45, 0.75, curve: Curves.easeOut),
      ),
    );

    _textSlide = Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _ctrl,

            curve: const Interval(0.45, 0.75, curve: Curves.easeOutCubic),
          ),
        );

    _ringExpand = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _ctrl.forward();

    // After 2.6s navigate to login

    Timer(const Duration(milliseconds: 2600), () {
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const LoginScreen(),

          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),

          transitionDuration: const Duration(milliseconds: 700),
        ),
      );
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDarkest,

      body: AnimatedBuilder(
        animation: _ctrl,

        builder: (_, __) {
          return Stack(
            children: [
              // Background radial glow

              Center(
                child: Opacity(
                  opacity: _ringExpand.value * 0.25,

                  child: Container(
                    width: 320 * _ringExpand.value,

                    height: 320 * _ringExpand.value,

                    decoration: BoxDecoration(
                      shape: BoxShape.circle,

                      gradient: RadialGradient(
                        colors: [
                          AppColors.primary.withValues(alpha: 0.6),

                          AppColors.primary.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Expanding rings
              Center(
                child: CustomPaint(
                  size: const Size(300, 300),

                  painter: _SplashRingPainter(_ringExpand.value),
                ),
              ),

              // Logo + wordmark
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    // Logo mark

                    FadeTransition(
                      opacity: _logoFade,

                      child: ScaleTransition(
                        scale: _logoScale,

                        child: Container(
                          width: 88,

                          height: 88,

                          decoration: BoxDecoration(
                            color: AppColors.primary,

                            borderRadius: BorderRadius.circular(22),

                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(
                                  alpha: 0.45,
                                ),

                                blurRadius: 40,

                                spreadRadius: 4,
                              ),
                            ],
                          ),

                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(22),

                            child: Image.asset(
                              'assets/images/Nidusjob.png',

                              fit: BoxFit.cover,

                              errorBuilder: (_, __, ___) => const Center(
                                child: Icon(
                                  Icons.work_outline,

                                  color: Colors.black,
                                  size: 42,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Wordmark
                    FadeTransition(
                      opacity: _textFade,

                      child: SlideTransition(
                        position: _textSlide,

                        child: Column(
                          children: [
                            const Text(
                              'NidusJob',

                              style: TextStyle(
                                color: Colors.white,

                                fontSize: 34,

                                fontWeight: FontWeight.w900,

                                letterSpacing: -1,
                              ),
                            ),

                            const SizedBox(height: 6),

                            Text(
                              'AI-Powered Job Hunting',

                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.55),

                                fontSize: 14,

                                fontWeight: FontWeight.w500,

                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Bottom tagline
              Positioned(
                bottom: 48,

                left: 0,

                right: 0,

                child: FadeTransition(
                  opacity: _textFade,

                  child: Text(
                    'Making careers happen',

                    textAlign: TextAlign.center,

                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.28),

                      fontSize: 13,

                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SplashRingPainter extends CustomPainter {
  final double progress;

  _SplashRingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    for (int i = 0; i < 3; i++) {
      final t = (progress - i * 0.15).clamp(0.0, 1.0);

      if (t <= 0) continue;

      canvas.drawCircle(
        center,

        40 + t * (80 + i * 28),

        Paint()
          ..color = AppColors.primary.withValues(alpha: (1.0 - t) * 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(_SplashRingPainter old) => old.progress != progress;
}

// ======================================================================

// IMPROVEMENT #6: COMPANY DATA WITH REAL LOGOS

// ======================================================================

class CompanyData {
  final String name;

  final String industry;

  final String logoUrl;

  final int jobs;

  final String size;

  final String location;

  final String website;

  final bool isSaved;

  const CompanyData({
    required this.name,

    required this.industry,

    required this.logoUrl,

    required this.jobs,

    required this.size,

    required this.location,

    required this.website,

    this.isSaved = false,
  });
}

final List<CompanyData> allCompanies = [
  CompanyData(
    name: 'Apple',

    industry: 'Technology',

    logoUrl: 'https://logo.clearbit.com/apple.com',

    jobs: 24,

    size: '100,000+',

    location: 'Cupertino, US',

    website: 'https://apple.com',
  ),

  CompanyData(
    name: 'Google',

    industry: 'Technology',

    logoUrl: 'https://logo.clearbit.com/google.com',

    jobs: 42,

    size: '100,000+',

    location: 'Mountain View, US',

    website: 'https://google.com',
  ),

  CompanyData(
    name: 'Meta',

    industry: 'Social Media',

    logoUrl: 'https://logo.clearbit.com/meta.com',

    jobs: 18,

    size: '50,000+',

    location: 'Menlo Park, US',

    website: 'https://meta.com',
  ),

  CompanyData(
    name: 'Stripe',

    industry: 'Fintech',

    logoUrl: 'https://logo.clearbit.com/stripe.com',

    jobs: 12,

    size: '5,000+',

    location: 'San Francisco, US',

    website: 'https://stripe.com',
  ),

  CompanyData(
    name: 'Notion',

    industry: 'Productivity',

    logoUrl: 'https://logo.clearbit.com/notion.so',

    jobs: 8,

    size: '500+',

    location: 'San Francisco, US',

    website: 'https://notion.so',
  ),

  CompanyData(
    name: 'Vercel',

    industry: 'Cloud Infrastructure',

    logoUrl: 'https://logo.clearbit.com/vercel.com',

    jobs: 15,

    size: '200+',

    location: 'Remote',

    website: 'https://vercel.com',
  ),

  CompanyData(
    name: 'Figma',

    industry: 'Design Tools',

    logoUrl: 'https://logo.clearbit.com/figma.com',

    jobs: 9,

    size: '1,000+',

    location: 'San Francisco, US',

    website: 'https://figma.com',
  ),

  CompanyData(
    name: 'Linear',

    industry: 'Project Management',

    logoUrl: 'https://logo.clearbit.com/linear.app',

    jobs: 5,

    size: '100+',

    location: 'Remote',

    website: 'https://linear.app',
  ),
];

// ======================================================================

// GOOEY CAROUSEL WIDGET

// ======================================================================

class GooeyCarousel extends StatefulWidget {
  final List<Widget> children;

  final VoidCallback? onSwipeEnd;

  final int? externalPage; // for auto-advance control

  const GooeyCarousel({
    super.key,

    required this.children,

    this.onSwipeEnd,

    this.externalPage,
  });

  @override
  GooeyCarouselState createState() => GooeyCarouselState();
}

class GooeyCarouselState extends State<GooeyCarousel>
    with SingleTickerProviderStateMixin {
  int _index = 0;

  int? _dragIndex;

  Offset _dragOffset = Offset.zero;

  double _dragDirection = 0;

  bool _dragCompleted = false;

  final GooeyEdge _edge = GooeyEdge(count: 25);

  late Ticker _ticker;

  final GlobalKey _key = GlobalKey();

  @override
  void initState() {
    _ticker = createTicker(_tick)..start();

    super.initState();
  }

  @override
  void didUpdateWidget(GooeyCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.externalPage != null &&
        widget.externalPage != oldWidget.externalPage &&
        widget.externalPage! != _index) {
      _animateToPage(widget.externalPage!);
    }
  }

  void _animateToPage(int targetPage) {
    if (targetPage < 0 || targetPage >= widget.children.length) return;

    if (targetPage >= widget.children.length) {
      widget.onSwipeEnd?.call();

      return;
    }

    setState(() {
      _dragIndex = targetPage;

      _dragDirection = targetPage > _index ? 1.0 : -1.0;

      _edge.side = _dragDirection == 1.0 ? Side.left : Side.right;
    });

    _edge.farEdgeTension = 0.01;

    _edge.edgeTension = 0.0;

    _edge.applyTouchOffset();

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          _index = targetPage;

          _dragIndex = null;

          _dragDirection = 0;

          _dragCompleted = false;
        });

        _edge.reset();

        _edge.farEdgeTension = 0.0;

        _edge.edgeTension = 0.01;
      }
    });
  }

  @override
  void dispose() {
    _ticker.dispose();

    super.dispose();
  }

  void _tick(Duration duration) {
    _edge.tick(duration);

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: _key,

      onPanDown: (details) => _handlePanDown(details, _getSize()),

      onPanUpdate: (details) => _handlePanUpdate(details, _getSize()),

      onPanEnd: (details) => _handlePanEnd(details, _getSize()),

      child: Stack(
        children: <Widget>[
          widget.children[_index],

          _dragIndex == null
              ? const SizedBox()
              : ClipPath(
                  clipBehavior: Clip.hardEdge,

                  clipper: GooeyEdgeClipper(_edge, margin: 10.0),

                  child: widget.children[_dragIndex!],
                ),
        ],
      ),
    );
  }

  Size _getSize() {
    final RenderBox? box =
        _key.currentContext?.findRenderObject() as RenderBox?;

    return box?.size ?? Size.zero;
  }

  void _handlePanDown(DragDownDetails details, Size size) {
    if (_dragIndex != null && _dragCompleted) {
      _index = _dragIndex!;
    }

    _dragIndex = null;

    _dragOffset = details.localPosition;

    _dragCompleted = false;

    _dragDirection = 0;

    _edge.farEdgeTension = 0.0;

    _edge.edgeTension = 0.01;

    _edge.reset();
  }

  void _handlePanUpdate(DragUpdateDetails details, Size size) {
    double physicalDx = details.localPosition.dx - _dragOffset.dx;

    double dragAmplifier = 3.5;

    double virtualDx = physicalDx * dragAmplifier;

    if (!_isSwipeActive(virtualDx)) return;

    if (_isSwipeComplete(virtualDx, size.width)) return;

    if (_dragDirection == -1) {
      virtualDx = size.width + virtualDx;
    }

    _edge.applyTouchOffset(Offset(virtualDx, details.localPosition.dy), size);
  }

  bool _isSwipeActive(double dx) {
    if (_dragDirection == 0.0 && dx.abs() > 20.0) {
      _dragDirection = dx.sign;

      int nextIndex = _index - _dragDirection.toInt();

      if (nextIndex < 0) {
        _dragDirection = 0.0;

        return false;
      }

      if (nextIndex >= widget.children.length) {
        _dragDirection = 0.0;

        widget.onSwipeEnd?.call();

        return false;
      }

      _edge.side = _dragDirection == 1.0 ? Side.left : Side.right;

      setState(() {
        _dragIndex = nextIndex;
      });
    }

    return _dragDirection != 0.0;
  }

  bool _isSwipeComplete(double dx, double width) {
    if (_dragDirection == 0.0) return false;

    if (_dragCompleted) return true;

    double availW = _dragOffset.dx;

    if (_dragDirection == 1) availW = width - availW;

    double ratio = dx * _dragDirection / availW;

    if (ratio > 0.8 && availW / width > 0.5) {
      _dragCompleted = true;

      _edge.farEdgeTension = 0.01;

      _edge.edgeTension = 0.0;

      _edge.applyTouchOffset();
    }

    return _dragCompleted;
  }

  void _handlePanEnd(DragEndDetails details, Size size) {
    _edge.applyTouchOffset();
  }
}

// ======================================================================

// IMPROVEMENT #5: ONBOARDING SCREEN — AUTO-SLIDE + FIXED GET STARTED

// ======================================================================

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _currentPage = 0;

  Timer? _idleTimer;

  Timer? _autoSwipeTimer;

  // How long with no touch before auto-swipe kicks in

  static const _idleThreshold = Duration(seconds: 4);

  // How fast it auto-advances once idle

  static const _autoSwipeInterval = Duration(seconds: 3);

  bool _autoSwiping = false;

  final List<OnboardingData> _pages = const [
    OnboardingData(
      icon: Icons.smart_toy_outlined,

      title: 'AI-Powered\nJob Matching',

      subtitle: 'Get matched with verified jobs that fit your real skills and career goals.',

      accentColor: AppColors.primary,

      bgColor: AppColors.primaryDarkest,
    ),

    OnboardingData(
      icon: Icons.auto_awesome,

      title: 'Instant AI\nProfile Setup',

      subtitle: 'Turn your basic info into a polished professional profile in seconds.',

      accentColor: Color(0xFFFFB84D),

      bgColor: AppColors.primaryDark,
    ),

    OnboardingData(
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

    // Start waiting for idle immediately

    _resetIdleTimer();
  }

  /// Called on every user touch anywhere on the screen

  void _onUserInteraction() {
    // Stop any auto-swipe in progress

    _autoSwipeTimer?.cancel();

    _autoSwiping = false;

    // Restart the idle countdown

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
        setState(() => _currentPage++);
      } else {
        timer.cancel();

        _autoSwiping = false;

        // Auto-navigate on last page after a beat

        Future.delayed(const Duration(milliseconds: 800), _navigateToHome);
      }
    });
  }

  @override
  void dispose() {
    _idleTimer?.cancel();

    _autoSwipeTimer?.cancel();

    super.dispose();
  }

  void _navigateToHome() {
    _idleTimer?.cancel();

    _autoSwipeTimer?.cancel();

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const InterviewScreen(),

        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),

        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }

  void _goToPage(int page) {
    _onUserInteraction();

    setState(() => _currentPage = page);
  }

  @override
  Widget build(BuildContext context) {
    // Wrap entire screen in a Listener to catch all pointer events

    return Listener(
      behavior: HitTestBehavior.translucent,

      onPointerDown: (_) => _onUserInteraction(),

      onPointerMove: (_) => _onUserInteraction(),

      child: Scaffold(
        backgroundColor: AppColors.primaryDarkest,

        body: Stack(
          children: [
            GooeyCarousel(
              onSwipeEnd: _navigateToHome,

              externalPage: _currentPage,

              children: List.generate(
                _pages.length,

                (index) => _buildPageContent(_pages[index], index),
              ),
            ),

            // Subtle idle indicator bar at top when auto-swipe is active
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

  Widget _buildPageContent(OnboardingData data, int index) {
    return Container(
      color: data.bgColor, // <-- RESTORED: This makes the swipe animation work
      width: double.infinity,
      height: double.infinity,
      child: SafeArea(
        child: Column(
          children: [
            // TOP BAR
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      // YOUR FIX: Logo with no background separation
                      Image.asset(
                        'assets/images/logomini.png',
                        width: 32,
                        height: 32,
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
                    onTap: _navigateToHome,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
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

            // TEXT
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

            // BOTTOM NAV
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Dot indicators
                  Row(
                    children: List.generate(_pages.length, (i) {
                      final isActive = i == index;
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
                                ? data.accentColor
                                : Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      );
                    }),
                  ),

                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: index == _pages.length - 1
                        ? GestureDetector(
                            onTap: _navigateToHome,
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              key: const ValueKey('button'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: data.accentColor,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: data.accentColor.withValues(
                                      alpha: 0.4,
                                    ),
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
                                      color: Colors.white.withValues(
                                        alpha: 0.25,
                                      ),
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
                              vertical: 8,
                              horizontal: 8,
                            ),
                            child: GestureDetector(
                              onTap: () => _goToPage(index + 1),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.2),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Next',
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.8,
                                        ),
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Icon(
                                      Icons.arrow_forward_rounded,
                                      color: Colors.white.withValues(
                                        alpha: 0.8,
                                      ),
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

// ======================================================================

// Splash Icon

// ======================================================================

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
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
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

      builder: (_, __) => SizedBox(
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

class OnboardingData {
  final IconData icon;

  final String title;

  final String subtitle;

  final Color accentColor;

  final Color bgColor;

  const OnboardingData({
    required this.icon,

    required this.title,

    required this.subtitle,

    required this.accentColor,

    required this.bgColor,
  });
}

// Thin progress bar shown at top during auto-swipe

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

      builder: (_, __) => ClipRRect(
        borderRadius: BorderRadius.circular(2),

        child: LinearProgressIndicator(
          value: _ctrl.value,

          minHeight: 2,

          backgroundColor: Colors.white.withValues(alpha: 0.15),

          valueColor: AlwaysStoppedAnimation<Color>(
            Colors.white.withValues(alpha: 0.7),
          ),
        ),
      ),
    );
  }
}

// ======================================================================

// FLOATING BOTTOM NAVIGATION BAR

// ======================================================================

class FloatingNavBar extends StatefulWidget {
  final int currentIndex;

  const FloatingNavBar({super.key, this.currentIndex = 1});

  @override
  State<FloatingNavBar> createState() => _FloatingNavBarState();
}

class _FloatingNavBarState extends State<FloatingNavBar> {
  int _selectedIndex = 0;

  final List<Map<String, dynamic>> _navItems = [
    {'icon': Icons.home_outlined, 'label': 'Home'},

    {'icon': Icons.chat_bubble_outline, 'label': 'Chat'},

    {'icon': Icons.person_outline, 'label': 'Profile'},

    {'icon': Icons.settings_outlined, 'label': 'Settings'},
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 40, right: 40, bottom: 24),

      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),

      decoration: BoxDecoration(
        color: Colors.black87,

        borderRadius: BorderRadius.circular(40),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),

            blurRadius: 20,

            spreadRadius: 2,

            offset: const Offset(0, 8),
          ),
        ],
      ),

      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,

        children: List.generate(_navItems.length, (index) {
          final isSelected = widget.currentIndex != -1
              ? widget.currentIndex == index
              : _selectedIndex == index;

          return GestureDetector(
            onTap: () {
              setState(() => _selectedIndex = index);

              // Navigation logic

              if (index == 0) {
                // Home - navigate back to main screen

                Navigator.popUntil(context, (route) => route.isFirst);
              } else if (index == 1) {
                // Chat - navigate to chat screen

                Navigator.push(
                  context,

                  MaterialPageRoute(builder: (context) => const ChatScreen()),
                ).then((_) {
                  // Reset to home state when coming back from chat

                  setState(() => _selectedIndex = 0);
                });
              } else if (index == 2) {
                // Profile - navigate to profile screen

                Navigator.push(
                  context,

                  MaterialPageRoute(
                    builder: (context) => const ProfileScreen(),
                  ),
                ).then((_) {
                  // Reset to home state when coming back from profile

                  setState(() => _selectedIndex = 0);
                });
              } else if (index == 3) {
                // Settings - navigate to settings screen

                Navigator.push(
                  context,

                  MaterialPageRoute(
                    builder: (context) => const SettingsScreen(),
                  ),
                ).then((_) {
                  // Reset to home state when coming back from settings

                  setState(() => _selectedIndex = 0);
                });
              }
            },

            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),

              curve: Curves.easeOutCubic,

              padding: EdgeInsets.symmetric(
                horizontal: isSelected ? 16.0 : 12.0,
                vertical: 10.0,
              ),

              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : Colors.transparent,

                borderRadius: BorderRadius.circular(40),
              ),

              child: Row(
                mainAxisSize: MainAxisSize.min,

                children: [
                  Icon(
                    _navItems[index]['icon'],

                    color: isSelected ? Colors.white : Colors.white70,

                    size: 24,
                  ),

                  AnimatedSize(
                    duration: const Duration(milliseconds: 350),

                    curve: Curves.easeOutCubic,

                    child: SizedBox(
                      width: isSelected ? null : 0,

                      child: Padding(
                        padding: const EdgeInsets.only(left: 8.0),

                        child: Text(
                          _navItems[index]['label'],

                          style: const TextStyle(
                            color: Colors.white,

                            fontSize: 14,

                            fontWeight: FontWeight.w600,
                          ),

                          maxLines: 1,

                          overflow: TextOverflow.clip,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ======================================================================

// IMPROVEMENT #7: CHAT SCREEN

// ======================================================================

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<Map<String, dynamic>> _conversations = [
    {
      'name': 'Apple Recruiting',

      'avatar': 'https://logo.clearbit.com/apple.com',

      'lastMsg': 'We reviewed your application...',

      'time': '2m ago',

      'unread': 2,

      'isOnline': true,
    },

    {
      'name': 'Google HR',

      'avatar': 'https://logo.clearbit.com/google.com',

      'lastMsg': 'Thanks for applying! Next steps...',

      'time': '1h ago',

      'unread': 0,

      'isOnline': true,
    },

    {
      'name': 'Meta Careers',

      'avatar': 'https://logo.clearbit.com/meta.com',

      'lastMsg': 'Your interview is scheduled for...',

      'time': '3h ago',

      'unread': 1,

      'isOnline': false,
    },

    {
      'name': 'NidusJob AI',

      'avatar': null,

      'lastMsg': 'I found 5 new jobs matching your profile!',

      'time': 'Yesterday',

      'unread': 0,

      'isOnline': true,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      extendBody: true,

      bottomNavigationBar: const SafeArea(
        child: FloatingNavBar(currentIndex: 1),
      ),

      appBar: AppBar(
        backgroundColor: Colors.white,

        elevation: 0,

        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),

          onPressed: () => Navigator.pop(context),
        ),

        title: const Text(
          'Messages',

          style: TextStyle(
            color: Colors.black87,

            fontSize: 20,

            fontWeight: FontWeight.bold,
          ),
        ),

        actions: const [
          NotificationIconAction(hasBadge: true),

          SizedBox(width: 8),
        ],
      ),

      body: Column(
        children: [
          // Search bar

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),

            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),

              decoration: BoxDecoration(
                color: Colors.grey.shade100,

                borderRadius: BorderRadius.circular(12),
              ),

              child: Row(
                children: [
                  Icon(Icons.search, color: Colors.grey.shade500, size: 22),

                  const SizedBox(width: 10),

                  Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Search messages...',

                        hintStyle: TextStyle(color: AppColors.grey400),

                        border: InputBorder.none,

                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Coming Soon Banner
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),

            padding: const EdgeInsets.all(16),

            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryDark, AppColors.primary],

                begin: Alignment.topLeft,

                end: Alignment.bottomRight,
              ),

              borderRadius: BorderRadius.circular(12),
            ),

            child: Row(
              children: [
                Container(
                  width: 40,

                  height: 40,

                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),

                    borderRadius: BorderRadius.circular(12),
                  ),

                  child: const Icon(
                    Icons.auto_awesome,

                    color: Colors.white,
                    size: 20,
                  ),
                ),

                const SizedBox(width: 12),

                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        'Full Chat — Coming Soon',

                        style: TextStyle(
                          color: Colors.white,

                          fontWeight: FontWeight.bold,

                          fontSize: 14,
                        ),
                      ),

                      SizedBox(height: 2),

                      Text(
                        'AI-powered messaging with employers',

                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),

                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),

                    borderRadius: BorderRadius.circular(8),
                  ),

                  child: const Text(
                    'Soon',

                    style: TextStyle(
                      color: Colors.white,

                      fontSize: 11,

                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // Conversation List
          Expanded(
            child: ListView.builder(
              itemCount: _conversations.length,

              itemBuilder: (context, index) {
                final convo = _conversations[index];

                return _ConversationTile(convo: convo);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  final Map<String, dynamic> convo;

  const _ConversationTile({required this.convo});

  @override
  Widget build(BuildContext context) {
    final hasUnread = (convo['unread'] as int) > 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),

      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 54,

                height: 54,

                decoration: BoxDecoration(
                  shape: BoxShape.circle,

                  color: convo['avatar'] == null
                      ? AppColors.primaryDark
                      : Colors.grey.shade100,
                ),

                child: convo['avatar'] != null
                    ? ClipOval(
                        child: Image.network(
                          convo['avatar'],

                          fit: BoxFit.cover,

                          errorBuilder: (_, __, ___) => Center(
                            child: Text(
                              (convo['name'] as String)[0],

                              style: const TextStyle(
                                color: Colors.white,

                                fontWeight: FontWeight.bold,

                                fontSize: 20,
                              ),
                            ),
                          ),
                        ),
                      )
                    : Center(
                        child: const Icon(
                          Icons.auto_awesome,

                          color: AppColors.primary,
                          size: 24,
                        ),
                      ),
              ),

              if (convo['isOnline'] == true)
                Positioned(
                  bottom: 2,

                  right: 2,

                  child: Container(
                    width: 12,

                    height: 12,

                    decoration: BoxDecoration(
                      color: AppColors.primary,

                      shape: BoxShape.circle,

                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,

                  children: [
                    Text(
                      convo['name'],

                      style: TextStyle(
                        fontSize: 15,

                        fontWeight: hasUnread
                            ? FontWeight.bold
                            : FontWeight.w600,

                        color: Colors.black87,
                      ),
                    ),

                    Text(
                      convo['time'],

                      style: TextStyle(
                        fontSize: 12,

                        color: hasUnread
                            ? AppColors.primary
                            : Colors.grey.shade400,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 4),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,

                  children: [
                    Expanded(
                      child: Text(
                        convo['lastMsg'],

                        style: TextStyle(
                          fontSize: 13,

                          color: hasUnread
                              ? Colors.black87
                              : Colors.grey.shade500,

                          fontWeight: hasUnread
                              ? FontWeight.w500
                              : FontWeight.normal,
                        ),

                        maxLines: 1,

                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                    if (hasUnread)
                      Container(
                        width: 20,

                        height: 20,

                        margin: const EdgeInsets.only(left: 8),

                        decoration: const BoxDecoration(
                          color: AppColors.primary,

                          shape: BoxShape.circle,
                        ),

                        child: Center(
                          child: Text(
                            '${convo['unread']}',

                            style: const TextStyle(
                              color: Colors.white,

                              fontSize: 11,

                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================================

// HOME / INTERVIEW SCREEN

// ======================================================================

class InterviewScreen extends StatefulWidget {
  const InterviewScreen({super.key});

  @override
  State<InterviewScreen> createState() => _InterviewScreenState();
}

class _InterviewScreenState extends State<InterviewScreen> {
  final double _profileProgress = 0.65;
  final GlobalKey<SpinnerOrbitState> _orbitKey = GlobalKey<SpinnerOrbitState>();
  final ScrollController _scrollCtrl = ScrollController();

  static const List<String> _categories = [
    'AI Engineer',
    'Product Designer',
    'UI/UX Designer',
    'Sales Executive',
    'Web Developer',
    'Designer',
    'Project Manager',
    'Marketing Intern',
    'Python Developer',
    'Data Scientist',
    'DevOps Engineer',
    'Mobile Developer',
    'QA Engineer',
    'Content Writer',
    'Business Analyst',
  ];

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScrollDeselect);
  }

  @override
  void dispose() {
    _scrollCtrl.removeListener(_onScrollDeselect);
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScrollDeselect() {
    _orbitKey.currentState?.resumeSpinFromOutside();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      extendBody: true,
      bottomNavigationBar: const SafeArea(
        child: FloatingNavBar(currentIndex: -1),
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => _orbitKey.currentState?.resumeSpinFromOutside(),
        child: SingleChildScrollView(
          controller: _scrollCtrl,
          child: Stack(
            children: [
              Container(
                width: double.infinity,
                height: 580,
                decoration: const BoxDecoration(color: AppColors.primaryDark),
              ),
              Positioned(
                top: -50,
                right: -100,
                child: Container(
                  width: 400,
                  height: 400,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primaryLight,
                  ),
                ),
              ),
              Positioned(
                right: -220,
                child: SpinnerOrbit(
                  key: _orbitKey,
                  size: 250,
                  categories: _categories,
                  onCategorySelected: (cat) =>
                      _onCategorySelected(context, cat),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24.0,
                        vertical: 16.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    RichText(
                                      text: const TextSpan(
                                        children: [
                                          TextSpan(
                                            text: 'Hi, ',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 18,
                                            ),
                                          ),
                                          TextSpan(
                                            text: 'Rahim',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Find your dream job',
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.2,
                                        ),
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () =>
                                    _showProfileCompletionSheet(context),
                                child: ProfileRingMenu(
                                  progress: _profileProgress,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          const Padding(
                            padding: EdgeInsets.only(right: 110.0),
                            child: Text(
                              'Job Hunting?\nLet AI\nHandle it.',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                height: 1.15,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          const SizedBox(height: 110),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(36),
                        topRight: Radius.circular(36),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 32, 24, 40),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RotatingSearchBar(
                            onTap: () => _showAISearchSheet(context),
                          ),
                          const SizedBox(height: 32),

                          // My Activity — 2x2 card grid
                          const StatsRow(),
                          const SizedBox(height: 32),

                          _buildSectionHeader(context, 'Recommended Jobs'),
                          const SizedBox(height: 16),
                          _buildHorizontalList(),
                          const SizedBox(height: 32),

                          const AIResumeBanner(),
                          const SizedBox(height: 32),

                          const QuickActionsSection(),
                          const SizedBox(height: 32),

                          // Companies Hiring Now
                          const VerifiedCompaniesSection(),
                          const SizedBox(height: 32),

                          const TestimonialsCarousel(),
                          const SizedBox(height: 32),

                          const NidusJobMobileSnakeTimeline(),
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
    );
  }

  void _onCategorySelected(BuildContext context, String category) {
    _showAISearchSheet(
      context,
      prefill: category,
      preselectedCategory: category,
    );
  }

  void _showProfileCompletionSheet(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ProfileScreen()),
    );
  }

  void _showAISearchSheet(
    BuildContext context, {
    String? prefill,
    String? preselectedCategory,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AISearchSheet(
        prefill: prefill,
        preselectedCategory: preselectedCategory,
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ),
        GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => SeeAllJobsScreen(title: title),
            ),
          ),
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
    );
  }

  Widget _buildHorizontalList() {
    return SizedBox(
      height: 185,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        children: [
          JobCard(
            company: 'Apple',
            location: 'Jakarta',
            role: 'Product Designer',
            timePosted: 'Fulltime · 1 day ago',
            isSaved: false,
            logoUrl: 'https://logo.clearbit.com/apple.com',
            matchPercent: 92,
          ),
          JobCard(
            company: 'Meta',
            location: 'Remote',
            role: 'Research Assistant',
            timePosted: 'Contract · 2 days ago',
            isSaved: true,
            logoUrl: 'https://logo.clearbit.com/meta.com',
            matchPercent: 85,
          ),
          JobCard(
            company: 'Google',
            location: 'San Francisco',
            role: 'UX Engineer',
            timePosted: 'Fulltime · 3 days ago',
            isSaved: false,
            logoUrl: 'https://logo.clearbit.com/google.com',
            matchPercent: 78,
          ),
        ],
      ),
    );
  }
}

// ======================================================================

// IMPROVEMENT #8: STATS ROW

// ======================================================================

// ======================================================================

// MY ACTIVITY — 2x2 GRID (reference card style, no glassmorphism)

// ======================================================================

class StatsRow extends StatelessWidget {
  const StatsRow({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        const Text(
          'My Activity',

          style: TextStyle(
            fontSize: 20,

            fontWeight: FontWeight.bold,

            color: Colors.black87,
          ),
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            _StatCard2(label: 'Total Application', value: '12', trend: '+2.4%'),

            const SizedBox(width: 10),

            _StatCard2(label: 'Interviews', value: '3', trend: '+1.20%'),
          ],
        ),

        const SizedBox(height: 10),

        Row(
          children: [
            _StatCard2(label: 'Profile Views', value: '48', trend: '+3.46%'),

            const SizedBox(width: 10),

            _StatCard2(
              label: 'Rejected',
              value: '2',
              trend: '-0.5%',
              trendDown: true,
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard2 extends StatelessWidget {
  final String label;

  final String value;

  final String trend;

  final bool trendDown;

  const _StatCard2({
    required this.label,

    required this.value,

    required this.trend,

    this.trendDown = false,
  });

  @override
  Widget build(BuildContext context) {
    final trendColor = trendDown
        ? const Color(0xFFEF4444)
        : const Color(0xFF22C55E);

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.circular(12),

          border: Border.all(color: Colors.grey.shade200, width: 1.2),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          mainAxisSize: MainAxisSize.min,

          children: [
            // Number + trend on same row

            Row(
              crossAxisAlignment: CrossAxisAlignment.center,

              children: [
                Text(
                  value,

                  style: const TextStyle(
                    fontSize: 24,

                    fontWeight: FontWeight.w800,

                    color: Colors.black87,

                    height: 1.0,

                    letterSpacing: -0.5,
                  ),
                ),

                const Spacer(),

                Row(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    Icon(
                      trendDown
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_upward_rounded,

                      size: 11,

                      color: trendColor,
                    ),

                    const SizedBox(width: 2),

                    Text(
                      trend,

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

            // Label bottom
            Text(
              label,

              style: TextStyle(
                fontSize: 13,

                color: Colors.grey.shade500,

                fontWeight: FontWeight.w500,
              ),

              maxLines: 1,

              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================================

// LOGIN SCREEN

// ======================================================================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isPasswordVisible = false;
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();

  @override
  void dispose() {
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  void _handleLogin() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const OnboardingScreen(),

        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),

        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Center(
                child: SizedBox(
                  height: 80,

                  width: 250,

                  child: Image.asset(
                    'assets/images/Nidusjob.png',

                    fit: BoxFit.cover,

                    errorBuilder: (_, __, ___) => const Center(
                      child: Text(
                        'NidusJob',

                        style: TextStyle(
                          fontSize: 28,

                          fontWeight: FontWeight.w900,

                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 80),

              const Text(
                'Welcome Back',

                style: TextStyle(
                  fontSize: 32,

                  fontWeight: FontWeight.w900,

                  color: AppColors.primaryDark,

                  letterSpacing: -0.5,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                'Sign in to let AI find your dream job.',

                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey.shade600,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 48),

              const Text(
                'Email Address',

                style: TextStyle(
                  fontSize: 14,

                  fontWeight: FontWeight.w700,

                  color: Colors.black87,
                ),
              ),

              const SizedBox(height: 8),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),

                decoration: BoxDecoration(
                  color: Colors.grey.shade50,

                  borderRadius: BorderRadius.circular(12),

                  border: Border.all(
                    color: _emailFocusNode.hasFocus
                        ? AppColors.primary
                        : Colors.grey.shade200,
                    width: _emailFocusNode.hasFocus ? 2.0 : 1.5,
                  ),
                  boxShadow: _emailFocusNode.hasFocus
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.2),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),

                child: Row(
                  children: [
                    Icon(
                      Icons.email_outlined,

                      color: _emailFocusNode.hasFocus
                          ? AppColors.primary
                          : Colors.grey.shade500,
                      size: 22,
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: TextField(
                        keyboardType: TextInputType.emailAddress,
                        focusNode: _emailFocusNode,

                        decoration: InputDecoration(
                          hintText: 'alex@example.com',

                          hintStyle: TextStyle(color: AppColors.grey400),

                          border: InputBorder.none,

                          contentPadding: EdgeInsets.symmetric(vertical: 16),
                        ),

                        style: TextStyle(
                          fontSize: 16,
                          color: AppColors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'Password',

                style: TextStyle(
                  fontSize: 14,

                  fontWeight: FontWeight.w700,

                  color: Colors.black87,
                ),
              ),

              const SizedBox(height: 8),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),

                decoration: BoxDecoration(
                  color: Colors.grey.shade50,

                  borderRadius: BorderRadius.circular(12),

                  border: Border.all(
                    color: _passwordFocusNode.hasFocus
                        ? AppColors.primary
                        : Colors.grey.shade200,
                    width: _passwordFocusNode.hasFocus ? 2.0 : 1.5,
                  ),
                  boxShadow: _passwordFocusNode.hasFocus
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.2),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),

                child: Row(
                  children: [
                    Icon(
                      Icons.lock_outline,

                      color: _passwordFocusNode.hasFocus
                          ? AppColors.primary
                          : Colors.grey.shade500,
                      size: 22,
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: TextField(
                        obscureText: !_isPasswordVisible,
                        focusNode: _passwordFocusNode,

                        decoration: InputDecoration(
                          hintText: '••••••••',

                          hintStyle: TextStyle(color: AppColors.grey400),

                          border: InputBorder.none,

                          contentPadding: EdgeInsets.symmetric(vertical: 16),
                        ),

                        style: TextStyle(
                          fontSize: 16,
                          color: AppColors.black87,
                        ),
                      ),
                    ),

                    GestureDetector(
                      onTap: () => setState(
                        () => _isPasswordVisible = !_isPasswordVisible,
                      ),

                      child: Icon(
                        _isPasswordVisible
                            ? Icons.visibility_off
                            : Icons.visibility,

                        color: Colors.grey.shade500,

                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              Align(
                alignment: Alignment.centerRight,

                child: GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      PageRouteBuilder(
                        pageBuilder: (_, __, ___) => ForgotPasswordScreen(),
                        transitionsBuilder: (_, anim, __, child) =>
                            FadeTransition(opacity: anim, child: child),
                        transitionDuration: const Duration(milliseconds: 600),
                      ),
                    );
                  },
                  child: Text(
                    'Forgot Password?',

                    style: TextStyle(
                      fontSize: 14,

                      fontWeight: FontWeight.w600,

                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 40),

              GestureDetector(
                onTap: _handleLogin,

                child: Container(
                  width: double.infinity,

                  height: 56,

                  decoration: BoxDecoration(
                    color: AppColors.primaryDark,

                    borderRadius: BorderRadius.circular(12),
                  ),

                  child: const Center(
                    child: Text(
                      'Sign In',

                      style: TextStyle(
                        color: Colors.white,

                        fontSize: 16,

                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,

                    MaterialPageRoute(builder: (_) => const SignUpScreen()),
                  );
                },

                child: Container(
                  width: double.infinity,

                  height: 56,

                  decoration: BoxDecoration(
                    color: Colors.white,

                    borderRadius: BorderRadius.circular(12),

                    border: Border.all(
                      color: AppColors.primaryDark,
                      width: 1.5,
                    ),
                  ),

                  child: const Center(
                    child: Text(
                      'Create An Account',

                      style: TextStyle(
                        color: AppColors.primaryDark,

                        fontSize: 16,

                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(child: Divider(color: Colors.grey.shade300)),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),

                    child: Text(
                      'Or continue with',

                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 13,
                      ),
                    ),
                  ),

                  Expanded(child: Divider(color: Colors.grey.shade300)),
                ],
              ),

              const SizedBox(height: 24),

              // Social buttons
              Row(
                children: [
                  Expanded(
                    child: _buildSocialButton(
                      label: 'Google',

                      icon: Icons.g_mobiledata,

                      iconSize: 32,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: _buildSocialButton(
                      label: 'LinkedIn',

                      icon: Icons.business_center_outlined,

                      iconSize: 20,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 48),

              Container(
                width: double.infinity,

                padding: const EdgeInsets.all(20),

                decoration: BoxDecoration(
                  color: AppColors.background,

                  borderRadius: BorderRadius.circular(12),

                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                ),

                child: Column(
                  children: [
                    const Text(
                      'Hiring?',

                      style: TextStyle(
                        fontSize: 16,

                        fontWeight: FontWeight.bold,

                        color: AppColors.primaryDark,
                      ),
                    ),

                    const SizedBox(height: 8),

                    RichText(
                      text: TextSpan(
                        text: 'Visit Our website ',

                        style: const TextStyle(
                          color: Colors.black87,
                          fontSize: 14,
                        ),

                        children: [
                          WidgetSpan(
                            child: GestureDetector(
                              onTap: () async {
                                final Uri url = Uri.parse(
                                  'https://nidusjob.com/employer-signup',
                                );

                                if (!await launchUrl(url)) {
                                  throw Exception('Could not launch $url');
                                }
                              },

                              child: const Text(
                                'NidusJob.',

                                style: TextStyle(
                                  color: AppColors.primaryDark,

                                  fontWeight: FontWeight.bold,

                                  fontSize: 14,

                                  decoration: TextDecoration.underline,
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSocialButton({
    required String label,

    required IconData icon,

    double iconSize = 24,
  }) {
    return Container(
      height: 52,

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: Colors.grey.shade300, width: 1.5),
      ),

      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,

        children: [
          Icon(icon, size: iconSize, color: Colors.black87),

          const SizedBox(width: 8),

          Text(
            label,

            style: const TextStyle(
              color: Colors.black87,

              fontSize: 15,

              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================================

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  final FocusNode _emailFocusNode = FocusNode();

  @override
  void dispose() {
    _emailCtrl.dispose();
    _emailFocusNode.dispose();
    super.dispose();
  }

  void _handleResetPassword() {
    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => OTPVerificationScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back Button
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.arrow_back,
                    color: Colors.black87,
                    size: 20,
                  ),
                ),
              ),

              const SizedBox(height: 40),

              Center(
                child: SizedBox(
                  height: 80,
                  width: 250,
                  child: Image.asset(
                    'assets/images/Nidusjob.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Center(
                      child: Text(
                        'NidusJob',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 60),

              const Text(
                'Forgot Your Password?',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Colors.black87,
                  letterSpacing: -0.5,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                'Please enter your email. We will send an OTP code in the next step to reset your password.',
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey.shade600,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 48),

              const Text(
                'Email Address',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),

              const SizedBox(height: 8),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _emailFocusNode.hasFocus
                        ? AppColors.primary
                        : Colors.grey.shade200,
                    width: _emailFocusNode.hasFocus ? 2.0 : 1.5,
                  ),
                  boxShadow: _emailFocusNode.hasFocus
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.2),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.email_outlined,
                      color: _emailFocusNode.hasFocus
                          ? AppColors.primary
                          : Colors.grey.shade500,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        focusNode: _emailFocusNode,
                        decoration: InputDecoration(
                          hintText: 'alex@example.com',
                          hintStyle: TextStyle(color: AppColors.grey400),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 16),
                        ),
                        style: TextStyle(
                          fontSize: 16,
                          color: AppColors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              GestureDetector(
                onTap: _handleResetPassword,
                child: Container(
                  width: double.infinity,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.primaryDark,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Text(
                      'Reset Password',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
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
}

// ======================================================================

class OTPVerificationScreen extends StatefulWidget {
  const OTPVerificationScreen({super.key});

  @override
  State<OTPVerificationScreen> createState() => _OTPVerificationScreenState();
}

class _OTPVerificationScreenState extends State<OTPVerificationScreen> {
  final List<TextEditingController> _otpControllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  Timer? _timer;
  int _remainingSeconds = 120; // 2 minutes

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    for (var controller in _otpControllers) {
      controller.dispose();
    }
    for (var focusNode in _focusNodes) {
      focusNode.dispose();
    }
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() {
          _remainingSeconds--;
        });
      } else {
        timer.cancel();
      }
    });
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  void _handleOTPInput(String value, int index) {
    if (value.length == 1 && index < 5) {
      _focusNodes[index + 1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
  }

  void _handleResendOTP() {
    setState(() {
      _remainingSeconds = 120;
    });
    _startTimer();
    // Clear OTP fields
    for (var controller in _otpControllers) {
      controller.clear();
    }
    _focusNodes[0].requestFocus();
  }

  void _handleVerifyOTP() {
    String otp = '';
    for (var controller in _otpControllers) {
      otp += controller.text;
    }

    if (otp.length == 6) {
      // Navigate to login or reset password screen
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const LoginScreen(),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 600),
        ),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back Button
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.arrow_back,
                    color: Colors.black87,
                    size: 20,
                  ),
                ),
              ),

              const SizedBox(height: 40),

              Center(
                child: SizedBox(
                  height: 80,
                  width: 250,
                  child: Image.asset(
                    'assets/images/Nidusjob.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Center(
                      child: Text(
                        'NidusJob',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 60),

              const Text(
                'OTP Verification',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Colors.black87,
                  letterSpacing: -0.5,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                'Enter the 6-digit code sent to your email address',
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.grey.shade600,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 48),

              // OTP Input Fields
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(
                  6,
                  (index) => Container(
                    width: 45,
                    height: 55,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _focusNodes[index].hasFocus
                            ? AppColors.primary
                            : Colors.grey.shade200,
                        width: _focusNodes[index].hasFocus ? 2.0 : 1.5,
                      ),
                      boxShadow: _focusNodes[index].hasFocus
                          ? [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.2),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ]
                          : null,
                    ),
                    child: TextField(
                      controller: _otpControllers[index],
                      focusNode: _focusNodes[index],
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      maxLength: 1,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.black87,
                      ),
                      decoration: InputDecoration(
                        counterText: '',
                        border: InputBorder.none,
                        hintStyle: TextStyle(color: AppColors.grey400),
                      ),
                      onChanged: (value) => _handleOTPInput(value, index),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Timer and Resend OTP
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Time remaining: ${_formatTime(_remainingSeconds)}',
                    style: TextStyle(
                      fontSize: 14,
                      color: _remainingSeconds > 0
                          ? Colors.grey.shade600
                          : Colors.red,
                    ),
                  ),
                  if (_remainingSeconds == 0)
                    GestureDetector(
                      onTap: _handleResendOTP,
                      child: Text(
                        'Resend OTP',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 32),

              GestureDetector(
                onTap: _handleVerifyOTP,
                child: Container(
                  width: double.infinity,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.primaryDark,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Text(
                      'Verify OTP',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Paste OTP button
              GestureDetector(
                onTap: () async {
                  // In a real app, you would get clipboard data
                  // For now, just focus the first field
                  _focusNodes[0].requestFocus();
                },
                child: Center(
                  child: Text(
                    'Paste OTP Code',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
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
}

// ======================================================================

// ROTATING SEARCH BAR

// ======================================================================

class RotatingSearchBar extends StatefulWidget {
  final VoidCallback onTap;

  const RotatingSearchBar({super.key, required this.onTap});

  @override
  State<RotatingSearchBar> createState() => _RotatingSearchBarState();
}

class _RotatingSearchBarState extends State<RotatingSearchBar> {
  static const List<String> _placeholders = [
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.circular(12),

          border: Border.all(color: Colors.grey.shade300, width: 1.5),
        ),

        child: Row(
          children: [
            Icon(Icons.search, color: Colors.grey.shade600, size: 26),

            const SizedBox(width: 12),

            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),

                transitionBuilder: (child, anim) {
                  final slide = Tween<Offset>(
                    begin: const Offset(0, 0.6),
                    end: Offset.zero,
                  ).animate(anim);

                  return SlideTransition(
                    position: slide,

                    child: FadeTransition(opacity: anim, child: child),
                  );
                },

                child: Text(
                  _placeholders[_index],

                  key: ValueKey(_index),

                  style: const TextStyle(color: Colors.grey, fontSize: 16),

                  maxLines: 1,

                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),

            Icon(Icons.mic_none, color: Colors.grey.shade600, size: 26),
          ],
        ),
      ),
    );
  }
}

// ======================================================================

// UPDATED AISearchSheet

// Drop-in replacement for the existing AISearchSheet in main.dart

//

// Changes:

//  - Recent Searches (in-memory, clock icon, tap to fill, X to delete)

//  - Popular Searches (static trending chips, tappable)

//  - Live autocomplete while typing (3+ chars triggers it)

//  - Filters behind a toggle pill — expands inline, collapses on typing

// ======================================================================

class AISearchSheet extends StatefulWidget {
  final String? prefill;

  final String? preselectedCategory;

  const AISearchSheet({super.key, this.prefill, this.preselectedCategory});

  @override
  State<AISearchSheet> createState() => _AISearchSheetState();
}

class _AISearchSheetState extends State<AISearchSheet>
    with SingleTickerProviderStateMixin {
  // ── Controllers ───────────────────────────────────────────────────────

  late final TextEditingController _controller;

  late final TextEditingController _locationController;

  final FocusNode _focusNode = FocusNode();

  // ── State ─────────────────────────────────────────────────────────────

  String _query = '';

  List<String> _autocomplete = [];

  bool _filtersExpanded = false;

  // ── Filter values ─────────────────────────────────────────────────────

  String _selectedJobType = '';

  String _selectedExperience = '';

  String _selectedEducation = '';

  String _selectedCategory = '';

  RangeValues _salaryRange = const RangeValues(30, 150);

  // ── Filter options ────────────────────────────────────────────────────

  final List<String> _jobTypes = [
    'Full time',
    'Part time',
    'Internship',
    'Freelance',
    'Temporary',
  ];

  final List<String> _experiences = [
    '0-1 yr',
    '1-2 yrs',
    '2-4 yrs',
    '4-5 yrs',
    '6-7 yrs',
    '8-9 yrs',
  ];

  final List<String> _educations = [
    'High School',
    'Diploma',
    'Associate Degree',

    'Bachelor Degree',
    'Masters Degree',
    'PHD',
  ];

  final List<String> _categories = [
    'AI Engineer',
    'Product Designer',
    'UI/UX Designer',

    'Web Developer',
    'Data Scientist',
  ];

  // ── Active filter count badge ─────────────────────────────────────────

  int get _activeFilterCount {
    int count = 0;

    if (_selectedJobType.isNotEmpty) count++;

    if (_selectedExperience.isNotEmpty) count++;

    if (_selectedEducation.isNotEmpty) count++;

    if (_selectedCategory.isNotEmpty) count++;

    if (_salaryRange.start != 30 || _salaryRange.end != 150) count++;

    return count;
  }

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController(text: widget.prefill ?? '');

    _query = widget.prefill ?? '';

    if (widget.preselectedCategory != null) {
      _selectedCategory = widget.preselectedCategory!;
    }

    _locationController = TextEditingController();

    _controller.addListener(() {
      final q = _controller.text;

      setState(() {
        _query = q;

        // Collapse filters while typing so suggestions take focus

        if (q.length >= 3 && _filtersExpanded) _filtersExpanded = false;

        // Autocomplete

        _autocomplete = q.length >= 3
            ? _kAutocompletePool
                  .where((s) => s.toLowerCase().contains(q.toLowerCase()))
                  .take(6)
                  .toList()
            : [];
      });
    });

    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _focusNode.requestFocus(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();

    _locationController.dispose();

    _focusNode.dispose();

    super.dispose();
  }

  // ── Actions ───────────────────────────────────────────────────────────

  void _submitSearch(String term) {
    final trimmed = term.trim();

    if (trimmed.isEmpty) return;

    // Save to recents (dedup + cap at 8)

    _recentSearchesStore.remove(trimmed);

    _recentSearchesStore.insert(0, trimmed);

    if (_recentSearchesStore.length > 8) _recentSearchesStore.removeLast();

    Navigator.pop(context);

    Navigator.push(
      context,

      MaterialPageRoute(
        builder: (_) => SeeAllJobsScreen(title: 'Results for "$trimmed"'),
      ),
    );
  }

  void _fillQuery(String term) {
    _controller.text = term;

    _controller.selection = TextSelection.collapsed(offset: term.length);

    _focusNode.requestFocus();
  }

  void _deleteRecent(String term) {
    setState(() => _recentSearchesStore.remove(term));
  }

  void _toggleFilters() {
    setState(() => _filtersExpanded = !_filtersExpanded);

    // Dismiss keyboard when opening filters

    if (!_filtersExpanded) FocusScope.of(context).unfocus();
  }

  // ── Build ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.92,

      minChildSize: 0.5,

      maxChildSize: 0.95,

      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),

        child: Stack(
          children: [
            Column(
              children: [
                // ── Drag handle ─────────────────────────────────────

                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),

                  width: 40,

                  height: 4,

                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,

                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                // ── Header ──────────────────────────────────────────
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

                        child: const Icon(
                          Icons.auto_awesome,

                          color: Colors.white,
                          size: 20,
                        ),
                      ),

                      const SizedBox(width: 12),

                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,

                          children: [
                            Text(
                              'AI Advanced Search',

                              style: TextStyle(
                                color: Colors.black87,

                                fontSize: 18,

                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            Text(
                              'Find your perfect role',

                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),

                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.black54),

                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // ── Search input ─────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),

                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),

                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,

                      borderRadius: BorderRadius.circular(12),

                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.4),

                        width: 1.5,
                      ),
                    ),

                    child: Row(
                      children: [
                        const Icon(
                          Icons.search,

                          color: AppColors.primary,
                          size: 24,
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: TextField(
                            controller: _controller,

                            focusNode: _focusNode,

                            textInputAction: TextInputAction.search,

                            onSubmitted: _submitSearch,

                            decoration: const InputDecoration(
                              hintText: 'Job title, keyword, or company',

                              border: InputBorder.none,

                              contentPadding: EdgeInsets.symmetric(
                                vertical: 16,
                              ),
                            ),

                            style: const TextStyle(fontSize: 16),
                          ),
                        ),

                        if (_query.isNotEmpty)
                          GestureDetector(
                            onTap: () => _controller.clear(),

                            child: Icon(
                              Icons.cancel,

                              color: Colors.grey.shade400,
                              size: 20,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // ── Location input ───────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),

                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),

                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,

                      borderRadius: BorderRadius.circular(12),

                      border: Border.all(
                        color: Colors.grey.shade200,
                        width: 1.5,
                      ),
                    ),

                    child: Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,

                          color: Colors.grey.shade500,
                          size: 24,
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: TextField(
                            controller: _locationController,

                            textInputAction: TextInputAction.next,

                            decoration: const InputDecoration(
                              hintText: 'City, state, or "Remote"',

                              border: InputBorder.none,

                              contentPadding: EdgeInsets.symmetric(
                                vertical: 16,
                              ),
                            ),

                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // ── Filter toggle pill ───────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),

                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: _toggleFilters,

                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),

                          curve: Curves.easeOutCubic,

                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),

                          decoration: BoxDecoration(
                            color: _filtersExpanded
                                ? AppColors.primaryDark
                                : Colors.grey.shade100,

                            borderRadius: BorderRadius.circular(12),

                            border: Border.all(
                              color: _filtersExpanded
                                  ? AppColors.primaryDark
                                  : Colors.grey.shade300,

                              width: 1.2,
                            ),
                          ),

                          child: Row(
                            mainAxisSize: MainAxisSize.min,

                            children: [
                              Icon(
                                Icons.tune_rounded,

                                size: 16,

                                color: _filtersExpanded
                                    ? Colors.white
                                    : Colors.black87,
                              ),

                              const SizedBox(width: 7),

                              Text(
                                'Filters',

                                style: TextStyle(
                                  fontSize: 14,

                                  fontWeight: FontWeight.w600,

                                  color: _filtersExpanded
                                      ? Colors.white
                                      : Colors.black87,
                                ),
                              ),

                              // Active filter count badge
                              if (_activeFilterCount > 0) ...[
                                const SizedBox(width: 8),

                                Container(
                                  width: 20,

                                  height: 20,

                                  decoration: BoxDecoration(
                                    color: _filtersExpanded
                                        ? Colors.white
                                        : AppColors.primary,

                                    shape: BoxShape.circle,
                                  ),

                                  child: Center(
                                    child: Text(
                                      '$_activeFilterCount',

                                      style: TextStyle(
                                        fontSize: 11,

                                        fontWeight: FontWeight.bold,

                                        color: _filtersExpanded
                                            ? AppColors.primaryDark
                                            : Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],

                              const SizedBox(width: 6),

                              AnimatedRotation(
                                turns: _filtersExpanded ? 0.5 : 0,

                                duration: const Duration(milliseconds: 250),

                                child: Icon(
                                  Icons.keyboard_arrow_down_rounded,

                                  size: 18,

                                  color: _filtersExpanded
                                      ? Colors.white
                                      : Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Quick active filter chips (shown next to toggle)
                      if (_activeFilterCount > 0 && !_filtersExpanded) ...[
                        const SizedBox(width: 8),

                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,

                            child: Row(
                              children: [
                                if (_selectedJobType.isNotEmpty)
                                  _ActiveFilterChip(
                                    label: _selectedJobType,

                                    onRemove: () =>
                                        setState(() => _selectedJobType = ''),
                                  ),

                                if (_selectedCategory.isNotEmpty)
                                  _ActiveFilterChip(
                                    label: _selectedCategory,

                                    onRemove: () =>
                                        setState(() => _selectedCategory = ''),
                                  ),

                                if (_selectedExperience.isNotEmpty)
                                  _ActiveFilterChip(
                                    label: _selectedExperience,

                                    onRemove: () => setState(
                                      () => _selectedExperience = '',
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

                // ── Inline filter panel (AnimatedSize slide-down) ────
                AnimatedSize(
                  duration: const Duration(milliseconds: 300),

                  curve: Curves.easeOutCubic,

                  child: _filtersExpanded
                      ? _buildFilterPanel()
                      : const SizedBox.shrink(),
                ),

                const SizedBox(height: 8),

                // ── Middle zone: autocomplete OR recents+populars ────
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollCtrl,

                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 100),

                    child: _query.length >= 3
                        ? _buildAutocomplete()
                        : _buildSuggestionsZone(),
                  ),
                ),
              ],
            ),

            // ── Floating Action Button ─────────────────────────────────
            Positioned(
              bottom: 20,

              right: 20,

              child: GestureDetector(
                onTap: () => _submitSearch(_controller.text),

                child: Container(
                  height: 56,

                  padding: const EdgeInsets.symmetric(horizontal: 20),

                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.accent, AppColors.primary],
                    ),

                    borderRadius: BorderRadius.circular(28),

                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),

                        blurRadius: 12,

                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),

                  child: const Row(
                    mainAxisSize: MainAxisSize.min,

                    children: [
                      Text(
                        'Show Jobs',

                        style: TextStyle(
                          color: Colors.white,

                          fontSize: 16,

                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      SizedBox(width: 8),

                      Icon(Icons.arrow_forward, color: Colors.white, size: 20),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Filter panel (slides in below the toggle pill) ───────────────────

  Widget _buildFilterPanel() {
    return Container(
      margin: const EdgeInsets.fromLTRB(24, 12, 24, 0),

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.grey.shade50,

        borderRadius: BorderRadius.circular(14),

        border: Border.all(color: Colors.grey.shade200, width: 1.2),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          // Clear all

          if (_activeFilterCount > 0)
            Align(
              alignment: Alignment.centerRight,

              child: GestureDetector(
                onTap: () => setState(() {
                  _selectedJobType = '';

                  _selectedExperience = '';

                  _selectedEducation = '';

                  _selectedCategory = '';

                  _salaryRange = const RangeValues(30, 150);
                }),

                child: Text(
                  'Clear all',

                  style: TextStyle(
                    fontSize: 13,

                    color: Colors.red.shade400,

                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

          const SizedBox(height: 4),

          // Salary
          const Text(
            'Pay Range (Monthly)',

            style: TextStyle(
              fontSize: 14,

              fontWeight: FontWeight.bold,

              color: Colors.black87,
            ),
          ),

          const SizedBox(height: 4),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,

            children: [
              Text(
                '৳${_salaryRange.start.toInt()}k',

                style: const TextStyle(
                  color: AppColors.primary,

                  fontSize: 13,

                  fontWeight: FontWeight.bold,
                ),
              ),

              Text(
                '৳${_salaryRange.end.toInt()}k',

                style: const TextStyle(
                  color: AppColors.primary,

                  fontSize: 13,

                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          RangeSlider(
            values: _salaryRange,

            min: 10,

            max: 250,

            divisions: 24,

            activeColor: AppColors.primary,

            inactiveColor: Colors.grey.shade200,

            onChanged: (v) => setState(() => _salaryRange = v),
          ),

          const SizedBox(height: 8),

          _buildFilterChips(
            'Category',
            _categories,
            _selectedCategory,

            (v) => setState(() => _selectedCategory = v),
          ),

          _buildFilterChips(
            'Job Type',
            _jobTypes,
            _selectedJobType,

            (v) => setState(() => _selectedJobType = v),
          ),

          _buildFilterChips(
            'Experience',
            _experiences,
            _selectedExperience,

            (v) => setState(() => _selectedExperience = v),
          ),

          _buildFilterChips(
            'Education',
            _educations,
            _selectedEducation,

            (v) => setState(() => _selectedEducation = v),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(
    String title,
    List<String> options,

    String selectedValue,
    Function(String) onSelect,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          title,

          style: const TextStyle(
            fontSize: 13,

            fontWeight: FontWeight.bold,

            color: Colors.black87,
          ),
        ),

        const SizedBox(height: 8),

        Wrap(
          spacing: 7,

          runSpacing: 7,

          children: options.map((option) {
            final isSelected = selectedValue == option;

            return GestureDetector(
              onTap: () => onSelect(isSelected ? '' : option),

              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),

                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),

                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.white,

                  borderRadius: BorderRadius.circular(10),

                  border: Border.all(
                    color: isSelected
                        ? AppColors.primary
                        : Colors.grey.shade300,

                    width: 1.2,
                  ),
                ),

                child: Text(
                  option,

                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.black87,

                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,

                    fontSize: 13,
                  ),
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 16),
      ],
    );
  }

  // ── Autocomplete list (shown when query >= 3 chars) ──────────────────

  Widget _buildAutocomplete() {
    if (_autocomplete.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.only(top: 32),

          child: Column(
            children: [
              Icon(
                Icons.search_off_rounded,

                size: 40,
                color: Colors.grey.shade300,
              ),

              const SizedBox(height: 12),

              Text(
                'No suggestions for "$_query"',

                style: TextStyle(color: Colors.grey.shade400, fontSize: 14),
              ),

              const SizedBox(height: 6),

              Text(
                'Press Search to find jobs anyway',

                style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          'Suggestions',

          style: TextStyle(
            fontSize: 13,

            fontWeight: FontWeight.w700,

            color: Colors.grey.shade500,

            letterSpacing: 0.5,
          ),
        ),

        const SizedBox(height: 10),

        ..._autocomplete.map(
          (term) => _AutocompleteRow(
            term: term,

            query: _query,

            onTap: () => _submitSearch(term),

            onFill: () => _fillQuery(term),
          ),
        ),
      ],
    );
  }

  // ── Suggestions zone (recents + populars, shown before typing) ───────

  Widget _buildSuggestionsZone() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        // Recent searches

        if (_recentSearchesStore.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,

            children: [
              Text(
                'Recent Searches',

                style: TextStyle(
                  fontSize: 13,

                  fontWeight: FontWeight.w700,

                  color: Colors.grey.shade500,

                  letterSpacing: 0.5,
                ),
              ),

              GestureDetector(
                onTap: () => setState(() => _recentSearchesStore.clear()),

                child: Text(
                  'Clear all',

                  style: TextStyle(
                    fontSize: 13,

                    color: Colors.grey.shade400,

                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          ..._recentSearchesStore.map(
            (term) => _RecentRow(
              term: term,

              onTap: () => _submitSearch(term),

              onFill: () => _fillQuery(term),

              onDelete: () => _deleteRecent(term),
            ),
          ),

          const SizedBox(height: 24),
        ],

        // Popular searches
        Text(
          'Popular Searches',

          style: TextStyle(
            fontSize: 13,

            fontWeight: FontWeight.w700,

            color: Colors.grey.shade500,

            letterSpacing: 0.5,
          ),
        ),

        const SizedBox(height: 12),

        Wrap(
          spacing: 8,

          runSpacing: 8,

          children: _kPopularSearches
              .map(
                (term) =>
                    _PopularChip(term: term, onTap: () => _fillQuery(term)),
              )
              .toList(),
        ),
      ],
    );
  }
}

// ======================================================================

// SUB-WIDGETS

// ======================================================================

/// One row in the Recent Searches list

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
        padding: const EdgeInsets.symmetric(vertical: 12),

        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Colors.grey.shade100, width: 1),
          ),
        ),

        child: Row(
          children: [
            Icon(Icons.history_rounded, size: 18, color: Colors.grey.shade400),

            const SizedBox(width: 14),

            Expanded(
              child: Text(
                term,

                style: const TextStyle(
                  fontSize: 15,

                  color: Colors.black87,

                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            // Fill into search bar (arrow icon)
            GestureDetector(
              onTap: onFill,

              behavior: HitTestBehavior.opaque,

              child: Padding(
                padding: const EdgeInsets.only(right: 12, left: 8),

                child: Icon(
                  Icons.north_west_rounded,

                  size: 16,
                  color: Colors.grey.shade400,
                ),
              ),
            ),

            // Delete
            GestureDetector(
              onTap: onDelete,

              behavior: HitTestBehavior.opaque,

              child: Icon(
                Icons.close_rounded,

                size: 18,
                color: Colors.grey.shade400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tappable chip in the Popular Searches grid

class _PopularChip extends StatelessWidget {
  final String term;

  final VoidCallback onTap;

  const _PopularChip({required this.term, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,

      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),

        decoration: BoxDecoration(
          color: AppColors.background,

          borderRadius: BorderRadius.circular(10),

          border: Border.all(color: AppColors.cardBorder, width: 1.2),
        ),

        child: Row(
          mainAxisSize: MainAxisSize.min,

          children: [
            Icon(Icons.trending_up_rounded, size: 14, color: AppColors.primary),

            const SizedBox(width: 6),

            Text(
              term,

              style: const TextStyle(
                fontSize: 13,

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

/// One row in the autocomplete list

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

  // Highlight matching portion of the string

  List<TextSpan> _buildSpans() {
    final lower = term.toLowerCase();

    final qLower = query.toLowerCase();

    final idx = lower.indexOf(qLower);

    if (idx < 0) {
      return [
        TextSpan(
          text: term,

          style: const TextStyle(fontSize: 15, color: Colors.black87),
        ),
      ];
    }

    return [
      if (idx > 0)
        TextSpan(
          text: term.substring(0, idx),

          style: const TextStyle(fontSize: 15, color: Colors.black87),
        ),

      TextSpan(
        text: term.substring(idx, idx + query.length),

        style: const TextStyle(
          fontSize: 15,

          color: AppColors.primary,

          fontWeight: FontWeight.w800,
        ),
      ),

      if (idx + query.length < term.length)
        TextSpan(
          text: term.substring(idx + query.length),

          style: const TextStyle(fontSize: 15, color: Colors.black87),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,

      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),

        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Colors.grey.shade100, width: 1),
          ),
        ),

        child: Row(
          children: [
            Icon(Icons.search_rounded, size: 18, color: Colors.grey.shade400),

            const SizedBox(width: 14),

            Expanded(
              child: RichText(text: TextSpan(children: _buildSpans())),
            ),

            GestureDetector(
              onTap: onFill,

              behavior: HitTestBehavior.opaque,

              child: Padding(
                padding: const EdgeInsets.only(left: 8),

                child: Icon(
                  Icons.north_west_rounded,

                  size: 16,
                  color: Colors.grey.shade400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small removable chip shown next to the Filter toggle pill

class _ActiveFilterChip extends StatelessWidget {
  final String label;

  final VoidCallback onRemove;

  const _ActiveFilterChip({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 6),

      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),

      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),

        borderRadius: BorderRadius.circular(8),

        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.3),
          width: 1,
        ),
      ),

      child: Row(
        mainAxisSize: MainAxisSize.min,

        children: [
          Text(
            label,

            style: const TextStyle(
              fontSize: 12,

              fontWeight: FontWeight.w600,

              color: AppColors.primaryDark,
            ),
          ),

          const SizedBox(width: 5),

          GestureDetector(
            onTap: onRemove,

            child: Icon(
              Icons.close_rounded,

              size: 13,
              color: AppColors.primaryDark,
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================================

// PROFILE RING MENU

// ======================================================================

class ProfileRingMenu extends StatefulWidget {
  final double progress;

  const ProfileRingMenu({super.key, required this.progress});

  @override
  State<ProfileRingMenu> createState() => _ProfileRingMenuState();
}

class _ProfileRingMenuState extends State<ProfileRingMenu>
    with TickerProviderStateMixin {
  late AnimationController _fillCtrl;

  late Animation<double> _fillAnim;

  late AnimationController _expandCtrl;

  late Animation<double> _expandAnim;

  bool get _isComplete => widget.progress >= 1.0;

  bool get _shouldNudge => widget.progress < 1.0;

  @override
  void initState() {
    super.initState();

    _fillCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _fillAnim = CurvedAnimation(parent: _fillCtrl, curve: Curves.easeOutCubic);

    _fillCtrl.forward();

    _expandCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );

    _expandAnim = CurvedAnimation(
      parent: _expandCtrl,
      curve: Curves.easeOutCubic,
    );

    if (_shouldNudge) {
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
    return AnimatedBuilder(
      animation: Listenable.merge([_fillAnim, _expandAnim]),

      builder: (_, __) {
        final t = _expandAnim.value;

        final percent = (widget.progress * 100).round();

        final accent = _isComplete ? AppColors.accent : const Color(0xFFFFB84D);

        return Container(
          height: 52,

          padding: EdgeInsets.only(right: 4 + t * 12),

          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15 + t * 0.85),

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
              SizedBox(
                width: 52,

                height: 52,

                child: CustomPaint(
                  painter: _RingProgressPainter(
                    progress: _fillAnim.value * widget.progress,

                    accent: accent,
                  ),

                  child: Center(
                    child: Container(
                      width: 40,

                      height: 40,

                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),

                      child: ClipOval(
                        child: Image.network(
                          'assets/images/Nidusjob.png',

                          fit: BoxFit.cover,

                          errorBuilder: (_, __, ___) => Icon(
                            _isComplete
                                ? Icons.check_rounded
                                : Icons.person_outline_rounded,

                            color: _isComplete
                                ? AppColors.primary
                                : Colors.black87,

                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              ClipRect(
                child: Align(
                  alignment: Alignment.centerLeft,

                  widthFactor: t,

                  child: Padding(
                    padding: const EdgeInsets.only(left: 8, right: 4),

                    child: Column(
                      mainAxisSize: MainAxisSize.min,

                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        const Text(
                          'Complete profile',

                          style: TextStyle(
                            color: Colors.black87,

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
                            color: Colors.grey.shade600,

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
            ],
          ),
        );
      },
    );
  }
}

// ======================================================================

// HOW NIDUSJOB WORKS (SNAKE TIMELINE)

// ======================================================================

class NidusJobMobileSnakeTimeline extends StatelessWidget {
  const NidusJobMobileSnakeTimeline({super.key});

  @override
  Widget build(BuildContext context) {
    double y1 = 60.0;

    double y2 = 300.0;

    double y3 = 540.0;

    double y4 = 780.0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),

      child: Column(
        children: [
          const Text(
            'How NidusJob Works',

            style: TextStyle(
              fontSize: 26,

              fontWeight: FontWeight.w800,

              color: AppColors.primaryDark,
            ),

            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 12),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 32.0),

            child: Text(
              'Land your dream job in four simple steps with AI-powered assistance.',

              style: TextStyle(
                fontSize: 13,
                color: Colors.black87,
                height: 1.5,
              ),

              textAlign: TextAlign.center,
            ),
          ),

          LayoutBuilder(
            builder: (context, constraints) {
              double w = constraints.maxWidth;

              double horizontalMargin = 70.0;

              return SizedBox(
                height: 1000,

                width: w,

                child: Stack(
                  clipBehavior: Clip.none,

                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: SnakePainter(
                          y1: y1,

                          y2: y2,

                          y3: y3,

                          y4: y4,

                          margin: horizontalMargin,
                        ),
                      ),
                    ),

                    Positioned(
                      top: y1 - 24,

                      left: horizontalMargin - 24,

                      child: const StepCircle(num: '01'),
                    ),

                    Positioned(
                      top: y1 + 35,

                      left: horizontalMargin - 10,

                      width: w * 0.55,

                      child: const StepCard(
                        title: 'Create Your Profile',

                        desc: 'Sign up and build a comprehensive profile highlighting your skills, experiences, and career aspirations.',
                      ),
                    ),

                    Positioned(
                      top: y2 - 24,

                      right: horizontalMargin - 24,

                      child: const StepCircle(num: '02'),
                    ),

                    Positioned(
                      top: y2 + 35,

                      right: horizontalMargin - 10,

                      width: w * 0.55,

                      child: const StepCard(
                        title: 'Browse Smart Matches',

                        desc: 'Our AI analyzes thousands of job postings to find opportunities perfectly aligned with your profile.',

                        textAlign: TextAlign.right,
                      ),
                    ),

                    Positioned(
                      top: y2 - 50,

                      right: horizontalMargin + 5,

                      child: const FloatingIcon(Icons.grid_view_rounded),
                    ),

                    Positioned(
                      top: y3 - 24,

                      left: horizontalMargin - 24,

                      child: const StepCircle(num: '03'),
                    ),

                    Positioned(
                      top: y3 + 35,

                      left: horizontalMargin - 10,

                      width: w * 0.55,

                      child: const StepCard(
                        title: 'Get AI Recommendations',

                        desc: 'Receive personalized job suggestions based on your preferences, skills, and career trajectory.',
                      ),
                    ),

                    Positioned(
                      top: y3 - 50,

                      left: horizontalMargin + 5,

                      child: const FloatingIcon(Icons.public),
                    ),

                    Positioned(
                      top: y4 - 24,

                      right: 120,

                      child: const StepCircle(num: '04', isActive: true),
                    ),

                    Positioned(
                      top: y4 + 35,

                      right: horizontalMargin - 10,

                      width: w * 0.65,

                      child: const StepCard(
                        title: 'Apply & Connect',

                        desc: 'Submit optimized applications and track your progress with real-time updates from employers.',

                        textAlign: TextAlign.right,
                      ),
                    ),

                    Positioned(
                      top: y4 + 5,

                      right: horizontalMargin + 10,

                      child: const FloatingIcon(Icons.fact_check_outlined),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class SnakePainter extends CustomPainter {
  final double y1, y2, y3, y4, margin;

  SnakePainter({
    required this.y1,

    required this.y2,

    required this.y3,

    required this.y4,

    required this.margin,
  });

  @override
  void paint(Canvas canvas, Size size) {
    double w = size.width;

    double trackThickness = 18.0;

    double curveTightness = margin / 2;

    Paint trackPaint = Paint()
      ..color = const Color(0xFFDCE2E0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = trackThickness
      ..strokeCap = StrokeCap.round;

    Path path = Path();

    path.moveTo(margin, y1);

    path.lineTo(w - margin, y1);

    path.quadraticBezierTo(
      w - curveTightness,
      y1,
      w - curveTightness,
      (y1 + y2) / 2,
    );

    path.quadraticBezierTo(w - curveTightness, y2, w - margin, y2);

    path.lineTo(margin, y2);

    path.quadraticBezierTo(curveTightness, y2, curveTightness, (y2 + y3) / 2);

    path.quadraticBezierTo(curveTightness, y3, margin, y3);

    path.lineTo(w - margin, y3);

    path.quadraticBezierTo(
      w - curveTightness,
      y3,
      w - curveTightness,
      (y3 + y4) / 2,
    );

    path.quadraticBezierTo(w - curveTightness, y4, w - 120, y4);

    canvas.drawPath(path, trackPaint);

    Paint progressPaint = Paint()
      ..color = AppColors.primaryDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = trackThickness
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(
      Path()
        ..moveTo(margin, y1)
        ..lineTo(margin + 60, y1),

      progressPaint,
    );

    Path endProgress = Path();

    endProgress.moveTo(w - margin - 20, y3);

    endProgress.quadraticBezierTo(
      w - curveTightness,
      y3,
      w - curveTightness,
      (y3 + y4) / 2,
    );

    endProgress.quadraticBezierTo(w - curveTightness, y4, w - 120, y4);

    canvas.drawPath(endProgress, progressPaint);

    _drawLadder(
      canvas,
      Offset(w - margin - 15, y1 + 40),

      Offset(w - margin - 35, y2 - 40),
    );

    _drawLadder(
      canvas,
      Offset(margin + 15, y2 + 40),

      Offset(margin + 35, y3 - 40),
    );

    _drawLadder(
      canvas,
      Offset(w - margin - 15, y3 + 40),

      Offset(w - margin - 35, y4 - 40),
    );
  }

  void _drawLadder(Canvas canvas, Offset p1, Offset p2) {
    Paint lp = Paint()
      ..color = const Color(0xFFB4C5C0)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    double ladderWidth = 18.0;

    canvas.drawLine(p1, p2, lp);

    canvas.drawLine(
      p1.translate(ladderWidth, 0),
      p2.translate(ladderWidth, 0),
      lp,
    );

    for (int i = 1; i < 7; i++) {
      double t = i / 7;

      canvas.drawLine(
        Offset.lerp(p1, p2, t)!,

        Offset.lerp(
          p1.translate(ladderWidth, 0),

          p2.translate(ladderWidth, 0),
          t,
        )!,

        lp,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class StepCard extends StatelessWidget {
  final String title, desc;

  final TextAlign textAlign;

  const StepCard({
    super.key,

    required this.title,

    required this.desc,

    this.textAlign = TextAlign.left,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(12),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),

            blurRadius: 12,

            offset: const Offset(0, 4),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: textAlign == TextAlign.left
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.end,

        children: [
          Text(
            title,

            style: const TextStyle(
              fontSize: 15,

              fontWeight: FontWeight.bold,

              color: AppColors.primaryDark,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            desc,

            textAlign: textAlign,

            style: const TextStyle(
              fontSize: 12,
              color: Colors.black54,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class StepCircle extends StatelessWidget {
  final String num;

  final bool isActive;

  const StepCircle({super.key, required this.num, this.isActive = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,

      height: 44,

      decoration: BoxDecoration(
        color: isActive ? AppColors.primaryDark : Colors.white,

        shape: BoxShape.circle,

        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 8),
        ],
      ),

      alignment: Alignment.center,

      child: Text(
        num,

        style: TextStyle(
          fontWeight: FontWeight.bold,

          fontSize: 15,

          color: isActive ? Colors.white : AppColors.primaryDark,
        ),
      ),
    );
  }
}

class FloatingIcon extends StatelessWidget {
  final IconData icon;

  const FloatingIcon(this.icon, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(6),

      decoration: const BoxDecoration(
        color: Colors.white,

        shape: BoxShape.circle,

        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
      ),

      child: Icon(icon, size: 14, color: AppColors.primaryDark),
    );
  }
}

class _RingProgressPainter extends CustomPainter {
  final double progress;

  final Color accent;

  _RingProgressPainter({required this.progress, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final radius = size.width / 2 - 2;

    const strokeW = 3.0;

    canvas.drawCircle(
      center,

      radius,

      Paint()
        ..color = Colors.white.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW,
    );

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
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,

          endAngle: -math.pi / 2 + sweepAngle,

          colors: [accent, Colors.white],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RingProgressPainter old) =>
      old.progress != progress || old.accent != accent;
}

// ======================================================================

// SPINNER ORBIT

// ======================================================================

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
    with TickerProviderStateMixin {
  double _angle = 0;

  Timer? _autoTimer;

  int _selectedIndex = 0;

  late AnimationController _snapCtrl;

  double _snapFrom = 0;

  double _snapTo = 0;

  double _dragStartAngle = 0;

  double _dragStartX = 0;

  double _dragStartY = 0;

  bool _isDragging = false;

  double _lastDragVelocity = 0;

  late AnimationController _flingCtrl;

  double _flingFrom = 0;

  double _flingTo = 0;

  DateTime _lastUserInteraction = DateTime.fromMillisecondsSinceEpoch(0);

  static const _userPauseAfterDrag = Duration(milliseconds: 3000);

  bool _snapShouldFireSearch = false;

  static const double _selectedSlotAngle = math.pi;

  static const Duration _autoDetentDuration = Duration(milliseconds: 2500);

  static const Duration _snapBackDuration = Duration(milliseconds: 400);

  double get _detentStep => (2 * math.pi) / widget.categories.length;

  @override
  void initState() {
    super.initState();

    _snapCtrl = AnimationController(vsync: this, duration: _snapBackDuration);

    _snapCtrl.addListener(() {
      setState(() {
        final t = Curves.easeOutCubic.transform(_snapCtrl.value);

        _angle = _snapFrom + (_snapTo - _snapFrom) * t;
      });
    });

    _snapCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _angle = _snapTo;

        _selectedIndex = _slotIndex();

        setState(() {});

        if (_snapShouldFireSearch) {
          _snapShouldFireSearch = false;

          Future.delayed(const Duration(milliseconds: 150), () {
            if (mounted && _selectedIndex >= 0) {
              widget.onCategorySelected(widget.categories[_selectedIndex]);
            }
          });
        }
      }
    });

    _flingCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _flingCtrl.addListener(() {
      setState(() {
        final t = Curves.decelerate.transform(_flingCtrl.value);

        _angle = _flingFrom + (_flingTo - _flingFrom) * t;
      });
    });

    _flingCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _snapToNearestDetent(fireSearch: false);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      _selectedIndex = _slotIndex();

      _startAutoTick();
    });
  }

  @override
  void dispose() {
    _autoTimer?.cancel();

    _snapCtrl.dispose();

    _flingCtrl.dispose();

    super.dispose();
  }

  void resumeSpinFromOutside() => _startAutoTick();

  void _startAutoTick() {
    _autoTimer?.cancel();

    _autoTimer = Timer.periodic(_autoDetentDuration, (_) {
      if (!mounted) return;

      if (_isDragging || _snapCtrl.isAnimating || _flingCtrl.isAnimating)
        return;

      if (DateTime.now().difference(_lastUserInteraction) < _userPauseAfterDrag)
        return;

      _animateDetent(_angle - _detentStep);
    });
  }

  void _animateDetent(double target) {
    _snapCtrl.duration = _autoDetentDuration;

    _snapFrom = _angle;

    _snapTo = target;

    _snapCtrl.forward(from: 0);
  }

  int _slotIndex() {
    final n = widget.categories.length;

    if (n == 0) return -1;

    final raw = ((_selectedSlotAngle - _angle) / (2 * math.pi)) * n;

    int idx = raw.round() % n;

    if (idx < 0) idx += n;

    return idx;
  }

  void _onPanStart(DragStartDetails d, Size size) {
    _autoTimer?.cancel();

    _snapCtrl.stop();

    _flingCtrl.stop();

    _isDragging = true;

    _dragStartAngle = _angle;

    _dragStartX = d.localPosition.dx;

    _dragStartY = d.localPosition.dy;

    _lastDragVelocity = 0;

    _lastUserInteraction = DateTime.now();
  }

  void _onPanUpdate(DragUpdateDetails d, Size size) {
    final dx = d.localPosition.dx - _dragStartX;

    final dy = d.localPosition.dy - _dragStartY;

    final delta = (dx + dy) / 120.0;

    setState(() => _angle = _dragStartAngle - delta);

    final idx = _slotIndex();

    if (idx != _selectedIndex) setState(() => _selectedIndex = idx);

    _lastDragVelocity = dx + dy;

    _lastUserInteraction = DateTime.now();
  }

  void _onPanEnd(DragEndDetails d, Size size) {
    _isDragging = false;

    _lastUserInteraction = DateTime.now();

    final vx = d.velocity.pixelsPerSecond.dx;

    final vy = d.velocity.pixelsPerSecond.dy;

    final combinedVelocity = vx + vy;

    final speed = combinedVelocity.abs();

    if (speed > 300) {
      final angularVelocity = combinedVelocity / 120.0;

      final extra = -angularVelocity * 0.35;

      _flingFrom = _angle;

      _flingTo = _angle + extra;

      _flingCtrl.forward(from: 0);
    } else {
      _snapToNearestDetent(fireSearch: false);
    }
  }

  void _onChipTapped(int index) {
    _autoTimer?.cancel();

    _snapCtrl.stop();

    _flingCtrl.stop();

    _lastUserInteraction = DateTime.now();

    final n = widget.categories.length;

    double targetAngle = _selectedSlotAngle - (index / n) * 2 * math.pi;

    while (targetAngle - _angle > math.pi) targetAngle -= 2 * math.pi;

    while (_angle - targetAngle > math.pi) targetAngle += 2 * math.pi;

    _snapCtrl.duration = const Duration(milliseconds: 600);

    _snapFrom = _angle;

    _snapTo = targetAngle;

    _snapShouldFireSearch = true;

    _snapCtrl.forward(from: 0);

    setState(() => _selectedIndex = index);
  }

  void _snapToNearestDetent({required bool fireSearch}) {
    final n = widget.categories.length;

    if (n == 0) return;

    final idx = _slotIndex();

    double targetAngle = _selectedSlotAngle - (idx / n) * 2 * math.pi;

    while (targetAngle - _angle > math.pi) targetAngle -= 2 * math.pi;

    while (_angle - targetAngle > math.pi) targetAngle += 2 * math.pi;

    _snapCtrl.duration = _snapBackDuration;

    _snapFrom = _angle;

    _snapTo = targetAngle;

    _snapShouldFireSearch = fireSearch;

    _snapCtrl.forward(from: 0);

    _startAutoTick();
  }

  double _currentAngleOf(int i) {
    final n = widget.categories.length;

    return (i / n) * 2 * math.pi + _angle;
  }

  List<int> _visibleIndices() {
    final n = widget.categories.length;

    return List.generate(n, (i) => i);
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

        onVerticalDragStart: (d) => _onPanStart(d, Size.zero),

        onVerticalDragUpdate: (d) => _onPanUpdate(d, Size.zero),

        onVerticalDragEnd: (d) => _onPanEnd(d, Size.zero),

        onHorizontalDragStart: (d) => _onPanStart(d, Size.zero),

        onHorizontalDragUpdate: (d) => _onPanUpdate(d, Size.zero),

        onHorizontalDragEnd: (d) => _onPanEnd(d, Size.zero),

        child: Stack(
          alignment: Alignment.center,

          children: [
            SizedBox(
              width: widget.size,

              height: widget.size,

              child: AnimatedBuilder(
                animation: Listenable.merge([_snapCtrl, _flingCtrl]),

                builder: (_, __) => Transform.rotate(
                  angle: _angle * 0.4,

                  child: CustomPaint(
                    painter: _AiNodePainter((_angle / (2 * math.pi)) % 1.0),
                  ),
                ),
              ),
            ),

            AnimatedBuilder(
              animation: Listenable.merge([_snapCtrl, _flingCtrl]),

              builder: (_, __) {
                final visible = _visibleIndices();

                final activeIdx = _slotIndex();

                return SizedBox(
                  width: orbitSize,

                  height: orbitSize,

                  child: Stack(
                    alignment: Alignment.center,

                    children: visible.map((i) {
                      final angle = _currentAngleOf(i);

                      final dx = math.cos(angle) * orbitRadius;

                      final dy = math.sin(angle) * orbitRadius;

                      double alignment = math.cos(angle - _selectedSlotAngle);

                      alignment = (alignment + 1) / 2;

                      final visibility = math.pow(alignment, 2.5).toDouble();

                      final isActive = i == activeIdx;

                      final baseScale = 0.6 + visibility * 0.4;

                      final scale = isActive ? baseScale + 0.1 : baseScale;

                      final opacity = isActive
                          ? 1.0
                          : (0.15 + visibility * 0.85).clamp(0.0, 1.0);

                      return Transform.translate(
                        offset: Offset(dx, dy),

                        child: Opacity(
                          opacity: opacity,

                          child: Transform.scale(
                            scale: scale,

                            child: GestureDetector(
                              onTap: () => _onChipTapped(i),

                              child: _CategoryChip(
                                label: widget.categories[i],

                                isSelected: isActive,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;

  final bool isSelected;

  const _CategoryChip({required this.label, this.isSelected = false});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),

      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),

      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.primary
            : Colors.white.withValues(alpha: 0.18),

        borderRadius: BorderRadius.circular(12),

        border: Border.all(
          color: isSelected
              ? AppColors.primary
              : Colors.white.withValues(alpha: 0.5),

          width: isSelected ? 2.0 : 1.2,
        ),

        boxShadow: [
          BoxShadow(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.35)
                : Colors.black.withValues(alpha: 0.08),

            blurRadius: isSelected ? 12 : 6,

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

// ======================================================================

// IMPROVEMENT #1: JOB CARD — Fixed alignment + match % bar

// ======================================================================

class JobCard extends StatefulWidget {
  final String company, location, role, timePosted;

  final String logoUrl;

  final String? salary;

  final int matchPercent;

  final double? width;

  final EdgeInsetsGeometry? margin;

  bool isSaved;

  JobCard({
    super.key,

    required this.company,

    required this.location,

    required this.role,

    required this.timePosted,

    required this.logoUrl,

    this.salary,

    this.matchPercent = 0,

    this.width = 260,

    this.margin = const EdgeInsets.only(right: 16),

    this.isSaved = false,
  });

  @override
  State<JobCard> createState() => _JobCardState();
}

class _JobCardState extends State<JobCard> {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,

        MaterialPageRoute(
          builder: (context) => JobDetailScreen(
            role: widget.role,

            company: widget.company,

            location: widget.location,

            salary: widget.salary ?? '',

            logoUrl: widget.logoUrl,
          ),
        ),
      ),

      child: Container(
        width: widget.width,

        margin: widget.margin,

        padding: const EdgeInsets.all(16),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.circular(12),

          border: Border.all(color: Colors.grey.shade200, width: 1.5),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          mainAxisSize: MainAxisSize.min, // IMPROVEMENT #1: fixes extra space

          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                // IMPROVEMENT #6: Real logo

                Container(
                  width: 48,

                  height: 48,

                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,

                    shape: BoxShape.circle,
                  ),

                  child: ClipOval(
                    child: Image.network(
                      widget.logoUrl,

                      fit: BoxFit.cover,

                      errorBuilder: (_, __, ___) => Center(
                        child: Text(
                          widget.company[0],

                          style: const TextStyle(
                            fontWeight: FontWeight.bold,

                            fontSize: 18,

                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        widget.company,

                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),

                        maxLines: 1,

                        overflow: TextOverflow.ellipsis,
                      ),

                      const SizedBox(height: 3),

                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,

                            size: 13,
                            color: Colors.grey.shade500,
                          ),

                          const SizedBox(width: 3),

                          Expanded(
                            child: Text(
                              widget.location,

                              style: TextStyle(
                                color: Colors.grey.shade500,

                                fontSize: 12,
                              ),

                              maxLines: 1,

                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                GestureDetector(
                  onTap: () => setState(() => widget.isSaved = !widget.isSaved),

                  child: Container(
                    padding: const EdgeInsets.all(8),

                    decoration: BoxDecoration(
                      color: widget.isSaved
                          ? AppColors.accentLight
                          : Colors.grey.shade100,

                      borderRadius: BorderRadius.circular(8),
                    ),

                    child: Icon(
                      widget.isSaved ? Icons.bookmark : Icons.bookmark_border,

                      color: widget.isSaved
                          ? AppColors.primaryDark
                          : Colors.grey.shade500,

                      size: 20,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Text(
              widget.role,

              style: const TextStyle(
                fontSize: 15,

                fontWeight: FontWeight.bold,

                color: Colors.black87,
              ),

              maxLines: 2,

              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 4),

            Text(
              widget.timePosted,

              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),

              maxLines: 1,

              overflow: TextOverflow.ellipsis,
            ),

            // IMPROVEMENT #1: Match percent bar
            if (widget.matchPercent > 0) ...[
              const SizedBox(height: 10),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,

                children: [
                  Text(
                    'AI Match',

                    style: TextStyle(
                      fontSize: 10,

                      color: Colors.grey.shade500,

                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  Text(
                    '${widget.matchPercent}%',

                    style: const TextStyle(
                      fontSize: 10,

                      color: AppColors.primary,

                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 4),

              ClipRRect(
                borderRadius: BorderRadius.circular(4),

                child: LinearProgressIndicator(
                  value: widget.matchPercent / 100,

                  minHeight: 5,

                  backgroundColor: Colors.grey.shade100,

                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.primary,
                  ),
                ),
              ),
            ],
          ],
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

    const Color brandAccent = AppColors.accent;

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
      double angle = (i * math.pi / 2) + (progress * 2 * math.pi);

      double r = maxRadius * 0.8 + math.sin(progress * math.pi * 6 + i) * 8;

      canvas.drawCircle(
        Offset(
          center.dx + math.cos(angle) * r,

          center.dy + math.sin(angle) * r,
        ),

        3.5,

        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

// ======================================================================

// JOB DETAIL SCREEN — Updated with logoUrl

// ======================================================================

class JobDetailScreen extends StatelessWidget {
  final String role, company, location, salary;

  final String logoUrl;

  const JobDetailScreen({
    super.key,

    required this.role,

    required this.company,

    required this.location,

    required this.salary,

    required this.logoUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),

      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),

        decoration: BoxDecoration(
          color: Colors.white,

          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),

              blurRadius: 10,

              offset: const Offset(0, -5),
            ),
          ],
        ),

        child: SafeArea(
          child: GestureDetector(
            onTap: () {},

            child: Container(
              height: 56,

              decoration: BoxDecoration(
                color: Colors.black87,

                borderRadius: BorderRadius.circular(12),
              ),

              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,

                children: [
                  Text(
                    'Apply Now',

                    style: TextStyle(
                      fontSize: 14,

                      fontWeight: FontWeight.w600,

                      letterSpacing: 0.5,

                      color: Colors.white,
                    ),
                  ),

                  SizedBox(width: 8),

                  Icon(Icons.arrow_forward, color: Colors.white, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,

                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),

                      child: const Row(
                        children: [
                          Icon(
                            Icons.arrow_back,

                            size: 20,
                            color: Colors.black87,
                          ),

                          SizedBox(width: 8),

                          Text(
                            'Detail Job',

                            style: TextStyle(
                              fontSize: 16,

                              fontWeight: FontWeight.w400,

                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Row(
                      children: [
                        Icon(
                          Icons.flag_outlined,

                          size: 22,
                          color: Colors.black87,
                        ),

                        SizedBox(width: 16),

                        Icon(
                          Icons.share_outlined,

                          size: 22,
                          color: Colors.black87,
                        ),

                        SizedBox(width: 16),

                        Icon(
                          Icons.bookmark_border,

                          size: 22,
                          color: Colors.black87,
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                Text(
                  role,

                  style: const TextStyle(
                    fontSize: 28,

                    fontWeight: FontWeight.w600,

                    height: 1.2,

                    color: Colors.black87,
                  ),
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    Container(
                      width: 40,

                      height: 40,

                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,

                        shape: BoxShape.circle,
                      ),

                      child: ClipOval(
                        child: Image.network(
                          logoUrl,
                          fit: BoxFit.cover,

                          errorBuilder: (_, __, ___) => Center(
                            child: Text(
                              company[0],

                              style: const TextStyle(
                                fontWeight: FontWeight.bold,

                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        Text(
                          company,

                          style: const TextStyle(
                            fontSize: 14,

                            fontWeight: FontWeight.w600,

                            letterSpacing: 0.5,
                          ),
                        ),

                        const SizedBox(height: 2),

                        Text(
                          location,

                          style: TextStyle(
                            fontSize: 14,

                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    Text(
                      'Fulltime',

                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),

                      child: Icon(
                        Icons.circle,

                        size: 4,
                        color: Colors.grey.shade400,
                      ),
                    ),

                    Text(
                      'Remote',

                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),

                      child: Icon(
                        Icons.circle,

                        size: 4,
                        color: Colors.grey.shade400,
                      ),
                    ),

                    Text(
                      '5+ Years',

                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,

                  children: [
                    Text(
                      salary,

                      style: const TextStyle(
                        fontSize: 16,

                        fontWeight: FontWeight.w600,

                        color: Colors.black87,
                      ),
                    ),

                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,

                      children: [
                        SizedBox(
                          width: 80,

                          height: 30,

                          child: Stack(
                            children: [
                              Positioned(
                                left: 0,

                                child: CircleAvatar(
                                  radius: 14,

                                  backgroundColor: Colors.blue.shade100,

                                  backgroundImage: const NetworkImage(
                                    'https://i.pravatar.cc/100?img=11',
                                  ),
                                ),
                              ),

                              Positioned(
                                left: 16,

                                child: CircleAvatar(
                                  radius: 14,

                                  backgroundColor: Colors.red.shade100,

                                  backgroundImage: const NetworkImage(
                                    'https://i.pravatar.cc/100?img=12',
                                  ),
                                ),
                              ),

                              Positioned(
                                left: 32,

                                child: CircleAvatar(
                                  radius: 14,

                                  backgroundColor: Colors.green.shade100,

                                  backgroundImage: const NetworkImage(
                                    'https://i.pravatar.cc/100?img=13',
                                  ),
                                ),
                              ),

                              const Positioned(
                                left: 48,

                                child: CircleAvatar(
                                  radius: 14,

                                  backgroundColor: Colors.black87,

                                  child: Text(
                                    '+',

                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          '21 Applicants',

                          style: TextStyle(
                            fontSize: 12,

                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                Container(
                  padding: const EdgeInsets.all(24),

                  decoration: BoxDecoration(
                    color: Colors.white,

                    borderRadius: BorderRadius.circular(12),

                    border: Border.all(color: Colors.grey.shade200),
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      const Text(
                        'Match Insight',

                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 24),

                      Row(
                        children: [
                          SizedBox(
                            width: 100,

                            height: 100,

                            child: CustomPaint(
                              painter: _MatchScorePainter(0.8),

                              child: Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,

                                  children: [
                                    const Text(
                                      '80%',

                                      style: TextStyle(
                                        fontSize: 20,

                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),

                                    Text(
                                      'Strong Match',

                                      style: TextStyle(
                                        fontSize: 8,

                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 24),

                          Expanded(
                            child: Column(
                              children: [
                                _buildInsightRow('Skill Match', '83%'),

                                const SizedBox(height: 12),

                                _buildInsightRow('Qualification Match', '100%'),

                                const SizedBox(height: 12),

                                _buildInsightRow('Cultural Match', '92%'),

                                const SizedBox(height: 12),

                                _buildInsightRow('Career Trajectory', '98%'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                const Text(
                  'Job Description',

                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),

                const SizedBox(height: 12),

                Text(
                  'You will be the end-to-end design owner for core features within the mobile experience. This role demands mastery in crafting intuitive and high-performing native mobile interfaces.',

                  style: TextStyle(
                    fontSize: 16,

                    height: 1.5,

                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInsightRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,

      children: [
        Expanded(
          child: Text(
            label,

            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
        ),

        Text(
          value,

          style: const TextStyle(fontSize: 14, color: Colors.black87),
        ),
      ],
    );
  }
}

class _MatchScorePainter extends CustomPainter {
  final double percentage;

  _MatchScorePainter(this.percentage);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final radius = size.width / 2 - 4;

    canvas.drawCircle(
      center,

      radius,

      Paint()
        ..color = Colors.grey.shade200
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),

      -math.pi / 2,

      2 * math.pi * percentage,

      false,

      Paint()
        ..color = Colors.black87
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

// ======================================================================

// VERTICAL JOB CARD

// ======================================================================

class VerticalJobCard extends StatelessWidget {
  final String role, company, location, salary;

  final String? badgeText;

  final String logoUrl;

  const VerticalJobCard({
    super.key,

    required this.role,

    required this.company,

    required this.location,

    required this.salary,

    this.badgeText,

    required this.logoUrl,
  });

  @override
  Widget build(BuildContext context) {
    final isHot = badgeText?.toLowerCase() == 'hot';

    final badgeBgColor = isHot
        ? Colors.red.shade50
        : AppColors.accentLight.withValues(alpha: 0.5);

    final badgeTextColor = isHot ? Colors.red.shade700 : AppColors.primaryDark;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Container(
                width: 52,

                height: 52,

                decoration: BoxDecoration(
                  color: Colors.grey.shade100,

                  borderRadius: BorderRadius.circular(12),
                ),

                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),

                  child: Image.network(
                    logoUrl,

                    fit: BoxFit.cover,

                    errorBuilder: (_, __, ___) => Center(
                      child: Text(
                        company[0],

                        style: const TextStyle(
                          fontWeight: FontWeight.bold,

                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 16),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      role,

                      style: const TextStyle(
                        color: Colors.black87,

                        fontSize: 17,

                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      company,

                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),

              if (badgeText != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),

                  decoration: BoxDecoration(
                    color: badgeBgColor,

                    borderRadius: BorderRadius.circular(12),
                  ),

                  child: Text(
                    badgeText!,

                    style: TextStyle(
                      fontSize: 12,

                      fontWeight: FontWeight.w700,

                      color: badgeTextColor,
                    ),
                  ),
                ),
            ],
          ),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),

            child: Divider(
              color: Colors.grey.shade100,
              height: 1,
              thickness: 1.5,
            ),
          ),

          Row(
            children: [
              Icon(Icons.location_on, size: 16, color: Colors.grey.shade500),

              const SizedBox(width: 4),

              Expanded(
                child: Text(
                  location,

                  style: TextStyle(
                    color: Colors.grey.shade600,

                    fontSize: 14,

                    fontWeight: FontWeight.w500,
                  ),

                  overflow: TextOverflow.ellipsis,
                ),
              ),

              const SizedBox(width: 12),

              Icon(
                Icons.payments_rounded,

                size: 16,

                color: AppColors.primary.withValues(alpha: 0.8),
              ),

              const SizedBox(width: 4),

              Expanded(
                child: Text(
                  salary,

                  style: const TextStyle(
                    color: Colors.black87,

                    fontSize: 14,

                    fontWeight: FontWeight.w600,
                  ),

                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ======================================================================

// SEE ALL JOBS SCREEN

// ======================================================================

class SeeAllJobsScreen extends StatelessWidget {
  final String title;

  const SeeAllJobsScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> allJobs = [
      {
        'company': 'TechFlow Inc.',

        'location': 'San Francisco, CA',

        'role': 'Senior Product Designer',

        'salary': '৳140k - 180k / Month',

        'badgeText': 'New',

        'logoUrl': 'https://logo.clearbit.com/figma.com',
      },

      {
        'company': 'FinEdge Solutions',

        'location': 'Remote',

        'role': 'Frontend Engineer (React)',

        'salary': '৳120k - 150k / Month',

        'badgeText': 'Hot',

        'logoUrl': 'https://logo.clearbit.com/stripe.com',
      },

      {
        'company': 'Global Health Partners',

        'location': 'New York, NY',

        'role': 'UX Researcher',

        'salary': '৳110k - 130k / Month',

        'badgeText': null,

        'logoUrl': 'https://logo.clearbit.com/notion.so',
      },

      {
        'company': 'DataNova',

        'location': 'Austin, TX',

        'role': 'Data Scientist',

        'salary': '৳130k - 160k / Month',

        'badgeText': 'New',

        'logoUrl': 'https://logo.clearbit.com/vercel.com',
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),

      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(24.0),

              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,

                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),

                    child: Row(
                      children: [
                        const Icon(
                          Icons.arrow_back,

                          size: 24,
                          color: Colors.black87,
                        ),

                        const SizedBox(width: 16),

                        Text(
                          title,

                          style: const TextStyle(
                            color: Colors.black87,

                            fontSize: 20,

                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Row(
                    children: [
                      const NotificationIconAction(),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.all(8),

                        decoration: BoxDecoration(
                          color: Colors.white,

                          shape: BoxShape.circle,

                          border: Border.all(color: Colors.grey.shade300),
                        ),

                        child: const Icon(
                          Icons.tune,

                          size: 20,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 8.0,
                ),

                itemCount: allJobs.length,

                itemBuilder: (context, index) {
                  final job = allJobs[index];

                  return GestureDetector(
                    onTap: () => Navigator.push(
                      context,

                      MaterialPageRoute(
                        builder: (context) => JobDetailScreen(
                          role: job['role'],

                          company: job['company'],

                          location: job['location'],

                          salary: job['salary'] ?? '',

                          logoUrl: job['logoUrl'],
                        ),
                      ),
                    ),

                    child: VerticalJobCard(
                      company: job['company'],

                      location: job['location'],

                      role: job['role'],

                      salary: job['salary'],

                      badgeText: job['badgeText'],

                      logoUrl: job['logoUrl'],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================================

// QUICK ACTIONS SECTION

// ======================================================================

class QuickActionsSection extends StatelessWidget {
  const QuickActionsSection({super.key});

  @override
  Widget build(BuildContext context) {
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
            _buildActionItem(
              context,
              Icons.star_outline_rounded,

              'Suggest\nJobs',
              const RecommendedJobsPage(),
            ),

            _buildActionItem(
              context,
              Icons.bookmark_border_rounded,

              'Saved\nJobs',
              const SavedJobsPage(),
            ),

            _buildActionItem(
              context,
              Icons.assignment_turned_in_outlined,

              'Applied\nJobs',
              const AppliedJobsPage(),
            ),

            _buildActionItem(
              context,
              Icons.open_in_new_rounded,

              'External\nJobs',
              const ExternalJobsPage(),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionItem(
    BuildContext context,
    IconData icon,
    String label,

    Widget destination,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => destination),
        ),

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

// ======================================================================

// BLINKING AI ICON WIDGET

// ======================================================================

class _BlinkingAIIcon extends StatefulWidget {
  final double size;

  const _BlinkingAIIcon({this.size = 80});

  @override
  State<_BlinkingAIIcon> createState() => _BlinkingAIIconState();
}

class _BlinkingAIIconState extends State<_BlinkingAIIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  late Animation<double> _glow;

  static const Color _aiColor = Color(0xFF00E5A0);

  static const Color _aiColorDark = Color(0xFF00C98B);

  @override
  void initState() {
    super.initState();

    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _glow = Tween<double>(
      begin: 0.4,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _glow,

      builder: (_, __) {
        final g = _glow.value;

        return Container(
          width: widget.size,

          height: widget.size,

          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF00E5A0).withValues(alpha: 0.15 + g * 0.25),

                const Color(0xFF00C98B).withValues(alpha: 0.10 + g * 0.20),
              ],

              begin: Alignment.topLeft,

              end: Alignment.bottomRight,
            ),

            borderRadius: BorderRadius.circular(20),

            boxShadow: [
              BoxShadow(
                color: const Color(0xFF00E5A0)
                    .withValues(alpha: 0.15 + g * 0.40),

                blurRadius: 8 + g * 16,

                spreadRadius: g * 3,
              ),
            ],
          ),

          child: Icon(
            Icons.psychology_rounded,

            color: const Color(0xFF00E5A0).withValues(alpha: 0.5 + g * 0.5),

            size: widget.size * 0.52,
          ),
        );
      },
    );
  }
}

// ======================================================================

// IMPROVEMENT #9 & #10: PROFILE SCREEN — AI Generator + Expandable Sections

// ======================================================================

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // AI Resume expand/collapse state
  bool _aiResumeExpanded = false;

  // Track expanded sections
  final Map<String, bool> _expanded = {
    'About': false,
    'Work Experiences': false,
    'Education': false,
    'Skills': false,
    'Projects': false,
    'Certificates': false,
  };

  // Track items per section
  final Map<String, List<Map<String, String>>> _sectionData = {
    'About': [],
    'Work Experiences': [],
    'Education': [],
    'Skills': [],
    'Projects': [],
    'Certificates': [],
  };

  // Track which section is in "add mode"
  final Map<String, bool> _addingMode = {
    'About': false,
    'Work Experiences': false,
    'Education': false,
    'Skills': false,
    'Projects': false,
    'Certificates': false,
  };

  // Controllers for standard inline forms
  final Map<String, Map<String, TextEditingController>> _formControllers = {};

  // NEW: Dedicated controller for the Rich Text Bio
  final quill.QuillController _bioController = quill.QuillController.basic();

  // --- ADD THESE NEW VARIABLES FOR WORK EXPERIENCE ---
  final quill.QuillController _workExpDescController =
      quill.QuillController.basic();
  String? _workExpJobType;
  bool _isJobTypeExpanded = false;
  DateTime? _workExpStartDate;
  DateTime? _workExpEndDate;
  bool _workExpIsCurrent = false;
  final List<String> _jobTypeOptions = [
    'Full-time',
    'Part-time',
    'Contract',
    'Freelance',
    'Internship',
  ];
  // -------------------------------------------------

  // --- ADD THESE NEW VARIABLES FOR EDUCATION ---
  final quill.QuillController _eduDescController =
      quill.QuillController.basic();
  DateTime? _eduStartDate;
  DateTime? _eduEndDate;
  bool _eduIsCurrent = false;

  Future<void> _selectEduDate(BuildContext context, bool isStart) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1960),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _eduStartDate = picked;
        } else {
          _eduEndDate = picked;
        }
      });
    }
  }
  // ---------------------------------------------

  // --- ADD THESE NEW VARIABLES FOR SKILLS ---
  String? _skillProficiency;
  bool _isSkillProficiencyExpanded = false;
  final List<String> _proficiencyOptions = [
    'Beginner',
    'Intermediate',
    'Advanced',
    'Expert',
  ];

  String? _skillCategory;
  bool _isSkillCategoryExpanded = false;
  final List<String> _categoryOptions = [
    'Web Development',
    'Mobile Development',
    'Design',
    'Data Science',
    'Marketing',
    'Other',
  ];
  // ------------------------------------------

  // --- ADD THESE NEW VARIABLES FOR PROJECTS & CERTIFICATES ---
  // Projects
  final quill.QuillController _projectDescController =
      quill.QuillController.basic();
  DateTime? _projectStartDate;
  DateTime? _projectEndDate;
  bool _projectIsCurrent = false;
  List<String> _projectTechTags = [];
  final TextEditingController _projectTechInputCtrl = TextEditingController();

  // Certificates
  DateTime? _certIssueDate;
  DateTime? _certExpireDate;
  bool _certDoesNotExpire = false;

  Future<void> _selectProjectDate(BuildContext context, bool isStart) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1960),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (picked != null) {
      setState(() {
        if (isStart)
          _projectStartDate = picked;
        else
          _projectEndDate = picked;
      });
    }
  }

  Future<void> _selectCertDate(BuildContext context, bool isIssue) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1960),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (picked != null) {
      setState(() {
        if (isIssue)
          _certIssueDate = picked;
        else
          _certExpireDate = picked;
      });
    }
  }
  // -----------------------------------------------------------

  // --- ADD THIS HELPER METHOD FOR ANIMATED DROPDOWNS ---
  Widget _buildAnimatedDropdown({
    required String label,
    required String? currentValue,
    required bool isExpanded,
    required List<String> options,
    required VoidCallback onToggle,
    required Function(String) onSelect,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              GestureDetector(
                onTap: onToggle,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        currentValue ?? 'Select $label',
                        style: TextStyle(
                          color: currentValue == null
                              ? Colors.grey.shade400
                              : Colors.black87,
                          fontSize: 14,
                        ),
                      ),
                      AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          Icons.keyboard_arrow_down,
                          color: Colors.grey.shade400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                child: isExpanded
                    ? Container(
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(color: Colors.grey.shade100),
                          ),
                        ),
                        child: Column(
                          children: options.map((type) {
                            final isSelected = type == currentValue;
                            return InkWell(
                              onTap: () => onSelect(type),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                color: isSelected
                                    ? AppColors.primary.withValues(alpha: 0.05)
                                    : Colors.transparent,
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      type,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: isSelected
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                        color: isSelected
                                            ? AppColors.primaryDark
                                            : Colors.black87,
                                      ),
                                    ),
                                    if (isSelected)
                                      const Icon(
                                        Icons.check,
                                        size: 16,
                                        color: AppColors.primaryDark,
                                      ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _toggleSection(String section) {
    setState(() => _expanded[section] = !(_expanded[section] ?? false));
  }

  // --- ADD THIS HELPER METHOD ---
  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1960),
      lastDate: DateTime.now().add(
        const Duration(days: 365 * 10),
      ), // Allow future dates for end dates
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _workExpStartDate = picked;
        } else {
          _workExpEndDate = picked;
        }
      });
    }
  }

  Map<String, String> _getFieldsForSection(String section) {
    // All predefined sections are now custom handled.
    // This is just a fallback for any dynamic/future sections.
    return {'title': 'Title *', 'description': 'Description'};
  }

  void _startAdding(String section) {
    if (section == 'About') {
      _bioController.clear();
    } else if (section == 'Work Experiences') {
      _workExpDescController.clear();
      _workExpJobType = null;
      _isJobTypeExpanded = false;
      _workExpStartDate = null;
      _workExpEndDate = null;
      _workExpIsCurrent = false;
      _formControllers[section] = {
        'title': TextEditingController(),
        'company': TextEditingController(),
      };
    } else if (section == 'Education') {
      _eduDescController.clear();
      _eduStartDate = null;
      _eduEndDate = null;
      _eduIsCurrent = false;
      _formControllers[section] = {
        'school': TextEditingController(),
        'degree': TextEditingController(),
        'major': TextEditingController(),
        'grade': TextEditingController(),
      };
    } else if (section == 'Skills') {
      _skillProficiency = null;
      _isSkillProficiencyExpanded = false;
      _skillCategory = null;
      _isSkillCategoryExpanded = false;
      _formControllers[section] = {
        'title': TextEditingController(),
        'experience': TextEditingController(),
      };
    } else if (section == 'Projects') {
      _projectDescController.clear();
      _projectStartDate = null;
      _projectEndDate = null;
      _projectIsCurrent = false;
      _projectTechTags.clear();
      _projectTechInputCtrl.clear();
      _formControllers[section] = {
        'title': TextEditingController(),
        'url': TextEditingController(),
        'github': TextEditingController(),
      };
    } else if (section == 'Certificates') {
      _certIssueDate = null;
      _certExpireDate = null;
      _certDoesNotExpire = false;
      _formControllers[section] = {
        'title': TextEditingController(),
        'org': TextEditingController(),
        'id': TextEditingController(),
        'url': TextEditingController(),
      };
    } else {
      final fields = _getFieldsForSection(section);
      _formControllers[section] = {};
      for (final key in fields.keys) {
        _formControllers[section]![key] = TextEditingController();
      }
    }

    setState(() {
      _addingMode[section] = true;
      _expanded[section] = true;
    });
  }

  void _cancelAdding(String section) {
    if (section == 'About') {
      _bioController.clear();
    } else if (section == 'Work Experiences' ||
        section == 'Education' ||
        section == 'Skills' ||
        section == 'Projects' ||
        section == 'Certificates') {
      if (section == 'Work Experiences') _workExpDescController.clear();
      if (section == 'Education') _eduDescController.clear();
      if (section == 'Projects') {
        _projectDescController.clear();
        _projectTechInputCtrl.clear();
      }
      _formControllers[section]?.values.forEach((c) => c.dispose());
      _formControllers.remove(section);
    }
    setState(() => _addingMode[section] = false);
  }

  void _saveInlineForm(String section) {
    if (section == 'About') {
      final bioText = _bioController.document.toPlainText().trim();
      if (bioText.isNotEmpty) {
        setState(() {
          _sectionData['About']!.add({'content': bioText});
          _addingMode['About'] = false;
        });
      }
      return;
    }

    if (section == 'Work Experiences') {
      final title = _formControllers[section]?['title']?.text.trim() ?? '';
      final company = _formControllers[section]?['company']?.text.trim() ?? '';
      final desc = _workExpDescController.document.toPlainText().trim();

      // Basic Validation
      if (title.isEmpty ||
          company.isEmpty ||
          _workExpJobType == null ||
          _workExpStartDate == null ||
          (!_workExpIsCurrent && _workExpEndDate == null) ||
          desc.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please fill all required fields'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final startStr = '${_workExpStartDate!.month}/${_workExpStartDate!.year}';
      final endStr = _workExpIsCurrent
          ? 'Present'
          : '${_workExpEndDate!.month}/${_workExpEndDate!.year}';

      setState(() {
        _sectionData[section]!.add({
          'title': title,
          'company': company,
          'jobType': _workExpJobType!,
          'duration': '$startStr - $endStr',
          'description': desc,
        });
        _addingMode[section] = false;
      });
      _formControllers[section]?.values.forEach((c) => c.dispose());
      _formControllers.remove(section);
      return;
    }

    if (section == 'Education') {
      final school = _formControllers[section]?['school']?.text.trim() ?? '';
      final degree = _formControllers[section]?['degree']?.text.trim() ?? '';
      final major = _formControllers[section]?['major']?.text.trim() ?? '';
      final grade = _formControllers[section]?['grade']?.text.trim() ?? '';
      final desc = _eduDescController.document.toPlainText().trim();

      // Validation
      if (school.isEmpty ||
          degree.isEmpty ||
          major.isEmpty ||
          _eduStartDate == null ||
          (!_eduIsCurrent && _eduEndDate == null) ||
          desc.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please fill all required fields'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final startStr = '${_eduStartDate!.month}/${_eduStartDate!.year}';
      final endStr = _eduIsCurrent
          ? 'Present'
          : '${_eduEndDate!.month}/${_eduEndDate!.year}';

      setState(() {
        _sectionData[section]!.add({
          'school': school,
          'degree': degree,
          'major': major,
          'grade': grade,
          'duration': '$startStr - $endStr',
          'description': desc,
        });
        _addingMode[section] = false;
      });
      _formControllers[section]?.values.forEach((c) => c.dispose());
      _formControllers.remove(section);
      return;
    }

    if (section == 'Skills') {
      final title = _formControllers[section]?['title']?.text.trim() ?? '';
      final experience =
          _formControllers[section]?['experience']?.text.trim() ?? '';

      // Validation
      if (title.isEmpty ||
          _skillProficiency == null ||
          _skillCategory == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please fill all required fields'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() {
        _sectionData[section]!.add({
          'title': title,
          'proficiency': _skillProficiency!,
          'category': _skillCategory!,
          'experience': experience,
        });
        _addingMode[section] = false;
      });
      _formControllers[section]?.values.forEach((c) => c.dispose());
      _formControllers.remove(section);
      return;
    }

    if (section == 'Projects') {
      final title = _formControllers[section]?['title']?.text.trim() ?? '';
      final url = _formControllers[section]?['url']?.text.trim() ?? '';
      final github = _formControllers[section]?['github']?.text.trim() ?? '';
      final desc = _projectDescController.document.toPlainText().trim();

      if (title.isEmpty ||
          _projectTechTags.isEmpty ||
          _projectStartDate == null ||
          (!_projectIsCurrent && _projectEndDate == null) ||
          desc.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please fill all required fields'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final startStr = '${_projectStartDate!.month}/${_projectStartDate!.year}';
      final endStr = _projectIsCurrent
          ? 'Present'
          : '${_projectEndDate!.month}/${_projectEndDate!.year}';

      setState(() {
        _sectionData[section]!.add({
          'title': title,
          'tech': _projectTechTags.join(', '),
          'duration': '$startStr - $endStr',
          'description': desc,
          'url': url,
          'github': github,
        });
        _addingMode[section] = false;
      });
      _formControllers[section]?.values.forEach((c) => c.dispose());
      _formControllers.remove(section);
      return;
    }

    if (section == 'Certificates') {
      final title = _formControllers[section]?['title']?.text.trim() ?? '';
      final org = _formControllers[section]?['org']?.text.trim() ?? '';
      final id = _formControllers[section]?['id']?.text.trim() ?? '';
      final url = _formControllers[section]?['url']?.text.trim() ?? '';

      if (title.isEmpty ||
          org.isEmpty ||
          _certIssueDate == null ||
          (!_certDoesNotExpire && _certExpireDate == null)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please fill all required fields'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final issueStr = '${_certIssueDate!.month}/${_certIssueDate!.year}';
      final expireStr = _certDoesNotExpire
          ? 'No Expiration'
          : '${_certExpireDate!.month}/${_certExpireDate!.year}';

      setState(() {
        _sectionData[section]!.add({
          'title': title,
          'org': org,
          'duration': 'Issued $issueStr • Expires $expireStr',
          'id': id,
          'url': url,
        });
        _addingMode[section] = false;
      });
      _formControllers[section]?.values.forEach((c) => c.dispose());
      _formControllers.remove(section);
      return;
    }

    // Standard save for other sections
    final controllers = _formControllers[section];
    if (controllers == null) return;
    final data = <String, String>{};
    controllers.forEach((key, ctrl) {
      if (ctrl.text.trim().isNotEmpty) data[key] = ctrl.text.trim();
    });
    if (data.isEmpty) return;
    setState(() {
      _sectionData[section]!.add(data);
      _addingMode[section] = false;
    });
    controllers.values.forEach((c) => c.dispose());
    _formControllers.remove(section);
  }

  @override
  void dispose() {
    for (final map in _formControllers.values) {
      for (final c in map.values) c.dispose();
    }
    _bioController.dispose();
    _workExpDescController.dispose();
    _eduDescController.dispose();
    _projectDescController.dispose();
    _projectTechInputCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),

      extendBody: true,

      bottomNavigationBar: const SafeArea(
        child: FloatingNavBar(currentIndex: 2),
      ),

      appBar: AppBar(
        backgroundColor: Colors.white,

        elevation: 0,

        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),

          onPressed: () => Navigator.pop(context),
        ),

        title: const Text(
          'My Profile',

          style: TextStyle(
            color: Colors.black87,

            fontSize: 18,

            fontWeight: FontWeight.bold,
          ),
        ),

        actions: const [
          NotificationIconAction(hasBadge: true),
          SizedBox(width: 8),
        ],
      ),

      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            // IMPROVEMENT #9: AI Profile Generator Banner at top

            _buildAIGeneratorBanner(context),

            // User Info Card
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),

              padding: const EdgeInsets.all(20),

              decoration: BoxDecoration(
                color: Colors.white,

                borderRadius: BorderRadius.circular(12),

                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),

                    blurRadius: 10,

                    offset: const Offset(0, 4),
                  ),
                ],
              ),

              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  // IMPROVEMENT #4 & #9: Profile picture with AI generator tap

                  GestureDetector(
                    onTap: () => _showAIProfileGeneratorSheet(context),

                    child: Stack(
                      children: [
                        Container(
                          width: 64,

                          height: 64,

                          decoration: BoxDecoration(
                            color: Colors.orange.shade100,

                            shape: BoxShape.circle,
                          ),

                          child: ClipOval(
                            child: Image.network(
                              'assets/images/Nidusjob.png',

                              fit: BoxFit.cover,

                              errorBuilder: (_, __, ___) => Center(
                                child: Text(
                                  'A',

                                  style: TextStyle(
                                    fontSize: 24,

                                    fontWeight: FontWeight.bold,

                                    color: Colors.deepOrange.shade700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),

                        Positioned(
                          bottom: 0,

                          right: 0,

                          child: Container(
                            width: 22,

                            height: 22,

                            decoration: const BoxDecoration(
                              color: AppColors.primary,

                              shape: BoxShape.circle,
                            ),

                            child: const Icon(
                              Icons.auto_awesome,

                              size: 12,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 16),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,

                      children: [
                        const Text(
                          'Alex Johnson Smith',

                          style: TextStyle(
                            fontSize: 20,

                            fontWeight: FontWeight.bold,

                            color: Colors.black87,
                          ),
                        ),

                        const SizedBox(height: 4),

                        Row(
                          children: [
                            Text(
                              'Job Seeker',

                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.black54,
                              ),
                            ),

                            const SizedBox(width: 8),

                            Icon(
                              Icons.circle,

                              size: 4,
                              color: Colors.grey.shade400,
                            ),

                            const SizedBox(width: 8),

                            const Text(
                              'Free',

                              style: TextStyle(
                                fontSize: 14,

                                fontWeight: FontWeight.bold,

                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        Row(
                          children: [
                            Icon(
                              Icons.mail_outline,

                              size: 16,
                              color: Colors.grey.shade500,
                            ),

                            const SizedBox(width: 8),

                            Text(
                              'alex@gmail.com',

                              style: TextStyle(
                                fontSize: 14,

                                color: Colors.blue.shade700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  IconButton(
                    icon: Icon(
                      Icons.edit_outlined,

                      color: Colors.grey.shade600,
                    ),

                    onPressed: () {},
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            _UpgradeBannerCard(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PricingAndCreditsPage(),
                ),
              ),
            ),

            const SizedBox(height: 16),

            const ProfileProgressBar(progress: 0.65),

            const SizedBox(height: 16),

            // IMPROVEMENT #10: Expandable sections
            ..._sectionData.keys.map(
              (section) => _buildExpandableSection(context, section),
            ),

            const SizedBox(height: 120),
          ],
        ),
      ),
    );
  }

  // IMPROVEMENT #9: AI Generator Banner

  Widget _buildAIGeneratorBanner(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: () {
            setState(() => _aiResumeExpanded = !_aiResumeExpanded);
          },

          child: Container(
            margin: EdgeInsets.fromLTRB(16, 16, 16, _aiResumeExpanded ? 0 : 16),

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

              borderRadius: _aiResumeExpanded
                  ? const BorderRadius.only(
                      topLeft: Radius.circular(12),

                      topRight: Radius.circular(12),
                    )
                  : BorderRadius.circular(12),

              boxShadow: _aiResumeExpanded
                  ? null
                  : [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),

                        blurRadius: 20,

                        offset: const Offset(0, 8),
                      ),
                    ],
            ),

            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      const Text(
                        'One Click Resume',

                        style: TextStyle(
                          color: Colors.white,

                          fontSize: 20,

                          fontWeight: FontWeight.w900,

                          height: 1.1,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        'Get 3x more interviews. AI analyzes & rewrites your resume to match top employer criteria.',

                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),

                          fontSize: 12,

                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 14),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),

                        decoration: BoxDecoration(
                          color: Colors.white,

                          borderRadius: BorderRadius.circular(12),
                        ),

                        child: Row(
                          mainAxisSize: MainAxisSize.min,

                          children: [
                            Text(
                              _aiResumeExpanded
                                  ? 'Hide Details'
                                  : 'Generate Now',

                              style: const TextStyle(
                                color: AppColors.primaryDark,

                                fontWeight: FontWeight.w800,

                                fontSize: 13,
                              ),
                            ),

                            const SizedBox(width: 4),

                            AnimatedRotation(
                              turns: _aiResumeExpanded ? 0.5 : 0,

                              duration: const Duration(milliseconds: 250),

                              child: const Icon(
                                Icons.keyboard_arrow_down_rounded,

                                color: AppColors.primaryDark,
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 12),

                const _BlinkingAIIcon(size: 80),
              ],
            ),
          ),
        ),

        // EXPANDED CONTENT — slides down inline (no modal)
        AnimatedSize(
          duration: const Duration(milliseconds: 300),

          curve: Curves.easeOutCubic,

          child: _aiResumeExpanded
              ? _buildAIResumeExpandedContent()
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildAIResumeExpandedContent() {
    return GestureDetector(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Parsing your resume with AI...')),
        );
      },

      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),

        padding: const EdgeInsets.all(20),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(12),

            bottomRight: Radius.circular(12),
          ),

          border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            // Header

            Container(
              width: double.infinity,

              padding: const EdgeInsets.all(16),

              decoration: BoxDecoration(
                color: AppColors.primaryDark,

                borderRadius: BorderRadius.circular(10),
              ),

              // child: Column(

              //   crossAxisAlignment: CrossAxisAlignment.start,

              //   children: [

              //     const Text('Set Up Your Profile',

              //         style: TextStyle(

              //             color: Colors.white,

              //             fontSize: 16,

              //             fontWeight: FontWeight.w800)),

              //     const SizedBox(height: 4),

              //     Text(

              //       'Upload your English CV and let AI fill your profile automatically',

              //       style: TextStyle(

              //           color: Colors.white.withValues(alpha: 0.8),

              //           fontSize: 12,

              //           height: 1.4),

              //     ),

              //   ],

              // ),
            ),

            const SizedBox(height: 16),

            // Instructions list
            _buildInstruction(
              Icons.auto_awesome_outlined,

              'Free one-time AI generation',

              'You can generate your full profile from a resume once at no cost.',
            ),

            _buildInstruction(
              Icons.picture_as_pdf_outlined,

              'Supported formats',

              'Upload your CV as a PDF, DOC, DOCX, or image file (JPG, PNG).',
            ),

            _buildInstruction(
              Icons.language_outlined,

              'English resume required',

              'Please ensure your CV is written in English for accurate parsing.',
            ),

            _buildInstruction(
              Icons.upload_file_outlined,

              'How it works',

              'Tap the button below to upload your resume. Our AI will extract your experience, skills, and education automatically.',
            ),

            const SizedBox(height: 20),

            // Upload area — also tappable
            Container(
              width: double.infinity,

              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),

              decoration: BoxDecoration(
                color: Colors.grey.shade50,

                borderRadius: BorderRadius.circular(12),

                border: Border.all(color: Colors.grey.shade300, width: 1.5),
              ),

              child: Column(
                children: [
                  Icon(
                    Icons.cloud_upload_outlined,

                    size: 34,
                    color: Colors.grey.shade400,
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Drop your English CV here or click to browse',

                    style: TextStyle(
                      fontSize: 14,

                      fontWeight: FontWeight.w600,

                      color: Colors.black87,
                    ),

                    textAlign: TextAlign.center,
                  ),

                  const SizedBox(height: 4),

                  Text(
                    'English CV  •  Supports PDF, DOC, DOCX',

                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Buttons
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _aiResumeExpanded = false),

                    child: Container(
                      height: 48,

                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,

                        borderRadius: BorderRadius.circular(10),

                        border: Border.all(color: Colors.grey.shade300),
                      ),

                      child: const Center(
                        child: Text(
                          'Skip for now',

                          style: TextStyle(
                            fontWeight: FontWeight.w600,

                            color: Colors.black54,

                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  flex: 2,

                  child: Container(
                    height: 48,

                    decoration: BoxDecoration(
                      color: AppColors.primaryDark,

                      borderRadius: BorderRadius.circular(10),
                    ),

                    child: const Center(
                      child: Text(
                        'Parse with AI',

                        style: TextStyle(
                          fontWeight: FontWeight.bold,

                          color: Colors.white,

                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstruction(IconData icon, String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Container(
            width: 34,

            height: 34,

            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),

              borderRadius: BorderRadius.circular(8),
            ),

            child: Icon(icon, size: 17, color: AppColors.primaryDark),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  title,

                  style: const TextStyle(
                    fontSize: 13,

                    fontWeight: FontWeight.w700,

                    color: Colors.black87,
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  description,

                  style: TextStyle(
                    fontSize: 12,

                    color: Colors.grey.shade600,

                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResumeStep(String num, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),

      child: Row(
        children: [
          Container(
            width: 26,

            height: 26,

            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),

              borderRadius: BorderRadius.circular(8),
            ),

            child: Center(
              child: Text(
                num,

                style: const TextStyle(
                  color: AppColors.primaryDark,

                  fontWeight: FontWeight.bold,

                  fontSize: 12,
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              text,

              style: const TextStyle(fontSize: 13.5, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  // UPDATE THIS METHOD: Hide the "Add" button if it's the 'About' section and a bio already exists
  Widget _buildExpandableSection(BuildContext context, String section) {
    final isExpanded = _expanded[section] ?? false;
    final items = _sectionData[section] ?? [];
    final isAdding = _addingMode[section] ?? false;

    // Check if we should hide the Add button (Bio only allows 1)
    final bool hideAddButton = section == 'About' && items.isNotEmpty;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _toggleSection(section),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
              child: Container(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: items.isNotEmpty
                                ? AppColors.primary
                                : Colors.grey.shade300,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          section,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        if (items.isNotEmpty && section != 'About') ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${items.length}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: Colors.grey.shade400,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isExpanded) ...[
            Divider(color: Colors.grey.shade100, height: 1, thickness: 1),
            if (items.isNotEmpty)
              ...items.asMap().entries.map(
                (entry) => _buildSectionItem(
                  section,
                  entry.value,
                  entry.key,
                  items.length,
                ),
              ),

            if (isAdding)
              _buildInlineForm(section)
            else if (!hideAddButton) // <--- HIDES THE ADD BUTTON IF BIO EXISTS
              Padding(
                padding: const EdgeInsets.all(16),
                child: GestureDetector(
                  onTap: () => _startAdding(section),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '+ Add ${section == 'About' ? 'Bio' : section}',
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  // UPDATE THIS METHOD: Render Bio content without titles
  Widget _buildSectionItem(
    String section,
    Map<String, String> item,
    int index,
    int total,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        border: index < total - 1
            ? Border(bottom: BorderSide(color: Colors.grey.shade100, width: 1))
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.circle_outlined,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: section == 'About'
                  ? [
                      Text(
                        item['content'] ?? '',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                          height: 1.5,
                        ),
                      ),
                    ]
                  : section == 'Work Experiences'
                  ? [
                      Text(
                        item['title'] ?? '',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item['company']} • ${item['jobType']}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item['duration'] ?? '',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item['description'] ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                          height: 1.4,
                        ),
                      ),
                    ]
                  : section == 'Education'
                  ? [
                      Text(
                        '${item['degree']} in ${item['major']}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item['school']} ${item['grade'] != null && item['grade']!.isNotEmpty ? '• Grade: ${item['grade']}' : ''}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item['duration'] ?? '',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item['description'] ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                          height: 1.4,
                        ),
                      ),
                    ]
                  : section == 'Skills'
                  ? [
                      Text(
                        item['title'] ?? '',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item['proficiency']} • ${item['category']}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      if ((item['experience'] ?? '').isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          '${item['experience']} experience',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ]
                  : section == 'Projects'
                  ? [
                      Text(
                        item['title'] ?? '',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item['duration'] ?? '',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tech: ${item['tech']}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item['description'] ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                          height: 1.4,
                        ),
                      ),
                    ]
                  : section == 'Certificates'
                  ? [
                      Text(
                        item['title'] ?? '',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item['org'] ?? '',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item['duration'] ?? '',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ]
                  : item.entries.map((e) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          e.value,
                          style: TextStyle(
                            fontSize: e.key == 'title' ? 14 : 12,
                            fontWeight: e.key == 'title'
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: e.key == 'title'
                                ? Colors.black87
                                : Colors.grey.shade600,
                          ),
                        ),
                      );
                    }).toList(),
            ),
          ),
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  if (section == 'About') {
                    // Populate Quill with existing data to edit
                    _bioController.document = quill.Document()
                      ..insert(0, item['content'] ?? '');
                    setState(() {
                      _sectionData[section]!.removeAt(index);
                      _addingMode[section] = true;
                    });
                  } else if (section == 'Work Experiences') {
                    // Note: Editing existing work exp is complex due to date parsing.
                    // For now, we'll prepopulate text fields, but date/dropdowns require more robust parsing.
                    _startAdding(section);
                    _formControllers[section]?['title']?.text =
                        item['title'] ?? '';
                    _formControllers[section]?['company']?.text =
                        item['company'] ?? '';
                    _workExpJobType = item['jobType'];
                    _workExpDescController.document = quill.Document()
                      ..insert(0, item['description'] ?? '');
                    setState(() {
                      _sectionData[section]!.removeAt(index);
                    });
                  } else if (section == 'Education') {
                    _startAdding(section);
                    _formControllers[section]?['school']?.text =
                        item['school'] ?? '';
                    _formControllers[section]?['degree']?.text =
                        item['degree'] ?? '';
                    _formControllers[section]?['major']?.text =
                        item['major'] ?? '';
                    _formControllers[section]?['grade']?.text =
                        item['grade'] ?? '';
                    _eduDescController.document = quill.Document()
                      ..insert(0, item['description'] ?? '');
                    setState(() {
                      _sectionData[section]!.removeAt(index);
                    });
                  } else if (section == 'Skills') {
                    _startAdding(section);
                    _formControllers[section]?['title']?.text =
                        item['title'] ?? '';
                    _formControllers[section]?['experience']?.text =
                        item['experience'] ?? '';
                    _skillProficiency = item['proficiency'];
                    _skillCategory = item['category'];
                    setState(() {
                      _sectionData[section]!.removeAt(index);
                    });
                  } else if (section == 'Projects') {
                    _startAdding(section);
                    _formControllers[section]?['title']?.text =
                        item['title'] ?? '';
                    _formControllers[section]?['url']?.text = item['url'] ?? '';
                    _formControllers[section]?['github']?.text =
                        item['github'] ?? '';
                    _projectTechTags = (item['tech'] ?? '')
                        .split(', ')
                        .where((s) => s.isNotEmpty)
                        .toList();
                    _projectDescController.document = quill.Document()
                      ..insert(0, item['description'] ?? '');
                    setState(() {
                      _sectionData[section]!.removeAt(index);
                    });
                  } else if (section == 'Certificates') {
                    _startAdding(section);
                    _formControllers[section]?['title']?.text =
                        item['title'] ?? '';
                    _formControllers[section]?['org']?.text = item['org'] ?? '';
                    _formControllers[section]?['id']?.text = item['id'] ?? '';
                    _formControllers[section]?['url']?.text = item['url'] ?? '';
                    setState(() {
                      _sectionData[section]!.removeAt(index);
                    });
                  }
                },
                child: Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: Colors.grey.shade400,
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _sectionData[section]!.removeAt(index);
                    if (_sectionData[section]!.isEmpty) {
                      _expanded[section] = false;
                    }
                  });
                },
                child: Icon(
                  Icons.delete_outline,
                  size: 18,
                  color: Colors.red.shade300,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInlineForm(String section) {
    if (section == 'About') {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(12),
            bottomRight: Radius.circular(12),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Rich Text Toolbar (flutter_quill 11.x syntax)
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
                color: Colors.white,
              ),
              child: quill.QuillSimpleToolbar(
                controller: _bioController,
                config: const quill.QuillSimpleToolbarConfig(
                  showFontFamily: false,
                  showFontSize: false,
                  showColorButton: false,
                  showBackgroundColorButton: false,
                  showClearFormat: false,
                  showStrikeThrough: false,
                  showInlineCode: false,
                  showCodeBlock: false,
                  showSearchButton: false,
                  showSubscript: false,
                  showSuperscript: false,
                  showListCheck: false,
                ),
              ),
            ),
            // Rich Text Editor Area (flutter_quill 11.x syntax)
            Container(
              height: 150,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(8),
                ),
                color: Colors.white,
              ),
              child: quill.QuillEditor.basic(
                controller: _bioController,
                config: const quill.QuillEditorConfig(padding: EdgeInsets.zero),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _cancelAdding(section),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.black54,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: () => _saveInlineForm(section),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text(
                          'Save',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (section == 'Work Experiences') {
      final controllers = _formControllers[section] ?? {};
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(12),
            bottomRight: Radius.circular(12),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Job Title & Company Name
            _buildCustomTextField('Job Title *', controllers['title']!),
            const SizedBox(height: 12),
            _buildCustomTextField('Company Name *', controllers['company']!),
            const SizedBox(height: 12),

            // Job Type Dropdown (Custom Expand/Collapse)
            Text(
              'Job Type *',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  // Tappable Header
                  GestureDetector(
                    onTap: () => setState(
                      () => _isJobTypeExpanded = !_isJobTypeExpanded,
                    ),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _workExpJobType ?? 'Select Job Type',
                            style: TextStyle(
                              color: _workExpJobType == null
                                  ? Colors.grey.shade400
                                  : Colors.black87,
                              fontSize: 14,
                            ),
                          ),
                          AnimatedRotation(
                            turns: _isJobTypeExpanded ? 0.5 : 0,
                            duration: const Duration(milliseconds: 200),
                            child: Icon(
                              Icons.keyboard_arrow_down,
                              color: Colors.grey.shade400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Expandable List
                  AnimatedSize(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    child: _isJobTypeExpanded
                        ? Container(
                            decoration: BoxDecoration(
                              border: Border(
                                top: BorderSide(color: Colors.grey.shade100),
                              ),
                            ),
                            child: Column(
                              children: _jobTypeOptions.map((type) {
                                final isSelected = type == _workExpJobType;
                                return InkWell(
                                  onTap: () {
                                    setState(() {
                                      _workExpJobType = type;
                                      _isJobTypeExpanded =
                                          false; // Auto-collapse on selection
                                    });
                                  },
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    color: isSelected
                                        ? AppColors.primary.withValues(
                                            alpha: 0.05,
                                          )
                                        : Colors.transparent,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          type,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: isSelected
                                                ? FontWeight.w600
                                                : FontWeight.normal,
                                            color: isSelected
                                                ? AppColors.primaryDark
                                                : Colors.black87,
                                          ),
                                        ),
                                        if (isSelected)
                                          const Icon(
                                            Icons.check,
                                            size: 16,
                                            color: AppColors.primaryDark,
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Start & End Dates
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Start Date *',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () => _selectDate(context, true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Text(
                            _workExpStartDate == null
                                ? 'Select Date'
                                : '${_workExpStartDate!.month}/${_workExpStartDate!.year}',
                            style: TextStyle(
                              color: _workExpStartDate == null
                                  ? Colors.grey.shade400
                                  : Colors.black87,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'End Date *',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _workExpIsCurrent
                              ? Colors.grey.shade400
                              : Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: _workExpIsCurrent
                            ? null
                            : () => _selectDate(context, false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: _workExpIsCurrent
                                ? Colors.grey.shade100
                                : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Text(
                            _workExpIsCurrent
                                ? 'Present'
                                : (_workExpEndDate == null
                                      ? 'Select Date'
                                      : '${_workExpEndDate!.month}/${_workExpEndDate!.year}'),
                            style: TextStyle(
                              color:
                                  (_workExpIsCurrent || _workExpEndDate == null)
                                  ? Colors.grey.shade400
                                  : Colors.black87,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Currently Working Here Checkbox
            Row(
              children: [
                SizedBox(
                  height: 24,
                  width: 24,
                  child: Checkbox(
                    value: _workExpIsCurrent,
                    activeColor: AppColors.primary,
                    onChanged: (val) => setState(() {
                      _workExpIsCurrent = val ?? false;
                      if (_workExpIsCurrent) _workExpEndDate = null;
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'I am currently working here',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Quill Editor for Description
            Text(
              'Description *',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
                color: Colors.white,
              ),
              child: quill.QuillSimpleToolbar(
                controller: _workExpDescController,
                config: const quill.QuillSimpleToolbarConfig(
                  showFontFamily: false,
                  showFontSize: false,
                  showColorButton: false,
                  showBackgroundColorButton: false,
                  showClearFormat: false,
                  showStrikeThrough: false,
                  showInlineCode: false,
                  showCodeBlock: false,
                  showSearchButton: false,
                  showSubscript: false,
                  showSuperscript: false,
                  showListCheck: false,
                ),
              ),
            ),
            Container(
              height: 120,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(8),
                ),
                color: Colors.white,
              ),
              child: quill.QuillEditor.basic(
                controller: _workExpDescController,
                config: const quill.QuillEditorConfig(padding: EdgeInsets.zero),
              ),
            ),
            const SizedBox(height: 16),

            // Save/Cancel Buttons
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _cancelAdding(section),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.black54,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: () => _saveInlineForm(section),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text(
                          'Save',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (section == 'Education') {
      final controllers = _formControllers[section] ?? {};
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(12),
            bottomRight: Radius.circular(12),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCustomTextField('School Name *', controllers['school']!),
            const SizedBox(height: 12),
            _buildCustomTextField('Degree *', controllers['degree']!),
            const SizedBox(height: 12),
            _buildCustomTextField('Major *', controllers['major']!),
            const SizedBox(height: 12),
            _buildCustomTextField('Grade', controllers['grade']!),
            const SizedBox(height: 12),

            // Start & End Dates
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Start Date *',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () => _selectEduDate(context, true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Text(
                            _eduStartDate == null
                                ? 'Select Date'
                                : '${_eduStartDate!.month}/${_eduStartDate!.year}',
                            style: TextStyle(
                              color: _eduStartDate == null
                                  ? Colors.grey.shade400
                                  : Colors.black87,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'End Date *',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _eduIsCurrent
                              ? Colors.grey.shade400
                              : Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: _eduIsCurrent
                            ? null
                            : () => _selectEduDate(context, false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: _eduIsCurrent
                                ? Colors.grey.shade100
                                : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Text(
                            _eduIsCurrent
                                ? 'Present'
                                : (_eduEndDate == null
                                      ? 'Select Date'
                                      : '${_eduEndDate!.month}/${_eduEndDate!.year}'),
                            style: TextStyle(
                              color: (_eduIsCurrent || _eduEndDate == null)
                                  ? Colors.grey.shade400
                                  : Colors.black87,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Currently Studying Here Checkbox
            Row(
              children: [
                SizedBox(
                  height: 24,
                  width: 24,
                  child: Checkbox(
                    value: _eduIsCurrent,
                    activeColor: AppColors.primary,
                    onChanged: (val) => setState(() {
                      _eduIsCurrent = val ?? false;
                      if (_eduIsCurrent) _eduEndDate = null;
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'I am currently studying here',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Quill Editor for Education Description
            Text(
              'Education Description *',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
                color: Colors.white,
              ),
              child: quill.QuillSimpleToolbar(
                controller: _eduDescController,
                config: const quill.QuillSimpleToolbarConfig(
                  showFontFamily: false,
                  showFontSize: false,
                  showColorButton: false,
                  showBackgroundColorButton: false,
                  showClearFormat: false,
                  showStrikeThrough: false,
                  showInlineCode: false,
                  showCodeBlock: false,
                  showSearchButton: false,
                  showSubscript: false,
                  showSuperscript: false,
                  showListCheck: false,
                ),
              ),
            ),
            Container(
              height: 120,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(8),
                ),
                color: Colors.white,
              ),
              child: quill.QuillEditor.basic(
                controller: _eduDescController,
                config: const quill.QuillEditorConfig(padding: EdgeInsets.zero),
              ),
            ),
            const SizedBox(height: 16),

            // Save/Cancel Buttons
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _cancelAdding(section),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.black54,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: () => _saveInlineForm(section),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text(
                          'Save',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (section == 'Skills') {
      final controllers = _formControllers[section] ?? {};
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(12),
            bottomRight: Radius.circular(12),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCustomTextField('Skill Name *', controllers['title']!),
            const SizedBox(height: 12),

            // Proficiency Dropdown
            _buildAnimatedDropdown(
              label: 'Proficiency Level *',
              currentValue: _skillProficiency,
              isExpanded: _isSkillProficiencyExpanded,
              options: _proficiencyOptions,
              onToggle: () => setState(
                () =>
                    _isSkillProficiencyExpanded = !_isSkillProficiencyExpanded,
              ),
              onSelect: (val) => setState(() {
                _skillProficiency = val;
                _isSkillProficiencyExpanded = false;
              }),
            ),
            const SizedBox(height: 12),

            // Category Dropdown
            _buildAnimatedDropdown(
              label: 'Skill Category *',
              currentValue: _skillCategory,
              isExpanded: _isSkillCategoryExpanded,
              options: _categoryOptions,
              onToggle: () => setState(
                () => _isSkillCategoryExpanded = !_isSkillCategoryExpanded,
              ),
              onSelect: (val) => setState(() {
                _skillCategory = val;
                _isSkillCategoryExpanded = false;
              }),
            ),
            const SizedBox(height: 12),

            _buildCustomTextField(
              'Experience (e.g. 3 Years)',
              controllers['experience']!,
            ),
            const SizedBox(height: 16),

            // Save/Cancel Buttons
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _cancelAdding(section),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.black54,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: () => _saveInlineForm(section),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text(
                          'Save',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (section == 'Projects') {
      final controllers = _formControllers[section] ?? {};
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(12),
            bottomRight: Radius.circular(12),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCustomTextField('Project Name *', controllers['title']!),
            const SizedBox(height: 12),

            // Technologies Used (Tags)
            Text(
              'Technologies Used *',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 6),
            if (_projectTechTags.isNotEmpty) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _projectTechTags
                    .map(
                      (tag) => GestureDetector(
                        onTap: () =>
                            setState(() => _projectTechTags.remove(tag)),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryDark,
                            borderRadius: BorderRadius.circular(
                              20,
                            ), // Gives it that pill/chip shape
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                tag,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.close,
                                size: 14,
                                color: Colors.white70,
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: TextField(
                      controller: _projectTechInputCtrl,
                      decoration: InputDecoration(
                        hintText: 'Add technology',
                        hintStyle: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 14,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                      ),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    if (_projectTechInputCtrl.text.trim().isNotEmpty) {
                      setState(() {
                        _projectTechTags.add(_projectTechInputCtrl.text.trim());
                        _projectTechInputCtrl.clear();
                      });
                    }
                  },
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: AppColors.primaryDark,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: Text(
                        'Add',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Quill Editor for Description
            Text(
              'Project Description *',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
                color: Colors.white,
              ),
              child: quill.QuillSimpleToolbar(
                controller: _projectDescController,
                config: const quill.QuillSimpleToolbarConfig(
                  showFontFamily: false,
                  showFontSize: false,
                  showColorButton: false,
                  showBackgroundColorButton: false,
                  showClearFormat: false,
                  showStrikeThrough: false,
                  showInlineCode: false,
                  showCodeBlock: false,
                  showSearchButton: false,
                  showSubscript: false,
                  showSuperscript: false,
                  showListCheck: false,
                ),
              ),
            ),
            Container(
              height: 120,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(8),
                ),
                color: Colors.white,
              ),
              child: quill.QuillEditor.basic(
                controller: _projectDescController,
                config: const quill.QuillEditorConfig(padding: EdgeInsets.zero),
              ),
            ),
            const SizedBox(height: 16),

            // Dates
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Start Date *',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () => _selectProjectDate(context, true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Text(
                            _projectStartDate == null
                                ? 'Select Date'
                                : '${_projectStartDate!.month}/${_projectStartDate!.year}',
                            style: TextStyle(
                              color: _projectStartDate == null
                                  ? Colors.grey.shade400
                                  : Colors.black87,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'End Date *',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _projectIsCurrent
                              ? Colors.grey.shade400
                              : Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: _projectIsCurrent
                            ? null
                            : () => _selectProjectDate(context, false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: _projectIsCurrent
                                ? Colors.grey.shade100
                                : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Text(
                            _projectIsCurrent
                                ? 'Present'
                                : (_projectEndDate == null
                                      ? 'Select Date'
                                      : '${_projectEndDate!.month}/${_projectEndDate!.year}'),
                            style: TextStyle(
                              color:
                                  (_projectIsCurrent || _projectEndDate == null)
                                  ? Colors.grey.shade400
                                  : Colors.black87,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            Row(
              children: [
                SizedBox(
                  height: 24,
                  width: 24,
                  child: Checkbox(
                    value: _projectIsCurrent,
                    activeColor: AppColors.primary,
                    onChanged: (val) => setState(() {
                      _projectIsCurrent = val ?? false;
                      if (_projectIsCurrent) _projectEndDate = null;
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'I am currently working here',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _buildCustomTextField('Project URL', controllers['url']!),
            const SizedBox(height: 12),
            _buildCustomTextField('GitHub URL', controllers['github']!),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _cancelAdding(section),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.black54,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: () => _saveInlineForm(section),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text(
                          'Save',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (section == 'Certificates') {
      final controllers = _formControllers[section] ?? {};
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(12),
            bottomRight: Radius.circular(12),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCustomTextField(
              'Certification Name *',
              controllers['title']!,
            ),
            const SizedBox(height: 12),
            _buildCustomTextField('Organization Name *', controllers['org']!),
            const SizedBox(height: 12),

            // Dates
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Issue Date *',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () => _selectCertDate(context, true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Text(
                            _certIssueDate == null
                                ? 'Select Date'
                                : '${_certIssueDate!.month}/${_certIssueDate!.year}',
                            style: TextStyle(
                              color: _certIssueDate == null
                                  ? Colors.grey.shade400
                                  : Colors.black87,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Expire Date *',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _certDoesNotExpire
                              ? Colors.grey.shade400
                              : Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: _certDoesNotExpire
                            ? null
                            : () => _selectCertDate(context, false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: _certDoesNotExpire
                                ? Colors.grey.shade100
                                : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Text(
                            _certDoesNotExpire
                                ? 'No Expiration'
                                : (_certExpireDate == null
                                      ? 'Select Date'
                                      : '${_certExpireDate!.month}/${_certExpireDate!.year}'),
                            style: TextStyle(
                              color:
                                  (_certDoesNotExpire ||
                                      _certExpireDate == null)
                                  ? Colors.grey.shade400
                                  : Colors.black87,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            Row(
              children: [
                SizedBox(
                  height: 24,
                  width: 24,
                  child: Checkbox(
                    value: _certDoesNotExpire,
                    activeColor: AppColors.primary,
                    onChanged: (val) => setState(() {
                      _certDoesNotExpire = val ?? false;
                      if (_certDoesNotExpire) _certExpireDate = null;
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'This credential does not expire',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
              ],
            ),
            const SizedBox(height: 16),

            _buildCustomTextField('Credential ID', controllers['id']!),
            const SizedBox(height: 12),
            _buildCustomTextField('Credential URL', controllers['url']!),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _cancelAdding(section),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.black54,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: () => _saveInlineForm(section),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(
                        child: Text(
                          'Save',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // Standard forms for other sections
    final fields = _getFieldsForSection(section);
    final controllers = _formControllers[section] ?? {};
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...fields.entries.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.value,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: TextField(
                      controller: controllers[e.key],
                      decoration: InputDecoration(
                        hintText: e.value.replaceAll(' *', ''),
                        hintStyle: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 14,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                      ),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _cancelAdding(section),
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.black54,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: () => _saveInlineForm(section),
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primaryDark,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: Text(
                        'Save',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- ADD THIS HELPER METHOD JUST BELOW _buildInlineForm ---
  Widget _buildCustomTextField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: label.replaceAll(' *', ''),
              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
  }

  void _showAIProfileGeneratorSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,

      isScrollControlled: true,

      backgroundColor: Colors.transparent,

      builder: (_) => const _AIProfileGeneratorSheet(),
    );
  }

  void _showOneClickResumeSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,

      isScrollControlled: true,

      backgroundColor: Colors.transparent,

      builder: (_) => const _OneClickResumeSheet(),
    );
  }
}

// IMPROVEMENT #9: AI Profile Generator Sheet

class _AIProfileGeneratorSheet extends StatefulWidget {
  const _AIProfileGeneratorSheet();

  @override
  State<_AIProfileGeneratorSheet> createState() =>
      _AIProfileGeneratorSheetState();
}

class _AIProfileGeneratorSheetState extends State<_AIProfileGeneratorSheet> {
  bool _isGenerating = false;

  double _progress = 0;

  Timer? _timer;

  void _startGeneration() {
    setState(() => _isGenerating = true);

    _timer = Timer.periodic(const Duration(milliseconds: 50), (t) {
      setState(() => _progress += 0.02);

      if (_progress >= 1.0) {
        t.cancel();

        _progress = 1.0;
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),

      padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),

      child: Column(
        mainAxisSize: MainAxisSize.min,

        children: [
          Container(
            width: 40,

            height: 4,

            decoration: BoxDecoration(
              color: Colors.grey.shade300,

              borderRadius: BorderRadius.circular(2),
            ),
          ),

          const SizedBox(height: 24),

          // Header
          Row(
            children: [
              Container(
                width: 48,

                height: 48,

                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryDark, AppColors.primary],
                  ),

                  borderRadius: BorderRadius.circular(12),
                ),

                child: const Icon(
                  Icons.person_add_outlined,

                  color: Colors.white,
                  size: 24,
                ),
              ),

              const SizedBox(width: 14),

              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      'AI Profile Generator',

                      style: TextStyle(
                        fontSize: 20,

                        fontWeight: FontWeight.w900,

                        color: Colors.black87,
                      ),
                    ),

                    Text(
                      'Build your perfect profile instantly',

                      style: TextStyle(fontSize: 13, color: Colors.grey),
                    ),
                  ],
                ),
              ),

              IconButton(
                icon: const Icon(Icons.close, color: Colors.black54),

                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Options
          _buildProfileOption(
            Icons.camera_alt_outlined,

            'Upload Photo',

            'Add a professional headshot',

            () {},
          ),

          _buildProfileOption(
            Icons.upload_file_outlined,

            'Import from Resume',

            'Auto-fill profile from your CV',

            () {},
          ),

          _buildProfileOption(
            Icons.link,

            'Import from LinkedIn',

            'Sync your LinkedIn profile',

            () {},
          ),

          const SizedBox(height: 16),

          // Big AI Generate button
          GestureDetector(
            onTap: _isGenerating ? null : _startGeneration,

            child: Container(
              width: double.infinity,

              padding: const EdgeInsets.all(20),

              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primaryDarkest, AppColors.primary],
                ),

                borderRadius: BorderRadius.circular(12),

                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),

                    blurRadius: 16,

                    offset: const Offset(0, 6),
                  ),
                ],
              ),

              child: _isGenerating
                  ? Column(
                      children: [
                        const Text(
                          'Generating your profile...',

                          style: TextStyle(
                            color: Colors.white,

                            fontWeight: FontWeight.bold,

                            fontSize: 16,
                          ),
                        ),

                        const SizedBox(height: 12),

                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),

                          child: LinearProgressIndicator(
                            value: _progress,

                            minHeight: 6,

                            backgroundColor: Colors.white.withValues(
                              alpha: 0.2,
                            ),

                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          _progress < 0.4
                              ? 'Analyzing your data...'
                              : _progress < 0.7
                              ? 'Crafting your bio...'
                              : _progress < 1.0
                              ? 'Optimizing for ATS...'
                              : '✓ Profile Generated!',

                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),

                            fontSize: 12,
                          ),
                        ),
                      ],
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,

                      children: [
                        Icon(Icons.auto_awesome, color: Colors.white, size: 20),

                        SizedBox(width: 10),

                        Text(
                          'Generate Full Profile with AI',

                          style: TextStyle(
                            color: Colors.white,

                            fontWeight: FontWeight.w800,

                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileOption(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,

      child: Container(
        margin: const EdgeInsets.only(bottom: 12),

        padding: const EdgeInsets.all(16),

        decoration: BoxDecoration(
          color: Colors.grey.shade50,

          borderRadius: BorderRadius.circular(12),

          border: Border.all(color: Colors.grey.shade200),
        ),

        child: Row(
          children: [
            Container(
              width: 44,

              height: 44,

              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),

                borderRadius: BorderRadius.circular(12),
              ),

              child: Icon(icon, color: AppColors.primaryDark, size: 22),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    title,

                    style: const TextStyle(
                      fontSize: 15,

                      fontWeight: FontWeight.bold,

                      color: Colors.black87,
                    ),
                  ),

                  Text(
                    subtitle,

                    style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),

            Icon(Icons.chevron_right, color: Colors.grey.shade400),
          ],
        ),
      ),
    );
  }
}

// One Click Resume Sheet

class _OneClickResumeSheet extends StatelessWidget {
  const _OneClickResumeSheet();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),

      padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),

      child: Column(
        mainAxisSize: MainAxisSize.min,

        children: [
          Container(
            width: 40,

            height: 4,

            decoration: BoxDecoration(
              color: Colors.grey.shade300,

              borderRadius: BorderRadius.circular(2),
            ),
          ),

          const SizedBox(height: 24),

          Container(
            width: double.infinity,

            padding: const EdgeInsets.all(24),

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

              borderRadius: BorderRadius.circular(12),
            ),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                const Text(
                  'One Click Resume ✨',

                  style: TextStyle(
                    color: Colors.white,

                    fontSize: 22,

                    fontWeight: FontWeight.w900,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  'Our AI analyzes top job postings and rewrites your resume to pass ATS filters and impress recruiters.',

                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),

                    fontSize: 13,

                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          _buildStep('1', 'AI scans your profile & work history'),

          _buildStep('2', 'Matches keywords from top job descriptions'),

          _buildStep('3', 'Generates an ATS-optimized resume'),

          _buildStep('4', 'Download & send in one tap'),

          const SizedBox(height: 20),

          GestureDetector(
            onTap: () {},

            child: Container(
              width: double.infinity,

              height: 56,

              decoration: BoxDecoration(
                color: AppColors.primaryDark,

                borderRadius: BorderRadius.circular(12),
              ),

              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,

                children: [
                  Icon(Icons.bolt, color: Colors.white, size: 20),

                  SizedBox(width: 8),

                  Text(
                    'Generate My Resume',

                    style: TextStyle(
                      color: Colors.white,

                      fontWeight: FontWeight.bold,

                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep(String num, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),

      child: Row(
        children: [
          Container(
            width: 28,

            height: 28,

            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),

              borderRadius: BorderRadius.circular(8),
            ),

            child: Center(
              child: Text(
                num,

                style: const TextStyle(
                  color: AppColors.primaryDark,

                  fontWeight: FontWeight.bold,

                  fontSize: 13,
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              text,

              style: const TextStyle(fontSize: 14, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}

// Add Item Sheet for expandable sections

class _AddItemSheet extends StatefulWidget {
  final String sectionName;

  final Function(Map<String, String>) onAdd;

  const _AddItemSheet({required this.sectionName, required this.onAdd});

  @override
  State<_AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends State<_AddItemSheet> {
  final Map<String, TextEditingController> _controllers = {};

  Map<String, String> get _fields {
    switch (widget.sectionName) {
      case 'Work Experiences':
        return {
          'title': 'Job Title *',

          'company': 'Company Name *',

          'duration': 'Duration (e.g. Jan 2022 - Dec 2023)',

          'description': 'Description',
        };

      case 'Education':
        return {
          'title': 'School / University *',

          'degree': 'Degree & Major *',

          'duration': 'Duration',

          'grade': 'Grade / GPA',
        };

      case 'Skills':
        return {
          'title': 'Skill Name *',

          'level': 'Proficiency (e.g. Expert, Intermediate)',

          'years': 'Years of Experience',
        };

      case 'Projects':
        return {
          'title': 'Project Name *',

          'tech': 'Technologies Used',

          'duration': 'Duration',

          'url': 'Project URL',
        };

      case 'Certificates':
        return {
          'title': 'Certification Name *',

          'org': 'Issuing Organization *',

          'date': 'Issue Date',

          'id': 'Credential ID',
        };

      default:
        return {'title': 'Title *', 'description': 'Description'};
    }
  }

  @override
  void initState() {
    super.initState();

    _fields.forEach((key, _) {
      _controllers[key] = TextEditingController();
    });
  }

  @override
  void dispose() {
    _controllers.values.forEach((c) => c.dispose());

    super.dispose();
  }

  void _save() {
    final data = <String, String>{};

    _controllers.forEach((key, ctrl) {
      if (ctrl.text.trim().isNotEmpty) {
        data[key] = ctrl.text.trim();
      }
    });

    if (data.isEmpty) return;

    widget.onAdd(data);

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),

      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),

        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Center(
              child: Container(
                width: 40,

                height: 4,

                decoration: BoxDecoration(
                  color: Colors.grey.shade300,

                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,

              children: [
                Text(
                  'Add ${widget.sectionName}',

                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                IconButton(
                  icon: const Icon(Icons.close),

                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),

            const SizedBox(height: 16),

            ..._fields.entries.map((e) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      e.value,

                      style: TextStyle(
                        fontSize: 13,

                        fontWeight: FontWeight.w600,

                        color: Colors.grey.shade700,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),

                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,

                        borderRadius: BorderRadius.circular(12),

                        border: Border.all(color: Colors.grey.shade200),
                      ),

                      child: TextField(
                        controller: _controllers[e.key],

                        decoration: InputDecoration(
                          hintText: e.value.replaceAll(' *', ''),

                          border: InputBorder.none,

                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 14,
                          ),
                        ),

                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 8),

            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),

                    child: Container(
                      height: 52,

                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,

                        borderRadius: BorderRadius.circular(12),
                      ),

                      child: const Center(
                        child: Text(
                          'Cancel',

                          style: TextStyle(
                            fontWeight: FontWeight.w600,

                            color: Colors.black54,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  flex: 2,

                  child: GestureDetector(
                    onTap: _save,

                    child: Container(
                      height: 52,

                      decoration: BoxDecoration(
                        color: AppColors.primaryDark,

                        borderRadius: BorderRadius.circular(12),
                      ),

                      child: const Center(
                        child: Text(
                          'Save',

                          style: TextStyle(
                            fontWeight: FontWeight.bold,

                            color: Colors.white,

                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================================

// UPGRADE BANNER CARD (Profile Screen entry point)

// ======================================================================

class _UpgradeBannerCard extends StatefulWidget {
  final VoidCallback onTap;
  const _UpgradeBannerCard({required this.onTap});

  @override
  State<_UpgradeBannerCard> createState() => _UpgradeBannerCardState();
}

class _UpgradeBannerCardState extends State<_UpgradeBannerCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _pulse = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (_, __) => GestureDetector(
        onTap: widget.onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(
                  alpha: 0.22 + _pulse.value * 0.28,
                ),
                blurRadius: 10 + _pulse.value * 14,
                spreadRadius: _pulse.value * 2,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      AppColors.primaryDarkest,
                      AppColors.primaryDark,
                      Color(0xFF1E7A52),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primary.withValues(
                      alpha: 0.25 + _pulse.value * 0.35,
                    ),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    // Gold premium icon with glowing bg circle
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(
                          alpha: 0.10 + _pulse.value * 0.06,
                        ),
                        border: Border.all(
                          color: const Color(0xFFFFD700)
                              .withValues(alpha: 0.4 + _pulse.value * 0.3),
                          width: 1,
                        ),
                      ),
                      child: const Icon(
                        Icons.workspace_premium_rounded,
                        color: Color(0xFFFFD700),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Plans & Credits',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              letterSpacing: 0.2,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Unlock AI search & unlimited applications',
                            style: TextStyle(
                              color: Colors.white60,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(
                              alpha: 0.4 + _pulse.value * 0.3,
                            ),
                            blurRadius: 6 + _pulse.value * 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Text(
                        'Upgrade',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Floating sparkle accents
              Positioned(
                top: 9,
                right: 88,
                child: Icon(
                  Icons.auto_awesome,
                  size: 11,
                  color: Colors.white.withValues(
                    alpha: 0.25 + _pulse.value * 0.55,
                  ),
                ),
              ),
              Positioned(
                bottom: 10,
                right: 100,
                child: Icon(
                  Icons.auto_awesome,
                  size: 7,
                  color: Colors.white.withValues(
                    alpha: 0.15 + _pulse.value * 0.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ======================================================================

// AI RESUME BANNER

// ======================================================================

class AIResumeBanner extends StatelessWidget {
  const AIResumeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary],

          begin: Alignment.topLeft,

          end: Alignment.bottomRight,
        ),

        borderRadius: BorderRadius.circular(12),

        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),

            blurRadius: 12,

            offset: const Offset(0, 6),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Get 3x more interviews.',

            style: TextStyle(
              color: Colors.white,

              fontSize: 22,

              fontWeight: FontWeight.bold,

              height: 1.2,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'Let our AI analyze and rewrite your resume in seconds to match top employer criteria.',

            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),

              fontSize: 14,

              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================================

// IMPROVEMENT #2 & #6: VERIFIED COMPANIES — Now "All Companies Hiring"

// ======================================================================

class VerifiedCompaniesSection extends StatelessWidget {
  const VerifiedCompaniesSection({super.key});

  @override
  Widget build(BuildContext context) {
    // Show first 5 companies from global list

    final displayed = allCompanies.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,

          children: [
            const Text(
              'Companies Hiring Now',

              style: TextStyle(
                fontSize: 20,

                fontWeight: FontWeight.bold,

                color: Colors.black87,
              ),
            ),

            GestureDetector(
              onTap: () => Navigator.push(
                context,

                MaterialPageRoute(
                  builder: (context) => const CompaniesListScreen(),
                ),
              ),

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

        SizedBox(
          height: 110,

          child: ListView.builder(
            scrollDirection: Axis.horizontal,

            clipBehavior: Clip.none,

            itemCount: displayed.length,

            itemBuilder: (context, index) {
              final company = displayed[index];

              return GestureDetector(
                onTap: () => Navigator.push(
                  context,

                  MaterialPageRoute(
                    builder: (context) =>
                        CompanyDetailScreen(companyName: company.name),
                  ),
                ),

                child: Container(
                  width: 125,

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
                      // IMPROVEMENT #6: Real logo

                      Container(
                        width: 48,

                        height: 48,

                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,

                          borderRadius: BorderRadius.circular(12),
                        ),

                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),

                          child: Image.network(
                            company.logoUrl,

                            fit: BoxFit.contain,

                            errorBuilder: (_, __, ___) => Center(
                              child: Text(
                                company.name[0],

                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,

                                  fontSize: 20,

                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                          ),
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
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ======================================================================

// TESTIMONIALS CAROUSEL

// ======================================================================

class TestimonialsCarousel extends StatefulWidget {
  const TestimonialsCarousel({super.key});

  @override
  State<TestimonialsCarousel> createState() => _TestimonialsCarouselState();
}

class _TestimonialsCarouselState extends State<TestimonialsCarousel> {
  final ScrollController _scrollController = ScrollController();

  Timer? _timer;

  int _currentIndex = 0;

  final List<Map<String, String>> testimonials = [
    {
      'quote': "NidusJob's AI fixed my resume in minutes. I got hired at FinEdge within two weeks!",

      'name': "Sarah M.",

      'role': "UI/UX Designer",
    },

    {
      'quote': "The smart matching actually works. It suggested a role I wouldn't have found otherwise.",

      'name': "David L.",

      'role': "Frontend Developer",
    },

    {
      'quote': "Best job platform out there. The AI recommendations are scary accurate.",

      'name': "Anita K.",

      'role': "Product Manager",
    },
  ];

  @override
  void initState() {
    super.initState();

    _startAutoScroll();
  }

  void _startAutoScroll() {
    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!_scrollController.hasClients) return;

      _currentIndex++;

      if (_currentIndex >= testimonials.length) {
        _currentIndex = 0;

        _scrollController.animateTo(
          0,

          duration: const Duration(milliseconds: 800),

          curve: Curves.fastOutSlowIn,
        );
      } else {
        final screenWidth = MediaQuery.of(context).size.width;

        final cardWidth = screenWidth - 48;

        _scrollController.animateTo(
          _currentIndex * (cardWidth + 16),

          duration: const Duration(milliseconds: 800),

          curve: Curves.fastOutSlowIn,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();

    _scrollController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cardWidth = MediaQuery.of(context).size.width - 48;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        const Text(
          'Success Stories',

          style: TextStyle(
            fontSize: 20,

            fontWeight: FontWeight.bold,

            color: Colors.black87,
          ),
        ),

        const SizedBox(height: 16),

        SizedBox(
          height: 140,

          child: ListView.builder(
            controller: _scrollController,

            scrollDirection: Axis.horizontal,

            clipBehavior: Clip.none,

            physics: const PageScrollPhysics(),

            itemCount: testimonials.length,

            itemBuilder: (context, index) {
              return Container(
                width: cardWidth,

                margin: const EdgeInsets.only(right: 16),

                padding: const EdgeInsets.all(20),

                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FA),

                  borderRadius: BorderRadius.circular(12),

                  border: Border.all(color: Colors.grey.shade200, width: 1.5),
                ),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    const Icon(
                      Icons.format_quote_rounded,

                      color: AppColors.primary,
                      size: 24,
                    ),

                    const SizedBox(height: 8),

                    Expanded(
                      child: Text(
                        '"${testimonials[index]['quote']}"',

                        style: TextStyle(
                          fontSize: 13,

                          color: Colors.grey.shade800,

                          fontStyle: FontStyle.italic,
                        ),

                        maxLines: 3,

                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Row(
                      children: [
                        Text(
                          testimonials[index]['name']!,

                          style: const TextStyle(
                            fontSize: 12,

                            fontWeight: FontWeight.bold,

                            color: Colors.black87,
                          ),
                        ),

                        const Text(' • ', style: TextStyle(color: Colors.grey)),

                        Text(
                          testimonials[index]['role']!,

                          style: TextStyle(
                            fontSize: 12,

                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ======================================================================

// QUICK ACTION PAGES

// ======================================================================

class RecommendedJobsPage extends StatelessWidget {
  const RecommendedJobsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      appBar: _buildSharedAppBar(context, 'Recommended Jobs'),

      body: ListView(
        padding: const EdgeInsets.all(20),

        children: const [
          MatchJobCard(
            company: 'APPLE',

            title: 'Junior Product Designer',

            meta: 'Onsite · Fulltime · \$5k – 10k',

            matchScore: '92%',

            logoUrl: 'https://logo.clearbit.com/apple.com',

            isSaved: false,
          ),

          MatchJobCard(
            company: 'META',

            title: 'Research Assistant',

            meta: 'Remote · Contract · \$4k – 8k',

            matchScore: '88%',

            logoUrl: 'https://logo.clearbit.com/meta.com',

            isSaved: true,
          ),

          MatchJobCard(
            company: 'STRIPE',

            title: 'Frontend Engineer',

            meta: 'Hybrid · Fulltime · \$8k – 14k',

            matchScore: '95%',

            logoUrl: 'https://logo.clearbit.com/stripe.com',

            isSaved: false,
          ),

          MatchJobCard(
            company: 'NOTION',

            title: 'Junior UI Designer',

            meta: 'Remote · Internship · \$2k – 4k',

            matchScore: '78%',

            logoUrl: 'https://logo.clearbit.com/notion.so',

            isSaved: false,
          ),
        ],
      ),
    );
  }
}

class SavedJobsPage extends StatelessWidget {
  const SavedJobsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      appBar: _buildSharedAppBar(context, 'Saved Jobs'),

      body: ListView(
        padding: const EdgeInsets.all(20),

        children: const [
          MatchJobCard(
            company: 'META',

            title: 'Research Assistant',

            meta: 'Remote · Contract · \$4k – 8k',

            matchScore: '88%',

            logoUrl: 'https://logo.clearbit.com/meta.com',

            isSaved: true,
          ),

          MatchJobCard(
            company: 'VERCEL',

            title: 'Frontend Intern',

            meta: 'Remote · Internship · \$3k – 5k',

            matchScore: '84%',

            logoUrl: 'https://logo.clearbit.com/vercel.com',

            isSaved: true,
          ),
        ],
      ),
    );
  }
}

class AppliedJobsPage extends StatelessWidget {
  const AppliedJobsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      appBar: _buildSharedAppBar(context, 'Applied Jobs'),

      body: ListView(
        padding: const EdgeInsets.all(20),

        children: const [
          StatusTimeline(),

          SizedBox(height: 24),

          AppliedJobCard(
            company: 'STRIPE',

            title: 'Frontend Engineer',

            status: 'Submitted',

            statusColor: Colors.green,

            logoUrl: 'https://logo.clearbit.com/stripe.com',
          ),

          AppliedJobCard(
            company: 'VERCEL',

            title: 'Frontend Intern',

            status: 'In Review',

            statusColor: Colors.orange,

            logoUrl: 'https://logo.clearbit.com/vercel.com',
          ),

          AppliedJobCard(
            company: 'LINEAR',

            title: 'Junior PM',

            status: 'Interview',

            statusColor: Colors.blue,

            logoUrl: 'https://logo.clearbit.com/linear.app',
          ),
        ],
      ),
    );
  }
}

class ExternalJobsPage extends StatelessWidget {
  const ExternalJobsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      appBar: _buildSharedAppBar(context, 'External Jobs'),

      body: ListView(
        padding: const EdgeInsets.all(20),

        children: const [
          MatchJobCard(
            company: 'GOOGLE',

            title: 'Software Engineer',

            meta: 'Hybrid · Fulltime · External\nRedirects to other website',

            matchScore: '90%',

            logoUrl: 'https://logo.clearbit.com/google.com',

            isSaved: false,
          ),
        ],
      ),
    );
  }
}

AppBar _buildSharedAppBar(BuildContext context, String title) {
  return AppBar(
    backgroundColor: Colors.white,
    elevation: 0,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back, color: Colors.black87),
      onPressed: () => Navigator.pop(context),
    ),
    title: Text(
      title,
      style: const TextStyle(
        color: Colors.black87,
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    ),
    actions: const [NotificationIconAction(hasBadge: true), SizedBox(width: 8)],
  );
}

// ======================================================================

// MATCH JOB CARD — Updated with logoUrl

// ======================================================================

class MatchJobCard extends StatelessWidget {
  final String company, title, meta, matchScore, logoUrl;

  final bool isSaved;

  const MatchJobCard({
    super.key,

    required this.company,

    required this.title,

    required this.meta,

    required this.matchScore,

    required this.logoUrl,

    required this.isSaved,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,

        children: [
          Container(
            width: 50,

            height: 50,

            decoration: BoxDecoration(
              color: Colors.grey.shade100,

              borderRadius: BorderRadius.circular(12),
            ),

            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),

              child: Image.network(
                logoUrl,

                fit: BoxFit.cover,

                errorBuilder: (_, __, ___) => Center(
                  child: Text(
                    company[0],

                    style: const TextStyle(
                      fontWeight: FontWeight.bold,

                      fontSize: 20,

                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  company,

                  style: TextStyle(
                    fontSize: 11,

                    fontWeight: FontWeight.w700,

                    letterSpacing: 1.2,

                    color: Colors.blueGrey.shade400,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  title,

                  style: const TextStyle(
                    fontSize: 16,

                    fontWeight: FontWeight.bold,

                    color: Color(0xFF0A1F24),
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  meta,

                  style: TextStyle(
                    fontSize: 12,

                    color: Colors.grey.shade500,

                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.end,

            children: [
              Text(
                matchScore,

                style: const TextStyle(
                  fontSize: 13,

                  fontWeight: FontWeight.w900,

                  color: AppColors.primaryDark,
                ),
              ),

              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(8),

                decoration: BoxDecoration(
                  color: isSaved ? AppColors.accentLight : Colors.grey.shade100,

                  borderRadius: BorderRadius.circular(12),
                ),

                child: Icon(
                  isSaved ? Icons.bookmark : Icons.bookmark_border,

                  color: isSaved ? AppColors.primaryDark : Colors.grey.shade500,

                  size: 20,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ======================================================================

// APPLIED JOB CARD

// ======================================================================

class AppliedJobCard extends StatelessWidget {
  final String company, title, status;

  final Color statusColor;

  final String logoUrl;

  const AppliedJobCard({
    super.key,

    required this.company,

    required this.title,

    required this.status,

    required this.statusColor,

    required this.logoUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,

        children: [
          Container(
            width: 50,

            height: 50,

            decoration: BoxDecoration(
              color: Colors.grey.shade100,

              borderRadius: BorderRadius.circular(12),
            ),

            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),

              child: Image.network(
                logoUrl,

                fit: BoxFit.cover,

                errorBuilder: (_, __, ___) => Center(
                  child: Text(
                    company[0],

                    style: const TextStyle(
                      fontWeight: FontWeight.bold,

                      fontSize: 20,

                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  company,

                  style: TextStyle(
                    fontSize: 11,

                    fontWeight: FontWeight.w700,

                    letterSpacing: 1.2,

                    color: Colors.blueGrey.shade400,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  title,

                  style: const TextStyle(
                    fontSize: 16,

                    fontWeight: FontWeight.bold,

                    color: Color(0xFF0A1F24),
                  ),
                ),

                const SizedBox(height: 8),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),

                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,

                    borderRadius: BorderRadius.circular(12),
                  ),

                  child: Row(
                    mainAxisSize: MainAxisSize.min,

                    children: [
                      Icon(Icons.circle, size: 8, color: statusColor),

                      const SizedBox(width: 6),

                      Text(
                        status,

                        style: TextStyle(
                          fontSize: 12,

                          fontWeight: FontWeight.w600,

                          color: Colors.blueGrey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 24),
        ],
      ),
    );
  }
}

// ======================================================================

// STATUS TIMELINE

// ======================================================================

class StatusTimeline extends StatelessWidget {
  const StatusTimeline({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          _buildNode('1', 'Submitted', true),

          _buildLine(true),

          _buildNode('2', 'In Review', true),

          _buildLine(false),

          _buildNode('3', 'Interview', false),

          _buildLine(false),

          _buildNode('4', 'Hired', false),
        ],
      ),
    );
  }

  Widget _buildNode(String step, String label, bool isActive) {
    return Column(
      children: [
        Container(
          width: 32,

          height: 32,

          decoration: BoxDecoration(
            color: isActive ? AppColors.accent : Colors.grey.shade100,

            shape: BoxShape.circle,

            border: Border.all(
              color: isActive ? Colors.transparent : Colors.grey.shade300,
            ),
          ),

          alignment: Alignment.center,

          child: Text(
            step,

            style: TextStyle(
              fontWeight: FontWeight.bold,

              color: isActive ? Colors.black87 : Colors.grey.shade500,
            ),
          ),
        ),

        const SizedBox(height: 8),

        Text(
          label,

          style: TextStyle(
            fontSize: 11,

            fontWeight: isActive ? FontWeight.bold : FontWeight.w500,

            color: isActive ? Colors.black87 : Colors.grey.shade500,
          ),
        ),
      ],
    );
  }

  Widget _buildLine(bool isActive) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(top: 15),

        height: 2,

        color: isActive ? AppColors.accent : Colors.grey.shade200,
      ),
    );
  }
}

// ======================================================================

// PROFILE PROGRESS BAR

// ======================================================================

class ProfileProgressBar extends StatelessWidget {
  final double progress;

  const ProfileProgressBar({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),

      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(12),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),

            blurRadius: 10,

            offset: const Offset(0, 4),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,

            children: [
              const Text(
                'Profile Completion',

                style: TextStyle(
                  fontSize: 16,

                  fontWeight: FontWeight.bold,

                  color: Colors.black87,
                ),
              ),

              Text(
                '${(progress * 100).toInt()}%',

                style: const TextStyle(
                  fontSize: 16,

                  fontWeight: FontWeight.bold,

                  color: AppColors.primary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Stack(
            children: [
              Container(
                height: 8,

                width: double.infinity,

                decoration: BoxDecoration(
                  color: Colors.grey.shade200,

                  borderRadius: BorderRadius.circular(8),
                ),
              ),

              AnimatedFractionallySizedBox(
                duration: const Duration(milliseconds: 1000),

                curve: Curves.easeOutCubic,

                widthFactor: progress,

                child: Container(
                  height: 8,

                  decoration: BoxDecoration(
                    color: AppColors.primary,

                    borderRadius: BorderRadius.circular(8),

                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.4),

                        blurRadius: 6,

                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            'Add your skills and experience to get better job matches.',

            style: TextStyle(
              fontSize: 13,

              color: Colors.grey.shade500,

              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class AnimatedFractionallySizedBox extends ImplicitlyAnimatedWidget {
  final double widthFactor;

  final Widget child;

  const AnimatedFractionallySizedBox({
    super.key,

    required this.widthFactor,

    required super.duration,

    super.curve,

    required this.child,
  });

  @override
  AnimatedWidgetBaseState<AnimatedFractionallySizedBox> createState() =>
      _AnimatedFractionallySizedBoxState();
}

class _AnimatedFractionallySizedBoxState
    extends AnimatedWidgetBaseState<AnimatedFractionallySizedBox> {
  Tween<double>? _widthFactorTween;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _widthFactorTween = visitor(
      _widthFactorTween,

      widget.widthFactor,

      (dynamic value) =>
          Tween<double>(begin: value as double, end: widget.widthFactor),
    ) as Tween<double>?;
  }

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,

      widthFactor: _widthFactorTween?.evaluate(animation),

      child: widget.child,
    );
  }
}

// ======================================================================

// GOOEY EDGE PHYSICS ENGINE & CLIPPER

// ======================================================================

enum Side { left, top, right, bottom }

class GooeyEdge extends ChangeNotifier {
  List<_GooeyPoint> points = [];

  Side side;

  double edgeTension = 0.01;

  double farEdgeTension = 0.0;

  double touchTension = 0.1;

  double pointTension = 0.25;

  double damping = 0.9;

  double maxTouchDistance = 0.15;

  int lastT = 0;

  FractionalOffset? touchOffset;

  GooeyEdge({int count = 10, this.side = Side.left}) {
    for (int i = 0; i < count; i++) {
      points.add(_GooeyPoint(0.0, i / (count - 1)));
    }
  }

  void reset() {
    for (var pt in points) {
      pt.x = pt.velX = pt.velY = 0.0;
    }
  }

  void applyTouchOffset([Offset? offset, Size size = Size.zero]) {
    if (offset == null) {
      touchOffset = null;

      return;
    }

    final fraction = FractionalOffset.fromOffsetAndSize(offset, size);

    if (side == Side.left) {
      touchOffset = fraction;
    } else if (side == Side.right) {
      touchOffset = FractionalOffset(1.0 - fraction.dx, 1.0 - fraction.dy);
    } else if (side == Side.top) {
      touchOffset = FractionalOffset(fraction.dy, 1.0 - fraction.dx);
    } else {
      touchOffset = FractionalOffset(1.0 - fraction.dy, fraction.dx);
    }
  }

  Path buildPath(Size size, {double margin = 0.0}) {
    if (points.isEmpty) return Path();

    Matrix4 mtx = _getTransform(size, margin);

    Path path = Path();

    int l = points.length;

    Offset pt = _GooeyPoint(-margin, 1.0).toOffset(mtx), pt1;

    path.moveTo(pt.dx, pt.dy);

    pt = _GooeyPoint(-margin, 0.0).toOffset(mtx);

    path.lineTo(pt.dx, pt.dy);

    pt = points[0].toOffset(mtx);

    path.lineTo(pt.dx, pt.dy);

    pt1 = points[1].toOffset(mtx);

    path.lineTo(pt.dx + (pt1.dx - pt.dx) / 2, pt.dy + (pt1.dy - pt.dy) / 2);

    for (int i = 2; i < l; i++) {
      pt = pt1;

      pt1 = points[i].toOffset(mtx);

      double midX = pt.dx + (pt1.dx - pt.dx) / 2;

      double midY = pt.dy + (pt1.dy - pt.dy) / 2;

      path.quadraticBezierTo(pt.dx, pt.dy, midX, midY);
    }

    path.lineTo(pt1.dx, pt1.dy);

    path.close();

    return path;
  }

  void tick(Duration duration) {
    if (points.isEmpty) return;

    int l = points.length;

    double t = math.min(1.5, (duration.inMilliseconds - lastT) / 1000 * 60);

    lastT = duration.inMilliseconds;

    double dampingT = math.pow(damping, t) as double;

    for (int i = 0; i < l; i++) {
      _GooeyPoint pt = points[i];

      pt.velX -= pt.x * edgeTension * t;

      pt.velX += (1.0 - pt.x) * farEdgeTension * t;

      if (touchOffset != null) {
        double ratio = math.max(
          0.0,

          1.0 - (pt.y - touchOffset!.dy).abs() / maxTouchDistance,
        );

        pt.velX += (touchOffset!.dx - pt.x) * touchTension * ratio * t;
      }

      if (i > 0) _addPointTension(pt, points[i - 1].x, t);

      if (i < l - 1) _addPointTension(pt, points[i + 1].x, t);

      pt.velX *= dampingT;
    }

    for (int i = 0; i < l; i++) {
      points[i].x += points[i].velX * t;
    }

    notifyListeners();
  }

  Matrix4 _getTransform(Size size, double margin) {
    bool vertical = side == Side.top || side == Side.bottom;

    double w = (vertical ? size.height : size.width) + margin * 2;

    double h = (vertical ? size.width : size.height) + margin * 2;

    Matrix4 mtx = Matrix4.identity()
      ..translate(-margin, 0.0)
      ..scale(w, h);

    if (side == Side.top) {
      mtx
        ..rotateZ(math.pi / 2)
        ..translate(0.0, -1.0);
    } else if (side == Side.right) {
      mtx
        ..rotateZ(math.pi)
        ..translate(-1.0, -1.0);
    } else if (side == Side.bottom) {
      mtx
        ..rotateZ(math.pi * 3 / 2)
        ..translate(-1.0, 0.0);
    }

    return mtx;
  }

  void _addPointTension(_GooeyPoint pt0, double x, double t) {
    pt0.velX += (x - pt0.x) * pointTension * t;
  }
}

class _GooeyPoint {
  double x;

  double y;

  double velX = 0.0;

  double velY = 0.0;

  _GooeyPoint([this.x = 0.0, this.y = 0.0]);

  Offset toOffset([Matrix4? transform]) {
    Offset o = Offset(x, y);

    if (transform == null) return o;

    return MatrixUtils.transformPoint(transform, o);
  }
}

class GooeyEdgeClipper extends CustomClipper<Path> {
  GooeyEdge edge;

  double margin;

  GooeyEdgeClipper(this.edge, {this.margin = 0.0}) : super();

  @override
  Path getClip(Size size) => edge.buildPath(size, margin: margin);

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => true;
}

// ======================================================================

// IMPROVEMENT #2 & #3: COMPANIES LIST SCREEN — All companies + extra info

// ======================================================================

class CompaniesListScreen extends StatefulWidget {
  const CompaniesListScreen({super.key});

  @override
  State<CompaniesListScreen> createState() => _CompaniesListScreenState();
}

class _CompaniesListScreenState extends State<CompaniesListScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  String _query = '';

  List<CompanyData> get _filtered => _query.isEmpty
      ? allCompanies
      : allCompanies
            .where(
              (c) =>
                  c.name.toLowerCase().contains(_query.toLowerCase()) ||
                  c.industry.toLowerCase().contains(_query.toLowerCase()),
            )
            .toList();

  @override
  void dispose() {
    _searchCtrl.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,

      body: Column(
        children: [
          SafeArea(
            bottom: false,

            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),

                        child: Container(
                          width: 40,

                          height: 40,

                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),

                            borderRadius: BorderRadius.circular(12),
                          ),

                          child: const Icon(
                            Icons.arrow_back,

                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),

                      const Spacer(),

                      const NotificationIconAction(color: Colors.white),
                    ],
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'Hiring Companies',

                    style: TextStyle(
                      color: Colors.white,

                      fontSize: 30,

                      fontWeight: FontWeight.w900,

                      height: 1.1,

                      letterSpacing: -0.5,
                    ),
                  ),

                  const SizedBox(height: 20),

                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),

                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),

                      borderRadius: BorderRadius.circular(12),

                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                        width: 1,
                      ),
                    ),

                    child: Row(
                      children: [
                        Icon(
                          Icons.search,

                          color: Colors.white.withValues(alpha: 0.6),

                          size: 22,
                        ),

                        const SizedBox(width: 12),

                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,

                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                            ),

                            decoration: InputDecoration(
                              hintText: 'Search companies...',

                              hintStyle: TextStyle(
                                color: Colors.white.withValues(alpha: 0.4),

                                fontSize: 15,
                              ),

                              border: InputBorder.none,

                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                            ),

                            onChanged: (v) => setState(() => _query = v),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF5F7F6),

                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(32),

                  topRight: Radius.circular(32),
                ),
              ),

              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(32),

                  topRight: Radius.circular(32),
                ),

                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),

                  itemCount: _filtered.length,

                  itemBuilder: (context, index) {
                    return _CompanyListTile(
                      company: _filtered[index],

                      onTap: () => Navigator.push(
                        context,

                        MaterialPageRoute(
                          builder: (_) => CompanyDetailScreen(
                            companyName: _filtered[index].name,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// IMPROVEMENT #3: Enhanced company list tile

class _CompanyListTile extends StatefulWidget {
  final CompanyData company;

  final VoidCallback onTap;

  const _CompanyListTile({required this.company, required this.onTap});

  @override
  State<_CompanyListTile> createState() => _CompanyListTileState();
}

class _CompanyListTileState extends State<_CompanyListTile> {
  bool _isSaved = false;

  @override
  void initState() {
    super.initState();

    _isSaved = widget.company.isSaved;
  }

  @override
  Widget build(BuildContext context) {
    final hasJobs = widget.company.jobs > 0;

    return GestureDetector(
      onTap: widget.onTap,

      child: Container(
        margin: const EdgeInsets.only(bottom: 14),

        padding: const EdgeInsets.all(16),

        decoration: BoxDecoration(
          color: Colors.white,

          borderRadius: BorderRadius.circular(12),

          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),

              blurRadius: 12,

              offset: const Offset(0, 4),
            ),
          ],
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Row(
              children: [
                // IMPROVEMENT #6: Real logo

                Container(
                  width: 56,

                  height: 56,

                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,

                    borderRadius: BorderRadius.circular(12),
                  ),

                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),

                    child: Image.network(
                      widget.company.logoUrl,

                      fit: BoxFit.contain,

                      errorBuilder: (_, __, ___) => Center(
                        child: Text(
                          widget.company.name[0],

                          style: const TextStyle(
                            fontWeight: FontWeight.bold,

                            fontSize: 22,

                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        widget.company.name,

                        style: const TextStyle(
                          fontSize: 16,

                          fontWeight: FontWeight.bold,

                          color: Colors.black87,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Row(
                        children: [
                          Text(
                            widget.company.industry,

                            style: TextStyle(
                              fontSize: 13,

                              color: Colors.grey.shade500,

                              fontWeight: FontWeight.w500,
                            ),
                          ),

                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),

                            child: Icon(
                              Icons.circle,

                              size: 3,
                              color: Colors.grey.shade400,
                            ),
                          ),

                          Icon(
                            Icons.location_on_outlined,

                            size: 13,
                            color: Colors.grey.shade400,
                          ),

                          const SizedBox(width: 2),

                          Text(
                            widget.company.location,

                            style: TextStyle(
                              fontSize: 12,

                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // IMPROVEMENT #3: Save button
                GestureDetector(
                  onTap: () => setState(() => _isSaved = !_isSaved),

                  child: Container(
                    padding: const EdgeInsets.all(8),

                    decoration: BoxDecoration(
                      color: _isSaved
                          ? AppColors.primary.withValues(alpha: 0.12)
                          : Colors.grey.shade100,

                      borderRadius: BorderRadius.circular(8),
                    ),

                    child: Icon(
                      _isSaved ? Icons.bookmark : Icons.bookmark_border,

                      color: _isSaved
                          ? AppColors.primaryDark
                          : Colors.grey.shade400,

                      size: 18,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // IMPROVEMENT #3: Extra info row
            Row(
              children: [
                _InfoChip(
                  icon: Icons.people_outline,

                  label: widget.company.size,
                ),

                const SizedBox(width: 8),

                _InfoChip(
                  icon: Icons.work_outline,

                  label: hasJobs ? '${widget.company.jobs} Open' : 'No Jobs',

                  color: hasJobs ? AppColors.primaryDark : null,
                ),

                const Spacer(),

                // IMPROVEMENT #3: Visit website button
                GestureDetector(
                  onTap: () async {
                    final uri = Uri.parse(widget.company.website);

                    if (await canLaunchUrl(uri)) {
                      await launchUrl(
                        uri,

                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },

                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),

                    decoration: BoxDecoration(
                      color: AppColors.primaryDark,

                      borderRadius: BorderRadius.circular(8),
                    ),

                    child: const Row(
                      mainAxisSize: MainAxisSize.min,

                      children: [
                        Icon(Icons.open_in_new, size: 12, color: Colors.white),

                        SizedBox(width: 4),

                        Text(
                          'Visit',

                          style: TextStyle(
                            color: Colors.white,

                            fontSize: 12,

                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;

  final String label;

  final Color? color;

  const _InfoChip({required this.icon, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),

      decoration: BoxDecoration(
        color: (color ?? Colors.grey.shade600).withValues(alpha: 0.08),

        borderRadius: BorderRadius.circular(8),
      ),

      child: Row(
        mainAxisSize: MainAxisSize.min,

        children: [
          Icon(icon, size: 12, color: color ?? Colors.grey.shade600),

          const SizedBox(width: 4),

          Text(
            label,

            style: TextStyle(
              fontSize: 11,

              fontWeight: FontWeight.w600,

              color: color ?? Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================================

// COMPANY DETAIL SCREEN

// ======================================================================

class CompanyDetailScreen extends StatelessWidget {
  final String companyName;

  const CompanyDetailScreen({super.key, required this.companyName});

  static const List<Map<String, dynamic>> _benefits = [
    {'icon': Icons.attach_money, 'label': 'Competitive Salary'},

    {'icon': Icons.lightbulb_outline, 'label': 'Dynamic Environment'},

    {'icon': Icons.trending_up, 'label': 'Career Growth'},

    {'icon': Icons.calendar_view_week, 'label': 'Weekly Holiday'},

    {'icon': Icons.workspace_premium, 'label': 'Performance Bonuses'},

    {'icon': Icons.medical_services_outlined, 'label': 'Sick Leave'},

    {'icon': Icons.flight_takeoff, 'label': 'Annual Leave'},

    {'icon': Icons.card_giftcard, 'label': 'Festival Bonus'},
  ];

  CompanyData get _companyData {
    return allCompanies.firstWhere(
      (c) => c.name == companyName,

      orElse: () => CompanyData(
        name: companyName,

        industry: 'Technology',

        logoUrl: 'https://logo.clearbit.com/${companyName.toLowerCase()}.com',

        jobs: 0,

        size: '11–50',

        location: 'Remote',

        website: 'https://${companyName.toLowerCase()}.com',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final company = _companyData;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F6),

      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 220,

            pinned: true,

            backgroundColor: AppColors.primaryDark,

            leading: GestureDetector(
              onTap: () => Navigator.pop(context),

              child: Container(
                margin: const EdgeInsets.all(8),

                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),

                  borderRadius: BorderRadius.circular(8),
                ),

                child: const Icon(
                  Icons.arrow_back,

                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),

            actions: [
              Container(
                margin: const EdgeInsets.all(8),

                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),

                  borderRadius: BorderRadius.circular(8),
                ),

                child: IconButton(
                  icon: const Icon(
                    Icons.bookmark_border,

                    color: Colors.white,
                    size: 20,
                  ),

                  onPressed: () {},

                  padding: EdgeInsets.zero,
                ),
              ),

              const NotificationIconAction(color: Colors.white),
            ],

            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,

                children: [
                  Container(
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
                  ),

                  Positioned(
                    top: -40,

                    right: -40,

                    child: Container(
                      width: 200,

                      height: 200,

                      decoration: BoxDecoration(
                        shape: BoxShape.circle,

                        color: AppColors.primary.withValues(alpha: 0.12),
                      ),
                    ),
                  ),

                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        mainAxisAlignment: MainAxisAlignment.end,

                        children: [
                          Row(
                            children: [
                              // IMPROVEMENT #6: Logo

                              Container(
                                width: 64,

                                height: 64,

                                decoration: BoxDecoration(
                                  color: Colors.white,

                                  borderRadius: BorderRadius.circular(18),

                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.2,
                                      ),

                                      blurRadius: 16,

                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),

                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(18),

                                  child: Padding(
                                    padding: const EdgeInsets.all(8),

                                    child: Image.network(
                                      company.logoUrl,

                                      fit: BoxFit.contain,

                                      errorBuilder: (_, __, ___) => Center(
                                        child: Text(
                                          companyName.isNotEmpty
                                              ? companyName[0]
                                              : 'C',

                                          style: const TextStyle(
                                            color: AppColors.primary,

                                            fontSize: 28,

                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(width: 16),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,

                                  children: [
                                    Text(
                                      companyName,

                                      style: const TextStyle(
                                        color: Colors.white,

                                        fontSize: 22,

                                        fontWeight: FontWeight.w900,

                                        letterSpacing: -0.3,
                                      ),
                                    ),

                                    const SizedBox(height: 4),

                                    Row(
                                      children: [
                                        // Container(

                                        //   padding:

                                        //       const EdgeInsets.symmetric(

                                        //           horizontal: 8, vertical: 3),

                                        //   decoration: BoxDecoration(

                                        //       color: AppColors.primary

                                        //           .withValues(alpha: 0.25),

                                        //       borderRadius:

                                        //           BorderRadius.circular(6)),

                                        //   child: const Text('Verified ✓',

                                        //       style: TextStyle(

                                        //           color: AppColors.primary,

                                        //           fontSize: 11,

                                        //           fontWeight:

                                        //               FontWeight.bold)),

                                        // ),

                                        // const SizedBox(width: 8),
                                        Text(
                                          company.industry,

                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.7,
                                            ),

                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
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
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Row(
                    children: [
                      _StatPill(
                        icon: Icons.people_outline,

                        label: company.size,
                      ),

                      const SizedBox(width: 10),

                      _StatPill(
                        icon: Icons.location_on_outlined,

                        label: company.location,
                      ),

                      const SizedBox(width: 10),

                      _StatPill(
                        icon: Icons.work_outline,

                        label: '${company.jobs} Jobs',
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: _PrimaryButton(
                          label: 'Follow',

                          icon: Icons.add,

                          onTap: () {},
                        ),
                      ),

                      const SizedBox(width: 10),

                      _IconAction(icon: Icons.share_outlined),

                      const SizedBox(width: 10),

                      // IMPROVEMENT #3: Visit website in detail
                      GestureDetector(
                        onTap: () async {
                          final uri = Uri.parse(company.website);

                          if (await canLaunchUrl(uri)) {
                            await launchUrl(
                              uri,

                              mode: LaunchMode.externalApplication,
                            );
                          }
                        },

                        child: Container(
                          width: 50,

                          height: 50,

                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),

                            borderRadius: BorderRadius.circular(12),

                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.3),
                            ),
                          ),

                          child: const Icon(
                            Icons.open_in_new,

                            size: 20,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  Row(
                    children: [
                      _StatCard(
                        title: 'Founded',

                        value: '2024',

                        icon: Icons.calendar_today_outlined,
                      ),

                      const SizedBox(width: 12),

                      _StatCard(
                        title: 'Size',

                        value: company.size.split('–')[0],

                        icon: Icons.people_outline,
                      ),

                      const SizedBox(width: 12),

                      _StatCard(
                        title: 'Open Jobs',

                        value: '${company.jobs}',

                        icon: Icons.work_outline,
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  _SectionLabel(label: 'About'),

                  _ContentBlock(
                    child: Text(
                      'AI-ready Workforce Management Platform for Growing Businesses. All-in-one HR & Workforce Management SaaS designed for scaling companies that need clarity, speed, and control.',

                      style: TextStyle(
                        color: const Color(0xFF444D56),

                        height: 1.65,

                        fontSize: 14.5,
                      ),
                    ),
                  ),

                  _SectionLabel(label: 'Benefits'),

                  Wrap(
                    spacing: 10,

                    runSpacing: 10,

                    children: _benefits
                        .map(
                          (b) => _BenefitChip(
                            icon: b['icon'] as IconData,

                            label: b['label'] as String,
                          ),
                        )
                        .toList(),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Helper widgets for CompanyDetailScreen

class _StatPill extends StatelessWidget {
  final IconData icon;

  final String label;

  const _StatPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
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
              child: Text(
                label,

                style: const TextStyle(
                  fontSize: 11,

                  fontWeight: FontWeight.w600,

                  color: Colors.black87,
                ),

                maxLines: 1,

                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;

  final IconData icon;

  final VoidCallback onTap;

  const _PrimaryButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,

      child: Container(
        height: 50,

        decoration: BoxDecoration(
          color: AppColors.primaryDark,

          borderRadius: BorderRadius.circular(12),
        ),

        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            Icon(icon, color: Colors.white, size: 18),

            const SizedBox(width: 8),

            Text(
              label,

              style: const TextStyle(
                color: Colors.white,

                fontWeight: FontWeight.bold,

                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData icon;

  const _IconAction({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,

      height: 50,

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: Colors.grey.shade200),
      ),

      child: Icon(icon, size: 20, color: Colors.black87),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title, value;

  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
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

                color: AppColors.primaryDark,
              ),
            ),

            const SizedBox(height: 2),

            Text(
              title,

              style: TextStyle(
                fontSize: 11,

                color: Colors.grey.shade500,

                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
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

            height: 20,

            decoration: BoxDecoration(
              color: AppColors.primary,

              borderRadius: BorderRadius.circular(2),
            ),
          ),

          const SizedBox(width: 10),

          Text(
            label,

            style: const TextStyle(
              fontSize: 18,

              fontWeight: FontWeight.w800,

              color: AppColors.primaryDark,

              letterSpacing: -0.3,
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

      margin: const EdgeInsets.only(bottom: 28),

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: Colors.grey.shade100),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),

            blurRadius: 8,

            offset: const Offset(0, 3),
          ),
        ],
      ),

      child: child,
    );
  }
}

class _BenefitChip extends StatelessWidget {
  final IconData icon;

  final String label;

  const _BenefitChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),

      decoration: BoxDecoration(
        color: AppColors.background,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: AppColors.cardBorder),
      ),

      child: Row(
        mainAxisSize: MainAxisSize.min,

        children: [
          Icon(icon, size: 15, color: AppColors.primaryDark),

          const SizedBox(width: 7),

          Text(
            label,

            style: const TextStyle(
              fontSize: 13,

              fontWeight: FontWeight.w600,

              color: AppColors.primaryDark,
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================================

// SIGN UP SCREEN

// ======================================================================

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _nameCtrl = TextEditingController();

  final _phoneCtrl = TextEditingController();

  final _emailCtrl = TextEditingController();

  final _passwordCtrl = TextEditingController();

  final _confirmCtrl = TextEditingController();

  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _phoneFocusNode = FocusNode();
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();
  final FocusNode _confirmFocusNode = FocusNode();

  bool _passwordVisible = false;

  bool _confirmVisible = false;

  bool _agreed = false;

  @override
  void dispose() {
    _nameCtrl.dispose();

    _phoneCtrl.dispose();

    _emailCtrl.dispose();

    _passwordCtrl.dispose();

    _confirmCtrl.dispose();

    _nameFocusNode.dispose();
    _phoneFocusNode.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _confirmFocusNode.dispose();

    super.dispose();
  }

  void _handleSignUp() {
    if (!_agreed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please agree to the Terms & Privacy Policy'),

          backgroundColor: Colors.red,
        ),
      );

      return;
    }

    if (_passwordCtrl.text != _confirmCtrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Passwords do not match'),

          backgroundColor: Colors.red,
        ),
      );

      return;
    }

    // Mock signup → onboarding

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const OnboardingScreen(),

        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),

        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        backgroundColor: Colors.white,

        elevation: 0,

        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),

          onPressed: () => Navigator.pop(context),
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              // Header

              const Text(
                'Create Account',

                style: TextStyle(
                  fontSize: 32,

                  fontWeight: FontWeight.w900,

                  color: AppColors.primaryDark,

                  letterSpacing: -0.5,
                ),
              ),

              const SizedBox(height: 8),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),

                decoration: BoxDecoration(
                  color: AppColors.background,

                  borderRadius: BorderRadius.circular(8),

                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                ),

                child: const Row(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    Icon(
                      Icons.person_search_outlined,

                      size: 14,
                      color: AppColors.primaryDark,
                    ),

                    SizedBox(width: 6),

                    Text(
                      'Sign Up As a Job Seeker',

                      style: TextStyle(
                        fontSize: 12,

                        fontWeight: FontWeight.w700,

                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              Text(
                'Let AI find the right job for you.',

                style: TextStyle(
                  fontSize: 14,

                  color: Colors.grey.shade600,

                  height: 1.5,
                ),
              ),

              const SizedBox(height: 32),

              // Full Name
              _buildLabel('Full Name'),

              _buildField(
                controller: _nameCtrl,

                hint: 'John Doe',

                icon: Icons.person_outline,
                focusNode: _nameFocusNode,
              ),

              const SizedBox(height: 18),

              // Phone
              _buildLabel('Phone Number'),

              _buildField(
                controller: _phoneCtrl,

                hint: '+880 1XXX-XXXXXX',

                icon: Icons.phone_outlined,
                focusNode: _phoneFocusNode,

                keyboardType: TextInputType.phone,
              ),

              const SizedBox(height: 18),

              // Email
              _buildLabel('Email Address'),

              _buildField(
                controller: _emailCtrl,

                hint: 'john@example.com',

                icon: Icons.email_outlined,
                focusNode: _emailFocusNode,

                keyboardType: TextInputType.emailAddress,
              ),

              const SizedBox(height: 18),

              // Password
              _buildLabel('Password'),

              _buildPasswordField(
                controller: _passwordCtrl,

                hint: '••••••••',

                visible: _passwordVisible,
                focusNode: _passwordFocusNode,

                onToggle: () =>
                    setState(() => _passwordVisible = !_passwordVisible),
              ),

              const SizedBox(height: 18),

              // Confirm Password
              _buildLabel('Confirm Password'),

              _buildPasswordField(
                controller: _confirmCtrl,

                hint: '••••••••',

                visible: _confirmVisible,
                focusNode: _confirmFocusNode,

                onToggle: () =>
                    setState(() => _confirmVisible = !_confirmVisible),
              ),

              const SizedBox(height: 20),

              // Terms agreement
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  GestureDetector(
                    onTap: () => setState(() => _agreed = !_agreed),

                    child: Container(
                      width: 22,

                      height: 22,

                      margin: const EdgeInsets.only(top: 2),

                      decoration: BoxDecoration(
                        color: _agreed
                            ? AppColors.primaryDark
                            : Colors.transparent,

                        borderRadius: BorderRadius.circular(6),

                        border: Border.all(
                          color: _agreed
                              ? AppColors.primaryDark
                              : Colors.grey.shade400,

                          width: 1.5,
                        ),
                      ),

                      child: _agreed
                          ? const Icon(
                              Icons.check,

                              size: 14,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(
                          fontSize: 13,

                          color: Colors.grey.shade700,

                          height: 1.5,
                        ),

                        children: [
                          const TextSpan(text: 'I agree with the '),

                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,

                            child: GestureDetector(
                              onTap: () => Navigator.push(
                                context,

                                MaterialPageRoute(
                                  builder: (_) => const TermsScreen(),
                                ),
                              ),

                              child: const Text(
                                'Terms',

                                style: TextStyle(
                                  color: AppColors.primaryDark,

                                  fontWeight: FontWeight.bold,

                                  fontSize: 13,

                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ),

                          const TextSpan(text: ' and '),

                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,

                            child: GestureDetector(
                              onTap: () => Navigator.push(
                                context,

                                MaterialPageRoute(
                                  builder: (_) => const PrivacyScreen(),
                                ),
                              ),

                              child: const Text(
                                'Privacy Policy',

                                style: TextStyle(
                                  color: AppColors.primaryDark,

                                  fontWeight: FontWeight.bold,

                                  fontSize: 13,

                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // Sign Up button
              GestureDetector(
                onTap: _handleSignUp,

                child: Container(
                  width: double.infinity,

                  height: 56,

                  decoration: BoxDecoration(
                    color: _agreed
                        ? AppColors.primaryDark
                        : Colors.grey.shade300,

                    borderRadius: BorderRadius.circular(12),
                  ),

                  child: const Center(
                    child: Text(
                      'Sign Up',

                      style: TextStyle(
                        color: Colors.white,

                        fontSize: 16,

                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Divider
              Row(
                children: [
                  Expanded(child: Divider(color: Colors.grey.shade300)),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),

                    child: Text(
                      'Or continue with',

                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 13,
                      ),
                    ),
                  ),

                  Expanded(child: Divider(color: Colors.grey.shade300)),
                ],
              ),

              const SizedBox(height: 20),

              // Social buttons
              Row(
                children: [
                  Expanded(
                    child: _buildSocialButton(
                      label: 'Google',

                      icon: Icons.g_mobiledata,

                      iconSize: 32,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: _buildSocialButton(
                      label: 'LinkedIn',

                      icon: Icons.business_center_outlined,

                      iconSize: 20,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // Login link
              Center(
                child: RichText(
                  text: TextSpan(
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade700),

                    children: [
                      const TextSpan(text: 'Already have an account? '),

                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,

                        child: GestureDetector(
                          onTap: () => Navigator.pop(context),

                          child: const Text(
                            'Login',

                            style: TextStyle(
                              color: AppColors.primaryDark,

                              fontWeight: FontWeight.bold,

                              fontSize: 14,

                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),

      child: Text(
        text,

        style: const TextStyle(
          fontSize: 14,

          fontWeight: FontWeight.w700,

          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,

    required String hint,

    required IconData icon,
    required FocusNode focusNode,

    TextInputType keyboardType = TextInputType.text,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),

      decoration: BoxDecoration(
        color: Colors.grey.shade50,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(
          color: focusNode.hasFocus ? AppColors.primary : Colors.grey.shade200,
          width: focusNode.hasFocus ? 2.0 : 1.5,
        ),
        boxShadow: focusNode.hasFocus
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),

      child: Row(
        children: [
          Icon(
            icon,
            color: focusNode.hasFocus
                ? AppColors.primary
                : Colors.grey.shade500,
            size: 22,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: TextField(
              controller: controller,

              focusNode: focusNode,

              keyboardType: keyboardType,

              decoration: InputDecoration(
                hintText: hint,

                hintStyle: TextStyle(color: AppColors.grey400),

                border: InputBorder.none,

                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),

              style: TextStyle(fontSize: 15, color: AppColors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,

    required String hint,

    required bool visible,
    required FocusNode focusNode,

    required VoidCallback onToggle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),

      decoration: BoxDecoration(
        color: Colors.grey.shade50,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(
          color: focusNode.hasFocus ? AppColors.primary : Colors.grey.shade200,
          width: focusNode.hasFocus ? 2.0 : 1.5,
        ),
        boxShadow: focusNode.hasFocus
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),

      child: Row(
        children: [
          Icon(
            Icons.lock_outline,
            color: focusNode.hasFocus
                ? AppColors.primary
                : Colors.grey.shade500,
            size: 22,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: TextField(
              controller: controller,

              obscureText: !visible,
              focusNode: focusNode,

              decoration: InputDecoration(
                hintText: hint,

                hintStyle: TextStyle(color: AppColors.grey400),

                border: InputBorder.none,

                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),

              style: TextStyle(fontSize: 15, color: AppColors.black87),
            ),
          ),

          GestureDetector(
            onTap: onToggle,

            child: Icon(
              visible ? Icons.visibility_off : Icons.visibility,

              color: focusNode.hasFocus
                  ? AppColors.primary
                  : Colors.grey.shade500,

              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSocialButton({
    required String label,

    required IconData icon,

    double iconSize = 24,
  }) {
    return Container(
      height: 52,

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: Colors.grey.shade300, width: 1.5),
      ),

      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,

        children: [
          Icon(icon, size: iconSize, color: Colors.black87),

          const SizedBox(width: 8),

          Text(
            label,

            style: const TextStyle(
              color: Colors.black87,

              fontSize: 15,

              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================================

// TERMS & CONDITIONS SCREEN

// ======================================================================

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        backgroundColor: Colors.white,

        elevation: 0,

        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),

          onPressed: () => Navigator.pop(context),
        ),

        title: const Text(
          'Terms & Conditions',

          style: TextStyle(
            color: Colors.black87,

            fontSize: 18,

            fontWeight: FontWeight.bold,
          ),
        ),

        actions: const [
          NotificationIconAction(hasBadge: true),

          SizedBox(width: 8),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const _LegalHeader(
              title: 'NidusJob Terms & Conditions',

              intro: 'Welcome to NidusJob. By accessing or using our website (www.nidusjob.com) and services, you agree to comply with and be bound by the following Terms & Conditions. Please read them carefully before using the platform. If you do not agree with any part of these terms, you must not use our website or services.',
            ),

            _LegalContact(),

            _LegalSection(
              title: 'Acceptance of Terms',

              body: 'By accessing or using NidusJob, you confirm that you have read, understood, and agreed to these Terms & Conditions, along with our Privacy Policy. These terms apply to all users of the platform, including job seekers, employers, recruiters, and visitors.',
            ),

            _LegalSection(
              title: 'Services Provided',

              body: 'NidusJob is an online job and recruitment platform that enables:',

              bullets: [
                'Job seekers to create profiles and apply for jobs',

                'Employers and recruiters to post jobs and manage applications',

                'Communication between employers and candidates',

                'Recruitment tools, job alerts, and related hiring services',
              ],

              footer: 'NidusJob acts solely as a platform provider and does not guarantee employment, job offers, candidate suitability, or hiring outcomes.',
            ),

            _LegalSection(
              title: 'User Accounts',

              body: 'To access certain features, you may be required to create an account. You agree to:',

              bullets: [
                'Provide accurate and up-to-date information',

                'Keep your login credentials confidential',

                'Be responsible for all activities under your account',
              ],

              footer: 'We reserve the right to suspend or terminate accounts that provide false information or violate these terms.',
            ),

            _LegalSection(
              title: 'User Responsibilities',

              body: 'You agree to use NidusJob only for lawful and legitimate employment-related purposes. You must not:',

              bullets: [
                'Violate any local, national, or international law',

                'Post false, misleading, discriminatory, or fraudulent job listings',

                'Upload offensive, abusive, or unlawful content',

                'Impersonate another person or organization',

                'Attempt unauthorized access to the platform or its systems',

                'Scrape, copy, or extract data using automated tools without permission',

                'Interfere with platform security or performance',
              ],

              footer: 'Employers are solely responsible for the accuracy and legality of job postings. Job seekers are responsible for the accuracy of their profiles and applications.',
            ),

            _LegalSection(
              title: 'Job Applications and Hiring',

              body: 'NidusJob does not participate in hiring decisions. Any communication, interview, offer, or employment relationship formed is strictly between the employer and the job seeker. We are not responsible for:',

              bullets: [
                'Employer hiring practices',

                'Candidate qualifications or behavior',

                'Employment terms, compensation, or workplace conditions',
              ],
            ),

            _LegalSection(
              title: 'Intellectual Property Rights',

              body: 'All content on NidusJob, including text, logos, graphics, software, and design elements, is the property of NidusJob or its licensors and is protected by intellectual property laws.\n\nYou may not reproduce, modify, distribute, or use any platform content without prior written permission. User-generated content (such as resumes and job posts) remains the property of the user, but you grant NidusJob a limited license to display and process such content for platform operations.',
            ),

            _LegalSection(
              title: 'Payments and Subscriptions',

              body: 'Certain employer features or services may require payment or subscription. Payment terms, pricing, and billing cycles will be clearly disclosed at the time of purchase.',

              bullets: [
                'All payments are non-refundable, unless explicitly stated otherwise',

                'Failure to make timely payments may result in suspension or termination of paid services',
              ],
            ),

            _LegalSection(
              title: 'Confidentiality',

              body: 'We take reasonable steps to protect confidential user data in accordance with our Privacy Policy. However, users acknowledge that information shared publicly on the platform (such as job listings or public profiles) may be viewed by others.',
            ),

            _LegalSection(
              title: 'Limitation of Liability',

              body: 'To the fullest extent permitted by law, NidusJob shall not be liable for any indirect, incidental, consequential, or punitive damages, including loss of data, revenue, employment opportunity, or goodwill arising from:',

              bullets: [
                'Use or inability to use the platform',

                'Job applications, hiring decisions, or employment outcomes',

                'Unauthorized access to user accounts',

                'Platform downtime, bugs, or security incidents',

                'Actions or content of other users or third parties',
              ],

              footer: 'Our total liability, if any, shall not exceed the amount paid by you to NidusJob for the specific service giving rise to the claim.',
            ),

            _LegalSection(
              title: 'Disclaimers',

              body: 'NidusJob is provided on an "as is" and "as available" basis. We make no warranties regarding:',

              bullets: [
                'Job availability or hiring success',

                'Accuracy of job listings or user profiles',

                'Uninterrupted or error-free service',
              ],

              footer: 'We do not guarantee that employers will respond to applications or that candidates will be hired.',
            ),

            _LegalSection(
              title: 'Third-Party Links and Services',

              body: 'The platform may contain links to third-party websites or services. NidusJob is not responsible for the content, policies, or practices of third-party platforms. Use of third-party services is at your own risk.',
            ),

            _LegalSection(
              title: 'Termination',

              body: 'We reserve the right to suspend or terminate access to NidusJob at any time, without notice, if you violate these Terms & Conditions or misuse the platform.\n\nUsers may close their accounts at any time by contacting support. Certain data may be retained as required by law.',
            ),

            _LegalSection(
              title: 'Governing Law and Dispute Resolution',

              body: 'These Terms & Conditions shall be governed by and interpreted in accordance with the laws of the United States and the State of New York, without regard to conflict of law principles.\n\nAny disputes shall first be resolved through good-faith negotiation. If unresolved, disputes shall be settled through binding arbitration under the rules of the American Arbitration Association.',
            ),

            _LegalSection(
              title: 'Changes to These Terms',

              body: 'We may update these Terms & Conditions from time to time. Changes will be posted on this page with an updated "Last Updated" date. Continued use of NidusJob after changes indicates acceptance of the updated terms.',
            ),

            _LegalSection(
              title: 'Contact Information',

              body: 'For questions or concerns regarding these Terms & Conditions, please contact us via email at info@nidusjob.com. You can also reach us through our website at www.nidusjob.com or via WhatsApp at +880 1750-575661.',
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

// ======================================================================

// PRIVACY POLICY SCREEN

// ======================================================================

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        backgroundColor: Colors.white,

        elevation: 0,

        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),

          onPressed: () => Navigator.pop(context),
        ),

        title: const Text(
          'Privacy Policy',

          style: TextStyle(
            color: Colors.black87,

            fontSize: 18,

            fontWeight: FontWeight.bold,
          ),
        ),

        actions: const [
          NotificationIconAction(hasBadge: true),

          SizedBox(width: 8),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const _LegalHeader(
              title: 'NidusJob Privacy Policy',

              intro: 'NidusJob is committed to respecting your privacy and protecting your personal data. This Privacy Policy explains how we collect, use, disclose, and safeguard your information when you visit our website (www.nidusjob.com), create an account, apply for jobs, post jobs, or communicate with us through any channel.\n\nBy accessing or using NidusJob\'s website or services, you acknowledge that you have read, understood, and agreed to the terms of this Privacy Policy.',
            ),

            _LegalContact(),

            _LegalSection(
              title: 'Who We Are',

              body: 'NidusJob is an online job and recruitment platform designed to connect job seekers with employers. We provide tools and services for job searching, job posting, candidate screening, employer branding, and recruitment management. To deliver these services effectively, we collect and process certain personal data from users, employers, and visitors.',
            ),

            _LegalSection(
              title: 'Information We Collect',

              body: 'When you interact with NidusJob, we may collect:',

              bullets: [
                'Job Seekers: Full name, email, phone, resume, cover letter, work experience, education, skills, portfolio, profile photo',

                'Employers & Recruiters: Company name, contact details, job postings, recruitment data',

                'General Inquiries: Name, email, phone, message content from forms or support channels',
              ],
            ),

            _LegalSection(
              title: 'Automatically Collected Information',

              body: 'When you browse our website, we automatically collect certain technical and usage data, including:',

              bullets: [
                'IP address',

                'Browser type and version',

                'Operating system',

                'Device type',

                'Referring and exit pages',

                'Pages viewed, session duration, and interaction data',

                'Approximate location (city/country level)',
              ],

              footer: 'This data is collected using tools such as Google Analytics, Leadfeeder, Crazy Egg, Pipedrive, and Mailchimp to help us analyze usage patterns and improve platform performance.',
            ),

            _LegalSection(
              title: 'Information from Third Parties',

              body: 'We may collect publicly available data from third-party platforms (such as LinkedIn or professional networks) when permitted by law, to enhance recruitment services and improve employer–candidate matching.',
            ),

            _LegalSection(
              title: 'How We Use Your Information',

              body: 'We use personal data for the following purposes:',

              bullets: [
                'To create and manage user accounts',

                'To enable job applications and job postings',

                'To match job seekers with relevant job opportunities',

                'To communicate with users regarding applications and notifications',

                'To send newsletters, alerts, and promotional content (with consent)',

                'To improve platform functionality, usability, and security',

                'To analyze usage trends and prevent fraud or misuse',

                'To comply with legal obligations and enforce our terms',
              ],

              footer: 'Job applicant data is used strictly for recruitment-related purposes and is shared only with relevant employers or authorized parties.',
            ),

            _LegalSection(
              title: 'Cookies and Tracking Technologies',

              body: 'NidusJob uses cookies and similar technologies to enhance user experience, remember preferences, analyze traffic, and deliver relevant content. Cookies may be session-based or persistent.\n\nYou can control or disable cookies through your browser settings. Please note that disabling cookies may affect certain features and functionality of the website.',
            ),

            _LegalSection(
              title: 'Third-Party Services and Data Sharing',

              body: 'We do not sell your personal data.\n\nWe may share your information with trusted third-party service providers who assist us in operating the platform, such as:',

              bullets: [
                'Web hosting and cloud infrastructure providers',

                'Analytics and performance tools',

                'CRM and customer support systems',

                'Email communication and marketing platforms',

                'Recruitment and applicant tracking tools',
              ],

              footer: 'Examples include: Google Analytics, Pipedrive, Crazy Egg, Leadfeeder, and Mailchimp. These providers are contractually required to protect your information in accordance with applicable data protection laws.',
            ),

            _LegalSection(
              title: 'Data Security',

              body: 'We implement reasonable administrative, technical, and organizational measures to protect your personal data, including encryption, access controls, secure servers, and regular security reviews.\n\nHowever, no method of transmission or storage is 100% secure. We encourage users to take precautions when sharing information online.',
            ),

            _LegalSection(
              title: 'International Data Transfers',

              body: 'If you access NidusJob from outside the United States, your information may be transferred to and stored in countries with different data protection laws. Where required, we use lawful transfer mechanisms to protect your rights, especially for users in the European Economic Area (EEA).',
            ),

            _LegalSection(
              title: 'Your Rights and Choices',

              body: 'Depending on your location and applicable laws (including GDPR and CCPA), you may have the right to:',

              bullets: [
                'Access your personal data',

                'Correct inaccurate or incomplete information',

                'Request deletion of your data',

                'Restrict or object to data processing',

                'Request data portability',

                'Withdraw consent at any time',
              ],

              footer: 'To exercise these rights, please contact us at info@nidusjob.com. We may require identity verification before processing your request.',
            ),

            _LegalSection(
              title: 'Children\'s Privacy',

              body: 'NidusJob is not intended for children under the age of 13. We do not knowingly collect personal data from children. If such data is identified, we will delete it promptly.',
            ),

            _LegalSection(
              title: 'Policy Updates',

              body: 'We may update this Privacy Policy periodically to reflect legal, technical, or operational changes. Any updates will be posted on this page with a revised "Last Updated" date. We encourage users to review this policy regularly.',
            ),

            _LegalSection(
              title: 'How to Contact Us',

              body: 'If you have questions about this Privacy Policy or our data practices, or if you wish to file a complaint or exercise your rights, you may contact us via email at info@nidusjob.com. You can also reach us through our website at www.nidusjob.com or via WhatsApp at +880 1750-575661.',
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

// ======================================================================

// LEGAL HELPER WIDGETS

// ======================================================================

class _LegalHeader extends StatelessWidget {
  final String title;

  final String intro;

  const _LegalHeader({required this.title, required this.intro});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          title,

          style: const TextStyle(
            fontSize: 26,

            fontWeight: FontWeight.w900,

            color: AppColors.primaryDark,

            height: 1.2,

            letterSpacing: -0.5,
          ),
        ),

        const SizedBox(height: 12),

        Text(
          intro,

          style: TextStyle(
            fontSize: 14,

            color: Colors.grey.shade700,

            height: 1.6,
          ),
        ),

        const SizedBox(height: 20),
      ],
    );
  }
}

class _LegalContact extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),

      margin: const EdgeInsets.only(bottom: 24),

      decoration: BoxDecoration(
        color: AppColors.background,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),

      child: Row(
        children: [
          Container(
            width: 36,

            height: 36,

            decoration: BoxDecoration(
              color: AppColors.primaryDark,

              borderRadius: BorderRadius.circular(8),
            ),

            child: const Icon(
              Icons.contact_support_outlined,

              color: Colors.white,
              size: 18,
            ),
          ),

          const SizedBox(width: 12),

          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  'Questions? Contact us',

                  style: TextStyle(
                    fontSize: 13,

                    fontWeight: FontWeight.bold,

                    color: AppColors.primaryDark,
                  ),
                ),

                SizedBox(height: 2),

                Text(
                  'info@nidusjob.com  •  +880 1750-575661',

                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegalSection extends StatelessWidget {
  final String title;

  final String body;

  final List<String> bullets;

  final String? footer;

  const _LegalSection({
    required this.title,

    required this.body,

    this.bullets = const [],

    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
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

              Expanded(
                child: Text(
                  title,

                  style: const TextStyle(
                    fontSize: 17,

                    fontWeight: FontWeight.w800,

                    color: AppColors.primaryDark,

                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Text(
            body,

            style: TextStyle(
              fontSize: 14,

              color: Colors.grey.shade700,

              height: 1.6,
            ),
          ),

          if (bullets.isNotEmpty) ...[
            const SizedBox(height: 10),

            ...bullets.map(
              (b) => Padding(
                padding: const EdgeInsets.only(bottom: 6, left: 4),

                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Container(
                      width: 5,

                      height: 5,

                      margin: const EdgeInsets.only(top: 8, right: 10),

                      decoration: const BoxDecoration(
                        color: AppColors.primary,

                        shape: BoxShape.circle,
                      ),
                    ),

                    Expanded(
                      child: Text(
                        b,

                        style: TextStyle(
                          fontSize: 13.5,

                          color: Colors.grey.shade700,

                          height: 1.55,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          if (footer != null) ...[
            const SizedBox(height: 10),

            Text(
              footer!,

              style: TextStyle(
                fontSize: 14,

                color: Colors.grey.shade700,

                height: 1.6,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ======================================================================

// PRICING AND CREDITS PAGE

// ======================================================================

class PricingAndCreditsPage extends StatefulWidget {
  const PricingAndCreditsPage({super.key});

  @override
  State<PricingAndCreditsPage> createState() => _PricingAndCreditsPageState();
}

class _PricingAndCreditsPageState extends State<PricingAndCreditsPage> {
  bool _isPricingTab = true;
  int _billingIndex = 0;

  static const List<String> _cycles = ['Monthly', 'Quarterly', 'Yearly'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Plans & Credits',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        actions: const [
          NotificationIconAction(hasBadge: true),
          SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 16),
          _buildMainToggle(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              child: _isPricingTab ? _buildPricingView() : _buildCreditsView(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: _toggleBtn(
                'Job Seeker Pricing',
                _isPricingTab,
                () => setState(() => _isPricingTab = true),
              ),
            ),
            Expanded(
              child: _toggleBtn(
                'Credits',
                !_isPricingTab,
                () => setState(() => _isPricingTab = false),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _toggleBtn(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.primaryDark : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : AppColors.textMuted,
            fontWeight: active ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildPricingView() {
    return Column(
      children: [
        _buildBillingToggle(),
        const SizedBox(height: 20),
        _buildPlanCard(
          title: 'Basic',
          price: _priceFor(99),
          isPopular: false,
          features: [
            'Monthly application limit',
            'One-click profile creation',
            'Basic job search',
          ],
        ),
        const SizedBox(height: 16),
        _buildPlanCard(
          title: 'Standard',
          price: _priceFor(149),
          isPopular: true,
          features: [
            'Unlimited applications',
            'One-click profile creation',
            'AI job search engine',
          ],
        ),
        const SizedBox(height: 16),
        _buildPlanCard(
          title: 'Professional',
          price: _priceFor(199),
          isPopular: false,
          features: [
            'Everything in Standard',
            'Priority listing',
            'Dedicated AI assistant',
          ],
        ),
      ],
    );
  }

  String _priceFor(int monthly) {
    if (_billingIndex == 1) return '৳ ${(monthly * 3 * 0.9).toInt()}';
    if (_billingIndex == 2) return '৳ ${(monthly * 12 * 0.75).toInt()}';
    return '৳ $monthly';
  }

  String get _cycleLabel {
    switch (_billingIndex) {
      case 1:
        return '/ quarter';
      case 2:
        return '/ year';
      default:
        return '/ month';
    }
  }

  Widget _buildBillingToggle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_cycles.length, (i) {
        final active = _billingIndex == i;
        return GestureDetector(
          onTap: () => setState(() => _billingIndex = i),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: active ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: active ? AppColors.primary : AppColors.cardBorder,
              ),
            ),
            child: Text(
              _cycles[i],
              style: TextStyle(
                color: active ? AppColors.primaryDark : AppColors.textMuted,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildPlanCard({
    required String title,
    required String price,
    required bool isPopular,
    required List<String> features,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: EdgeInsets.fromLTRB(20, isPopular ? 28 : 20, 20, 20),
          decoration: BoxDecoration(
            color: isPopular ? AppColors.primaryDark : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isPopular ? AppColors.primaryDark : AppColors.cardBorder,
            ),
            boxShadow: isPopular
                ? [
                    BoxShadow(
                      color: AppColors.primaryDark.withValues(alpha: 0.25),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: isPopular ? Colors.white : Colors.black87,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        price,
                        style: TextStyle(
                          color: isPopular ? Colors.white : Colors.black87,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          _cycleLabel,
                          style: TextStyle(
                            color: isPopular
                                ? Colors.white60
                                : AppColors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ...features.map((f) => _featureRow(f, isPopular)),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 42,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isPopular
                        ? AppColors.primary
                        : Colors.white,
                    foregroundColor: isPopular
                        ? Colors.white
                        : AppColors.primaryDark,
                    side: BorderSide(
                      color: isPopular
                          ? Colors.transparent
                          : AppColors.primaryDark,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  onPressed: () {},
                  child: const Text(
                    'Get Started',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (isPopular)
          Positioned(
            top: -11,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Most Popular',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _featureRow(String text, bool isPopular) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: isPopular ? Colors.white : Colors.black87,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreditsView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Credit Packages',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Use credits for individual AI features & applications',
          style: TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 20),
        _buildCreditCard(credits: 10, price: '৳ 99', tag: null),
        const SizedBox(height: 16),
        _buildCreditCard(credits: 50, price: '৳ 449', tag: 'Best Value'),
        const SizedBox(height: 16),
        _buildCreditCard(credits: 100, price: '৳ 799', tag: null),
      ],
    );
  }

  Widget _buildCreditCard({
    required int credits,
    required String price,
    required String? tag,
  }) {
    final isHighlighted = tag != null;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: EdgeInsets.fromLTRB(20, isHighlighted ? 26 : 18, 20, 18),
          decoration: BoxDecoration(
            color: isHighlighted ? AppColors.primaryDark : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isHighlighted
                  ? AppColors.primaryDark
                  : AppColors.cardBorder,
            ),
            boxShadow: isHighlighted
                ? [
                    BoxShadow(
                      color: AppColors.primaryDark.withValues(alpha: 0.25),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isHighlighted
                      ? Colors.white.withValues(alpha: 0.15)
                      : AppColors.accentLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.bolt_rounded,
                  color: isHighlighted ? Colors.white : AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$credits Credits',
                      style: TextStyle(
                        color: isHighlighted ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      'AI search, resume tools & more',
                      style: TextStyle(
                        color: isHighlighted
                            ? Colors.white60
                            : AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    price,
                    style: TextStyle(
                      color: isHighlighted ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 32,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isHighlighted
                            ? AppColors.primary
                            : AppColors.primaryDark,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () {},
                      child: const Text(
                        'Buy',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (tag != null)
          Positioned(
            top: -11,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  tag,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ======================================================================

// SETTINGS SCREEN

// ======================================================================

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      extendBody: true,

      bottomNavigationBar: const SafeArea(
        child: FloatingNavBar(currentIndex: 3),
      ),

      appBar: AppBar(
        backgroundColor: Colors.white,

        elevation: 0,

        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),

          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Settings',
          style: TextStyle(
            color: Colors.black87,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: const [
          NotificationIconAction(hasBadge: true),
          SizedBox(width: 8),
        ],
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,

          children: [
            Icon(Icons.settings_outlined, size: 80, color: Colors.grey),

            SizedBox(height: 24),

            Text(
              'Settings',

              style: TextStyle(
                fontSize: 28,

                fontWeight: FontWeight.bold,

                color: Colors.black87,
              ),
            ),

            SizedBox(height: 16),

            Text(
              'Coming Soon',

              style: TextStyle(
                fontSize: 18,

                color: Colors.grey,

                fontWeight: FontWeight.w500,
              ),
            ),

            SizedBox(height: 12),
            Text(
              'We\'re working on bringing you\nthe best settings experience',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================================
// NOTIFICATION ICON WIDGET
// ======================================================================
class NotificationIconAction extends StatelessWidget {
  final Color color;
  final bool hasBadge;

  const NotificationIconAction({
    super.key,
    this.color = Colors.black87,
    this.hasBadge = true,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      constraints: const BoxConstraints(),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(Icons.notifications_none_rounded, color: color, size: 28),
          if (hasBadge)
            Positioned(
              top: 2,
              right: 2,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: const Color(0xFFFF4747),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
            ),
        ],
      ),
      onPressed: () {
        // TODO: Navigate to notifications
      },
    );
  }
}
