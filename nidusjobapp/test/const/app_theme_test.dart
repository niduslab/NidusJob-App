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

  // ── Design-system guard ────────────────────────────────────────────────
  // Screens use tokens only. If this fails, use AppColors / AppText instead
  // of a raw value — or, for a real exception, add the file below with why.
  group('design-system guard (lib/src outside const/)', () {
    final files = Directory('lib/src')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.replaceAll(r'\', '/').contains('lib/src/const/'))
        .toList();
    String rel(File f) => f.path.replaceAll(r'\', '/');

    List<String> offenders(RegExp pattern, Set<String> allowed) => [
          for (final f in files)
            if (!allowed.any(rel(f).endsWith))
              for (final (i, line) in f.readAsLinesSync().indexed)
                if (pattern.hasMatch(line)) '${rel(f)}:${i + 1}: ${line.trim()}',
        ];

    test('no hard-coded colours', () {
      expect(
        offenders(RegExp(r'Color\(0x'), {
          'auth/view/auth_widgets.dart', // LinkedIn brand mark
          'companies/view/company_detail_view.dart', // LinkedIn/Facebook/X marks
          'referrals/view/referral_extras.dart', // share-row brand marks
          'offers/model/offer_model.dart', // admin-picked offer themes (web offerThemes.ts)
          'widgets/verified_badge.dart', // same seal colours as the web badge
          'assistant/view/nijo_avatar.dart', // Nijo mascot (web AssistantOrb)
          'assistant/view/nijo_gear_paint.dart', // Nijo's accessories (web AssistantOrb)
          'assistant/view/nijo_hero.dart', // orbit moons + confetti (web NijoHero)
        }),
        isEmpty,
      );
    });

    test('no raw Material palette colours', () {
      expect(
        offenders(
          RegExp(r'(^|[^A-Za-z])Colors\.(?!transparent\b)'),
          {'widgets/verified_badge.dart'}, // white is only the ShaderMask base
        ),
        isEmpty,
      );
    });

    test('no hand-written font sizes', () {
      expect(
        offenders(RegExp(r'fontSize:'), {
          'feed/view/feed_view.dart', // Home hero headline 30 + feed card title
          'profile/view/profile_view.dart', // name size scales with its box
          'widgets/floating_nav_bar.dart', // 10px count badge
        }),
        isEmpty,
      );
    });

    test('no weights above 700', () {
      expect(offenders(RegExp(r'FontWeight\.w[89]00'), const {}), isEmpty);
    });

    test('retired mint/forest palette is gone', () {
      expect(
        offenders(RegExp(r'0xFF(2CB977|184840|E8F7EE|25D97C)', caseSensitive: false),
            const {}),
        isEmpty,
      );
    });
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
