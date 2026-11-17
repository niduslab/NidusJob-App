import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_theme.dart';
import 'package:nidusjob_mobile/src/features/auth/view/auth_widgets.dart';
import 'package:nidusjob_mobile/src/features/auth/view/password_rules.dart';

Widget _host(Widget child) => MaterialApp(
  theme: buildAppTheme(),
  home: Scaffold(
    body: Padding(padding: const EdgeInsets.all(16), child: child),
  ),
);

BoxDecoration _shell(WidgetTester tester) =>
    tester
            .widget<AnimatedContainer>(find.byType(AnimatedContainer).first)
            .decoration!
        as BoxDecoration;

void main() {
  test('looksLikeEmail', () {
    expect(looksLikeEmail('alamin@niduslab.com'), isTrue);
    expect(looksLikeEmail(' a@b.co '), isTrue);
    expect(looksLikeEmail('alamin@niduslab'), isFalse);
    expect(looksLikeEmail('alamin niduslab.com'), isFalse);
  });

  testWidgets(
    'email field: soft fill idle, white + ring focused, ✓ when valid',
    (tester) async {
      final c = TextEditingController();
      await tester.pumpWidget(
        _host(
          AuthTextField(
            controller: c,
            hint: 'Email',
            icon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
          ),
        ),
      );
      expect(_shell(tester).color, AppColors.sunken);
      expect(find.bySemanticsLabel('Looks good'), findsNothing);

      await tester.enterText(find.byType(TextField), 'alamin@niduslab');
      await tester.pumpAndSettle();
      expect(_shell(tester).color, AppColors.surface);
      expect(find.bySemanticsLabel('Looks good'), findsNothing);

      await tester.enterText(find.byType(TextField), 'alamin@niduslab.com');
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Looks good'), findsOneWidget);
    },
  );

  testWidgets('error shows "⚠ message" under the field and hides the ✓', (
    tester,
  ) async {
    final c = TextEditingController(text: 'alamin@niduslab.com');
    Widget field(String? error) => _host(
      AuthTextField(
        controller: c,
        hint: 'Email',
        keyboardType: TextInputType.emailAddress,
        errorText: error,
      ),
    );
    await tester.pumpWidget(field(null));
    await tester.pumpAndSettle(); // the ✓ pops in
    expect(find.bySemanticsLabel('Looks good'), findsOneWidget);

    await tester.pumpWidget(field('Email is required'));
    await tester.pumpAndSettle(); // the shake finishes
    expect(find.text('Email is required'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    expect(find.bySemanticsLabel('Looks good'), findsNothing);
  });

  testWidgets('password strength follows the rules', (tester) async {
    Future<void> rules(int met) => tester.pumpWidget(
      _host(
        PasswordRules(
          hasMinLength: met > 0,
          hasUppercase: met > 1,
          hasLowercase: met > 2,
          hasNumber: met > 3,
          show: true,
        ),
      ),
    );
    for (final (met, word) in [
      (1, 'Weak'),
      (2, 'Fair'),
      (3, 'Good'),
      (4, 'Strong'),
    ]) {
      await rules(met);
      expect(find.text(word), findsOneWidget, reason: '$met rules met');
    }
  });
}
