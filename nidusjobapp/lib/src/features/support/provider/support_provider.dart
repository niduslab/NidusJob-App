import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/support/model/support_ticket_model.dart';
import 'package:nidusjob_mobile/src/features/support/repository/support_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/services/websocket/ws_service.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';

// ── Ticket list (filter = status)
class SupportUnreadNotifier extends Notifier<int> {
  static const pollEvery = Duration(minutes: 2);

  @override
  int build() {
    final userId = ref.watch(
      authProvider.select((a) => a.whenOrNull(data: (u) => u?.id)),
    );
    if (userId == null) return 0;

    var inFront = true;
    final poll = Timer.periodic(pollEvery, (_) {
      if (inFront) refresh();
    });
    final lifecycle = AppLifecycleListener(
      onResume: () {
        inFront = true;
        refresh();
      },
      onHide: () => inFront = false,
    );
    final ws = ref.read(wsServiceProvider).events.listen((event) {
      final t = event['type'] as String? ?? '';
      if (t != 'notification' && t != 'send_notification') return;
      final data = event['data'] ?? event['notification_data'];
      final type = data is Map
          ? data['notification_type'] ?? data['type']
          : null;
      if (type is String && type.startsWith('support_ticket')) refresh();
    });
    ref.onDispose(() {
      poll.cancel();
      lifecycle.dispose();
      ws.cancel();
    });

    Future.microtask(refresh);
    return 0;
  }

  Future<void> refresh() async {
    final result = await SupportRepository(
      dio: ref.read(dioProvider),
    ).getUnreadCount();
    if (!ref.mounted) return;
    result.fold((_) {}, (count) => state = count);
  }
}

final supportUnreadProvider = NotifierProvider<SupportUnreadNotifier, int>(
  SupportUnreadNotifier.new,
);

class SupportTicketsNotifier
    extends BackendPaginatedNotifier<SupportTicketModel> {
  late SupportRepository _repo;

  @override
  void init() {
    _repo = SupportRepository(dio: ref.read(dioProvider));
  }

  @override
  Future<({List<SupportTicketModel> items, bool hasMore})> fetchPage({
    required int page,
    String? search,
    String? filter,
  }) async {
    final result = await _repo.getTickets(status: filter, page: page);
    return result.fold(
      (f) => throw f.message,
      (r) => (items: r.tickets, hasMore: r.hasMore),
    );
  }

  /// Returns null on success, or an error message.
  Future<String?> create({
    required String subject,
    required String category,
    required String description,
    List<PlatformFile> files = const [],
  }) async {
    final result = await _repo.createTicket(
      subject: subject,
      category: category,
      description: description,
      files: files,
    );
    return result.fold((f) => f.message, (ticket) {
      upsert(ticket);
      return null;
    });
  }

  /// Moves [ticket] to the top with its latest status, or drops it when it
  /// no longer matches the active status filter.
  void upsert(SupportTicketModel ticket) {
    final rest = state.items.where((t) => t.id != ticket.id).toList();
    final filter = state.filter;
    final matches = filter == null || filter.isEmpty || filter == ticket.status;
    replaceItems(matches ? [ticket, ...rest] : rest);
  }
}

final supportTicketsProvider =
    NotifierProvider<
      SupportTicketsNotifier,
      BackendPaginatedState<SupportTicketModel>
    >(SupportTicketsNotifier.new);

// ── Single ticket (detail + reply + reopen) ──────────────────────────────────

class SupportTicketDetailNotifier extends AsyncNotifier<SupportTicketModel> {
  SupportTicketDetailNotifier(this.ticketId);

  final int ticketId;
  late SupportRepository _repo;

  @override
  Future<SupportTicketModel> build() async {
    _repo = SupportRepository(dio: ref.read(dioProvider));
    final result = await _repo.getTicket(ticketId);
    return result.fold((f) => throw f.message, (ticket) {
      // Opening the ticket marks it read server-side; mirror that in the list
      // and the nav badge.
      _syncList(ticket.copyWith(unread: false));
      if (ref.exists(supportUnreadProvider)) {
        ref.read(supportUnreadProvider.notifier).refresh();
      }
      return ticket;
    });
  }

  /// Returns null on success, or an error message.
  Future<String?> reply(String body, {List<PlatformFile> files = const []}) =>
      _apply(_repo.addReply(ticketId, body: body, files: files));

  Future<String?> reopen() => _apply(_repo.reopen(ticketId));

  Future<String?> _apply(FutureEither<SupportTicketModel> call) async {
    final result = await call;
    return result.fold((f) => f.message, (ticket) {
      state = AsyncData(ticket);
      _syncList(ticket);
      return null;
    });
  }

  void _syncList(SupportTicketModel ticket) {
    // The list may not be alive (e.g. opened from a notification).
    if (ref.exists(supportTicketsProvider)) {
      ref.read(supportTicketsProvider.notifier).upsert(ticket);
    }
  }
}

final supportTicketDetailProvider = AsyncNotifierProvider.autoDispose
    .family<SupportTicketDetailNotifier, SupportTicketModel, int>(
      SupportTicketDetailNotifier.new,
    );
