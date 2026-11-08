import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';

void main() {
  late BuildContext ctx;

  Future<void> pump(WidgetTester t) => t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (c) {
            ctx = c;
            return const SizedBox();
          },
        ),
      ),
    ),
  );

  SnackBar current(WidgetTester t) => t.widget<SnackBar>(find.byType(SnackBar));

  testWidgets('success: floating card, close ×, check icon, 2.5s', (t) async {
    await pump(t);
    ctx.showSuccessSnackBar('Saved');
    await t.pumpAndSettle();
    final s = current(t);
    expect(s.behavior, SnackBarBehavior.floating);
    expect(s.duration, const Duration(milliseconds: 2500));
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(find.text('Saved'), findsOneWidget);
  });

  testWidgets('error stays 5s with error icon', (t) async {
    await pump(t);
    ctx.showErrorSnackBar('Failed');
    await t.pumpAndSettle();
    expect(current(t).duration, const Duration(seconds: 5));
    expect(find.byIcon(Icons.priority_high_rounded), findsOneWidget);
  });

  testWidgets('action button runs and closes', (t) async {
    await pump(t);
    var tapped = false;
    ctx.showErrorSnackBar(
      'Upload failed',
      action: SnackBarAction(label: 'Retry', onPressed: () => tapped = true),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Retry'));
    await t.pumpAndSettle();
    expect(tapped, isTrue);
    expect(find.text('Upload failed'), findsNothing);
  });

  testWidgets('new snackbar replaces the current one (no queue)', (t) async {
    await pump(t);
    ctx.showErrorSnackBar('First');
    await t.pumpAndSettle();
    ctx.showSuccessSnackBar('Second');
    await t.pumpAndSettle();
    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsOneWidget);
  });

  testWidgets('close icon dismisses', (t) async {
    await pump(t);
    ctx.showInfoSnackBar('Hello');
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.close_rounded));
    await t.pumpAndSettle();
    expect(find.text('Hello'), findsNothing);
  });

  testWidgets('notification shows title + body with bell', (t) async {
    await pump(t);
    ScaffoldMessenger.of(ctx).showNotificationSnackBar('New message', 'Hi');
    await t.pumpAndSettle();
    expect(find.text('New message'), findsOneWidget);
    expect(find.text('Hi'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_active_rounded), findsOneWidget);
  });

  testWidgets('copied snackbar shows off Android 13+', (t) async {
    await pump(t);
    await ctx.showCopiedSnackBar('Code copied');
    await t.pumpAndSettle();
    expect(find.text('Code copied'), findsOneWidget);
  });
}
