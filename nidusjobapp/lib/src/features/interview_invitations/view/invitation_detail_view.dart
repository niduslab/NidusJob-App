import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/model/interview_invitation_model.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/provider/interview_invitations_provider.dart';
import 'package:nidusjob_mobile/src/features/interview_invitations/repository/interview_invitation_repository.dart';
import 'package:nidusjob_mobile/src/services/websocket/ws_service.dart';
import 'package:nidusjob_mobile/src/utils/quill_html.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:url_launcher/url_launcher.dart';

final _dayFmt = DateFormat('EEE, d MMM');
final _timeFmt = DateFormat('h:mm a');
final _fullFmt = DateFormat('EEEE, d MMMM y · h:mm a');

class InvitationDetailView extends ConsumerWidget {
  final String token;

  const InvitationDetailView({super.key, required this.token});

  static const routePath = '/interviews/:token';
  static String pathFor(String token) => '/interviews/$token';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(invitationByTokenProvider(token));
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: const AppHeader(title: 'Interview Invitation', showBell: false),
      body: async.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (e, _) => Padding(
          padding: const EdgeInsets.all(16),
          child: _StateCard(
            icon: Icons.error_outline_rounded,
            iconColor: Colors.red.shade400,
            title: 'Invitation not found',
            body: 'This invitation may be invalid or has been removed.',
            action: TextButton(
              onPressed: () =>
                  ref.invalidate(invitationByTokenProvider(token)),
              child: const Text('Retry'),
            ),
          ),
        ),
        data: (inv) => _content(context, inv),
      ),
    );
  }

  Widget _content(BuildContext context, InterviewInvitation inv) {
    if (inv.isPending) return _SlotPicker(invitation: inv);

    final Widget state = switch (inv.status) {
      'accepted' => _AcceptedCard(invitation: inv),
      'declined' => _StateCard(
          icon: Icons.event_busy_outlined,
          title: 'You declined this invitation',
          body: inv.declineReason.isNotEmpty
              ? 'Your note: ${inv.declineReason}'
              : null,
        ),
      'cancelled' => _StateCard(
          icon: Icons.cancel_outlined,
          iconColor: Colors.red.shade400,
          title: 'The employer cancelled this invitation',
          body: inv.cancellationReason.isNotEmpty
              ? inv.cancellationReason
              : null,
        ),
      'rescheduled' => const _StateCard(
          icon: Icons.update_rounded,
          title: 'This invitation was replaced',
          body: 'The employer sent a new invitation with updated times. '
              'Check your invitations list.',
        ),
      // 'expired', or pending past its deadline.
      _ => _StateCard(
          icon: Icons.hourglass_disabled_rounded,
          title: 'This invitation has expired',
          body: 'The reply window has passed. You can contact the employer '
              'to ask for new times.',
          action: inv.employer.email.isEmpty
              ? null
              : TextButton.icon(
                  onPressed: () => launchUrl(
                    Uri(scheme: 'mailto', path: inv.employer.email),
                  ),
                  icon: const Icon(Icons.mail_outline_rounded, size: 18),
                  label: const Text('Email employer'),
                ),
        ),
    };
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [_Hero(invitation: inv), const SizedBox(height: 16), state],
    );
  }
}

// ── Header with title, company, details ──────────────────────────────────────

class _Hero extends StatelessWidget {
  final InterviewInvitation invitation;
  const _Hero({required this.invitation});

  @override
  Widget build(BuildContext context) {
    final inv = invitation;
    final description =
        QuillHtml.documentFromSaved(inv.description).toPlainText().trim();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${inv.companyLabel.toUpperCase()} INVITES YOU',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: Color(0xFFC9A961),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            inv.title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          if (inv.jobTitle.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              inv.jobTitle,
              style: TextStyle(
                fontSize: 13,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ],
          if (description.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              description,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _HeroChip(Icons.timer_outlined, '${inv.durationMinutes} minutes'),
              _HeroChip(
                inv.meetingPlatform == 'in_person'
                    ? Icons.place_outlined
                    : inv.meetingPlatform == 'phone'
                        ? Icons.call_outlined
                        : Icons.videocam_outlined,
                meetingPlatformLabel(inv.meetingPlatform,
                    location: inv.location),
              ),
              if (inv.isPending && inv.expiresAt != null)
                _HeroChip(
                  Icons.event_outlined,
                  'Reply by ${DateFormat('d MMM, h:mm a').format(inv.expiresAt!)}',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  final IconData icon;
  final String text;
  const _HeroChip(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: const Color(0xFFC9A961)),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withValues(alpha: 0.85),
          ),
        ),
      ],
    );
  }
}

