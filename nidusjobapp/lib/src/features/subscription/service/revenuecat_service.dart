import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import 'package:nidusjob_mobile/src/const/rc_config.dart';

class RevenueCatService {
  RevenueCatService._();

  static bool _initialized = false;

  // Call once in main() after WidgetsFlutterBinding.ensureInitialized().
  static Future<void> initialize() async {
    if (_initialized) return;

    await Purchases.setLogLevel(
        kDebugMode ? LogLevel.debug : LogLevel.error);

    final apiKey =
        Platform.isIOS ? RCConfig.iosApiKey : RCConfig.androidApiKey;

    final config = PurchasesConfiguration(apiKey);
    await Purchases.configure(config);

    _initialized = true;
  }

  // Call after the user logs in so RC links purchases to their account.
  // userId should be the Django user's numeric ID as a string.
  static Future<void> identifyUser(String userId) async {
    try {
      await Purchases.logIn(userId);
    } catch (e) {
      debugPrint('[RC] identifyUser failed: $e');
    }
  }

  // Call on logout so the next session starts anonymous.
  static Future<void> logOut() async {
    try {
      await Purchases.logOut();
    } catch (e) {
      debugPrint('[RC] logOut failed: $e');
    }
  }

  // Returns the NidusJob job-seeker Offering, or null if not configured yet.
  static Future<Offering?> fetchJobSeekerOffering() async {
    try {
      final offerings = await Purchases.getOfferings();
      return offerings.getOffering(RCConfig.jobSeekerOffering) ??
          offerings.current;
    } catch (e) {
      debugPrint('[RC] fetchJobSeekerOffering failed: $e');
      return null;
    }
  }

  // Purchase a Package. Returns CustomerInfo on success, throws on failure.
  // Throws PurchasesErrorCode.purchaseCancelledError when user cancels — the
  // caller should swallow that and NOT show an error snackbar.
  static Future<CustomerInfo> purchase(Package package) =>
      Purchases.purchasePackage(package);

  // Restore previous purchases (required button in iOS App Store apps).
  static Future<CustomerInfo> restorePurchases() =>
      Purchases.restorePurchases();

  // Returns the latest CustomerInfo from RC.
  static Future<CustomerInfo?> getCustomerInfo() async {
    try {
      return await Purchases.getCustomerInfo();
    } catch (e) {
      debugPrint('[RC] getCustomerInfo failed: $e');
      return null;
    }
  }

  // True if the user currently has the job_seeker_premium entitlement.
  static bool hasJobSeekerPremium(CustomerInfo info) =>
      info.entitlements.active.containsKey(RCConfig.jobSeekerEntitlement);

  // Build a map from product identifier → Package for fast lookup.
  // Used in PlansView to match backend plans to RC packages.
  static Map<String, Package> packageMap(Offering offering) {
    final map = <String, Package>{};
    for (final pkg in offering.availablePackages) {
      map[pkg.storeProduct.identifier] = pkg;
    }
    return map;
  }
}
