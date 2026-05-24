import 'package:flutter_dotenv/flutter_dotenv.dart';

class RCConfig {
  RCConfig._();

  static String get iosApiKey =>
      dotenv.env['RC_IOS_API_KEY'] ?? 'appl_REPLACE_WITH_YOUR_KEY';

  static String get androidApiKey =>
      dotenv.env['RC_ANDROID_API_KEY'] ?? 'goog_REPLACE_WITH_YOUR_KEY';

  // Entitlement that unlocks all paid job-seeker features.
  static const jobSeekerEntitlement = 'job_seeker_premium';

  // RC Offering identifier configured in the dashboard.
  static const jobSeekerOffering = 'job_seeker_plans';

  // Product ID convention: nidusjob_js_{tier}_{cycle}
  // e.g. nidusjob_js_standard_monthly, nidusjob_js_professional_yearly
  static String productId(String tier, String billingCycle) =>
      'nidusjob_js_${tier}_$billingCycle';

  // Credit consumable IDs: nidusjob_js_credits_{amount}
  static String creditProductId(int amount) => 'nidusjob_js_credits_$amount';
}