// ── Slot picker (pending) ────────────────────────────────────────────────────

class _SlotPicker extends ConsumerStatefulWidget {
  final InterviewInvitation invitation;
  const _SlotPicker({required this.invitation});

  @override
  ConsumerState<_SlotPicker> createState() => _SlotPickerState();
}

class _SlotPickerState extends ConsumerState<_SlotPicker> {
  late final InterviewInvitationRepository _repo;
  late final WsService _ws;
  StreamSubscription<Map<String, dynamic>>? _wsSub;
  Timer? _ticker;
  Timer? _refreshHold;

  int? _heldSlotId;
  int _remaining = 0;
  final _otherHolds = <int>{};
  final _taken = <int>{};
  DateTime? _day;
  bool _busy = false;
  bool _confirmed = false;

  InterviewInvitation get _inv => widget.invitation;
  String get _token => _inv.token;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(interviewInvitationRepositoryProvider);
    _ws = ref.read(wsServiceProvider);

    for (final s in _inv.slots) {
      if (s.heldByOther) _otherHolds.add(s.id);
    }
    if (_inv.slots.isNotEmpty) _day = _dateOnly(_inv.slots.first.start);
    final mine = _inv.slots.where((s) => s.heldByMe).firstOrNull;
    // Re-hold to learn the remaining time and restart the countdown
    // (after the first frame — _hold calls setState).
    if (mine != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _hold(mine);
      });
    }

    _ws.send({'type': 'interview_invite_subscribe', 'token': _token});
    _wsSub = _ws.events.listen(_onWsEvent);
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    _ws.send({'type': 'interview_invite_unsubscribe', 'token': _token});
    _ticker?.cancel();
    _refreshHold?.cancel();
    // Free the slot for others if the user leaves without confirming.
    final held = _heldSlotId;
    if (held != null && !_confirmed) _repo.release(_token, held);
    super.dispose();
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  // ── Realtime ──────────────────────────────────────────────────────────────

  void _onWsEvent(Map<String, dynamic> e) {
    final slotId = (e['slot_id'] as num?)?.toInt();
    switch (e['type']) {
      case 'interview_slot_held':
        if (slotId != null && slotId != _heldSlotId) {
          setState(() => _otherHolds.add(slotId));
        }
      case 'interview_slot_released':
        if (slotId != null) setState(() => _otherHolds.remove(slotId));
      case 'interview_status_changed':
        final invId = (e['invitation_id'] as num?)?.toInt();
        if (invId == _inv.id) {
          _reload();
        } else if (slotId != null) {
          // Another candidate confirmed this time.
          setState(() => _taken.add(slotId));
          if (slotId == _heldSlotId) _clearHold();
        }
    }
  }

  void _reload() {
    ref.invalidate(invitationByTokenProvider(_token));
    ref.read(interviewInvitationsProvider.notifier).refresh();
  }

  // ── Hold / release ────────────────────────────────────────────────────────

  Future<void> _hold(InvitationSlot slot) async {
    final previous = _heldSlotId;
    setState(() => _busy = true);
    if (previous != null && previous != slot.id) {
      _repo.release(_token, previous);
    }
    final result = await _repo.hold(_token, slot.id);
    if (!mounted) return;
    result.fold(
      (f) {
        setState(() {
          _busy = false;
          _otherHolds.add(slot.id);
          if (previous != null) _clearHold(notify: false);
        });
        context.showErrorSnackBar(
            'Could not hold this time — ${f.message}. Try another.');
      },
      (seconds) {
        setState(() {
          _busy = false;
          _heldSlotId = slot.id;
          _remaining = seconds;
        });
        _startTimers();
      },
    );
  }

  void _startTimers() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remaining <= 1) {
        _clearHold();
        context.showErrorSnackBar('Your hold expired. Pick a time again.');
      } else {
        setState(() => _remaining--);
      }
    });
    // Keep the hold alive while the user decides, like the web.
    _refreshHold?.cancel();
    _refreshHold = Timer.periodic(const Duration(seconds: 60), (_) async {
      final id = _heldSlotId;
      if (id == null) return;
      final r = await _repo.hold(_token, id);
      if (!mounted) return;
      r.fold((_) => _clearHold(), (s) => setState(() => _remaining = s));
    });
  }

  void _clearHold({bool notify = true}) {
    _ticker?.cancel();
    _refreshHold?.cancel();
    _heldSlotId = null;
    _remaining = 0;
    if (notify && mounted) setState(() {});
  }

  // ── Confirm / decline ─────────────────────────────────────────────────────

  Future<void> _confirm() async {
    final id = _heldSlotId;
    if (id == null) return;
    setState(() => _busy = true);
    final result = await _repo.confirm(_token, id);
    if (!mounted) return;
    setState(() => _busy = false);
    result.fold(
      (f) {
        if (f.code == kSlotTaken) {
          setState(() => _taken.add(id));
          _clearHold();
          context.showErrorSnackBar(
              'That time was just taken. Please pick another.');
        } else if (f.code == kInvitationExpired) {
          context.showErrorSnackBar('This invitation has expired.');
          _reload();
        } else {
          context.showErrorSnackBar(f.message);
        }
      },
      (_) {
        _confirmed = true;
        _clearHold();
        HapticFeedback.mediumImpact();
        context.showSuccessSnackBar('Interview confirmed! 🎉');
        _reload();
      },
    );
  }

  Future<void> _decline() async {
    final reason = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _DeclineSheet(),
    );
    if (reason == null || !mounted) return;
    setState(() => _busy = true);
    final result = await _repo.decline(_token, reason);
    if (!mounted) return;
    setState(() => _busy = false);
    result.fold(
      (f) => context.showErrorSnackBar(f.message),
      (_) {
        _clearHold(notify: false);
        context.showSuccessSnackBar('Invitation declined');
        _reload();
      },
    );
  }

  // ── UI ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final days = <DateTime>{for (final s in _inv.slots) _dateOnly(s.start)}
        .toList()
      ..sort();
    final slots =
        _inv.slots.where((s) => _dateOnly(s.start) == _day).toList();
    final held = _inv.slots.where((s) => s.id == _heldSlotId).firstOrNull;
    final tz = DateTime.now().timeZoneName;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            children: [
              _Hero(invitation: _inv),
              const SizedBox(height: 20),
              const Text(
                'PICK A TIME',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Times are in your local time ($tz).'
                '${_inv.employerTimezone.isNotEmpty ? ' Employer is in ${_inv.employerTimezone}.' : ''}',
                style: TextStyle(fontSize: 12, color: AppColors.grey500),
              ),
              const SizedBox(height: 12),
              if (days.isEmpty)
                Text('No times were offered.',
                    style: TextStyle(color: AppColors.grey600))
              else ...[
                SizedBox(
                  height: 64,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: days.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => _DayChip(
                      day: days[i],
                      selected: days[i] == _day,
                      onTap: () => setState(() => _day = days[i]),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in slots)
                      _SlotChip(
                        slot: s,
                        isMine: s.id == _heldSlotId,
                        isTaken: _taken.contains(s.id),
                        isHeldByOther: _otherHolds.contains(s.id) &&
                            s.id != _heldSlotId,
                        remaining: _remaining,
                        onTap: _busy ? null : () => _hold(s),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        _BottomBar(
          heldSlot: held,
          remaining: _remaining,
          busy: _busy,
          onConfirm: _confirm,
          onDecline: _decline,
        ),
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  final DateTime day;
  final bool selected;
  final VoidCallback onTap;

  const _DayChip({
    required this.day,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : AppColors.black87;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 62,
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryDark : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primaryDark : AppColors.grey200,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              DateFormat('EEE').format(day),
              style: TextStyle(
                fontSize: 11,
                color: fg.withValues(alpha: 0.7),
              ),
            ),
            Text(
              DateFormat('d').format(day),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
            Text(
              DateFormat('MMM').format(day),
              style: TextStyle(fontSize: 10, color: fg.withValues(alpha: 0.7)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlotChip extends StatelessWidget {
  final InvitationSlot slot;
  final bool isMine;
  final bool isTaken;
  final bool isHeldByOther;
  final int remaining;
  final VoidCallback? onTap;

  const _SlotChip({
    required this.slot,
    required this.isMine,
    required this.isTaken,
    required this.isHeldByOther,
    required this.remaining,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final unavailable = isTaken || isHeldByOther;
    final Color bg = isMine
        ? AppColors.primaryDark
        : unavailable
            ? AppColors.grey100
            : Colors.white;
    final Color fg = isMine
        ? Colors.white
        : unavailable
            ? AppColors.grey400
            : AppColors.black87;
    final label = isMine
        ? 'Held ${remaining ~/ 60}:${(remaining % 60).toString().padLeft(2, '0')}'
        : isTaken
            ? 'Taken'
            : isHeldByOther
                ? 'On hold'
                : null;

    return GestureDetector(
      onTap: unavailable || isMine ? null : onTap,
      child: Container(
        width: 104,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isMine ? AppColors.primaryDark : AppColors.grey200,
          ),
        ),
        child: Column(
          children: [
            Text(
              _timeFmt.format(slot.start),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: fg,
                decoration: isTaken ? TextDecoration.lineThrough : null,
              ),
            ),
            if (label != null)
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isMine
                      ? const Color(0xFFC9A961)
                      : AppColors.grey500,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final InvitationSlot? heldSlot;
  final int remaining;
  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onDecline;

  const _BottomBar({
    required this.heldSlot,
    required this.remaining,
    required this.busy,
    required this.onConfirm,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    final slot = heldSlot;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.grey200)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (slot != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${_dayFmt.format(slot.start)} · '
                    '${_timeFmt.format(slot.start)} – ${_timeFmt.format(slot.end)}'
                    '  (held for you)',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.grey600),
                  ),
                ),
              Row(
                children: [
                  TextButton(
                    onPressed: busy ? null : onDecline,
                    child: Text('Decline',
                        style: TextStyle(color: Colors.red.shade600)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: slot == null || busy ? null : onConfirm,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryDark,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: AppColors.grey200,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2),
                              )
                            : Text(
                                slot == null
                                    ? 'Pick a time above'
                                    : 'Confirm this time',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeclineSheet extends StatefulWidget {
  const _DeclineSheet();

  @override
  State<_DeclineSheet> createState() => _DeclineSheetState();
}

class _DeclineSheetState extends State<_DeclineSheet> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Decline invitation?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                'The employer will be notified. You can add a short note '
                '(optional).',
                style: TextStyle(fontSize: 13, color: AppColors.grey600),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _ctrl,
                minLines: 3,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'e.g. I accepted another offer',
                  hintStyle: TextStyle(color: AppColors.grey400, fontSize: 14),
                  filled: true,
                  fillColor: const Color(0xFFF4F6F9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () =>
                          Navigator.pop(context, _ctrl.text.trim()),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade600,
                        foregroundColor: Colors.white,
                        elevation: 0,
                      ),
                      child: const Text('Decline'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Accepted ─────────────────────────────────────────────────────────────────

class _AcceptedCard extends StatelessWidget {
  final InterviewInvitation invitation;
  const _AcceptedCard({required this.invitation});

  Future<void> _open(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) context.showErrorSnackBar('Could not open the link');
    }
  }

  @override
  Widget build(BuildContext context) {
    final inv = invitation;
    final c = inv.confirmed;
    final start = inv.acceptedStart;
    final link = c?.meetingLink.isNotEmpty == true ? c!.meetingLink : inv.meetingLink;
    final location = c?.location.isNotEmpty == true ? c!.location : inv.location;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Color(0xFF15803D)),
              SizedBox(width: 8),
              Text(
                'CONFIRMED',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                  color: Color(0xFF15803D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (start != null)
            Text(
              _fullFmt.format(start),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.black87,
              ),
            ),
          const SizedBox(height: 4),
          Text(
            '${c?.durationMinutes ?? inv.durationMinutes} minutes · '
            '${meetingPlatformLabel(c?.meetingPlatform ?? inv.meetingPlatform, location: location)}',
            style: TextStyle(fontSize: 13, color: AppColors.grey600),
          ),
          if (c != null && c.meetingId.isNotEmpty) ...[
            const SizedBox(height: 4),
            SelectableText(
              'Meeting ID: ${c.meetingId}'
              '${c.meetingPasscode.isNotEmpty ? '   Passcode: ${c.meetingPasscode}' : ''}',
              style: TextStyle(fontSize: 13, color: AppColors.grey700),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              if (link.isNotEmpty)
                ElevatedButton.icon(
                  onPressed: () => _open(context, link),
                  icon: const Icon(Icons.videocam_rounded, size: 18),
                  label: const Text('Join meeting'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                  ),
                ),
              if (c?.icsUrl != null && c!.icsUrl!.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => _open(context, c.icsUrl!),
                  icon: const Icon(Icons.event_rounded, size: 18),
                  label: const Text('Add to calendar'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Non-pending states ───────────────────────────────────────────────────────

class _StateCard extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String title;
  final String? body;
  final Widget? action;

  const _StateCard({
    required this.icon,
    this.iconColor,
    required this.title,
    this.body,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: iconColor ?? AppColors.grey400),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.black87,
            ),
          ),
          if (body != null) ...[
            const SizedBox(height: 6),
            Text(
              body!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.grey600),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 8), action!],
        ],
      ),
    );
  }
}
