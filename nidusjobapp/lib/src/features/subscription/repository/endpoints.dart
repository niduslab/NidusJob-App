class SubscriptionEndpoints {
  static const currentSubscription = '/payment/subscription/current/';
  static const cancelSubscription = '/payment/subscription/cancel/';
  static const paymentHistory = '/payment/history/';
  static const subscriptionHistory = '/payment/subscription/history/';
  static const plans = '/payment/subscription/plans/';
  static const perJobPlans = '/payment/subscription/per-job-plans/';
  static const perJobPurchase = '/payment/subscription/per-job/purchase/';
  static const creditPackages = '/payment/subscription/credit-packages/';
  static const initiatePayment = '/payment/subscription/initiate/';
  static const purchaseCredits = '/payment/subscription/credits/purchase/';
  static const applyCoupon = '/payment/coupon/apply/';
  static const verifyPayment = '/payment/subscription/verify/';
  static const upgradePreview = '/payment/subscription/upgrade/preview/';
  static const downgrade = '/payment/subscription/downgrade/';
  static const cancelDowngrade = '/payment/subscription/cancel-downgrade/';
  // SSLCOMMERZ server-to-server IPN — passed to the SDK as ipn_url. Relative to
  // the Dio baseUrl (which already ends in /api/v1). The real backend route has
  // NO `sslcommerz/` segment (that path 404s → IPN never lands → no activation).
  // Backend must confirm/register this exact path (see
  // docs/api/SSLCOMMERZ_BACKEND_REQUIREMENTS.md §5).
  static const sslcommerzIpn = '/payment/ipn/';
}
