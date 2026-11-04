import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';

class HowItWorksView extends StatelessWidget {
  static const routePath = '/how-it-works';

  const HowItWorksView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded,
              color: AppColors.primaryDark),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'How NidusJob Works',
          style: TextStyle(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: const SingleChildScrollView(
        child: _NidusJobSnakeTimeline(),
      ),
    );
  }
}

// ── Snake timeline widget ─────────────────────────────────────────────────────

class _NidusJobSnakeTimeline extends StatelessWidget {
  const _NidusJobSnakeTimeline();

  @override
  Widget build(BuildContext context) {
    const double y1 = 60.0;
    const double y2 = 300.0;
    const double y3 = 540.0;
    const double y4 = 780.0;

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
              style: TextStyle(fontSize: 13, color: Colors.black87, height: 1.5),
              textAlign: TextAlign.center,
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              const horizontalMargin = 70.0;
              return SizedBox(
                height: 1000,
                width: w,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _SnakePainter(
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
                      child: const _StepCircle(num: '01'),
                    ),
                    Positioned(
                      top: y1 + 35,
                      left: horizontalMargin - 10,
                      width: w * 0.55,
                      child: const _StepCard(
                        title: 'Create Your Profile',
                        desc:
                            'Sign up and build a comprehensive profile highlighting your skills, experiences, and career aspirations.',
                      ),
                    ),
                    Positioned(
                      top: y2 - 24,
                      right: horizontalMargin - 24,
                      child: const _StepCircle(num: '02'),
                    ),
                    Positioned(
                      top: y2 + 35,
                      right: horizontalMargin - 10,
                      width: w * 0.55,
                      child: const _StepCard(
                        title: 'Browse Smart Matches',
                        desc:
                            'Our AI analyzes thousands of job postings to find opportunities perfectly aligned with your profile.',
                        textAlign: TextAlign.right,
                      ),
                    ),
                    Positioned(
                      top: y2 - 50,
                      right: horizontalMargin + 5,
                      child: const _FloatingIcon(Icons.grid_view_rounded),
                    ),
                    Positioned(
                      top: y3 - 24,
                      left: horizontalMargin - 24,
                      child: const _StepCircle(num: '03'),
                    ),
                    Positioned(
                      top: y3 + 35,
                      left: horizontalMargin - 10,
                      width: w * 0.55,
                      child: const _StepCard(
                        title: 'Get AI Recommendations',
                        desc:
                            'Receive personalized job suggestions based on your preferences, skills, and career trajectory.',
                      ),
                    ),
                    Positioned(
                      top: y3 - 50,
                      left: horizontalMargin + 5,
                      child: const _FloatingIcon(Icons.public),
                    ),
                    Positioned(
                      top: y4 - 24,
                      right: 120,
                      child: const _StepCircle(num: '04', isActive: true),
                    ),
                    Positioned(
                      top: y4 + 35,
                      right: horizontalMargin - 10,
                      width: w * 0.65,
                      child: const _StepCard(
                        title: 'Apply & Connect',
                        desc:
                            'Submit optimized applications and track your progress with real-time updates from employers.',
                        textAlign: TextAlign.right,
                      ),
                    ),
                    Positioned(
                      top: y4 + 5,
                      right: horizontalMargin + 10,
                      child: const _FloatingIcon(Icons.fact_check_outlined),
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

// ── Step card ─────────────────────────────────────────────────────────────────

class _StepCard extends StatelessWidget {
  final String title;
  final String desc;
  final TextAlign textAlign;

  const _StepCard({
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

// ── Step circle ───────────────────────────────────────────────────────────────

class _StepCircle extends StatelessWidget {
  final String num;
  final bool isActive;

  const _StepCircle({required this.num, this.isActive = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: isActive ? AppColors.primaryDark : Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
          ),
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

// ── Floating icon decoration ──────────────────────────────────────────────────

class _FloatingIcon extends StatelessWidget {
  final IconData icon;

  const _FloatingIcon(this.icon);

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

// ── Snake path painter ────────────────────────────────────────────────────────

class _SnakePainter extends CustomPainter {
  final double y1, y2, y3, y4, margin;

  _SnakePainter({
    required this.y1,
    required this.y2,
    required this.y3,
    required this.y4,
    required this.margin,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    const trackThickness = 18.0;
    final curveTightness = margin / 2;

    final trackPaint = Paint()
      ..color = const Color(0xFFDCE2E0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = trackThickness
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(margin, y1)
      ..lineTo(w - margin, y1)
      ..quadraticBezierTo(
          w - curveTightness, y1, w - curveTightness, (y1 + y2) / 2)
      ..quadraticBezierTo(w - curveTightness, y2, w - margin, y2)
      ..lineTo(margin, y2)
      ..quadraticBezierTo(curveTightness, y2, curveTightness, (y2 + y3) / 2)
      ..quadraticBezierTo(curveTightness, y3, margin, y3)
      ..lineTo(w - margin, y3)
      ..quadraticBezierTo(
          w - curveTightness, y3, w - curveTightness, (y3 + y4) / 2)
      ..quadraticBezierTo(w - curveTightness, y4, w - 120, y4);

    canvas.drawPath(path, trackPaint);

    final progressPaint = Paint()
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

    final endProgress = Path()
      ..moveTo(w - margin - 20, y3)
      ..quadraticBezierTo(
          w - curveTightness, y3, w - curveTightness, (y3 + y4) / 2)
      ..quadraticBezierTo(w - curveTightness, y4, w - 120, y4);
    canvas.drawPath(endProgress, progressPaint);

    _drawLadder(canvas, Offset(w - margin - 15, y1 + 40),
        Offset(w - margin - 35, y2 - 40));
    _drawLadder(canvas, Offset(margin + 15, y2 + 40),
        Offset(margin + 35, y3 - 40));
    _drawLadder(canvas, Offset(w - margin - 15, y3 + 40),
        Offset(w - margin - 35, y4 - 40));
  }

  void _drawLadder(Canvas canvas, Offset p1, Offset p2) {
    final lp = Paint()
      ..color = const Color(0xFFB4C5C0)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    const ladderWidth = 18.0;

    canvas.drawLine(p1, p2, lp);
    canvas.drawLine(
        p1.translate(ladderWidth, 0), p2.translate(ladderWidth, 0), lp);
    for (int i = 1; i < 7; i++) {
      final t = i / 7;
      canvas.drawLine(
        Offset.lerp(p1, p2, t)!,
        Offset.lerp(p1.translate(ladderWidth, 0), p2.translate(ladderWidth, 0),
            t)!,
        lp,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
