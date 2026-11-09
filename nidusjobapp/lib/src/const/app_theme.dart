import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';

/// The app-wide Material theme, built only from design-system tokens.
/// Widgets that don't set their own style (buttons, fields, chips, dialogs,
/// sheets, switches, progress…) look right without per-screen code.
ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.brand950,
    onPrimary: AppColors.surface,
    primaryContainer: AppColors.brand50,
    onPrimaryContainer: AppColors.brand950,
    secondary: AppColors.brand600,
    onSecondary: AppColors.surface,
    secondaryContainer: AppColors.brand50,
    onSecondaryContainer: AppColors.brand950,
    tertiary: AppColors.brand700,
    onTertiary: AppColors.surface,
    error: AppColors.errorText,
    onError: AppColors.surface,
    errorContainer: AppColors.errorSoft,
    onErrorContainer: AppColors.errorText,
    surface: AppColors.surface,
    onSurface: AppColors.title,
    onSurfaceVariant: AppColors.muted,
    surfaceContainerLowest: AppColors.surface,
    surfaceContainerLow: AppColors.canvas,
    surfaceContainer: AppColors.canvas,
    surfaceContainerHigh: AppColors.sunken,
    surfaceContainerHighest: AppColors.sunken,
    outline: AppColors.borderStrong,
    outlineVariant: AppColors.border,
    shadow: Color(0xFF101828),
    scrim: Color(0x66011C1B),
    inverseSurface: AppColors.brand950,
    onInverseSurface: AppColors.surface,
    inversePrimary: AppColors.mint200,
    surfaceTint: Colors.transparent,
  );

  const buttonShape = RoundedRectangleBorder(borderRadius: AppRadius.mdAll);
  const buttonSize = Size(64, 48);
  const buttonPadding = EdgeInsets.symmetric(horizontal: AppSpacing.s16);
  final buttonText = AppText.textTheme.labelLarge;

  OutlineInputBorder field(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: AppRadius.mdAll,
        borderSide: BorderSide(color: c, width: w),
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: AppText.text,
    textTheme: AppText.textTheme,
    scaffoldBackgroundColor: AppColors.canvas,
    canvasColor: AppColors.canvas,
    dividerColor: AppColors.border,

    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.title,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      shadowColor: AppColors.border,
      centerTitle: false,
      titleTextStyle: AppText.title,
      iconTheme: const IconThemeData(color: AppColors.title, size: 24),
    ),

    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.brand950,
        foregroundColor: AppColors.surface,
        disabledBackgroundColor: AppColors.sunken,
        disabledForegroundColor: AppColors.subtle,
        minimumSize: buttonSize,
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: buttonText,
        elevation: 0,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.brand950,
        foregroundColor: AppColors.surface,
        disabledBackgroundColor: AppColors.sunken,
        disabledForegroundColor: AppColors.subtle,
        minimumSize: buttonSize,
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: buttonText,
        elevation: 0,
        shadowColor: Colors.transparent,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.title,
        disabledForegroundColor: AppColors.subtle,
        side: const BorderSide(color: AppColors.borderStrong),
        minimumSize: buttonSize,
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.brand700,
        disabledForegroundColor: AppColors.subtle,
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: AppColors.title),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.brand950,
      foregroundColor: AppColors.surface,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
    ),

    // Non-invasive on purpose: no forced fill or padding, and only `border`
    // (not enabledBorder/focusedBorder…), so custom fields that set
    // `border: InputBorder.none` keep their look. Plain fields get a 12px
    // outline that turns brand on focus and red on error.
    inputDecorationTheme: InputDecorationTheme(
      fillColor: AppColors.surface,
      hintStyle: AppText.body.copyWith(color: AppColors.subtle),
      labelStyle: AppText.label.copyWith(color: AppColors.muted),
      // Floating label is teal only while the field is focused, red on
      // error, otherwise muted (was always teal → every filled form
      // looked "active").
      floatingLabelStyle: WidgetStateTextStyle.resolveWith((states) {
        final color = states.contains(WidgetState.error)
            ? AppColors.errorText
            : states.contains(WidgetState.focused)
                ? AppColors.brand700
                : AppColors.muted;
        return AppText.label.copyWith(color: color);
      }),
      helperStyle: AppText.caption,
      errorStyle: AppText.caption.copyWith(color: AppColors.errorText),
      prefixIconColor: AppColors.muted,
      suffixIconColor: AppColors.muted,
      border: field(AppColors.borderStrong),
    ),

    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.brand50,
      disabledColor: AppColors.sunken,
      side: const BorderSide(color: AppColors.borderStrong),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
      labelStyle: AppText.label,
      secondaryLabelStyle: AppText.label.copyWith(color: AppColors.brand950),
      checkmarkColor: AppColors.brand950,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
    ),

    cardTheme: const CardThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: BorderSide(color: AppColors.border),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: AppColors.muted,
      titleTextStyle: AppText.subtitle,
      subtitleTextStyle: AppText.label.copyWith(color: AppColors.muted),
      contentPadding: AppSpacing.screen,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
      titleTextStyle: AppText.title,
      contentTextStyle: AppText.body,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: AppColors.surface,
      showDragHandle: false,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      dragHandleColor: AppColors.borderStrong,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      textStyle: AppText.body.copyWith(color: AppColors.title),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: const BoxDecoration(
        color: AppColors.title,
        borderRadius: AppRadius.smAll,
      ),
      textStyle: AppText.caption.copyWith(color: AppColors.surface),
    ),

    tabBarTheme: TabBarThemeData(
      labelColor: AppColors.brand950,
      unselectedLabelColor: AppColors.muted,
      indicatorColor: AppColors.brand950,
      dividerColor: AppColors.border,
      labelStyle: AppText.textTheme.titleSmall,
      unselectedLabelStyle:
          AppText.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w500),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.brand600,
      linearTrackColor: AppColors.sunken,
      circularTrackColor: Colors.transparent,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? AppColors.surface : AppColors.muted),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? AppColors.brand950 : AppColors.sunken),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? AppColors.brand950 : AppColors.borderStrong),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? AppColors.brand950 : Colors.transparent),
      checkColor: const WidgetStatePropertyAll(AppColors.surface),
      side: const BorderSide(color: AppColors.borderStrong, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? AppColors.brand950 : AppColors.borderStrong),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.brand950,
      selectionColor: AppColors.brand100,
      selectionHandleColor: AppColors.brand600,
    ),
    badgeTheme: const BadgeThemeData(
      backgroundColor: AppColors.error,
      textColor: AppColors.surface,
    ),
  );
}
