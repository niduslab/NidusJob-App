// import 'package:nidusjob_mobile/src/app.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';

// void main() {
//   runApp(const ProviderScope(child: Applications()));
// }


import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/scheduler.dart';

// ======================================================================
// CENTRAL COLOR THEME REGISTRY (Updated from HTML)
// ======================================================================
class AppColors {
  // --- Colors extracted from the new design ---
  static const Color primary = Color(
    0xFF2CB977,
  ); // Bright green ("M" logo, "Dream Job", AI chip)
  static const Color primaryLight = Color(
    0xFF20564C,
  ); // Lighter teal (Top-right circle overlay)
  static const Color primaryDark = Color(
    0xFF184840,
  ); // Main dark teal background
  static const Color primaryDarkest = Color(
    0xFF112823,
  ); // Very dark teal ("Search" button)

  // --- Additional colors kept for your light layout sections ---
  static const Color background = Color(0xFFE8F7EE); // --nidus-bg
  static const Color white = Color(0xFFFFFFFF); // --nidus-white
  static const Color textMuted = Color(0xFF6B7280); // --nidus-text-muted
  static const Color cardBorder = Color(0xFFD1E8DC); // --nidus-card-border

  // --- Accents and Backgrounds ---
  static const Color accent = Color(
    0xFF2CB977,
  ); // Matches new primary green for highlights
  static const Color accentLight = Color(0xFFE8F7EE); // --nidus-bg

  // --- UI Specific Backgrounds ---
  static const Color floatingBarBg = Color(0xFFC6F0DC); // Using light green
}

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
      home: const LoginScreen(), 
    );
  }
}

// ======================================================================
// GOOEY CAROUSEL WIDGET
// ======================================================================
class GooeyCarousel extends StatefulWidget {
  final List<Widget> children;
  final VoidCallback? onSwipeEnd; // <-- Add this

  const GooeyCarousel({super.key, required this.children, this.onSwipeEnd}); // <-- Update constructor

  @override
  GooeyCarouselState createState() => GooeyCarouselState();
}

