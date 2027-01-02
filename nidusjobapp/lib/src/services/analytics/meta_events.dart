import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Meta (Facebook) App Events for ad measurement: installs are logged by
/// the SDK itself; this adds sign-up, login, application and profile events.
/// Every call is fire-and-forget and never throws, so tracking can't break
/// a user action.
class MetaEvents {
  MetaEvents._();

  static final _fb = FacebookAppEvents();

  /// Call once at start-up. On iOS asks for the tracking permission first
  /// and tells Meta the answer. Without a yes, no advertiser id is sent.
  static Future<void> init() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        var status = await AppTrackingTransparency.trackingAuthorizationStatus;
        if (status == TrackingStatus.notDetermined) {
          // The system shows the prompt only when the app is active.
          await Future<void>.delayed(const Duration(milliseconds: 800));
          status = await AppTrackingTransparency.requestTrackingAuthorization();
        }
        await _fb.setAdvertiserTracking(
          enabled: status == TrackingStatus.authorized,
        );
      }
    } catch (e) {
      if (kDebugMode) debugPrint('[Meta] init failed: $e');
    }
  }

  static Future<void> _log(String name, [Map<String, Object>? params]) async {
    try {
      await _fb.logEvent(name: name, parameters: params);
    } catch (e) {
      if (kDebugMode) debugPrint('[Meta] $name failed: $e');
    }
  }

  static Future<void> signUpCompleted() async {
    try {
      await _fb.logCompletedRegistration(registrationMethod: 'email');
    } catch (e) {
      if (kDebugMode) debugPrint('[Meta] sign-up failed: $e');
    }
  }

  static Future<void> login({String method = 'email'}) =>
      _log('fb_mobile_login', {'method': method});

  static Future<void> jobApplied(String jobId) =>
      _log('job_application_submitted', {'job_id': jobId});

  /// Logged once per phone, the first time a CV is saved, so a second upload
  /// does not count as another completed profile.
  static Future<void> profileCompleted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_kProfileLogged) ?? false) return;
      await prefs.setBool(_kProfileLogged, true);
      await _log('profile_cv_completed');
    } catch (e) {
      if (kDebugMode) debugPrint('[Meta] profile event failed: $e');
    }
  }

  static const _kProfileLogged = 'meta_profile_cv_logged';
}
