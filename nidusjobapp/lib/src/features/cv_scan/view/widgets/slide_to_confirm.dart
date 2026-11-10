import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';

/// A "slide to confirm" bar. The user must drag the thumb to the end to
/// confirm — a deliberate gesture that's hard to trigger by accident, used to
/// force verification of OCR-extracted vital fields.
///
/// [confirmed] is owned by the parent so it can re-lock (set back to false)
/// when the underlying field is edited.
class SlideToConfirm extends StatefulWidget {
  final bool confirmed;
  final bool enabled;
  final VoidCallback onConfirmed;
  final String label;

  const SlideToConfirm({
    super.key,
    required this.confirmed,
    required this.onConfirmed,
    this.enabled = true,
    this.label = 'Slide to confirm',
  });

  @override
  State<SlideToConfirm> createState() => _SlideToConfirmState();
}

class _SlideToConfirmState extends State<SlideToConfirm> {
  static const double _height = 44;
  static const double _thumb = 38;
  double _dx = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.confirmed) {
      return Container(
        height: _height,
        decoration: const BoxDecoration(
          color: AppColors.mint50,
          borderRadius: AppRadius.fullAll,
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle_rounded,
                  color: AppColors.success, size: 20),
              const SizedBox(width: AppSpacing.s8),
              Text(
                'Confirmed',
                style: AppText.label.copyWith(
                  color: AppColors.successText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final disabled = !widget.enabled;
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxDx = constraints.maxWidth - _thumb - 4;
        final progress = maxDx <= 0 ? 0.0 : (_dx / maxDx).clamp(0.0, 1.0);
        return Container(
          height: _height,
          decoration: BoxDecoration(
            color: AppColors.sunken,
            borderRadius: AppRadius.fullAll,
            border: Border.all(color: AppColors.border),
          ),
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Center(
                child: Text(
                  disabled ? 'Fix the field above first' : widget.label,
                  style: AppText.label.copyWith(
                    color: disabled ? AppColors.subtle : AppColors.muted,
                  ),
                ),
              ),
              Positioned(
                left: 2 + _dx,
                child: GestureDetector(
                  onHorizontalDragUpdate: disabled
                      ? null
                      : (d) => setState(
                            () => _dx = (_dx + d.delta.dx).clamp(0.0, maxDx),
                          ),
                  onHorizontalDragEnd: disabled
                      ? null
                      : (_) {
                          if (progress >= 0.9) {
                            widget.onConfirmed();
                          }
                          setState(() => _dx = 0);
                        },
                  child: Container(
                    width: _thumb,
                    height: _thumb,
                    decoration: BoxDecoration(
                      color: disabled ? AppColors.borderStrong : AppColors.brand950,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.surface,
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
