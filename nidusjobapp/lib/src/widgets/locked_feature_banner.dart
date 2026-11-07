import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';

/// Amber "upgrade to unlock" strip for plan-gated features.
class LockedFeatureBanner extends StatelessWidget {
  final String title;
  final String message;

  const LockedFeatureBanner({
    super.key,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      color: const Color(0xFFFFF3CD),
      child: Row(
        children: [
          const Icon(Icons.lock_outline_rounded,
              size: 18, color: Color(0xFF856404)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF856404),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF856404),
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => context.push(PlansView.routePath),
            child: const Text(
              'Upgrade',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF6B4E00),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
