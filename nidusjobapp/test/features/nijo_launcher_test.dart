import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_theme.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/assistant_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/autopilot_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/autopilot_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_launcher.dart';

class _Held extends HeldJobsNotifier {
  final int count;
  _Held(this.count);
  @override
  Future<HeldJobsSummary> build() async =>
      HeldJobsSummary(count: count, conversationId: 7);
}

class _Auto extends AutoApplyNotifier {
  final bool on;
  _Auto(this.on);
  @override
  Future<AutoApplyData> build() async => AutoApplyData(enabled: on);
}

Future<void> _pump(
  WidgetTester tester, {
  required AssistantAccess access,
  int held = 0,
  bool autopilot = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        assistantAccessProvider.overrideWith((ref) async => access),
        heldJobsProvider.overrideWith(() => _Held(held)),
        autoApplyProvider.overrideWith(() => _Auto(autopilot)),
      ],
      child: MaterialApp(
        theme: buildAppTheme(),
        home: const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: Stack(
              children: [
                // Stand-in for the messages button (same size and colour).
                Positioned(
                  bottom: 24,
                  right: 16,
                  child: CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.brand950,
                    child: Icon(
                      Icons.chat_bubble_rounded,
                      color: AppColors.mint200,
                    ),
                  ),
                ),
                Positioned(bottom: 92, right: 16, child: NijoLauncher()),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('shows the frog for users with Nijo, with the held-jobs count', (
    tester,
  ) async {
    await _pump(
      tester,
      access: const AssistantAccess(allowed: true),
      held: 2,
      autopilot: true,
    );
    expect(
      find.bySemanticsLabel('Ask Nijo, 2 jobs need your answers'),
      findsOneWidget,
    );
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('no badge without held jobs', (tester) async {
    await _pump(tester, access: const AssistantAccess(allowed: true));
    expect(find.bySemanticsLabel('Ask Nijo'), findsOneWidget);
  });

  testWidgets('hidden when Nijo is switched off for the user', (tester) async {
    await _pump(
      tester,
      access: const AssistantAccess(allowed: false, code: 'disabled'),
    );
    expect(find.bySemanticsLabel(RegExp('Ask Nijo')), findsNothing);
  });
}
