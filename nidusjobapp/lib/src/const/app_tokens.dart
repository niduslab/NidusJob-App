import 'package:flutter/material.dart';

/// Spacing, corner radius, shadow and motion tokens from the design system
/// (https://claude.ai/artifact/7v6EMkvn3m1D4TRSuUdqEQ). Use these instead of
/// raw numbers so every screen shares the same rhythm.

/// Spacing steps. Screen gutter and card padding = [s16]; gap between cards
/// = [s12]; gap between sections = [s24].
class AppSpacing {
  const AppSpacing._();

  static const double s4 = 4; // icon-to-text in chips, label-to-value
  static const double s8 = 8; // between chips, icon-to-text in buttons
  static const double s12 = 12; // between cards, rows inside a card
  static const double s16 = 16; // screen gutter, card padding
  static const double s24 = 24; // between sections
  static const double s32 = 32; // header / empty-state breathing room

  /// Default horizontal screen padding.
  static const EdgeInsets screen = EdgeInsets.symmetric(horizontal: s16);
}

/// Corner radii. Chips [sm], buttons and inputs [md], cards and sheets [lg],
/// pills / avatars / bottom bar [full].
class AppRadius {
  const AppRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double full = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius fullAll = BorderRadius.all(Radius.circular(full));
}

/// The only two shadows. Cards rest on [card] (always with a 1px border);
/// floating things (bottom bar, chat button, toasts, menus) use [float].
class AppShadows {
  const AppShadows._();

  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x0F101828), blurRadius: 2, offset: Offset(0, 1)),
  ];

  static const List<BoxShadow> float = [
    BoxShadow(color: Color(0x1A101828), blurRadius: 24, offset: Offset(0, 8)),
  ];
}

/// Motion: quick and quiet. No bounce or elastic curves.
class AppMotion {
  const AppMotion._();

  static const Duration fast = Duration(milliseconds: 150); // press, toggle
  static const Duration base = Duration(milliseconds: 200); // most changes
  static const Duration slow = Duration(milliseconds: 300); // screens, sheets

  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;

  /// Delay between list items in a first-load stagger (first 8 items only).
  static const Duration stagger = Duration(milliseconds: 30);

  /// True when the user asked the system to reduce motion — skip staggers,
  /// slides and pops; keep short fades only.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}