class GooeyCarouselState extends State<GooeyCarousel> with SingleTickerProviderStateMixin {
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
        ));
  }

  Size _getSize() {
    final RenderBox? box = _key.currentContext?.findRenderObject() as RenderBox?;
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
    // 1. Calculate actual physical finger movement
    double physicalDx = details.localPosition.dx - _dragOffset.dx;

    // 2. THE AMPLIFIER: Make a small swipe act like a massive swipe
    // A value of 3.0 means moving your finger 1 inch pulls the UI 3 inches.
    // Tweak this number to get the perfect feel (higher = less finger movement needed)
    double dragAmplifier = 3.5; 
    double virtualDx = physicalDx * dragAmplifier;

    // 3. Pass amplified distance to our active checker
    if (!_isSwipeActive(virtualDx)) {
      return;
    }
    
    // 4. Pass amplified distance to our untouched math threshold
    if (_isSwipeComplete(virtualDx, size.width)) {
      return;
    }

    if (_dragDirection == -1) {
      virtualDx = size.width + virtualDx;
    }
    
    // 5. Apply amplified distance to physics engine
    // This pulls the visual "goo" much further than the user's actual finger,
    // ensuring a huge, satisfying snap when the 80% mathematical threshold is hit.
    _edge.applyTouchOffset(Offset(virtualDx, details.localPosition.dy), size);
  }

  // Original _handlePanUpdate (commented out):
  // void _handlePanUpdate(DragUpdateDetails details, Size size) {
  //   double dx = details.localPosition.dx - _dragOffset.dx;
  // 
  //   if (!_isSwipeActive(dx)) return;
  //   if (_isSwipeComplete(dx, size.width)) return;
  // 
  //   if (_dragDirection == -1) {
  //     dx = size.width + dx;
  //   }
  //   _edge.applyTouchOffset(Offset(dx, details.localPosition.dy), size);
  // }

  bool _isSwipeActive(double dx) {
    if (_dragDirection == 0.0 && dx.abs() > 20.0) {
      _dragDirection = dx.sign;
      
      int nextIndex = _index - _dragDirection.toInt();
      
      // 1. Prevent swiping backwards on the very first screen
      if (nextIndex < 0) {
        _dragDirection = 0.0;
        return false;
      }
      
      // 2. Prevent looping and trigger navigation on the last screen!
      if (nextIndex >= widget.children.length) {
        _dragDirection = 0.0;
        widget.onSwipeEnd?.call(); // <-- This triggers _navigateToHome
        return false;
      }

      _edge.side = _dragDirection == 1.0 ? Side.left : Side.right;
      setState(() {
        _dragIndex = nextIndex;
      });
    }
    return _dragDirection != 0.0;
  }

  // bool _isSwipeComplete(double dx, double width) {
  //   if (_dragDirection == 0.0) return false; 
  //   if (_dragCompleted) return true; 

  //   double availW = _dragOffset.dx;
  //   if (_dragDirection == 1) availW = width - availW;
  //   double ratio = dx * _dragDirection / availW;

  //   if (ratio > 0.8 && availW / width > 0.5) {
  //     _dragCompleted = true;
  //     _edge.farEdgeTension = 0.01;
  //     _edge.edgeTension = 0.0;
  //     _edge.applyTouchOffset();
  //   }
  //   return _dragCompleted;
  // }

  bool _isSwipeComplete(double dx, double width) {
    if (_dragDirection == 0.0) {
      return false;
    } 
    if (_dragCompleted) {
      return true;
    } 

    // ALL ORIGINAL MATH UNTOUCHED
    double availW = _dragOffset.dx;
    if (_dragDirection == 1) {
      availW = width - availW;
    }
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
// ONBOARDING SCREEN (PREMIUM REDESIGN)
// ======================================================================
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  // Using the app's native dark colors for a sleek, cohesive look
  final List<OnboardingData> _pages = const [
    OnboardingData(
      icon: Icons.smart_toy_outlined,
      title: 'AI-Powered\nJob Matching',
      subtitle:
          'Get matched with verified jobs that fit your real skills and career goals.',
      accentColor: AppColors.primary, // Bright Green
      bgColor: AppColors.primaryDarkest, // Very dark teal
    ),
    OnboardingData(
      icon: Icons.auto_awesome,
      title: 'Instant AI\nProfile Setup',
      subtitle:
          'Turn your basic info into a polished professional profile in seconds.',
      accentColor: Color(0xFFFFB84D), // Warm yellow/orange accent for contrast
      bgColor: AppColors.primaryDark, // Dark teal
    ),
    OnboardingData(
      icon: Icons.workspace_premium_rounded,
      title: 'Land Your\nDream Role',
      subtitle:
          'Smart insights, verified employers, and AI that handles the hunt.',
      accentColor: AppColors.primary, // Back to Bright Green
      bgColor: Color(0xFF0F1E1A), // Custom deep shade to end on
    ),
  ];

  void _navigateToHome() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const InterviewScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDarkest, // Base layer to prevent ghosting
      body: GooeyCarousel(
        onSwipeEnd: _navigateToHome, // Triggers when swiping past the last page
        children: List.generate(
          _pages.length,
          (index) => _buildPageContent(_pages[index], index),
        ),
      ),
    );
  }

  Widget _buildPageContent(OnboardingData data, int index) {
    return Container(
      // The solid background color for the gooey transition
      color: data.bgColor, 
      width: double.infinity,
      height: double.infinity,
      child: SafeArea(
        child: Column(
          children: [
            // --- TOP BAR ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/images/logomini.png',
                        width: 24,
                        height: 24,
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'NidusJob',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                  // Clean, text-only Skip button
                  GestureDetector(
                    onTap: _navigateToHome,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                      child: Text(
                        'Skip',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha:0.6),
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const Spacer(flex: 2),
            
            // --- ANIMATED ICON ---
            _SplashIcon(icon: data.icon, accentColor: data.accentColor),
            
            const Spacer(flex: 2),
            
            // --- TEXT CONTENT ---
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
                      color: Colors.white.withValues(alpha:0.8),
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            
            const Spacer(flex: 3),
            
            // --- BOTTOM NAVIGATION / DOTS ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Dot Indicators
                  Row(
                    children: List.generate(_pages.length, (i) {
                      final isActive = i == index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.only(right: 8),
                        width: isActive ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isActive
                              ? data.accentColor
                              : Colors.white.withValues(alpha:0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  
                  // Dynamic Bottom Right Action
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: index == _pages.length - 1
                        ? // FINAL PAGE: Solid, Clickable "Get Started" Button
                          GestureDetector(
                            onTap: _navigateToHome, 
                            behavior: HitTestBehavior.opaque, 
                            child: Container(
                              key: const ValueKey('button'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 28,
                                vertical: 16,
                              ),
                              decoration: BoxDecoration(
                                color: data.accentColor,
                                borderRadius: BorderRadius.circular(50),
                                boxShadow: [
                                  BoxShadow(
                                    color: data.accentColor.withValues(alpha:0.3),
                                    blurRadius: 15,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Get Started',
                                    style: TextStyle(
                                      color: Colors.white, // White text for contrast
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : // EARLY PAGES: Clean, plain text indicator (No button box)
                          Padding(
                            key: const ValueKey('text'),
                            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Swipe',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha:0.5),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Colors.white.withValues(alpha:0.5),
                                  size: 20,
                                ),
                              ],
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
      builder: (context, child) => SizedBox(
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
                    color: widget.accentColor.withValues(alpha:0.5),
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
          ..color = color.withValues(alpha:(1.0 - t) * 0.4)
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

// ======================================================================
// FLOATING BOTTOM NAVIGATION BAR
// ======================================================================
class FloatingNavBar extends StatefulWidget {
  const FloatingNavBar({super.key});

  @override
  State<FloatingNavBar> createState() => _FloatingNavBarState();
}

class _FloatingNavBarState extends State<FloatingNavBar> {
  int _selectedIndex = 1; // Default to 'Dashboard'

  final List<Map<String, dynamic>> _navItems = [
    {'icon': Icons.home_outlined, 'label': 'Home'},
    {'icon': Icons.grid_view_rounded, 'label': 'Dashboard'},
    {'icon': Icons.chat_bubble_outline, 'label': 'Chat'},
    {'icon': Icons.person_outline, 'label': 'Profile'},
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 40, right: 40, bottom: 24),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.floatingBarBg,
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha:0.08),
            blurRadius: 20,
            spreadRadius: 2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(_navItems.length, (index) {
          final isSelected = _selectedIndex == index;
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedIndex = index;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(
                horizontal: isSelected ? 16.0 : 12.0,
                vertical: 10.0,
              ),
              decoration: BoxDecoration(
                color: isSelected ? Colors.black87 : Colors.transparent,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _navItems[index]['icon'],
                    color: isSelected ? Colors.white : Colors.black87,
                    size: 24,
                  ),
                  // Animate the text sliding in
                  AnimatedSize(
                    duration: const Duration(milliseconds: 300),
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
      extendBody: true, // Lets content scroll behind the floating bar
      // Drops the floating bar cleanly at the bottom
      bottomNavigationBar: const SafeArea(child: FloatingNavBar()),

      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => _orbitKey.currentState?.resumeSpinFromOutside(),
        child: SingleChildScrollView(
          controller: _scrollCtrl,
          child: Stack(
            children: [
              // Main Dark Teal Background
              Container(
                width: double.infinity,
                height: 580, // <-- Changed from 540 to 560
                decoration: const BoxDecoration(color: AppColors.primaryDark),
              ),
              // Big Lighter Teal Circle (Top Right)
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

              // Spinner orbit — drawn BEFORE white card so card paints over it
              Positioned(
                right: -220, // -80 - 140 = -220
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
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                          TextSpan(
                                            text: 'Antony',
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
                                      "Find your dream job",
                                      style: TextStyle(
                                        color: Colors.white.withValues(alpha:0.92),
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
                          const SizedBox(
                            height: 110,
                          ),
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

                          const QuickActionsSection(),
                          const SizedBox(height: 32),

                          _buildSectionHeader(context, 'Recommended Jobs'),
                          const SizedBox(height: 16),
                          _buildHorizontalList(),
                          const SizedBox(height: 32),

                          const AIResumeBanner(),
                          const SizedBox(height: 32),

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
    _showAISearchSheet(context, prefill: category, preselectedCategory: category);
  }

  void _showProfileCompletionSheet(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ProfileScreen()),
    );
  }

  void _showAISearchSheet(BuildContext context, {String? prefill, String? preselectedCategory}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AISearchSheet(prefill: prefill, preselectedCategory: preselectedCategory),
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
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => SeeAllJobsScreen(title: title),
              ),
            );
          },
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
      height: 200,
      child: ListView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        children: const [
          JobCard(
            company: 'Apple',
            location: 'Jakarta',
            role: 'Product Designer',
            timePosted: 'Fulltime - 1 day ago',
            salary: '৳50k - 100k / Month',
            rating: '8.5',
            iconColor: Colors.black,
            iconData: Icons.apple,
          ),
          JobCard(
            company: 'Meta',
            location: 'Remote',
            role: 'Research Assistant',
            timePosted: 'Contract - 2 days ago',
            salary: '৳40k - 80k / Month',
            rating: '9.0',
            iconColor: Color(0xFF0064E0),
            iconData: Icons.all_inclusive,
          ),
        ],
      ),
    );
  }
}

// ======================================================================
// LOGIN SCREEN (UPDATED)
// ======================================================================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isPasswordVisible = false;

  void _handleLogin() {
    // Navigate to your existing Splash Screen after login
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const OnboardingScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeTransition(opacity: animation, child: child),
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
              // --- Logo / Brand Header ---
              Center(
                child: SizedBox(
                  height: 80,
                  width: 250, 
                  child: Image.asset(
                    'assets/images/Nidusjob.png',
                    fit: BoxFit.cover, 
                  ),
                ),
              ),
              const SizedBox(height: 80),

              // --- Welcome Text ---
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

              // --- Email Field ---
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
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200, width: 1.5),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.email_outlined,
                      color: Colors.grey.shade500,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: TextField(
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          hintText: 'alex@example.com',
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 16),
                        ),
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // --- Password Field ---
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
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200, width: 1.5),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock_outline,
                      color: Colors.grey.shade500,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        obscureText: !_isPasswordVisible,
                        decoration: const InputDecoration(
                          hintText: '••••••••',
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 16),
                        ),
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _isPasswordVisible = !_isPasswordVisible;
                        });
                      },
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

              // --- Forgot Password ---
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Forgot Password?',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              const SizedBox(height: 40),

              // --- Sign In Button ---
              GestureDetector(
                onTap: _handleLogin,
                child: Container(
                  width: double.infinity,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.primaryDark,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryDark.withValues(alpha:0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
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

              // --- Create Account Button ---
              GestureDetector(
                onTap: () {
                  // TODO: Handle navigation to Registration Screen
                },
                child: Container(
                  width: double.infinity,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: AppColors.primaryDark, width: 1.5),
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

              // --- Divider ---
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

              // --- Social Login ---
              Container(
                width: double.infinity,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.grey.shade300, width: 1.5),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.g_mobiledata,
                      size: 32,
                      color: Colors.black87,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Google',
                      style: TextStyle(
                        color: Colors.black87,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 48),

              // --- Employer Promo Banner ---
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.primary.withValues(alpha:0.3)),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Looking For an Employee?',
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
                        style: const TextStyle(color: Colors.black87, fontSize: 14),
                        children: [
                          WidgetSpan(
                            child: GestureDetector(
                              onTap: () async {
                                final Uri url = Uri.parse('https://nidusjob.com/employer-signup');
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
      if (mounted) {
        setState(() => _index = (_index + 1) % _placeholders.length);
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
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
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
// AI SEARCH SHEET
// ======================================================================
class AISearchSheet extends StatefulWidget {
  final String? prefill;
  final String? preselectedCategory;
  const AISearchSheet({super.key, this.prefill, this.preselectedCategory});

  @override
  State<AISearchSheet> createState() => _AISearchSheetState();
}

class _AISearchSheetState extends State<AISearchSheet> {
  late final TextEditingController _controller;
  late final TextEditingController _locationController;
  final FocusNode _focusNode = FocusNode();

  // Filter States
  String _selectedJobType = '';
  String _selectedExperience = '';
  String _selectedEducation = '';
  String _selectedCategory = '';
  RangeValues _salaryRange = const RangeValues(30, 150);

  // Filter Data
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

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.prefill ?? '');
    if (widget.preselectedCategory != null) {
      _selectedCategory = widget.preselectedCategory!;
    }
    _locationController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _locationController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _runSearch() {
    if (_controller.text.trim().isEmpty) return;
    Navigator.pop(context); // Close the sheet
    // Open Search Results
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            SeeAllJobsScreen(title: 'Results for "${_controller.text}"'),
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
            color: Colors.black87,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((option) {
            final isSelected = selectedValue == option;
            return GestureDetector(
              onTap: () => onSelect(isSelected ? '' : option),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(20),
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
                    fontSize: 14,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Stack(
          children: [
            Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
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
                          borderRadius: BorderRadius.circular(10),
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
                              "Fine-tune your next career move",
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

                // Search Input
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha:0.4),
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
                            onSubmitted: (_) => _runSearch(),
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
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Location Input
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(16),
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
                const SizedBox(height: 24),

                // Filters Scroll Area
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 120),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Salary Range Slider
                        const Text(
                          'Pay Range (Monthly)',
                          style: TextStyle(
                            color: Colors.black87,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '৳${_salaryRange.start.toInt()}k',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '৳${_salaryRange.end.toInt()}k',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 14,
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
                          onChanged: (RangeValues values) {
                            setState(() {
                              _salaryRange = values;
                            });
                          },
                        ),
                        const SizedBox(height: 24),

                        _buildFilterChips(
                          'Job Category',
                          _categories,
                          _selectedCategory,
                          (val) => setState(() => _selectedCategory = val),
                        ),
                        _buildFilterChips(
                          'Job Type',
                          _jobTypes,
                          _selectedJobType,
                          (val) => setState(() => _selectedJobType = val),
                        ),
                        _buildFilterChips(
                          'Experience Level',
                          _experiences,
                          _selectedExperience,
                          (val) => setState(() => _selectedExperience = val),
                        ),
                        _buildFilterChips(
                          'Education',
                          _educations,
                          _selectedEducation,
                          (val) => setState(() => _selectedEducation = val),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Pinned Action Button Background
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha:0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -5),
                    ),
                  ],
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: GestureDetector(
                      onTap: _runSearch,
                      child: Container(
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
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
                            Icon(
                              Icons.arrow_forward,
                              color: Colors.white,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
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
      builder: (context, child) {
        final t = _expandAnim.value;
        final percent = (widget.progress * 100).round();
        final accent = _isComplete ? AppColors.accent : const Color(0xFFFFB84D);

        return Container(
          height: 52,
          padding: EdgeInsets.only(right: 4 + t * 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha:0.15 + t * 0.85),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: Colors.white.withValues(alpha:0.0 + t * 0.0),
              width: 0,
            ),
            boxShadow: t > 0.1
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha:0.12 * t),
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
                      child: Icon(
                        _isComplete
                            ? Icons.check_rounded
                            : Icons.person_outline_rounded,
                        color: _isComplete ? AppColors.primary : Colors.black87,
                        size: 22,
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
class StepItem {
  final String id;
  final String title;
  final String description;

  StepItem({required this.id, required this.title, required this.description});
}

final List<StepItem> steps = [
  StepItem(
    id: '01',
    title: 'Create Your Profile',
    description:
        'Sign up and build a comprehensive profile highlighting your skills, experiences, and career aspirations.',
  ),
  StepItem(
    id: '02',
    title: 'Browse Smart Matches',
    description:
        'Our AI analyzes thousands of job postings to find opportunities that perfectly align with your profile.',
  ),
  StepItem(
    id: '03',
    title: 'Get AI Recommendations',
    description:
        'Receive personalized job suggestions based on your preferences, skills, and career trajectory.',
  ),
  StepItem(
    id: '04',
    title: 'Apply & Connect',
    description:
        'Submit optimized applications and track your progress with real-time updates from employers.',
  ),
];

class NidusJobMobileSnakeTimeline extends StatelessWidget {
  const NidusJobMobileSnakeTimeline({super.key});

  @override
  Widget build(BuildContext context) {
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
              'Land your dream job in four simple steps with AI-powered assistance. Get started in three simple steps and let AI do the heavy lifting',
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

              double y1 = 60.0;
              double y2 = 300.0;
              double y3 = 540.0;
              double y4 = 780.0;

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
                    // --- STEP 01 ---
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
                        desc:
                            'Sign up and build a comprehensive profile highlighting your skills, experiences, and career aspirations.',
                      ),
                    ),

                    // --- STEP 02 ---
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
                        desc:
                            'Our AI analyzes thousands of job postings to find opportunities that perfectly align with your profile.',
                        textAlign: TextAlign.right,
                      ),
                    ),
                    Positioned(
                      top: y2 - 50,
                      right: horizontalMargin + 5,
                      child: const FloatingIcon(Icons.grid_view_rounded),
                    ),

                    // --- STEP 03 ---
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
                        desc:
                            'Receive personalized job suggestions based on your preferences, skills, and career trajectory.',
                      ),
                    ),
                    Positioned(
                      top: y3 - 50,
                      left: horizontalMargin + 5,
                      child: const FloatingIcon(Icons.public),
                    ),

                    // --- STEP 04 ---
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
                        desc:
                            'Submit optimized applications and track your progress with real-time updates from employers.',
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

    // Right Loop
    path.quadraticBezierTo(
      w - curveTightness,
      y1,
      w - curveTightness,
      (y1 + y2) / 2,
    );
    path.quadraticBezierTo(w - curveTightness, y2, w - margin, y2);

    path.lineTo(margin, y2);

    // Left Loop
    path.quadraticBezierTo(curveTightness, y2, curveTightness, (y2 + y3) / 2);
    path.quadraticBezierTo(curveTightness, y3, margin, y3);

    path.lineTo(w - margin, y3);

    // Final Right Loop
    path.quadraticBezierTo(
      w - curveTightness,
      y3,
      w - curveTightness,
      (y3 + y4) / 2,
    );
    path.quadraticBezierTo(w - curveTightness, y4, w - 120, y4);

    canvas.drawPath(path, trackPaint);

    // Color Highlights (Progress)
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
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha:0.06),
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
          BoxShadow(color: Colors.black.withValues(alpha:0.1), blurRadius: 8),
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
        ..color = Colors.white.withValues(alpha:0.25)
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
// SPINNER ORBIT — FIXED VERSION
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
  double _dragStartY = 0; // Added Y tracking
  bool _isDragging = false;
  
  late AnimationController _flingCtrl;
  double _flingFrom = 0;
  double _flingTo = 0;

  DateTime _lastUserInteraction = DateTime.fromMillisecondsSinceEpoch(0);
  static const _userPauseAfterDrag = Duration(milliseconds: 3000);
  bool _snapShouldFireSearch = false;

  static const double _selectedSlotAngle = math.pi; // left side = selected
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
        
        // FIX: Wait for the snap to finish before opening the sheet!
        if (_snapShouldFireSearch) {
          _snapShouldFireSearch = false;
          // Add a tiny 150ms delay so it feels like it "clicks" into place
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

  void resumeSpinFromOutside() {
    _startAutoTick();
  }

  void _startAutoTick() {
    _autoTimer?.cancel();
    _autoTimer = Timer.periodic(_autoDetentDuration, (_) {
      if (!mounted) return;
      if (_isDragging || _snapCtrl.isAnimating || _flingCtrl.isAnimating) return;
      if (DateTime.now().difference(_lastUserInteraction) < _userPauseAfterDrag) return;

      // Advance one slot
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
    _dragStartAngle = _angle; // Keep the angle lock
    _dragStartX = d.localPosition.dx;
    _dragStartY = d.localPosition.dy; // Track Y start
    _lastUserInteraction = DateTime.now();
  }

  void _onPanUpdate(DragUpdateDetails d, Size size) {
    final dx = d.localPosition.dx - _dragStartX;
    final dy = d.localPosition.dy - _dragStartY; // Track Y movement

    // Combine horizontal and vertical drag. 
    // Dragging UP (-dy) or LEFT (-dx) rotates the wheel forward.
    final delta = (dx + dy) / 120.0;

    setState(() {
      _angle = _dragStartAngle - delta; 
    });

    final idx = _slotIndex();
    if (idx != _selectedIndex) {
      setState(() => _selectedIndex = idx);
    }

    _lastUserInteraction = DateTime.now();
  }

  void _onPanEnd(DragEndDetails d, Size size) {
    _isDragging = false;
    _lastUserInteraction = DateTime.now();

    // Combine X and Y velocity for the fling
    final vx = d.velocity.pixelsPerSecond.dx;
    final vy = d.velocity.pixelsPerSecond.dy;
    final combinedVelocity = vx + vy;
    final speed = combinedVelocity.abs();

    if (speed > 300) {
      final angularVelocity = combinedVelocity / 120.0;
      final extra = -angularVelocity * 0.35; // dampen the fling
      _flingFrom = _angle;
      _flingTo = _angle + extra;
      _flingCtrl.forward(from: 0);
    } else {
      _snapToNearestDetent(fireSearch: false);
    }
  }

  /// Called when user taps a specific chip index directly
  void _onChipTapped(int index) {
    _autoTimer?.cancel();
    _snapCtrl.stop();
    _flingCtrl.stop();
    _lastUserInteraction = DateTime.now();

    final n = widget.categories.length;
    double targetAngle = _selectedSlotAngle - (index / n) * 2 * math.pi;
    
    // Normalize to minimize travel (takes the shortest path)
    while (targetAngle - _angle > math.pi) {
      targetAngle -= 2 * math.pi;
    }
    while (_angle - targetAngle > math.pi) {
      targetAngle += 2 * math.pi;
    }

    // Smoother, slightly longer animation for the tap
    _snapCtrl.duration = const Duration(milliseconds: 600);
    _snapFrom = _angle;
    _snapTo = targetAngle;
    
    // FIX: Set the flag to true, but DO NOT call onCategorySelected here!
    _snapShouldFireSearch = true; 
    _snapCtrl.forward(from: 0);

    setState(() => _selectedIndex = index);
    
    // Notice we removed _startAutoTick() here. Let the wheel rest on the 
    // user's selection while the bottom sheet is open!
  }

  void _snapToNearestDetent({required bool fireSearch}) {
    final n = widget.categories.length;
    if (n == 0) return;
    final idx = _slotIndex();
    double targetAngle = _selectedSlotAngle - (idx / n) * 2 * math.pi;
    
    while (targetAngle - _angle > math.pi) {
      targetAngle -= 2 * math.pi;
    }
    while (_angle - targetAngle > math.pi) {
      targetAngle += 2 * math.pi;
    }

    _snapCtrl.duration = _snapBackDuration;
    _snapFrom = _angle;
    _snapTo = targetAngle;
    
    // FIX: Use the flag instead of firing immediately
    _snapShouldFireSearch = fireSearch; 
    _snapCtrl.forward(from: 0);

    _startAutoTick();
  }

  double _currentAngleOf(int i) {
    final n = widget.categories.length;
    return (i / n) * 2 * math.pi + _angle;
  }

  /// Show all chips, not just a window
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
        // Explicitly claim both vertical and horizontal drags to block the page from scrolling
        onVerticalDragStart: (d) => _onPanStart(d, Size.zero),
        onVerticalDragUpdate: (d) => _onPanUpdate(d, Size.zero),
        onVerticalDragEnd: (d) => _onPanEnd(d, Size.zero),
        onHorizontalDragStart: (d) => _onPanStart(d, Size.zero),
        onHorizontalDragUpdate: (d) => _onPanUpdate(d, Size.zero),
        onHorizontalDragEnd: (d) => _onPanEnd(d, Size.zero),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Background node painter
            SizedBox(
              width: widget.size,
              height: widget.size,
              child: AnimatedBuilder(
                animation: Listenable.merge([_snapCtrl, _flingCtrl]),
                builder: (context, child) => Transform.rotate(
                  angle: _angle * 0.4,
                  child: CustomPaint(
                    painter: _AiNodePainter((_angle / (2 * math.pi)) % 1.0),
                  ),
                ),
              ),
            ),
            // Chips
            AnimatedBuilder(
              animation: Listenable.merge([_snapCtrl, _flingCtrl]),
              builder: (context, child) {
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

                      // Visibility: chips facing the selected slot are most visible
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
        color: isSelected ? AppColors.primary : Colors.white.withValues(alpha:0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected ? AppColors.primary : Colors.white.withValues(alpha:0.5),
          width: isSelected ? 2.0 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isSelected
                ? AppColors.primary.withValues(alpha:0.35)
                : Colors.black.withValues(alpha:0.08),
            blurRadius: isSelected ? 12 : 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ======================================================================
// PROFILE COMPLETION BOTTOM SHEET
// ======================================================================
class ProfileCompletionSheet extends StatefulWidget {
  const ProfileCompletionSheet({super.key});

  @override
  State<ProfileCompletionSheet> createState() => _ProfileCompletionSheetState();
}

class _ProfileCompletionSheetState extends State<ProfileCompletionSheet>
    with TickerProviderStateMixin {
  late AnimationController _liquidCtrl;
  late AnimationController _fillCtrl;
  late Animation<double> _fillAnim;

  static const double _profileProgress = 0.65;

  final List<_ProfileTask> _tasks = [
    _ProfileTask(
      icon: Icons.description_outlined,
      label: 'Upload Resume',
      done: true,
    ),
    _ProfileTask(
      icon: Icons.camera_alt_outlined,
      label: 'Add Profile Photo',
      done: true,
    ),
    _ProfileTask(
      icon: Icons.psychology_outlined,
      label: 'Add Skills',
      done: false,
    ),
    _ProfileTask(
      icon: Icons.work_outline,
      label: 'Work Experience',
      done: false,
    ),
    _ProfileTask(icon: Icons.school_outlined, label: 'Education', done: false),
  ];

  @override
  void initState() {
    super.initState();
    _liquidCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    _fillCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _fillAnim = CurvedAnimation(parent: _fillCtrl, curve: Curves.easeOutCubic);
    _fillCtrl.forward();
  }

  @override
  void dispose() {
    _liquidCtrl.dispose();
    _fillCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Profile Completion',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accentLight.withValues(alpha:0.5),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: AnimatedBuilder(
                            animation: _fillAnim,
                            builder: (context, child) => Text(
                              '${(_fillAnim.value * _profileProgress * 100).round()}%',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Complete your profile to get better job matches',
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 28),
                    _LiquidFillCard(
                      progress: _profileProgress,
                      fillAnim: _fillAnim,
                      liquidCtrl: _liquidCtrl,
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      "What's missing",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ...List.generate(_tasks.length, (i) {
                      final task = _tasks[i];
                      return _TaskTile(
                        task: task,
                        index: i,
                        onToggle: () => setState(
                          () => _tasks[i] = _ProfileTask(
                            icon: task.icon,
                            label: task.label,
                            done: !task.done,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiquidFillCard extends StatelessWidget {
  final double progress;
  final Animation<double> fillAnim;
  final AnimationController liquidCtrl;

  const _LiquidFillCard({
    required this.progress,
    required this.fillAnim,
    required this.liquidCtrl,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([fillAnim, liquidCtrl]),
      builder: (context, child) => Container(
        height: 160,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.grey.shade200, width: 1.5),
        ),
        clipBehavior: Clip.hardEdge,
        child: CustomPaint(
          painter: _LiquidPainter(
            fillLevel: fillAnim.value * progress,
            wavePhase: liquidCtrl.value,
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Row(
                  children: [
                    Text(
                      '${(fillAnim.value * progress * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Profile',
                          style: TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                        Text(
                          'Complete',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LiquidPainter extends CustomPainter {
  final double fillLevel;
  final double wavePhase;

  _LiquidPainter({required this.fillLevel, required this.wavePhase});

  @override
  void paint(Canvas canvas, Size size) {
    final fillY = size.height * (1.0 - fillLevel);
    const waveAmplitude = 8.0;
    final waveLength = size.width * 0.6;
    final phase = wavePhase * 2 * math.pi;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = Colors.grey.shade50,
    );

    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, fillY);
    for (double x = 0; x <= size.width; x++) {
      final y =
          fillY +
          math.sin((x / waveLength * 2 * math.pi) + phase) * waveAmplitude;
      path.lineTo(x, y);
    }
    path.lineTo(size.width, size.height);
    path.close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.accent, AppColors.primary],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );

    final foamPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, fillY);
    for (double x = 0; x <= size.width; x++) {
      final y =
          fillY +
          math.sin((x / waveLength * 2 * math.pi) + phase + math.pi * 0.6) *
              (waveAmplitude * 0.5);
      foamPath.lineTo(x, y);
    }
    foamPath.lineTo(size.width, size.height);
    foamPath.close();

    canvas.drawPath(foamPath, Paint()..color = Colors.white.withValues(alpha:0.12));
  }

  @override
  bool shouldRepaint(_LiquidPainter old) =>
      old.fillLevel != fillLevel || old.wavePhase != wavePhase;
}

class _ProfileTask {
  final IconData icon;
  final String label;
  final bool done;
  const _ProfileTask({
    required this.icon,
    required this.label,
    required this.done,
  });
}

class _TaskTile extends StatelessWidget {
  final _ProfileTask task;
  final int index;
  final VoidCallback onToggle;

  const _TaskTile({
    required this.task,
    required this.index,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: task.done
              ? AppColors.accentLight.withValues(alpha:0.2)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: task.done
                ? AppColors.accent.withValues(alpha:0.4)
                : Colors.grey.shade200,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: task.done
                    ? AppColors.accentLight.withValues(alpha:0.4)
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                task.icon,
                color: task.done ? AppColors.primary : Colors.grey.shade400,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                task.label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: task.done ? Colors.black87 : Colors.grey.shade500,
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: task.done ? AppColors.accent : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: task.done ? AppColors.accent : Colors.grey.shade300,
                  width: 2,
                ),
              ),
              child: task.done
                  ? const Icon(Icons.check, color: Colors.black, size: 14)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================================
// JOB CARD
// ======================================================================
class JobCard extends StatelessWidget {
  final String company, location, role, timePosted, salary, rating;
  final Color iconColor;
  final IconData iconData;
  final double? width;
  final EdgeInsetsGeometry? margin;

  const JobCard({
    super.key,
    required this.company,
    required this.location,
    required this.role,
    required this.timePosted,
    required this.salary,
    required this.rating,
    required this.iconColor,
    required this.iconData,
    this.width = 280,
    this.margin = const EdgeInsets.only(right: 16),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => JobDetailScreen(
              role: role,
              company: company,
              location: location,
              salary: salary,
              iconData: iconData,
              iconColor: iconColor,
            ),
          ),
        );
      },
      child: Container(
        width: width,
        margin: margin,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.grey.shade200, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: iconColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(iconData, color: Colors.white, size: 26),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        company,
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
                          Icon(Icons.location_on_outlined,
                              size: 13, color: Colors.grey.shade500),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              location,
                              style: TextStyle(
                                  color: Colors.grey.shade500, fontSize: 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    rating,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              role,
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
              timePosted,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.payments_outlined,
                    size: 14, color: Colors.grey.shade500),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    salary,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade600,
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
    );
  }
}

// ======================================================================
// AI Node Painter
// ======================================================================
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
        ..color = Colors.white.withValues(alpha:0.15)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
    );

    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha:0.2)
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
      ..color = brandAccent.withValues(alpha:0.8)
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

    final dotPaint = Paint()..color = Colors.white.withValues(alpha:0.9);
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
// JOB DETAIL SCREEN
// ======================================================================
class JobDetailScreen extends StatelessWidget {
  final String role;
  final String company;
  final String location;
  final String salary;
  final IconData iconData;
  final Color iconColor;

  const JobDetailScreen({
    super.key,
    required this.role,
    required this.company,
    required this.location,
    required this.salary,
    required this.iconData,
    required this.iconColor,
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
              color: Colors.black.withValues(alpha:0.05),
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
                borderRadius: BorderRadius.circular(30),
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
                // Top App Bar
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
                              height: 1.5,
                              letterSpacing: 0.5,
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

                // Header Information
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
                        color: iconColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(iconData, color: Colors.white, size: 24),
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
                            fontWeight: FontWeight.w400,
                            height: 1.4,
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
                        fontWeight: FontWeight.w400,
                        height: 1.4,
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
                        fontWeight: FontWeight.w400,
                        height: 1.4,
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
                        fontWeight: FontWeight.w400,
                        height: 1.4,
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
                        letterSpacing: 0.5,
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
                                      fontWeight: FontWeight.w400,
                                      letterSpacing: 0.5,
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
                            fontWeight: FontWeight.w400,
                            letterSpacing: 0.5,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                // Match Insight Card
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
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
                          height: 1.2,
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
                                        height: 1.0,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Strong Match',
                                      style: TextStyle(
                                        fontSize: 8,
                                        fontWeight: FontWeight.w400,
                                        letterSpacing: 0.5,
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
                                _buildInsightRow(
                                  'Qualification Match',
                                  '100%',
                                ),
                                const SizedBox(height: 12),
                                _buildInsightRow('Cultural Match', '92%'),
                                const SizedBox(height: 12),
                                _buildInsightRow(
                                  'Career Trajectory Match',
                                  '98%',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Job Description
                const Text(
                  'Job Description',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'You will be the end-to-end design owner for core features within the mobile experience. This role demands mastery in crafting intuitive and high-performing native mobile interfaces.',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    height: 1.5,
                    letterSpacing: 0.5,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 24),

                // Key Responsibilities
                const Text(
                  'Key Responsibilities',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 12),
                _buildBulletPoint(
                  'Design and ship highly polished, user-centered features for iOS and Android platforms.',
                ),
                _buildBulletPoint(
                  'Lead the design process from ideation, wireframing, and user testing to final visual specifications.',
                ),
                _buildBulletPoint(
                  'Collaborate with mobile engineers and product managers.',
                ),
                _buildBulletPoint(
                  'Maintain and contribute to the mobile-first Design System.',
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
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              height: 1.4,
              color: Colors.grey.shade600,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            height: 1.4,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildBulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '• ',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w400,
              height: 1.5,
              letterSpacing: 0.5,
              color: Colors.grey.shade500,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w400,
                height: 1.5,
                letterSpacing: 0.5,
                color: Colors.grey.shade700,
              ),
            ),
          ),
        ],
      ),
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

    final sweepAngle = 2 * math.pi * percentage;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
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
  final Color iconColor;
  final IconData iconData;

  const VerticalJobCard({
    super.key,
    required this.role,
    required this.company,
    required this.location,
    required this.salary,
    this.badgeText,
    required this.iconColor,
    required this.iconData,
  });

  @override
  Widget build(BuildContext context) {
    final isHot = badgeText?.toLowerCase() == 'hot';
    final badgeBgColor =
        isHot ? Colors.red.shade50 : AppColors.accentLight.withValues(alpha:0.5);
    final badgeTextColor = isHot ? Colors.red.shade700 : AppColors.primaryDark;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha:0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(iconData, color: iconColor, size: 24),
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
                color: AppColors.primary.withValues(alpha:0.8),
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
        'iconColor': const Color(0xFF0F7A8A),
        'iconData': Icons.architecture,
      },
      {
        'company': 'FinEdge Solutions',
        'location': 'Remote',
        'role': 'Frontend Engineer (React)',
        'salary': '৳120k - 150k / Month',
        'badgeText': 'Hot',
        'iconColor': const Color(0xFF1E3A8A),
        'iconData': Icons.code,
      },
      {
        'company': 'Global Health Partners',
        'location': 'New York, NY',
        'role': 'UX Researcher',
        'salary': '৳110k - 130k / Month',
        'badgeText': null,
        'iconColor': const Color(0xFF111827),
        'iconData': Icons.search,
      },
      {
        'company': 'DataNova',
        'location': 'Austin, TX',
        'role': 'Data Scientist',
        'salary': '৳130k - 160k / Month',
        'badgeText': 'New',
        'iconColor': const Color(0xFF38BDF8),
        'iconData': Icons.analytics,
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
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => JobDetailScreen(
                            role: job['role'],
                            company: job['company'],
                            location: job['location'],
                            salary: job['salary'],
                            iconData: job['iconData'],
                            iconColor: job['iconColor'],
                          ),
                        ),
                      );
                    },
                    child: VerticalJobCard(
                      company: job['company'],
                      location: job['location'],
                      role: job['role'],
                      salary: job['salary'],
                      badgeText: job['badgeText'],
                      iconColor: job['iconColor'],
                      iconData: job['iconData'],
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
// HOW IT WORKS SECTION
// ======================================================================
class HowItWorksSection extends StatelessWidget {
  const HowItWorksSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 40),
        const Text(
          'How NidusJob Works',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Land your dream job in four simple steps with AI-powered assistance. Get started in three simple steps and let AI do the heavy lifting',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade700,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
        GestureDetector(
          onTap: () {},
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.primaryDark,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'Find Job',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
        const SizedBox(height: 40),
        _buildStep(
          number: '01',
          title: 'Create Your Profile',
          description:
              'Sign up and build a comprehensive profile highlighting your skills, experiences, and career aspirations.',
          isLast: false,
        ),
        _buildStep(
          number: '02',
          title: 'Browse Smart Matches',
          description:
              'Our AI analyzes thousands of job postings to find opportunities that perfectly align with your profile.',
          isLast: false,
        ),
        _buildStep(
          number: '03',
          title: 'Get AI Recommendations',
          description:
              'Receive personalized job suggestions based on your preferences, skills, and career trajectory.',
          isLast: false,
        ),
        _buildStep(
          number: '04',
          title: 'Apply & Connect',
          description:
              'Submit optimized applications and track your progress with real-time updates from employers.',
          isLast: true,
        ),
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _buildStep({
    required String number,
    required String title,
    required String description,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.grey.shade200, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha:0.15),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    number,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 2, color: Colors.grey.shade200),
                ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 32.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                      height: 1.5,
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
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => destination),
          );
        },
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFFF5F8F7),
                borderRadius: BorderRadius.circular(20),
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
// PROFILE SCREEN
// ======================================================================
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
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
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16, top: 10, bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha:0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_awesome,
                  size: 16,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 6),
                const Text(
                  'One Click Resume',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Promo Banner
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary.withValues(alpha:0.15),
                    AppColors.primary.withValues(alpha:0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.primary.withValues(alpha:0.2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.tips_and_updates_outlined,
                    color: AppColors.primary,
                    size: 28,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Complete your profile to boost your career',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'The more details you add, the better we can match you with the right opportunities. A complete profile helps you get noticed faster by recruiters.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // 2. User Info Card
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha:0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'S',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.deepOrange,
                      ),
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
                            const Text(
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
                        const SizedBox(height: 12),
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
            
            const SizedBox(height: 16),
            
            // 3. --- NEW PROGRESS BAR ---
            // Simulating 65% completion with the new widget
            const ProfileProgressBar(progress: 0.65),
            
            const SizedBox(height: 16),

            // 4. Content Sections
            _buildProfileSection('About:'),
            _buildProfileSection('Work Experiences:'),
            _buildProfileSection('Education:'),
            _buildProfileSection('Skills:'),
            _buildProfileSection('Projects:'),
            _buildProfileSection('Certificates:'),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileSection(String title) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha:0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.add, size: 20, color: Colors.grey.shade700),
          ),
        ],
      ),
    );
  }
}

// ======================================================================
// 1. AI RESUME BANNER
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
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha:0.3),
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
              color: Colors.white.withValues(alpha:0.85),
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.auto_awesome, size: 18),
            label: const Text('One Click Resume'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.primaryDark,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================================
// VERIFIED COMPANIES SECTION (UPDATED)
// ======================================================================
class VerifiedCompaniesSection extends StatelessWidget {
  const VerifiedCompaniesSection({super.key});

  @override
  Widget build(BuildContext context) {
    // Exactly 5 companies to display on the homepage
    final companies = [
      {'name': 'NidusTime', 'icon': Icons.access_time_filled},
      {'name': 'TechFlow', 'icon': Icons.layers},
      {'name': 'FinEdge', 'icon': Icons.account_balance},
      {'name': 'DataNova', 'icon': Icons.bubble_chart},
      {'name': 'CloudSync', 'icon': Icons.cloud_done},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Top Verified Companies Hiring',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 110,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            // Add 1 to the item count for the "See All" card
            itemCount: companies.length + 1,
            itemBuilder: (context, index) {
              
              // --- SEE ALL CARD (Last Item) ---
              if (index == companies.length) {
                return GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CompaniesListScreen(),
                      ),
                    );
                  },
                  child: Container(
                    width: 125,
                    margin: const EdgeInsets.only(right: 16),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.primary.withValues(alpha:0.3), width: 1.5),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.arrow_forward_rounded,
                          color: AppColors.primaryDark,
                          size: 32,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'See All',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              // --- REGULAR COMPANY CARD ---
              return GestureDetector(
                onTap: () {
                  // Navigate to the Company Detail Screen when clicked
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CompanyDetailScreen(
                        companyName: companies[index]['name'] as String,
                      ),
                    ),
                  );
                },
                child: Container(
                  width: 125,
                  margin: const EdgeInsets.only(right: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200, width: 1.5),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        companies[index]['icon'] as IconData,
                        color: AppColors.primary,
                        size: 32,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        companies[index]['name'] as String,
                        style: const TextStyle(
                          fontSize: 13,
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
// 3. TESTIMONIALS CAROUSEL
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
      'quote':
          "NidusJob's AI fixed my resume in minutes. I got hired at FinEdge within two weeks!",
      'name': "Sarah M.",
      'role': "UI/UX Designer",
    },
    {
      'quote':
          "The smart matching actually works. It suggested a role I wouldn't have found otherwise.",
      'name': "David L.",
      'role': "Frontend Developer",
    },
    {
      'quote':
          "Best job platform out there. The AI recommendations are scary accurate.",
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
                  borderRadius: BorderRadius.circular(20),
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
                          testimonials[index]['name'] as String,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const Text(' • ', style: TextStyle(color: Colors.grey)),
                        Text(
                          testimonials[index]['role'] as String,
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
// 1. RECOMMENDED JOBS PAGE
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
            iconData: Icons.apple,
            iconColor: Colors.black,
            isSaved: false,
          ),
          MatchJobCard(
            company: 'META',
            title: 'Research Assistant',
            meta: 'Remote · Contract · \$4k – 8k',
            matchScore: '88%',
            iconData: Icons.all_inclusive,
            iconColor: Colors.blue,
            isSaved: true,
          ),
          MatchJobCard(
            company: 'STRIPE',
            title: 'Frontend Engineer',
            meta: 'Hybrid · Fulltime · \$8k – 14k',
            matchScore: '95%',
            iconData: Icons.payments,
            iconColor: Color(0xFF635BFF),
            isSaved: false,
          ),
          MatchJobCard(
            company: 'NOTION',
            title: 'Junior UI Designer',
            meta: 'Remote · Internship · \$2k – 4k',
            matchScore: '78%',
            iconData: Icons.note_alt,
            iconColor: Colors.black,
            isSaved: false,
          ),
        ],
      ),
    );
  }
}

// ======================================================================
// 2. SAVED JOBS PAGE
// ======================================================================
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
            iconData: Icons.all_inclusive,
            iconColor: Colors.blue,
            isSaved: true,
          ),
          MatchJobCard(
            company: 'VERCEL',
            title: 'Frontend Intern',
            meta: 'Remote · Internship · \$3k – 5k',
            matchScore: '84%',
            iconData: Icons.change_history,
            iconColor: Colors.black,
            isSaved: true,
          ),
        ],
      ),
    );
  }
}

// ======================================================================
// 3. APPLIED JOBS PAGE
// ======================================================================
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
            iconData: Icons.payments,
            iconColor: Color(0xFF635BFF),
          ),
          AppliedJobCard(
            company: 'VERCEL',
            title: 'Frontend Intern',
            status: 'In Review',
            statusColor: Colors.orange,
            iconData: Icons.change_history,
            iconColor: Colors.black,
          ),
          AppliedJobCard(
            company: 'LINEAR',
            title: 'Junior PM',
            status: 'Interview',
            statusColor: Colors.blue,
            iconData: Icons.linear_scale,
            iconColor: Color(0xFF5E6AD2),
          ),
        ],
      ),
    );
  }
}

// ======================================================================
// 4. EXTERNAL JOBS PAGE
// ======================================================================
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
            iconData: Icons.g_mobiledata,
            iconColor: Colors.red,
            isSaved: false,
          ),
        ],
      ),
    );
  }
}

// --- Shared AppBar Helper ---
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
  );
}

// ======================================================================
// MATCH JOB CARD
// ======================================================================
class MatchJobCard extends StatelessWidget {
  final String company, title, meta, matchScore;
  final IconData iconData;
  final Color iconColor;
  final bool isSaved;

  const MatchJobCard({
    super.key,
    required this.company,
    required this.title,
    required this.meta,
    required this.matchScore,
    required this.iconData,
    required this.iconColor,
    required this.isSaved,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: iconColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(iconData, color: Colors.white, size: 28),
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
  final Color statusColor, iconColor;
  final IconData iconData;

  const AppliedJobCard({
    super.key,
    required this.company,
    required this.title,
    required this.status,
    required this.statusColor,
    required this.iconData,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: iconColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(iconData, color: Colors.white, size: 28),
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
// STATUS TIMELINE GRAPHIC
// ======================================================================
class StatusTimeline extends StatelessWidget {
  const StatusTimeline({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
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
          
          // --- ADD THESE TWO LINES ---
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
// PROFILE PROGRESS BAR CARD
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
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha:0.03),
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
          // The Progress Bar Track
          Stack(
            children: [
              // Background track
              Container(
                height: 8,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              // Animated Fill
              AnimatedFractionallySizedBox(
                duration: const Duration(milliseconds: 1000),
                curve: Curves.easeOutCubic,
                widthFactor: progress,
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha:0.4),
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

// Custom widget to animate the width factor smoothly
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
      AnimatedFractionallySizedBoxState();
}

class AnimatedFractionallySizedBoxState
    extends AnimatedWidgetBaseState<AnimatedFractionallySizedBox> {
  Tween<double>? _widthFactorTween;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _widthFactorTween = visitor(
      _widthFactorTween,
      widget.widthFactor,
      (dynamic value) => Tween<double>(begin: value as double, end: widget.widthFactor),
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
  List<GooeyPoint> points = [];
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
      points.add(GooeyPoint(0.0, i / (count - 1)));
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
    
    Offset pt = GooeyPoint(-margin, 1.0).toOffset(mtx), pt1;
    path.moveTo(pt.dx, pt.dy); 

    pt = GooeyPoint(-margin, 0.0).toOffset(mtx);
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
      GooeyPoint pt = points[i];
      pt.velX -= pt.x * edgeTension * t;
      pt.velX += (1.0 - pt.x) * farEdgeTension * t;
      if (touchOffset != null) {
        double ratio = math.max(0.0, 1.0 - (pt.y - touchOffset!.dy).abs() / maxTouchDistance);
        pt.velX += (touchOffset!.dx - pt.x) * touchTension * ratio * t;
      }
      if (i > 0) _addPointTension(pt, points[i - 1].x, t);
      if (i < l - 1) _addPointTension(pt, points[i + 1].x, t);
      pt.velX *= dampingT;
    }

    for (int i = 0; i < l; i++) {
      GooeyPoint pt = points[i];
      pt.x += pt.velX * t;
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
      mtx..rotateZ(math.pi / 2)..translate(0.0, -1.0);
    } else if (side == Side.right) {
      mtx..rotateZ(math.pi)..translate(-1.0, -1.0);
    } else if (side == Side.bottom) {
      mtx..rotateZ(math.pi * 3 / 2)..translate(-1.0, 0.0);
    }
    return mtx;
  }

  void _addPointTension(GooeyPoint pt0, double x, double t) {
    pt0.velX += (x - pt0.x) * pointTension * t;
  }
}

class GooeyPoint {
  double x;
  double y;
  double velX = 0.0;
  double velY = 0.0;

  GooeyPoint([this.x = 0.0, this.y = 0.0]);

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
  Path getClip(Size size) {
    return edge.buildPath(size, margin: margin);
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => true; 
}

// ======================================================================
// REPLACE both CompaniesListScreen and CompanyDetailScreen entirely
// with these two classes. Everything else in your file stays the same.
// ======================================================================

// ======================================================================
// COMPANIES LIST SCREEN — Redesigned
// ======================================================================
class CompaniesListScreen extends StatefulWidget {
  const CompaniesListScreen({super.key});

  @override
  State<CompaniesListScreen> createState() => _CompaniesListScreenState();
}

class _CompaniesListScreenState extends State<CompaniesListScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  final List<Map<String, dynamic>> _allCompanies = [
    {
      'name': 'NidusTime',
      'industry': 'IT Software',
      'icon': Icons.access_time_filled,
      'jobs': 0,
      'size': '11–50',
      'location': 'Dhaka, BD',
    },
    {
      'name': 'TechFlow',
      'industry': 'Fintech',
      'icon': Icons.layers,
      'jobs': 12,
      'size': '51–200',
      'location': 'San Francisco, US',
    },
    {
      'name': 'FinEdge',
      'industry': 'Finance',
      'icon': Icons.account_balance,
      'jobs': 5,
      'size': '201–500',
      'location': 'London, UK',
    },
    {
      'name': 'DataNova',
      'industry': 'Data Science',
      'icon': Icons.bubble_chart,
      'jobs': 8,
      'size': '11–50',
      'location': 'Austin, US',
    },
    {
      'name': 'CloudSync',
      'industry': 'Cloud Computing',
      'icon': Icons.cloud_done,
      'jobs': 3,
      'size': '51–200',
      'location': 'Remote',
    },
    {
      'name': 'HealthPlus',
      'industry': 'Healthcare',
      'icon': Icons.favorite,
      'jobs': 15,
      'size': '500+',
      'location': 'New York, US',
    },
  ];

  List<Map<String, dynamic>> get _filtered => _query.isEmpty
      ? _allCompanies
      : _allCompanies
          .where((c) =>
              (c['name'] as String)
                  .toLowerCase()
                  .contains(_query.toLowerCase()) ||
              (c['industry'] as String)
                  .toLowerCase()
                  .contains(_query.toLowerCase()))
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
          // ── Dark teal header ──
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
                            color: Colors.white.withValues(alpha:0.12),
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha:0.25),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: AppColors.primary.withValues(alpha:0.4)),
                        ),
                        child: Text(
                          '${_allCompanies.length} Companies',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Top Hiring\nCompanies',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Search bar
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha:0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: Colors.white.withValues(alpha:0.15), width: 1),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.search,
                            color: Colors.white.withValues(alpha:0.6), size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 15),
                            decoration: InputDecoration(
                              hintText: 'Search companies...',
                              hintStyle: TextStyle(
                                  color: Colors.white.withValues(alpha:0.4),
                                  fontSize: 15),
                              border: InputBorder.none,
                              contentPadding:
                                  const EdgeInsets.symmetric(vertical: 14),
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

          // ── White card list ──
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
                    final comp = _filtered[index];
                    return _CompanyListTile(
                      company: comp,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CompanyDetailScreen(
                              companyName: comp['name']),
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

class _CompanyListTile extends StatelessWidget {
  final Map<String, dynamic> company;
  final VoidCallback onTap;

  const _CompanyListTile({required this.company, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasJobs = (company['jobs'] as int) > 0;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha:0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Logo circle
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                company['icon'] as IconData,
                color: AppColors.primary,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    company['name'],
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
                        company['industry'],
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(Icons.circle,
                            size: 3, color: Colors.grey.shade400),
                      ),
                      Icon(Icons.location_on_outlined,
                          size: 13, color: Colors.grey.shade400),
                      const SizedBox(width: 2),
                      Text(
                        company['location'],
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
            const SizedBox(width: 8),
            // Jobs badge
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: hasJobs
                    ? AppColors.primary.withValues(alpha:0.12)
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                hasJobs ? '${company['jobs']} Jobs' : 'No Jobs',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: hasJobs
                      ? AppColors.primaryDark
                      : Colors.grey.shade400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================================
// COMPANY DETAIL SCREEN — Full Redesign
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F6),
      body: CustomScrollView(
        slivers: [
          // ── Hero App Bar ──
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: AppColors.primaryDark,
            leading: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha:0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.arrow_back,
                    color: Colors.white, size: 20),
              ),
            ),
            actions: [
              Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha:0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: IconButton(
                  icon: const Icon(Icons.bookmark_border,
                      color: Colors.white, size: 20),
                  onPressed: () {},
                  padding: EdgeInsets.zero,
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Bg gradient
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
                  // Decorative circle
                  Positioned(
                    top: -40,
                    right: -40,
                    child: Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.primary.withValues(alpha:0.12),
                      ),
                    ),
                  ),
                  // Content
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            children: [
                              // Logo
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha:0.2),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Center(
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
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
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
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary
                                                .withValues(alpha:0.25),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: const Text(
                                            'Verified ✓',
                                            style: TextStyle(
                                              color: AppColors.primary,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'IT Software',
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha:0.7),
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

          // ── Body Content ──
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Quick Stats Row ──
                  Row(
                    children: [
                      _StatPill(
                          icon: Icons.people_outline,
                          label: '11–50 employees'),
                      const SizedBox(width: 10),
                      _StatPill(
                          icon: Icons.location_on_outlined,
                          label: 'Dhaka, BD'),
                      const SizedBox(width: 10),
                      _StatPill(
                          icon: Icons.work_outline, label: '0 Open Jobs'),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── Action Buttons ──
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
                      _IconAction(icon: Icons.outlined_flag),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // ── 3-col stat cards ──
                  Row(
                    children: [
                      _StatCard(
                          title: 'Founded',
                          value: '2024',
                          icon: Icons.calendar_today_outlined),
                      const SizedBox(width: 12),
                      _StatCard(
                          title: 'Industry',
                          value: 'IT',
                          icon: Icons.business_outlined),
                      const SizedBox(width: 12),
                      _StatCard(
                          title: 'Open Jobs',
                          value: '0',
                          icon: Icons.work_outline),
                    ],
                  ),
                  const SizedBox(height: 28),

                  // ── About ──
                  _SectionLabel(label: 'About'),
                  _ContentBlock(
                    child: const Text(
                      'AI-ready Workforce Management Platform for Growing Businesses. All-in-one HR & Workforce Management SaaS designed for scaling companies that need clarity, speed, and control.',
                      style: TextStyle(
                        color: Color(0xFF444D56),
                        height: 1.65,
                        fontSize: 14.5,
                      ),
                    ),
                  ),

                  // ── Mission ──
                  _SectionLabel(label: 'Mission'),
                  _ContentBlock(
                    child: Column(
                      children: [
                        _MissionPoint(
                          title: 'Simplifying business operations',
                          body:
                              'Powerful tools should be intuitive. We eliminate complexity with an integrated platform that grows with you.',
                        ),
                        const SizedBox(height: 16),
                        _MissionPoint(
                          title: 'Unified platform',
                          body:
                              'All your business tools in one place — eliminating data silos and workflow friction.',
                        ),
                        const SizedBox(height: 16),
                        _MissionPoint(
                          title: 'Intelligent automation',
                          body:
                              'Smart workflows that reduce manual work and minimize human error.',
                        ),
                        const SizedBox(height: 16),
                        _MissionPoint(
                          title: 'Scalable growth',
                          body:
                              'Built to scale from startup to enterprise without losing speed.',
                        ),
                      ],
                    ),
                  ),

                  // ── Benefits ──
                  _SectionLabel(label: 'Benefits'),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _benefits
                        .map((b) => _BenefitChip(
                              icon: b['icon'] as IconData,
                              label: b['label'] as String,
                            ))
                        .toList(),
                  ),
                  const SizedBox(height: 28),

                  // ── Achievements ──
                  _SectionLabel(label: 'Achievements'),
                  _ContentBlock(
                    child: Column(
                      children: const [
                        _AchievementRow(text: 'Served over 500+ clients since founding'),
                        _AchievementRow(text: 'Awarded Best Employer 2023'),
                        _AchievementRow(text: 'Expanded to 2 countries'),
                        _AchievementRow(text: '95% client satisfaction rate'),
                        _AchievementRow(text: 'Completed 100+ successful projects'),
                      ],
                    ),
                  ),

                  // ── Memberships ──
                  _SectionLabel(label: 'Memberships'),
                  _ContentBlock(
                    child: const Text(
                      'BASIS · Dhaka Chamber of Commerce (DCCI) · Bangladesh Association of Software and Information Services · ICT Division Partner',
                      style: TextStyle(
                        color: Color(0xFF444D56),
                        height: 1.65,
                        fontSize: 14.5,
                      ),
                    ),
                  ),

                  // ── Applicant Instructions ──
                  _SectionLabel(label: 'How to Apply'),
                  _ContentBlock(
                    child: const Text(
                      'Apply via the link provided. Ensure your profile is fully updated and attach your latest CV. Only shortlisted candidates will be contacted for further steps.',
                      style: TextStyle(
                        color: Color(0xFF444D56),
                        height: 1.65,
                        fontSize: 14.5,
                      ),
                    ),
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

// ── Helper widgets for CompanyDetailScreen ──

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
  const _PrimaryButton(
      {required this.label, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: AppColors.primaryDark,
          borderRadius: BorderRadius.circular(14),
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
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Icon(icon, size: 20, color: Colors.black87),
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
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade100),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha:0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _MissionPoint extends StatelessWidget {
  final String title, body;
  const _MissionPoint({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 3),
          width: 8,
          height: 8,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                body,
                style: TextStyle(
                  fontSize: 13.5,
                  color: Colors.grey.shade600,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AchievementRow extends StatelessWidget {
  final String text;
  const _AchievementRow({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 5),
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha:0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Icon(Icons.check, size: 13, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF444D56),
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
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