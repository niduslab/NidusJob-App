import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/referrals/model/referral_model.dart';
import 'package:nidusjob_mobile/src/features/referrals/provider/referral_provider.dart';
import 'package:nidusjob_mobile/src/features/referrals/view/cashout_sheet.dart';
import 'package:nidusjob_mobile/src/features/referrals/view/referral_extras.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:share_plus/share_plus.dart';

const _teal = Color(0xFF004744);
final _date = DateFormat('d MMM y');

/// Refer & Earn (port of web /jobseeker/refer-earn).
class ReferEarnView extends ConsumerStatefulWidget {
  const ReferEarnView({super.key});

  static const routePath = '/refer-earn';

  @override
  ConsumerState<ReferEarnView> createState() => _ReferEarnViewState();
}

class _ReferEarnViewState extends ConsumerState<ReferEarnView> {
  int _tab = 0; // 0 referrals · 1 earnings · 2 cashouts

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) refreshReferralData(ref);
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(referralDashboardProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: const AppHeader(title: 'Refer & Earn', showBell: false),
      body: async.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Failed to load your referral dashboard.',
                style: TextStyle(color: AppColors.grey600),
              ),
              TextButton(
                onPressed: () => ref.invalidate(referralDashboardProvider),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
        data: (d) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async => refreshReferralData(ref),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              32 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: _content(d),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(ReferralDashboard d) {
    final p = d.program;
    if (!p.enabled) {
      return const [
        _Info(
          title: 'Refer & Earn is paused',
          body:
              'The referral program is currently unavailable. Check back '
              'soon — your balance and referral history are safe.',
        ),
      ];
    }
    if (!d.canShare) {
      return const [
        _Info(
          title: 'Referral access is not enabled yet',
          body:
              "Your account doesn't have referral sharing enabled. Please "
              'contact support if you believe this is a mistake.',
        ),
      ];
    }
    return [
      _Hero(program: p),
      const SizedBox(height: 12),
      _InviteCard(d: d),
      const SizedBox(height: 12),
      _StatsRow(d: d),
      const SizedBox(height: 12),
      _WalletCard(
        d: d,
        onCashout: () async {
          final sent = await CashoutSheet.show(context, d);
          if (sent && mounted) {
            refreshReferralData(ref);
            context.showSuccessSnackBar(
              'Cashout requested. We will process it soon.',
            );
          }
        },
      ),
      const SizedBox(height: 16),
      _Tabs(selected: _tab, onSelect: (i) => setState(() => _tab = i)),
      const SizedBox(height: 8),
      switch (_tab) {
        0 => _ReferralsList(program: p),
        1 => const _EarningsList(),
        _ => const _CashoutsList(),
      },
      const SizedBox(height: 16),
      _HowItWorks(program: p),
      if (p.facebookPageUrl.isNotEmpty) ...[
        const SizedBox(height: 12),
        FacebookPageShareCard(
          pageUrl: p.facebookPageUrl,
          shareCount: d.facebookShareCount,
        ),
      ],
    ];
  }
}

// ── Hero ─────────────────────────────────────────────────────────────────────

