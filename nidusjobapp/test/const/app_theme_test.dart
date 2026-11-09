import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_theme.dart';

void main() {
  final theme = buildAppTheme();

  test('brand colours match the web theme (nidus-job-frontend theme.tsx)', () {
    expect(AppColors.brand950, const Color(0xFF004744)); // primary.950
    expect(AppColors.mint200, const Color(0xFFA8FBD3)); // secondary.200
    expect(AppColors.title, const Color(0xFF011C1B)); // titleText
    expect(AppColors.body, const Color(0xFF505958)); // bodyText
    expect(theme.colorScheme.primary, AppColors.brand950);
    expect(theme.scaffoldBackgroundColor, AppColors.canvas);
  });

  test('legacy names point at tokens (old mint palette is gone)', () {
    expect(AppColors.primary, AppColors.brand600);
    expect(AppColors.primaryDark, AppColors.brand950);
    expect(AppColors.background, AppColors.brand50);
    const retired = [Color(0xFF2CB977), Color(0xFF184840), Color(0xFFE8F7EE)];
    for (final c in [AppColors.primary, AppColors.primaryDark, AppColors.accentLight]) {
      expect(retired.contains(c), isFalse);
    }
  });

  test('text: Inter by default, Satoshi for headings, 8-style scale', () {
    expect(theme.textTheme.bodyMedium?.fontFamily, AppText.text);
    expect(AppText.display.fontFamily, AppText.heading);
    expect(AppText.headline.fontFamily, AppText.heading);
    expect(AppText.title.fontFamily, AppText.heading);
    final sizes = {
      AppText.display.fontSize, AppText.headline.fontSize, AppText.title.fontSize,
      AppText.subtitle.fontSize, AppText.body.fontSize, AppText.label.fontSize,
      AppText.caption.fontSize, AppText.micro.fontSize,
    };
    expect(sizes, {28.0, 22.0, 18.0, 16.0, 14.0, 13.0, 12.0, 11.0});
  });

  test('every bundled font file declared in pubspec exists', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final assets = RegExp(r'asset: (assets/fonts/\S+)')
        .allMatches(pubspec)
        .map((m) => m.group(1)!)
        .toList();
    expect(assets, hasLength(7)); // Inter ×4, Satoshi ×3
    for (final a in assets) {
      expect(File(a).existsSync(), isTrue, reason: a);
    }
    expect(pubspec.contains('google_fonts'), isFalse,
        reason: 'fonts are bundled; no runtime download');
  });
}
