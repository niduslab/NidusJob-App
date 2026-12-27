import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/applications/provider/applications_provider.dart';
import 'package:nidusjob_mobile/src/features/companies/provider/company_provider.dart';
import 'package:nidusjob_mobile/src/features/companies/provider/following_companies_provider.dart';
import 'package:nidusjob_mobile/src/features/dashboard/provider/dashboard_provider.dart';
import 'package:nidusjob_mobile/src/features/external_jobs/provider/external_jobs_provider.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/provider/interview_invitations_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/provider/all_jobs_provider.dart';
import 'package:nidusjob_mobile/src/features/messaging/provider/messaging_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/provider/job_provider.dart';
import 'package:nidusjob_mobile/src/features/notifications/provider/notification_preferences_provider.dart';
import 'package:nidusjob_mobile/src/features/profile/provider/profile_provider.dart';
import 'package:nidusjob_mobile/src/features/referrals/provider/referral_provider.dart';
import 'package:nidusjob_mobile/src/features/resume/provider/resume_provider.dart';
import 'package:nidusjob_mobile/src/features/saved_jobs/provider/saved_jobs_provider.dart';
import 'package:nidusjob_mobile/src/features/search/provider/search_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/nijo_extras_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/autopilot_provider.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';
import 'package:nidusjob_mobile/src/features/support/provider/support_provider.dart';
import 'package:nidusjob_mobile/src/features/verification/provider/verification_provider.dart';

/// Invalidates every user-scoped provider so stale data from the previous
/// session is never visible after logout or account switch.
void invalidateAllUserProviders(Ref ref) {
  // Profile sections
  ref.invalidate(profileProvider);
  ref.invalidate(workExperienceProvider);
  ref.invalidate(educationProvider);
  ref.invalidate(skillProvider);
  ref.invalidate(projectProvider);
  ref.invalidate(certificationProvider);
  // Resumes
  ref.invalidate(resumeProvider);
  // Jobs
  ref.invalidate(recommendedJobsProvider);
  ref.invalidate(allJobsProvider);
  ref.invalidate(jobsFiltersProvider);
  ref.invalidate(externalJobsProvider);
  ref.invalidate(savedJobsProvider);
  ref.invalidate(applicationsProvider);
  ref.invalidate(interviewInvitationsProvider);
  // Chat: conversations, unread count, blocked users
  ref.invalidate(conversationsProvider);
  ref.invalidate(chatUnreadProvider);
  ref.invalidate(blockedUsersProvider);
  // Companies
  ref.invalidate(companiesProvider);
  ref.invalidate(followingCompaniesProvider);
  // Subscription & billing
  ref.invalidate(subscriptionProvider);
  ref.invalidate(billingHistoryProvider);
  // Support
  ref.invalidate(supportTicketsProvider);
  // Not supportUnreadProvider: it watches authProvider and resets itself.
  // Invalidating it from AuthNotifier is a Riverpod circular dependency,
  // which threw mid-logout and left auth stuck in loading.
  // Notifications
  ref.invalidate(notificationPreferencesProvider);
  // Dashboard
  ref.invalidate(dashboardProvider);
  ref.invalidate(dashboardInsightsProvider);
  ref.invalidate(verificationProvider);
  // Refer & Earn
  ref.invalidate(referralDashboardProvider);
  ref.invalidate(referralQrProvider);
  ref.invalidate(myReferralsProvider);
  ref.invalidate(referralEarningsProvider);
  ref.invalidate(cashoutsProvider);
  // Search (clears results, query, and filters)
  ref.invalidate(searchProvider);
  // Nijo (plan access, messages left)
  ref.invalidate(assistantAccessProvider);
  ref.invalidate(autoApplyProvider);
  ref.invalidate(heldJobsProvider);
  ref.invalidate(journeyProvider);
}
