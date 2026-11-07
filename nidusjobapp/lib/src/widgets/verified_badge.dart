import 'package:flutter/material.dart';

/// Green "Verified Candidate" seal shown beside a verified job seeker's name.
/// Same colours as the web `VerifiedBadge` (tone "seeker").
class VerifiedBadge extends StatelessWidget {
  final double size;
  const VerifiedBadge({super.key, this.size = 16});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Verified Candidate',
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
