import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/notifications/model/notification_preferences_model.dart';
import 'package:nidusjob_mobile/src/features/notifications/repository/notification_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

class NotificationPreferencesNotifier
    extends AsyncNotifier<NotificationPreferencesModel?> {
  late NotificationRepository _repo;

  @override
  Future<NotificationPreferencesModel?> build() async {
    _repo = NotificationRepository(dio: ref.read(dioProvider));
    final result = await _repo.getPreferences();
    return result.fold((_) => null, (prefs) => prefs);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    final result = await _repo.getPreferences();
    state = result.fold(
      (f) => AsyncError(f.message, StackTrace.current),
      (prefs) => AsyncData(prefs),
    );
  }

  // Optimistic update — reverts on failure, returns error string or null.
  Future<String?> save(NotificationPreferencesModel prefs) async {
    final previous = state.asData?.value;
    state = AsyncData(prefs);
    final result = await _repo.updatePreferences(prefs);
    return result.fold(
      (f) {
        state = AsyncData(previous);
        return f.message;
      },
      (updated) {
        state = AsyncData(updated);
        return null;
      },
    );
  }
}

final notificationPreferencesProvider = AsyncNotifierProvider<
    NotificationPreferencesNotifier, NotificationPreferencesModel?>(
  NotificationPreferencesNotifier.new,
);
