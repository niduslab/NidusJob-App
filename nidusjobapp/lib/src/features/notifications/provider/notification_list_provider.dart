import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/notifications/model/notification_model.dart';
import 'package:nidusjob_mobile/src/features/notifications/repository/notification_list_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/services/websocket/ws_service.dart';

// ── Notification unread count ─────────────────────────────────────────────────

class NotificationUnreadNotifier extends Notifier<int> {
  @override
  int build() {
    _listenWs();
    return 0;
  }

  void _listenWs() {
    ref.read(wsServiceProvider).events.listen((event) {
      final t = event['type'] as String? ?? '';
      if (t == 'notification' || t == 'send_notification') state++;
    });
  }

  void setCount(int count) => state = count;
  void decrement() => state = (state - 1).clamp(0, 99999);
  void clear() => state = 0;
}

final notificationUnreadProvider =
    NotifierProvider<NotificationUnreadNotifier, int>(
        NotificationUnreadNotifier.new);

// ── Notification list ─────────────────────────────────────────────────────────

class NotificationListState {
  final List<NotificationModel> items;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final String? error;
  final int unread;

  const NotificationListState({
    this.items = const [],
    this.isLoading = true,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.error,
    this.unread = 0,
  });

  NotificationListState copyWith({
    List<NotificationModel>? items,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    String? error,
    int? unread,
  }) =>
      NotificationListState(
        items: items ?? this.items,
        isLoading: isLoading ?? this.isLoading,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        hasMore: hasMore ?? this.hasMore,
        error: error,
        unread: unread ?? this.unread,
      );
}

class NotificationListNotifier extends Notifier<NotificationListState> {
  int _page = 1;

  NotificationListRepository get _repo =>
      NotificationListRepository(dio: ref.read(dioProvider));

  @override
  NotificationListState build() {
    _listenWs();
    final isLoggedIn =
        ref.watch(authProvider).whenOrNull(data: (u) => u) != null;
    if (isLoggedIn) Future(_load);
    return const NotificationListState();
  }

  Future<void> _load({bool append = false}) async {
    if (!append) state = state.copyWith(isLoading: true, error: null);
    final result = await _repo.getNotifications(page: _page);
    result.fold(
      (f) => state = state.copyWith(isLoading: false, error: f.message),
      (r) {
        ref.read(notificationUnreadProvider.notifier).setCount(r.unread);
        state = state.copyWith(
          items: append ? [...state.items, ...r.items] : r.items,
          isLoading: false,
          isLoadingMore: false,
          hasMore: r.hasMore,
          unread: r.unread,
        );
      },
    );
  }

  void _listenWs() {
    ref.read(wsServiceProvider).events.listen((event) {
      final t = event['type'] as String? ?? '';
      if (t != 'notification' && t != 'send_notification') return;
      // Backend may send 'data' (existing) or 'notification_data' (README spec).
      final data = (event['data'] ?? event['notification_data'])
          as Map<String, dynamic>?;
      if (data == null) return;
      final notif = NotificationModel.fromJson(data);
      state = state.copyWith(
        items: [notif, ...state.items],
        unread: state.unread + 1,
      );
    });
  }

  Future<void> refresh() async {
    _page = 1;
    state = state.copyWith(isLoading: true, items: [], hasMore: true);
    await _load();
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore || state.isLoading) return;
    _page++;
    state = state.copyWith(isLoadingMore: true);
    await _load(append: true);
  }

  Future<String?> markRead(int id) async {
    final result = await _repo.markRead(id);
    return result.fold(
      (f) => f.message,
      (_) {
        state = state.copyWith(
          items: state.items
              .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
              .toList(),
          unread: (state.unread - 1).clamp(0, 99999),
        );
        ref.read(notificationUnreadProvider.notifier).decrement();
        return null;
      },
    );
  }

  Future<String?> markAllRead() async {
    final result = await _repo.markAllRead();
    return result.fold(
      (f) => f.message,
      (_) {
        state = state.copyWith(
          items: state.items.map((n) => n.copyWith(isRead: true)).toList(),
          unread: 0,
        );
        ref.read(notificationUnreadProvider.notifier).clear();
        return null;
      },
    );
  }

  Future<String?> delete(int id) async {
    final result = await _repo.delete(id);
    return result.fold(
      (f) => f.message,
      (_) {
        final removed = state.items.firstWhere((n) => n.id == id,
            orElse: () => NotificationModel(
                  id: 0,
                  notificationType: '',
                  notificationTypeDisplay: '',
                  notificationCategory: '',
                  data: NotificationData(message: ''),
                  isRead: true,
                  createdAt: DateTime.now(),
                ));
        state = state.copyWith(
          items: state.items.where((n) => n.id != id).toList(),
          unread: removed.isRead
              ? state.unread
              : (state.unread - 1).clamp(0, 99999),
        );
        return null;
      },
    );
  }

  Future<String?> deleteAll() async {
    final result = await _repo.deleteAll();
    return result.fold(
      (f) => f.message,
      (_) {
        state = state.copyWith(items: [], unread: 0, hasMore: false);
        ref.read(notificationUnreadProvider.notifier).clear();
        return null;
      },
    );
  }
}

final notificationListProvider =
    NotifierProvider<NotificationListNotifier, NotificationListState>(
        NotificationListNotifier.new);
