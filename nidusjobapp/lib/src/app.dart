import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/provider/env_provider.dart';
import 'package:nidusjob_mobile/src/utils/router.dart';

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
      ),
    );
  }
}
