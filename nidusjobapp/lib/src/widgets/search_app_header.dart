import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';

class SearchAppHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String hintText;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  /// Buttons shown at the right of the title row (e.g. a "Saved" shortcut).
  final List<Widget>? actions;

  const SearchAppHeader({
    super.key,
    required this.title,
    this.hintText = 'Search…',
    required this.controller,
    required this.onChanged,
    required this.onClear,
    this.actions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 52);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      leading: Navigator.canPop(context)
          ? IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  size: 20, color: AppColors.title),
              onPressed: () => Navigator.pop(context),
            )
          : null,
      titleSpacing: Navigator.canPop(context) ? 0 : AppSpacing.s16,
      title: Text(
        title,
        style: AppText.title,
      ),
      actions: actions,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(52),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.s16, 0, AppSpacing.s16, AppSpacing.s12),
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: AppText.body.copyWith(color: AppColors.subtle),
              prefixIcon: const Icon(Icons.search_rounded,
                  color: AppColors.muted, size: 20),
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (_, val, _) => val.text.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                        icon: const Icon(Icons.close_rounded,
                            size: 18, color: AppColors.muted),
                        onPressed: onClear,
                      ),
              ),
              filled: true,
              fillColor: AppColors.sunken,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: const OutlineInputBorder(
                borderRadius: AppRadius.mdAll,
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
