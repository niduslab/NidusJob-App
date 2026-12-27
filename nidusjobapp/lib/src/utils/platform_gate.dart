import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;

/// Paid plans, offers and checkout are hidden on iOS (App Store guideline
/// 3.1.1: digital subscriptions need In-App Purchase, and a link out to a
/// web payment page is rejected). Android and the web keep them. Flip this
/// when In-App Purchase exists.
bool get paymentsEnabled => defaultTargetPlatform != TargetPlatform.iOS;
