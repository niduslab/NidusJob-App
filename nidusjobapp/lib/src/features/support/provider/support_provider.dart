import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/support/model/support_ticket_model.dart';
import 'package:nidusjob_mobile/src/features/support/repository/support_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/network/types.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';

// ── Ticket list (filter = status) ────────────────────────────────────────────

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

final supportTicketsProvider = NotifierProvider<SupportTicketsNotifier,
    BackendPaginatedState<SupportTicketModel>>(SupportTicketsNotifier.new);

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
      // Opening the ticket marks it read server-side; mirror that in the list.
      _syncList(ticket.copyWith(unread: false));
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
