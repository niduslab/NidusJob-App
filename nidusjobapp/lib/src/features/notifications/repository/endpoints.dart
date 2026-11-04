class NotificationEndpoints {
  static const preferences = '/jobs/notifications/preferences/';
  // Registers the device's FCM token with the backend so the server can send
  // push notifications when the user is offline. Verify this path matches the
  // Django URL configuration (the backend may use a different endpoint).
  static const pushToken = '/auth/push-token/';
}
