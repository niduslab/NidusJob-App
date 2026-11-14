import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/features/settings/view/account_action_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_activity_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/autopilot_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/mock_interview_view.dart';
import 'package:nidusjob_mobile/src/features/applications/model/application_model.dart';
import 'package:nidusjob_mobile/src/features/applications/view/application_detail_view.dart';
import 'package:nidusjob_mobile/src/features/applications/view/application_tracker_view.dart';
import 'package:nidusjob_mobile/src/features/applications/view/applied_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/app_version/view/maintenance_view.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/auth/view/forgot_password_view.dart';
import 'package:nidusjob_mobile/src/features/auth/view/login_view.dart';
import 'package:nidusjob_mobile/src/features/auth/view/otp_view.dart';
import 'package:nidusjob_mobile/src/features/auth/view/reset_password_view.dart';
import 'package:nidusjob_mobile/src/features/auth/view/signup_view.dart';
import 'package:nidusjob_mobile/src/features/companies/model/company_model.dart';
import 'package:nidusjob_mobile/src/features/companies/view/companies_view.dart';
import 'package:nidusjob_mobile/src/features/companies/view/company_detail_view.dart';
import 'package:nidusjob_mobile/src/features/companies/view/following_companies_view.dart';
import 'package:nidusjob_mobile/src/features/companies/view/saved_companies_view.dart';
import 'package:nidusjob_mobile/src/features/external_jobs/view/external_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/feed/view/feed_view.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/interview_invitations_view.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/view/invitation_detail_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/job_model.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/all_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_detail_view.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/recommended_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/legal/view/privacy_policy_view.dart';
import 'package:nidusjob_mobile/src/features/legal/view/return_refund_policy_view.dart';
import 'package:nidusjob_mobile/src/features/legal/view/terms_view.dart';
import 'package:nidusjob_mobile/src/features/notifications/view/notification_settings_view.dart';
import 'package:nidusjob_mobile/src/features/profile/view/profile_view.dart';
import 'package:nidusjob_mobile/src/features/referrals/view/refer_earn_view.dart';
import 'package:nidusjob_mobile/src/features/resume/view/resume_view.dart';
import 'package:nidusjob_mobile/src/features/saved_jobs/view/saved_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/search/view/search_results_view.dart';
import 'package:nidusjob_mobile/src/features/settings/view/change_password_view.dart';
import 'package:nidusjob_mobile/src/features/settings/view/settings_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/billing_history_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/checkout_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/subscription_view.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_ticket_view.dart';
import 'package:nidusjob_mobile/src/features/support/view/support_view.dart';
import 'package:nidusjob_mobile/src/features/verification/view/verification_view.dart';
import 'package:nidusjob_mobile/src/features/messaging/model/conversation_model.dart';
import 'package:nidusjob_mobile/src/features/messaging/view/chat_thread_view.dart';
import 'package:nidusjob_mobile/src/features/messaging/view/messages_view.dart';
import 'package:nidusjob_mobile/src/features/notifications/view/notifications_list_view.dart';
import 'package:nidusjob_mobile/src/features/offers/view/offer_view.dart';
import 'package:nidusjob_mobile/src/features/onboarding/view/onboarding_view.dart';
import 'package:nidusjob_mobile/src/features/splash/view/splash_view.dart';
import 'package:nidusjob_mobile/src/utils/auth_cleanup.dart';
import 'package:nidusjob_mobile/src/utils/talker.dart';
import 'package:nidusjob_mobile/src/widgets/floating_chat_button.dart';
import 'package:nidusjob_mobile/src/widgets/main_shell.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// A global navigator key shared between GoRouter and FcmService so that
/// notification taps can push routes from outside the widget tree.
final navigatorKeyProvider = Provider<GlobalKey<NavigatorState>>(
  (ref) => throw UnimplementedError(
      'navigatorKeyProvider must be overridden in main()'),
);

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterNotifier(ref);
  final navigatorKey = ref.watch(navigatorKeyProvider);
  late final GoRouter router;
  final routeObserver = _CurrentRouteObserver(
    onChanged: (path) => ref.read(currentRoutePathProvider.notifier).update(path),
    getPath: () => router.routerDelegate.currentConfiguration.uri.path,
  );
  router = GoRouter(
    navigatorKey: navigatorKey,
    refreshListenable: notifier,
    redirect: notifier.redirect,
    initialLocation: SplashView.routePath,
    observers: [TalkerRouteObserver(talker), routeObserver],
    routes: [
      GoRoute(
        path: SplashView.routePath,
        builder: (ctx, _) => const SplashView(),
      ),
      GoRoute(
        path: OnboardingView.routePath,
        builder: (ctx, _) => const OnboardingView(),
      ),
      GoRoute(
        path: MaintenanceView.routePath,
        builder: (ctx, state) =>
            MaintenanceView(message: state.extra as String? ?? ''),
      ),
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
              path: CompaniesView.routePath,
              pageBuilder: (ctx, state) =>
                  const NoTransitionPage(child: CompaniesView()),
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
        path: ProfileView.routePath,
        builder: (ctx, _) => const ProfileView(),
      ),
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
        path: FollowingCompaniesView.routePath,
        builder: (ctx, _) => const FollowingCompaniesView(),
      ),
      GoRoute(
        path: SavedCompaniesView.routePath,
        builder: (ctx, _) => const SavedCompaniesView(),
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
        path: ReturnRefundPolicyView.routePath,
        builder: (ctx, _) => const ReturnRefundPolicyView(),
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
        path: PlansView.routePath,
        builder: (ctx, _) => const PlansView(),
      ),
      GoRoute(
        path: BillingHistoryView.routePath,
        builder: (ctx, _) => const BillingHistoryView(),
      ),
      GoRoute(
        path: CheckoutView.routePath,
        redirect: (ctx, state) =>
            state.extra is! CheckoutArgs ? PlansView.routePath : null,
        builder: (ctx, state) =>
            CheckoutView(args: state.extra as CheckoutArgs),
      ),
      GoRoute(
        path: MessagesView.routePath,
        builder: (ctx, _) => const MessagesView(),
      ),
      GoRoute(
        path: ChatThreadView.routePath,
        redirect: (ctx, state) =>
            state.extra is! ConversationModel ? MessagesView.routePath : null,
        builder: (ctx, state) =>
            ChatThreadView(conversation: state.extra as ConversationModel),
      ),
      GoRoute(
        path: NotificationsListView.routePath,
        builder: (ctx, _) => const NotificationsListView(),
      ),
      GoRoute(
        path: SupportView.routePath,
        builder: (ctx, _) => const SupportView(),
      ),
      GoRoute(
        path: AccountActionView.routePath,
        builder: (ctx, state) => AccountActionView(
          action: state.pathParameters['action'] == 'delete'
              ? AccountAction.delete
              : AccountAction.deactivate,
        ),
      ),
      GoRoute(
        path: MockInterviewView.routePath,
        builder: (ctx, state) => MockInterviewView(
          jobId: int.tryParse(state.uri.queryParameters['job'] ?? ''),
        ),
      ),
      GoRoute(
        path: AutopilotView.routePath,
        builder: (ctx, _) => const AutopilotView(),
      ),
      GoRoute(
        path: AssistantActivityView.routePath,
        builder: (ctx, _) => const AssistantActivityView(),
      ),
      GoRoute(
        path: AssistantView.routePath,
        builder: (ctx, state) => AssistantView(
          ask: state.uri.queryParameters['ask'],
          conversationId: int.tryParse(state.uri.queryParameters['c'] ?? ''),
        ),
      ),
      GoRoute(
        path: ApplicationDetailView.routePath,
        builder: (ctx, state) => ApplicationDetailView(
          applicationId: state.pathParameters['id']!,
          application: state.extra is ApplicationModel
              ? state.extra as ApplicationModel
              : null,
        ),
      ),
      GoRoute(
        path: ApplicationTrackerView.routePath,
        builder: (ctx, state) =>
            ApplicationTrackerView(applicationId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: InterviewInvitationsView.routePath,
        builder: (ctx, _) => const InterviewInvitationsView(),
      ),
      GoRoute(
        path: ReferEarnView.routePath,
        builder: (ctx, _) => const ReferEarnView(),
      ),
      GoRoute(
        path: OfferView.routePath,
        builder: (ctx, state) =>
            OfferView(slug: state.pathParameters['slug']!),
      ),
      GoRoute(
        path: VerificationView.routePath,
        builder: (ctx, _) => const VerificationView(),
      ),
      GoRoute(
        path: InvitationDetailView.routePath,
        builder: (ctx, state) =>
            InvitationDetailView(token: state.pathParameters['token']!),
      ),
      // Ticket id in the path (not `extra`) so notification taps can open it.
      GoRoute(
        path: SupportTicketView.routePath,
        redirect: (ctx, state) =>
            int.tryParse(state.pathParameters['id'] ?? '') == null
                ? SupportView.routePath
                : null,
        builder: (ctx, state) => SupportTicketView(
          ticketId: int.parse(state.pathParameters['id']!),
        ),
      ),
      if (kDebugMode)
        GoRoute(
          path: '/debug/logs',
          builder: (ctx, _) => TalkerScreen(talker: talker),
        ),
    ],
  );
  return router;
});