class _Hero extends StatelessWidget {
  final ReferralProgram program;
  const _Hero({required this.program});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF003023), _teal, Color(0xFF0A655D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Invite friends, earn money',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Earn ${taka(program.reward)} per job seeker · '
            '${taka(program.employerReward)} per employer · '
            '${taka(program.cSuiteReward)} per C-Suite executive.',
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Cash out to bKash or Nagad from ${taka(program.minCashout)}.',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFFA8FBD3),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Invite (code, link, QR) ──────────────────────────────────────────────────

class _InviteCard extends ConsumerWidget {
  final ReferralDashboard d;
  const _InviteCard({required this.d});

  void _copy(BuildContext context, String text, String what) {
    Clipboard.setData(ClipboardData(text: text));
    context.showSuccessSnackBar('$what copied');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _Card(
      title: 'Your invite',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CopyRow(
            label: 'Code',
            value: d.code,
            onCopy: () => _copy(context, d.code, 'Code'),
          ),
          const SizedBox(height: 8),
          _CopyRow(
            label: 'Link',
            value: d.link,
            onCopy: () => _copy(context, d.link, 'Link'),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () => Share.share(
              'Join NidusJob — AI-powered job search. Sign up with my '
              'link: ${d.link}',
            ),
            icon: const Icon(Icons.share_rounded, size: 18),
            label: const Text('Share invite link'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _teal,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size.fromHeight(46),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          EqualGrid(
            perRow: 3,
            children: [
              ReferralActionTile(
                icon: const FaIcon(FontAwesomeIcons.facebook),
                label: 'Facebook',
                color: const Color(0xFF1877F2),
                onTap: () => shareOnFacebook(d.link),
              ),
              ReferralActionTile(
                icon: const Icon(Icons.qr_code_2_rounded),
                label: 'QR code',
                onTap: () => _QrSheet.show(context, d.link),
              ),
              ReferralActionTile(
                icon: const Icon(Icons.campaign_outlined),
                label: 'Rules',
                color: Colors.red.shade700,
                background: Colors.red.shade50,
                onTap: () => ReferralRulesSheet.show(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet with the referral QR + share (keeps the invite card compact).
class _QrSheet extends ConsumerWidget {
  final String link;
  const _QrSheet({required this.link});

  static Future<void> show(BuildContext context, String link) =>
      showModalBottomSheet(
        context: context,
        useRootNavigator: true,
        // Default sheet is capped at 9/16 of the screen — QR + button
        // overflowed on short phones. Let it size to content and scroll.
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: Colors.white,
        builder: (_) => _QrSheet(link: link),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qr = ref.watch(referralQrProvider);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Your QR code',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Show it to a friend — they scan it with their phone camera '
            'to open your invite link. Or share the image in any chat or '
            'post. Anyone who signs up through it counts as your referral.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.grey500),
          ),
          const SizedBox(height: 16),
          qr.when(
            loading: () => const SizedBox(
              height: 220,
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              ),
            ),
            error: (_, _) => SizedBox(
              height: 120,
              child: Center(
                child: Text(
                  "Couldn't load the QR code.",
                  style: TextStyle(color: AppColors.grey600),
                ),
              ),
            ),
            data: (bytes) => Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.grey200),
                  ),
                  child: Image.memory(bytes, width: 220, height: 220),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => Share.shareXFiles([
                    XFile.fromData(
                      bytes,
                      mimeType: 'image/png',
                      name: 'nidusjob-referral-qr.png',
                    ),
                  ], text: 'Scan to join NidusJob: $link'),
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('Share or save QR'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _teal,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CopyRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onCopy;
  const _CopyRow({
    required this.label,
    required this.value,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6F9),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: AppColors.grey500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            tooltip: 'Copy',
            onPressed: onCopy,
            icon: const Icon(Icons.copy_rounded, size: 18, color: _teal),
          ),
        ],
      ),
    );
  }
}

// ── Stats + wallet ───────────────────────────────────────────────────────────

class _StatsRow extends StatelessWidget {
  final ReferralDashboard d;
  const _StatsRow({required this.d});

  @override
  Widget build(BuildContext context) {
    // 2×2 so labels never squeeze; icon + number + label on one line.
    Widget tile(String label, int value, IconData icon, Color color) =>
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.grey200),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$value',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: AppColors.grey600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
    final p = d.program;
    return Column(
      children: [
        EqualGrid(
          perRow: 2,
          children: [
            tile(
              'Invited',
              d.total,
              Icons.group_add_outlined,
              AppColors.black87,
            ),
            tile(
              'Pending',
              d.pending,
              Icons.hourglass_top_rounded,
              const Color(0xFFB45309),
            ),
            tile(
              'Verified',
              d.verified,
              Icons.verified_outlined,
              const Color(0xFF15803D),
            ),
            tile(
              'Rejected',
              d.rejected,
              Icons.block_rounded,
              Colors.red.shade600,
            ),
          ],
        ),
        if (p.weeklyCapEnabled && p.weeklyCap > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '${d.verifiedThisWeek} of ${p.weeklyCap} rewards verified this '
              'week (weekly limit).',
              style: TextStyle(fontSize: 11, color: AppColors.grey500),
            ),
          ),
      ],
    );
  }
}

class _WalletCard extends StatelessWidget {
  final ReferralDashboard d;
  final VoidCallback onCashout;
  const _WalletCard({required this.d, required this.onCashout});

  @override
  Widget build(BuildContext context) {
    final min = d.program.minCashout;
    final progress = min > 0 ? (d.balance / min).clamp(0.0, 1.0) : 1.0;
    return _Card(
      title: 'Wallet',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            taka(d.balance),
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w900,
              color: _teal,
            ),
          ),
          Text(
            'Available balance',
            style: TextStyle(fontSize: 12, color: AppColors.grey500),
          ),
          const SizedBox(height: 12),
          EqualGrid(
            perRow: 2,
            children: [
              for (final (label, value) in [
                ('Total earned', d.lifetimeEarned),
                ('Paid out', d.lifetimePaidOut),
              ])
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F6F9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.grey500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        taka(value),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (!d.canCashout && !d.hasPendingCashout && min > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                color: AppColors.primary,
                backgroundColor: AppColors.grey100,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${taka((min - d.balance).clamp(0, double.infinity))} more to '
              'reach the ${taka(min)} minimum.',
              style: TextStyle(fontSize: 11, color: AppColors.grey500),
            ),
          ],
          if (d.hasPendingCashout) ...[
            const SizedBox(height: 10),
            Text(
              'You have a cashout in progress.',
              style: TextStyle(fontSize: 12, color: Colors.orange.shade800),
            ),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: d.canCashout ? onCashout : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _teal,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.grey200,
                elevation: 0,
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Request cashout',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── History tabs ─────────────────────────────────────────────────────────────

class _Tabs extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  const _Tabs({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    const labels = ['Referrals', 'Earnings', 'Cashouts'];
    // Full-width segmented control — three equal parts, no wrapping.
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE9EEF2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final (i, l) in labels.indexed)
            Expanded(
              child: GestureDetector(
                onTap: () => onSelect(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: selected == i ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: selected == i
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        l,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: selected == i ? _teal : AppColors.grey600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Paged list body shared by the three tabs.
class _PagedList<T> extends StatelessWidget {
  final BackendPaginatedState<T> state;
  final VoidCallback onMore;
  final String empty;
  final Widget Function(T) itemBuilder;

  const _PagedList({
    required this.state,
    required this.onMore,
    required this.empty,
    required this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) {
    if (state.isLoading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.primary,
          ),
        ),
      );
    }
    if (state.items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Text(
          state.error ?? empty,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppColors.grey500),
        ),
      );
    }
    return Column(
      children: [
        for (final item in state.items) itemBuilder(item),
        if (state.hasMore)
          TextButton(
            onPressed: state.isLoadingMore ? null : onMore,
            child: Text(state.isLoadingMore ? 'Loading…' : 'Load more'),
          ),
      ],
    );
  }
}

class _ReferralsList extends ConsumerWidget {
  final ReferralProgram program;
  const _ReferralsList({required this.program});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(myReferralsProvider);
    const filters = <(String?, String)>[
      (null, 'All'),
      ('pending', 'Pending'),
      ('verified', 'Verified'),
      ('rejected', 'Rejected'),
    ];
    final current = filters.firstWhere(
      (f) => f.$1 == state.filter,
      orElse: () => filters.first,
    );
    // One tab row only — status filter lives in a small dropdown, not a
    // second chip row (two stacked tab rows confused users).
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'People you invited',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.grey600,
              ),
            ),
            const Spacer(),
            PopupMenuButton<String?>(
              initialValue: state.filter,
              tooltip: 'Filter by status',
              position: PopupMenuPosition.under,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              onSelected: (v) =>
                  ref.read(myReferralsProvider.notifier).setFilter(v),
              itemBuilder: (_) => [
                for (final (value, label) in filters)
                  PopupMenuItem<String?>(
                    value: value,
                    child: Row(
                      children: [
                        Expanded(child: Text(label)),
                        if (state.filter == value)
                          const Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: _teal,
                          ),
                      ],
                    ),
                  ),
              ],
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: state.filter == null ? AppColors.grey200 : _teal,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.filter_list_rounded,
                      size: 16,
                      color: _teal,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      current.$2,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _teal,
                      ),
                    ),
                    const Icon(
                      Icons.arrow_drop_down_rounded,
                      size: 18,
                      color: _teal,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _referralItems(ref, state),
      ],
    );
  }

  Widget _referralItems(
    WidgetRef ref,
    BackendPaginatedState<MyReferral> state,
  ) {
    return _PagedList<MyReferral>(
      state: state,
      onMore: () => ref.read(myReferralsProvider.notifier).loadMore(),
      empty: state.filter == null
          ? 'No one has joined through your link yet. Share it to get started!'
          : 'No referrals with this status.',
      itemBuilder: (r) {
        final (Color fg, Color bg) = switch (r.status) {
          'verified' => (const Color(0xFF15803D), const Color(0xFFDCFCE7)),
          'eligible' => (const Color(0xFF1D4ED8), const Color(0xFFDBEAFE)),
          'rejected' || 'revoked' => (Colors.red.shade700, Colors.red.shade50),
          _ => (const Color(0xFFB45309), const Color(0xFFFEF3C7)),
        };
        final hint = r.hint(program);
        return _Row(
          title: r.name.isNotEmpty ? r.name : r.emailMasked,
          subtitle: [
            switch (r.userType) {
              'employer' => 'Employer',
              'c_suite' => 'C-Suite',
              _ => 'Job seeker',
            },
            if (r.createdAt != null) _date.format(r.createdAt!),
          ].join(' · '),
          hint: hint,
          hintRed: r.status == 'rejected' || r.status == 'revoked',
          trailing: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _Pill(r.status[0].toUpperCase() + r.status.substring(1), fg, bg),
              if (r.status == 'verified' && r.reward != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '+${taka(r.reward!)}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF15803D),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _EarningsList extends ConsumerWidget {
  const _EarningsList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _PagedList<ReferralTransaction>(
      state: ref.watch(referralEarningsProvider),
      onMore: () => ref.read(referralEarningsProvider.notifier).loadMore(),
      empty: 'No earnings yet.',
      itemBuilder: (t) {
        final credit = t.amount >= 0;
        return _Row(
          title: t.description.isNotEmpty
              ? t.description
              : t.type.replaceAll('_', ' '),
          subtitle: [
            if (t.createdAt != null) _date.format(t.createdAt!),
            'Balance ${taka(t.balanceAfter)}',
          ].join(' · '),
          trailing: Text(
            '${credit ? '+' : '−'}${taka(t.amount.abs())}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: credit ? const Color(0xFF15803D) : Colors.red.shade600,
            ),
          ),
        );
      },
    );
  }
}

class _CashoutsList extends ConsumerWidget {
  const _CashoutsList();

  Future<void> _cancel(
    BuildContext context,
    WidgetRef ref,
    CashoutRequest c,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel cashout?'),
        content: Text(
          'Cancel the ${taka(c.amount)} ${payoutMethodLabel(c.method)} '
          'request to ${c.account}? The amount is refunded to your balance '
          'right away.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep request'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Yes, cancel it',
              style: TextStyle(color: Colors.red.shade600),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final r = await ref.read(referralRepositoryProvider).cancelCashout(c.id);
    if (!context.mounted) return;
    r.fold((f) => context.showErrorSnackBar(f.message), (_) {
      refreshReferralData(ref);
      context.showSuccessSnackBar('Cashout cancelled — amount refunded.');
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _PagedList<CashoutRequest>(
      state: ref.watch(cashoutsProvider),
      onMore: () => ref.read(cashoutsProvider.notifier).loadMore(),
      empty: 'No cashout requests yet — your first one will show up here.',
      itemBuilder: (c) {
        final (Color fg, Color bg) = switch (c.status) {
          'paid' => (const Color(0xFF15803D), const Color(0xFFDCFCE7)),
          'rejected' => (Colors.red.shade700, Colors.red.shade50),
          'cancelled' => (AppColors.grey600, AppColors.grey100),
          _ => (const Color(0xFFB45309), const Color(0xFFFEF3C7)),
        };
        return _Row(
          title: '${taka(c.amount)} · ${payoutMethodLabel(c.method)}',
          subtitle: [
            c.account,
            if (c.createdAt != null) _date.format(c.createdAt!),
            if (c.reference.isNotEmpty) 'Ref ${c.reference}',
          ].join(' · '),
          hint: c.status == 'rejected' && c.rejectionReason.isNotEmpty
              ? c.rejectionReason
              : null,
          hintRed: true,
          trailing: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _Pill(c.status[0].toUpperCase() + c.status.substring(1), fg, bg),
              if (c.status == 'pending')
                TextButton(
                  onPressed: () => _cancel(context, ref, c),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    foregroundColor: Colors.red.shade600,
                  ),
                  child: const Text('Cancel'),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ── How it works / Facebook ──────────────────────────────────────────────────

class _HowItWorks extends StatelessWidget {
  final ReferralProgram program;
  const _HowItWorks({required this.program});

  @override
  Widget build(BuildContext context) {
    final steps = [
      ('Share your link', 'Send your link or QR code to anyone.'),
      ('They join', 'As a job seeker, employer, or C-Suite executive.'),
      (
        'Profile completed',
        'They fill in their profile (job seekers to '
            '${program.completionThreshold}%).',
      ),
      (
        'You earn automatically',
        '${taka(program.reward)} per job seeker · '
            '${taka(program.employerReward)} per employer · '
            '${taka(program.cSuiteReward)} per C-Suite.',
      ),
    ];
    const rules = [
      'Sign-up must happen through your link, QR code or code.',
      'One reward per new user — no self-referrals.',
      'Fake or duplicate accounts earn nothing.',
    ];
    return _Card(
      title: 'How it works',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, s) in steps.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 11,
                    backgroundColor: _teal,
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.$1,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          s.$2,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.grey600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: 20),
          for (final r in rules)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: AppColors.grey500,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      r,
                      style: TextStyle(fontSize: 12, color: AppColors.grey600),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ── Small shared widgets ─────────────────────────────────────────────────────

class _Row extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? hint;
  final bool hintRed;
  final Widget trailing;

  const _Row({
    required this.title,
    required this.subtitle,
    this.hint,
    this.hintRed = false,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: AppColors.grey500),
                ),
                if (hint != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    hint!,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: hintRed ? Colors.red.shade600 : AppColors.grey600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final Color fg;
  final Color bg;
  const _Pill(this.text, this.fg, this.bg);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
    ),
  );
}

class _Info extends StatelessWidget {
  final String title;
  final String body;
  const _Info({required this.title, required this.body});

  @override
  Widget build(BuildContext context) => _Card(
    title: title,
    child: Text(body, style: TextStyle(fontSize: 13, color: AppColors.grey600)),
  );
}

class _Card extends StatelessWidget {
  final String title;
  final Widget child;
  const _Card({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}
