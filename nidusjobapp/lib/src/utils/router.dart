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
import 'package:nidusjob_mobile/src/features/legal/view/privacy_policy_view.dart';
import 'package:nidusjob_mobile/src/features/legal/view/terms_view.dart';
import 'package:nidusjob_mobile/src/features/profile/view/profile_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/all_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/recommended_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/resume/view/resume_view.dart';
import 'package:nidusjob_mobile/src/features/applications/view/applied_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/external_jobs/view/external_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/saved_jobs/view/saved_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/search/view/search_results_view.dart';
import 'package:nidusjob_mobile/src/features/companies/model/company_model.dart';
import 'package:nidusjob_mobile/src/features/companies/view/companies_view.dart';
import 'package:nidusjob_mobile/src/features/companies/view/company_detail_view.dart';
import 'package:nidusjob_mobile/src/features/settings/view/settings_view.dart';
import 'package:nidusjob_mobile/src/features/settings/view/change_password_view.dart';
import 'package:nidusjob_mobile/src/features/notifications/view/notification_settings_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/subscription_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/billing_history_view.dart';
import 'package:nidusjob_mobile/src/widgets/main_shell.dart';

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
        redirect: (ctx, state) =>
            state.extra is! OtpArgs ? LoginView.routePath : null,
        builder: (ctx, state) => OtpView(args: state.extra as OtpArgs),
      ),
      GoRoute(
        path: ForgotPasswordView.routePath,
        builder: (ctx, _) => const ForgotPasswordView(),
      ),
      GoRoute(
        path: ResetPasswordView.routePath,
        redirect: (ctx, state) =>
            state.extra is! ResetPasswordArgs ? LoginView.routePath : null,
        builder: (ctx, state) =>
            ResetPasswordView(args: state.extra as ResetPasswordArgs),
      ),
      // ── Persistent shell for the 4 main tabs ────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (ctx, state, shell) => MainShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
              path: FeedView.routePath,
              pageBuilder: (ctx, state) =>
                  const NoTransitionPage(child: FeedView()),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: AllJobsView.routePath,
              pageBuilder: (ctx, state) =>
                  const NoTransitionPage(child: AllJobsView()),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: ProfileView.routePath,
              pageBuilder: (ctx, state) =>
                  const NoTransitionPage(child: ProfileView()),
            ),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: SettingsView.routePath,
              pageBuilder: (ctx, state) =>
                  const NoTransitionPage(child: SettingsView()),
            ),
          ]),
        ],
      ),
      // ── Other routes (no shell) ────────────────────────────────────
      GoRoute(
        path: ResumeView.routePath,
        builder: (ctx, _) => const ResumeView(),
      ),
      GoRoute(
        path: JobDetailView.routePath,
        redirect: (ctx, state) =>
            state.extra is! JobModel ? FeedView.routePath : null,
        builder: (ctx, state) =>
            JobDetailView(job: state.extra as JobModel),
      ),
      GoRoute(
        path: RecommendedJobsView.routePath,
        builder: (ctx, _) => const RecommendedJobsView(),
      ),
      GoRoute(
        path: SearchResultsView.routePath,
        builder: (ctx, _) => const SearchResultsView(),
      ),
      GoRoute(
        path: SavedJobsView.routePath,
        builder: (ctx, _) => const SavedJobsView(),
      ),
      GoRoute(
        path: AppliedJobsView.routePath,
        builder: (ctx, _) => const AppliedJobsView(),
      ),
      GoRoute(
        path: ExternalJobsView.routePath,
        builder: (ctx, _) => const ExternalJobsView(),
      ),
      GoRoute(
        path: CompaniesView.routePath,
        builder: (ctx, _) => const CompaniesView(),
      ),
      GoRoute(
        path: CompanyDetailView.routePath,
        redirect: (ctx, state) =>
            state.extra is! CompanyModel ? CompaniesView.routePath : null,
        builder: (ctx, state) =>
            CompanyDetailView(company: state.extra as CompanyModel),
      ),
      GoRoute(
        path: TermsView.routePath,
        builder: (ctx, _) => const TermsView(),
      ),
      GoRoute(
        path: PrivacyPolicyView.routePath,
        builder: (ctx, _) => const PrivacyPolicyView(),
      ),
      GoRoute(
        path: ChangePasswordView.routePath,
        builder: (ctx, _) => const ChangePasswordView(),
      ),
      GoRoute(
        path: NotificationSettingsView.routePath,
        builder: (ctx, _) => const NotificationSettingsView(),
      ),
      GoRoute(
        path: SubscriptionView.routePath,
        builder: (ctx, _) => const SubscriptionView(),
      ),
      GoRoute(
        path: BillingHistoryView.routePath,
        builder: (ctx, _) => const BillingHistoryView(),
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

  static final _publicRoutes = <String>{
    TermsView.routePath,
    PrivacyPolicyView.routePath,
  };

  String? redirect(BuildContext context, GoRouterState state) {
    final authState = _ref.read(authProvider);
    if (authState.isLoading) return null;
    if (_publicRoutes.contains(state.uri.path)) return null;

    final isLoggedIn = authState.whenOrNull(data: (u) => u) != null;
    final onAuthPage = _authRoutes.contains(state.uri.path);

    if (!isLoggedIn && !onAuthPage) return LoginView.routePath;
    if (isLoggedIn && onAuthPage) return FeedView.routePath;
    return null;
  }
}
