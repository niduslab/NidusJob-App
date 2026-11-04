// ignore_for_file: unused_import
// This file is superseded by router.dart — do not use.
import 'package:nidusjob_mobile/src/features/auth/view/login_view.dart';
import 'package:nidusjob_mobile/src/features/auth/view/signup_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

GoRouter authRouter(Ref ref) => GoRouter(
  initialLocation: LoginView.routePath,
  routes: [
    GoRoute(
      path: LoginView.routePath,
      builder: (context, state) => const LoginView(),
    ),
    GoRoute(
      path: SignupView.routePath,
      builder: (context, state) => const SignupView(),
    ),
  ],
);
