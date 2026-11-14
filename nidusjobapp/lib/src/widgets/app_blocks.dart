import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';

/// Small shared building blocks from the design system. Use these instead
/// of per-screen copies so cards, tiles, chips and confirms look the same
/// everywhere.

/// Design-system card: `surface` + 1px `border` + `shadow-card`,
/// `radius-lg`. With [onTap] the whole card ripples (clipped to the card).
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? margin;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.s16),
    this.onTap,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final inner = padding == null ? child : Padding(padding: padding!, child: child);
    final card = DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: AppRadius.lgAll,
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: AppRadius.lgAll,
          side: BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? inner : InkWell(onTap: onTap, child: inner),
      ),
    );
    return margin == null ? card : Padding(padding: margin!, child: card);
  }
}

/// 40×40 `sunken` tile with a `brand950` icon: the leading mark of rows.
class AppIconTile extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color color;
  final Color background;

  const AppIconTile(
    this.icon, {
    super.key,
    this.size = 40,
    this.color = AppColors.brand950,
    this.background = AppColors.sunken,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.smAll,
      ),
      child: Icon(icon, size: size / 2, color: color),
    );
  }
}

/// Meaning of a status chip. Colour never stands alone: the chip always
/// carries a word, and usually an icon.
enum AppTone { neutral, brand, success, warning, error }

extension AppToneColors on AppTone {
  /// Soft fill behind the chip.
  Color get soft => switch (this) {
        AppTone.neutral => AppColors.sunken,
        AppTone.brand => AppColors.brand50,
        AppTone.success => AppColors.mint50,
        AppTone.warning => AppColors.warningSoft,
        AppTone.error => AppColors.errorSoft,
      };

  /// Text and icon colour on [soft] (all ≥ 4.5:1).
  Color get text => switch (this) {
        AppTone.neutral => AppColors.body,
        AppTone.brand => AppColors.brand950,
        AppTone.success => AppColors.successText,
        AppTone.warning => AppColors.warningText,
        AppTone.error => AppColors.errorText,
      };
}

/// Status chip (design system: Chip / status): soft fill + matching text
/// colour + optional icon. "Shortlisted", "Rejected", "Interview", "New"…
class AppStatusChip extends StatelessWidget {
  final String label;
  final AppTone tone;
  final IconData? icon;

  const AppStatusChip({
    super.key,
    required this.label,
    this.tone = AppTone.neutral,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: 2),
      decoration: BoxDecoration(color: tone.soft, borderRadius: AppRadius.smAll),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: tone.text),
            const SizedBox(width: AppSpacing.s4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(
                color: tone.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Removable tag (a technology, a preferred location): neutral chip.
class AppTagChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const AppTagChip({super.key, required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label, style: AppText.label),
      deleteIcon: const Icon(Icons.close_rounded, size: 16),
      deleteIconColor: AppColors.muted,
      deleteButtonTooltipMessage: 'Remove',
      onDeleted: onRemove,
      backgroundColor: AppColors.sunken,
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
    );
  }
}

/// Confirm before a destructive action ("Delete", "Withdraw"…). Returns true
/// only when [action] is tapped. The action reads in `errorText`.
Future<bool> confirmDestructive(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          style: TextButton.styleFrom(foregroundColor: AppColors.title),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(foregroundColor: AppColors.errorText),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Pill filter with an optional count (design system: Chip / selected
/// filter): selected = `brand50` fill, `brand950` text, `brand600` border;
/// otherwise `surface` + `borderStrong`.
class FilterPill extends StatelessWidget {
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  const FilterPill({
    super.key,
    required this.label,
    this.count,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.brand950 : AppColors.body;
    return Material(
      color: selected ? AppColors.brand50 : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.fullAll,
        side: BorderSide(
            color: selected ? AppColors.brand600 : AppColors.borderStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon,
                    size: 16,
                    color: selected ? AppColors.brand950 : AppColors.muted),
                const SizedBox(width: 6),
              ],
              // Shrinks (with an ellipsis) instead of overflowing at large
              // text sizes.
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.label.copyWith(
                    color: fg,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                Text(
                  '$count',
                  style: AppText.label.copyWith(
                    color: selected ? AppColors.brand950 : AppColors.muted,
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
}

/// 40×4 drag handle at the top of bottom sheets.
class AppSheetHandle extends StatelessWidget {
  const AppSheetHandle({super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: 40,
        height: 4,
        decoration: const BoxDecoration(
          color: AppColors.borderStrong,
          borderRadius: AppRadius.fullAll,
        ),
      );
}

/// Bottom-sheet shell: `surface`, top corners `radius-lg`, drag handle,
/// bottom safe area. Put the content in [child]; open it with
/// `showModalBottomSheet(backgroundColor: Colors.transparent, …)`.
class AppSheet extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const AppSheet({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(
        AppSpacing.s24, AppSpacing.s12, AppSpacing.s24, AppSpacing.s32),
  });

  @override
  Widget build(BuildContext context) {
    // A Material (not a coloured box) so list tiles and switches inside get
    // their ink.
    return Material(
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: AppSheetHandle()),
              const SizedBox(height: AppSpacing.s16),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
