import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/auth/view/forgot_password_view.dart';
import 'package:nidusjob_mobile/src/features/auth/view/login_view.dart';
import 'package:nidusjob_mobile/src/features/auth/view/otp_view.dart';
import 'package:nidusjob_mobile/src/features/auth/view/reset_password_view.dart';
import 'package:nidusjob_mobile/src/features/auth/view/signup_view.dart';
import 'package:nidusjob_mobile/src/features/feed/view/feed_view.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterNotifier(ref);
  return GoRouter(
    refreshListenable: notifier,
    redirect: notifier.redirect,
    initialLocation: LoginView.routePath,
    routes: [
      GoRoute(
        path: LoginView.routePath,
        builder: (ctx, _) => const LoginView(),
      ),
      GoRoute(
        path: SignupView.routePath,
        builder: (ctx, _) => const SignupView(),
      ),
      GoRoute(
        path: OtpView.routePath,
        builder: (ctx, state) => OtpView(args: state.extra as OtpArgs),
      ),
      GoRoute(
        path: ForgotPasswordView.routePath,
        builder: (ctx, _) => const ForgotPasswordView(),
      ),
      GoRoute(
        path: ResetPasswordView.routePath,
        builder: (ctx, state) =>
            ResetPasswordView(args: state.extra as ResetPasswordArgs),
      ),
      GoRoute(
        path: FeedView.routePath,
        builder: (ctx, _) => const FeedView(),
      ),
    ],
  );
});

class _RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  _RouterNotifier(this._ref) {
    _ref.listen(authProvider, (prev, next) => notifyListeners());
  }

  static final _authRoutes = <String>{
    LoginView.routePath,
    SignupView.routePath,
    OtpView.routePath,
    ForgotPasswordView.routePath,
    ResetPasswordView.routePath,
  };

  String? redirect(BuildContext context, GoRouterState state) {
    final authState = _ref.read(authProvider);
    if (authState.isLoading) return null;

    final isLoggedIn = authState.whenOrNull(data: (u) => u) != null;
    final onAuthPage = _authRoutes.contains(state.uri.path);

    if (!isLoggedIn && !onAuthPage) return LoginView.routePath;
    if (isLoggedIn && onAuthPage) return FeedView.routePath;
    return null;
  }
}
