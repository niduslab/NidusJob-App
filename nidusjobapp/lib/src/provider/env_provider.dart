import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Checks if backend URL is loaded from .env file
/// Returns true if loaded from .env, false if using fallback
final envStatusProvider = Provider<bool>((ref) {
  final isConfigured = dotenv.env.containsKey('API_BASE_URL');
  return isConfigured;
});