/// Tracks the active route path and updates [currentRoutePathProvider] after
/// each navigation event. Uses addPostFrameCallback so the provider write
/// never happens mid-navigation (which would trigger GoRouter assertion errors).
class _CurrentRouteObserver extends NavigatorObserver {
  final void Function(String) onChanged;
  final String Function() getPath;

  _CurrentRouteObserver({required this.onChanged, required this.getPath});

  void _notify() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      onChanged(getPath());
    });
  }

  @override
  void didPush(Route route, Route? previousRoute) => _notify();
  @override
  void didPop(Route route, Route? previousRoute) => _notify();
  @override
  void didReplace({Route? newRoute, Route? oldRoute}) => _notify();
  @override
  void didRemove(Route route, Route? previousRoute) => _notify();
}

class _RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  _RouterNotifier(this._ref) {
    _ref.listen(authProvider, (prev, next) {
      // Safety net: if auth goes to null from a logged-in state via a path
      // other than logout() (e.g. 401 interceptor), clear stale user data.
      final wasLoggedIn = prev?.whenOrNull(data: (u) => u) != null;
      final isNowLoggedOut =
          !next.isLoading && next.whenOrNull(data: (u) => u) == null;
      if (wasLoggedIn && isNowLoggedOut) {
        invalidateAllUserProviders(_ref);
      }
      // Keep the chat button visibility provider in sync so the global FAB
      // in app.dart can gate on it without watching authProvider directly.
      if (!next.isLoading) {
        final loggedIn = next.whenOrNull(data: (u) => u) != null;
        _ref.read(isLoggedInForChatProvider.notifier).setLoggedIn(loggedIn);
      }
      notifyListeners();
    });
  }

  static final _authRoutes = <String>{
    LoginView.routePath,
    SignupView.routePath,
    OtpView.routePath,
    ForgotPasswordView.routePath,
    ResetPasswordView.routePath,
  };

  static final _publicRoutes = <String>{
    SplashView.routePath,
    OnboardingView.routePath,
    MaintenanceView.routePath,
    TermsView.routePath,
    PrivacyPolicyView.routePath,
    ReturnRefundPolicyView.routePath,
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
