import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/provider/env_provider.dart';
import 'package:nidusjob_mobile/src/utils/router.dart';
import 'package:nidusjob_mobile/src/widgets/floating_chat_button.dart';

class Applications extends ConsumerStatefulWidget {
  const Applications({super.key});

  @override
  ConsumerState<Applications> createState() => _ApplicationsState();
}

class _ApplicationsState extends ConsumerState<Applications> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final isConfigured = ref.read(envStatusProvider);
      if (!isConfigured && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '⚠️ Backend URL not found! Must have forgotten .env file.',
            ),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'NidusJob',
      routerConfig: router,
      localizationsDelegates: const [
        quill.FlutterQuillLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2CB977)),
        useMaterial3: true,
        textTheme: GoogleFonts.plusJakartaSansTextTheme(),
      ),
      // Global chat bubble — visible on screens without the FloatingNavBar.
      // FloatingNavBar suppresses this and provides the FAB itself at equal spacing.
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Consumer(
          builder: (context, ref, _) {
            final suppress = ref.watch(suppressGlobalChatProvider);
            // Mirror the same hMargin formula used by FloatingNavBar.
            final t =
                (MediaQuery.sizeOf(context).width / 390).clamp(0.75, 1.0);
            final hMargin = 40.0 * t;
            return Stack(
              children: [
                child!,
                if (!suppress)
                  Positioned(
                    bottom: 24,
                    right: hMargin,
                    child: const FloatingChatButton(),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
