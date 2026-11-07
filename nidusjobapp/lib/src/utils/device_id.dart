import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

const _kDeviceIdKey = 'nidus_device_id';

/// Random id this app install keeps — same idea as the web's `getBrowserId()`.
/// Sent with login so the admin's "Login tracking" can tell apart devices
/// that share one Wi-Fi IP. Not tied to hardware; reinstalling makes a new one.
Future<String?> getDeviceId() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kDeviceIdKey);
    if (saved != null && saved.isNotEmpty) return saved;
    final id = _uuidV4();
    await prefs.setString(_kDeviceIdKey, id);
    return id;
  } catch (_) {
    return null; // optional field — login works without it
  }
}

String _uuidV4() {
  final r = Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40; // version 4
  b[8] = (b[8] & 0x3f) | 0x80; // RFC 4122 variant
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}
