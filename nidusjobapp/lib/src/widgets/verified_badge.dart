import 'package:flutter/material.dart';

/// Green "Verified" seal shown beside a verified job seeker's or company's
/// name. Same colours as the web `VerifiedBadge` (tone "seeker").
class VerifiedBadge extends StatelessWidget {
  final double size;
  final String tooltip;
  const VerifiedBadge({
    super.key,
    this.size = 16,
    this.tooltip = 'Verified Candidate',
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => const LinearGradient(
          colors: [Color(0xFF2ED3B0), Color(0xFF0E9F76)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(r),
        child: Icon(Icons.verified_rounded, size: size, color: Colors.white),
      ),
    );
  }
}
