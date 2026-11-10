import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/referrals/model/referral_model.dart';
import 'package:nidusjob_mobile/src/features/referrals/provider/referral_provider.dart';
import 'package:nidusjob_mobile/src/features/referrals/view/cashout_sheet.dart';
import 'package:nidusjob_mobile/src/features/referrals/view/referral_extras.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';
import 'package:share_plus/share_plus.dart';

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
      backgroundColor: AppColors.canvas,
      appBar: const AppHeader(title: 'Refer & Earn', showBell: false),
      body: async.when(
        loading: () => const _DashboardSkeleton(),
        error: (e, _) => AppErrorState(
          message: "We couldn't load your referral dashboard. Check your "
              'connection and try again.',
          onRetry: () => ref.invalidate(referralDashboardProvider),
        ),
        data: (d) => RefreshIndicator(
          color: AppColors.brand950,
          onRefresh: () async => refreshReferralData(ref),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              AppSpacing.s16,
              AppSpacing.s16,
              AppSpacing.s16,
              AppSpacing.s32 + MediaQuery.viewPaddingOf(context).bottom,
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
          icon: Icons.pause_circle_outline_rounded,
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
          icon: Icons.lock_outline_rounded,
          title: 'Referral access is not enabled yet',
          body:
              "Your account doesn't have referral sharing enabled. Please "
              'contact support if you believe this is a mistake.',
        ),
      ];
    }
    return [
      _Hero(program: p),
      const SizedBox(height: AppSpacing.s12),
      _InviteCard(d: d),
      const SizedBox(height: AppSpacing.s12),
      _StatsRow(d: d),
      const SizedBox(height: AppSpacing.s12),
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
      const SizedBox(height: AppSpacing.s24),
      _Tabs(selected: _tab, onSelect: (i) => setState(() => _tab = i)),
      const SizedBox(height: AppSpacing.s12),
      switch (_tab) {
        0 => _ReferralsList(program: p),
        1 => const _EarningsList(),
        _ => const _CashoutsList(),
      },
      const SizedBox(height: AppSpacing.s24),
      _HowItWorks(program: p),
      if (p.facebookPageUrl.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.s12),
        FacebookPageShareCard(
          pageUrl: p.facebookPageUrl,
          shareCount: d.facebookShareCount,
        ),
      ],
    ];
  }
}

// ── Hero ─────────────────────────────────────────────────────────────────────

/// Flat `brand950` banner (no gradient): white text, amounts in `mint200`.
class _Hero extends StatelessWidget {
  final ReferralProgram program;
  const _Hero({required this.program});

  @override
  Widget build(BuildContext context) {
    final amount = AppText.label.copyWith(
      color: AppColors.mint200,
      fontWeight: FontWeight.w600,
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: const BoxDecoration(
        color: AppColors.brand950,
        borderRadius: AppRadius.lgAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Invite friends, earn money',
            style: AppText.title.copyWith(color: AppColors.surface),
          ),
          const SizedBox(height: AppSpacing.s8),
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'Earn '),
                TextSpan(text: taka(program.reward), style: amount),
                const TextSpan(text: ' per job seeker · '),
                TextSpan(text: taka(program.employerReward), style: amount),
                const TextSpan(text: ' per employer · '),
                TextSpan(text: taka(program.cSuiteReward), style: amount),
                const TextSpan(text: ' per C-Suite executive.'),
              ],
            ),
            style: AppText.label.copyWith(
              color: AppColors.surface.withValues(alpha: 0.85),
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          Row(
            children: [
              const Icon(Icons.account_balance_wallet_outlined,
                  size: 16, color: AppColors.mint200),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  'Cash out to bKash or Nagad from ${taka(program.minCashout)}.',
                  style: amount,
                ),
              ),
            ],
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
    context.showCopiedSnackBar('$what copied');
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
          const SizedBox(height: AppSpacing.s8),
          _CopyRow(
            label: 'Link',
            value: d.link,
            onCopy: () => _copy(context, d.link, 'Link'),
          ),
          const SizedBox(height: AppSpacing.s12),
          FilledButton.icon(
            onPressed: () => Share.share(
              'Join NidusJob — AI-powered job search. Sign up with my '
              'link: ${d.link}',
            ),
            icon: const Icon(Icons.share_rounded, size: 18),
            label: const Text('Share invite link'),
          ),
          const SizedBox(height: AppSpacing.s8),
          EqualGrid(
            perRow: 3,
            children: [
              ReferralActionTile(
                icon: const FaIcon(FontAwesomeIcons.facebook),
                label: 'Facebook',
                color: kFacebookBlue,
                onTap: () => shareOnFacebook(d.link),
              ),
              ReferralActionTile(
                icon: const Icon(Icons.qr_code_2_rounded),
                label: 'QR code',
                onTap: () => _QrSheet.show(context, d.link),
              ),
              ReferralActionTile(
                icon: const Icon(Icons.rule_rounded),
                label: 'Rules',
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
        backgroundColor: Colors.transparent,
        builder: (_) => _QrSheet(link: link),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qr = ref.watch(referralQrProvider);
    return SingleChildScrollView(
      child: AppSheet(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Your QR code',
                textAlign: TextAlign.center, style: AppText.title),
            const SizedBox(height: AppSpacing.s4),
            Text(
              'Show it to a friend — they scan it with their phone camera '
              'to open your invite link. Or share the image in any chat or '
              'post. Anyone who signs up through it counts as your referral.',
              textAlign: TextAlign.center,
              style: AppText.caption,
            ),
            const SizedBox(height: AppSpacing.s16),
            qr.when(
              loading: () => const Center(
                child: SkeletonBox(
                    width: 240, height: 240, radius: AppRadius.mdAll),
              ),
              error: (_, _) => SizedBox(
                height: 120,
                child: Center(
                  child: Text(
                    "Couldn't load the QR code.",
                    style: AppText.body,
                  ),
                ),
              ),
              data: (bytes) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.s12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.mdAll,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Image.memory(bytes, width: 220, height: 220),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s16),
                  FilledButton.icon(
                    onPressed: () => Share.shareXFiles([
                      XFile.fromData(
                        bytes,
                        mimeType: 'image/png',
                        name: 'nidusjob-referral-qr.png',
                      ),
                    ], text: 'Scan to join NidusJob: $link'),
                    icon: const Icon(Icons.share_rounded, size: 18),
                    label: const Text('Share or save QR'),
                  ),
                ],
              ),
            ),
          ],
        ),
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
      padding: const EdgeInsets.only(left: AppSpacing.s12),
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.s12),
            child: Text(label, maxLines: 1, style: AppText.caption),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body.copyWith(
                color: AppColors.title,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Copy',
            onPressed: onCopy,
            icon: const Icon(Icons.copy_rounded,
                size: 18, color: AppColors.brand950),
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
    Widget tile(String label, int value, IconData icon) => AppCard(
          padding: const EdgeInsets.all(AppSpacing.s12),
          child: Row(
            children: [
              AppIconTile(icon, size: 36),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$value', style: AppText.title),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
    final p = d.program;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EqualGrid(
          perRow: 2,
          children: [
            tile('Invited', d.total, Icons.group_add_outlined),
            tile('Pending', d.pending, Icons.hourglass_top_rounded),
            tile('Verified', d.verified, Icons.verified_outlined),
            tile('Rejected', d.rejected, Icons.block_rounded),
          ],
        ),
        if (p.weeklyCapEnabled && p.weeklyCap > 0)
          Padding(
            padding: const EdgeInsets.only(
                top: AppSpacing.s8, left: AppSpacing.s4),
            child: Text(
              '${d.verifiedThisWeek} of ${p.weeklyCap} rewards verified this '
              'week (weekly limit).',
              style: AppText.caption,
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
            style: AppText.display.copyWith(color: AppColors.brand950),
          ),
          Text('Available balance', style: AppText.caption),
          const SizedBox(height: AppSpacing.s12),
          EqualGrid(
            perRow: 2,
            children: [
              for (final (label, value) in [
                ('Total earned', d.lifetimeEarned),
                ('Paid out', d.lifetimePaidOut),
              ])
                Container(
                  padding: const EdgeInsets.all(AppSpacing.s12),
                  decoration: const BoxDecoration(
                    color: AppColors.sunken,
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: AppText.caption),
                      const SizedBox(height: 2),
                      Text(taka(value), style: AppText.subtitle),
                    ],
                  ),
                ),
            ],
          ),
          if (!d.canCashout && !d.hasPendingCashout && min > 0) ...[
            const SizedBox(height: AppSpacing.s12),
            ClipRRect(
              borderRadius: AppRadius.fullAll,
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                color: AppColors.brand600,
                backgroundColor: AppColors.sunken,
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            Text(
              '${taka((min - d.balance).clamp(0, double.infinity))} more to '
              'reach the ${taka(min)} minimum.',
              style: AppText.caption,
            ),
          ],
          if (d.hasPendingCashout) ...[
            const SizedBox(height: AppSpacing.s12),
            const AppStatusChip(
              label: 'You have a cashout in progress',
              tone: AppTone.warning,
              icon: Icons.schedule_rounded,
            ),
          ],
          const SizedBox(height: AppSpacing.s16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: d.canCashout ? onCashout : null,
              child: const Text('Request cashout'),
            ),
          ),
        ],
      ),
    );
  }
}

// ── History tabs ─────────────────────────────────────────────────────────────

/// Full-width segmented control — three equal parts, no wrapping.
class _Tabs extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  const _Tabs({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    const labels = ['Referrals', 'Earnings', 'Cashouts'];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        children: [
          for (final (i, l) in labels.indexed)
            Expanded(
              child: Semantics(
                button: true,
                selected: selected == i,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelect(i),
                  child: AnimatedContainer(
                    duration: AppMotion.base,
                    curve: AppMotion.enter,
                    constraints: const BoxConstraints(minHeight: 40),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected == i
                          ? AppColors.surface
                          : Colors.transparent,
                      borderRadius: AppRadius.smAll,
                      boxShadow: selected == i ? AppShadows.card : null,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        l,
                        style: AppText.label.copyWith(
                          color: selected == i
                              ? AppColors.title
                              : AppColors.muted,
                          fontWeight: FontWeight.w600,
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
      return const Column(
        children: [_RowSkeleton(), _RowSkeleton(), _RowSkeleton()],
      );
    }
    if (state.items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(
            vertical: AppSpacing.s24, horizontal: AppSpacing.s16),
        child: Text(
          state.error ?? empty,
          textAlign: TextAlign.center,
          style: AppText.label.copyWith(
            color: state.error != null ? AppColors.errorText : AppColors.muted,
            fontWeight: FontWeight.w400,
          ),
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
    // second chip row (two stacked tab rows confused users). The trigger
    // is the shared FilterPill so it reads as a filter.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'People you invited',
                style: AppText.label.copyWith(
                  color: AppColors.title,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            PopupMenuButton<String?>(
              initialValue: state.filter,
              tooltip: 'Filter by status',
              position: PopupMenuPosition.under,
              onSelected: (v) =>
                  ref.read(myReferralsProvider.notifier).setFilter(v),
              itemBuilder: (_) => [
                for (final (value, label) in filters)
                  PopupMenuItem<String?>(
                    value: value,
                    child: Row(
                      children: [
                        Expanded(child: Text(label, style: AppText.body)),
                        if (state.filter == value)
                          const Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: AppColors.brand950,
                          ),
                      ],
                    ),
                  ),
              ],
              child: IgnorePointer(
                child: FilterPill(
                  label: current.$2,
                  icon: Icons.filter_list_rounded,
                  selected: state.filter != null,
                  onTap: () {},
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s12),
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
          ? 'No one has joined through your link yet. Share it to get started.'
          : 'No referrals with this status.',
      itemBuilder: (r) {
        final tone = switch (r.status) {
          'verified' => AppTone.success,
          'eligible' => AppTone.brand,
          'rejected' || 'revoked' => AppTone.error,
          _ => AppTone.warning,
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
              AppStatusChip(label: _cap(r.status), tone: tone),
              if (r.status == 'verified' && r.reward != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s4),
                  child: Text(
                    '+${taka(r.reward!)}',
                    style: AppText.label.copyWith(
                      color: AppColors.successText,
                      fontWeight: FontWeight.w600,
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
            style: AppText.label.copyWith(
              color: credit ? AppColors.successText : AppColors.errorText,
              fontWeight: FontWeight.w600,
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
    // Own dialog (not confirmDestructive): its "Cancel" button would sit
    // next to "Yes, cancel it" and read backwards.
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
            style: TextButton.styleFrom(foregroundColor: AppColors.title),
            child: const Text('Keep request'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.errorText),
            child: const Text('Yes, cancel it'),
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
        final tone = switch (c.status) {
          'paid' => AppTone.success,
          'rejected' => AppTone.error,
          'cancelled' => AppTone.neutral,
          'processing' || 'approved' => AppTone.brand,
          _ => AppTone.warning,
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
              AppStatusChip(label: _cap(c.status), tone: tone),
              if (c.status == 'pending')
                TextButton(
                  onPressed: () => _cancel(context, ref, c),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.errorText,
                    minimumSize: const Size(44, 40),
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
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

String _cap(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1).replaceAll('_', ' ')}';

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
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StepNumber(i + 1),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.$1,
                          style: AppText.label.copyWith(
                            color: AppColors.title,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(s.$2, style: AppText.caption),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: AppSpacing.s24),
          for (final r in rules)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.info_outline_rounded,
                      size: 15,
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(child: Text(r, style: AppText.caption)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Small numbered circle for step lists: `brand950` with white number.
class _StepNumber extends StatelessWidget {
  final int n;
  const _StepNumber(this.n);

  @override
  Widget build(BuildContext context) => Container(
        width: 22,
        height: 22,
        margin: const EdgeInsets.only(top: 1),
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.brand950,
          shape: BoxShape.circle,
        ),
        child: Text(
          '$n',
          style: AppText.micro.copyWith(color: AppColors.surface),
        ),
      );
}

// ── Small shared widgets ─────────────────────────────────────────────────────

/// One history row (referral, earning, cashout): a design-system card.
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
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.s8),
      padding: const EdgeInsets.all(AppSpacing.s12),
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
                  style: AppText.body.copyWith(
                    color: AppColors.title,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: AppText.caption),
                if (hint != null) ...[
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    hint!,
                    style: AppText.caption.copyWith(
                      color: hintRed ? AppColors.errorText : AppColors.body,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          trailing,
        ],
      ),
    );
  }
}

class _RowSkeleton extends StatelessWidget {
  const _RowSkeleton();

  @override
  Widget build(BuildContext context) => const AppCard(
        margin: EdgeInsets.only(bottom: AppSpacing.s8),
        padding: EdgeInsets.all(AppSpacing.s12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 150, height: 14),
                  SizedBox(height: AppSpacing.s8),
                  SkeletonBox(width: 110, height: 12),
                ],
              ),
            ),
            SkeletonBox(width: 64, height: 20),
          ],
        ),
      );
}

/// Program paused / not enabled: one calm card with an icon.
class _Info extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  const _Info({required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) => AppCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIconTile(icon),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.subtitle),
                  const SizedBox(height: AppSpacing.s4),
                  Text(body, style: AppText.body),
                ],
              ),
            ),
          ],
        ),
      );
}

/// Section card: `AppCard` with a `title` heading.
class _Card extends StatelessWidget {
  final String title;
  final Widget child;
  const _Card({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.title),
          const SizedBox(height: AppSpacing.s12),
          child,
        ],
      ),
    );
  }
}

/// Placeholder shaped like the dashboard while it loads.
class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.s16),
      children: const [
        SkeletonBox(height: 120, radius: AppRadius.lgAll),
        SizedBox(height: AppSpacing.s12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(width: 110, height: 18),
              SizedBox(height: AppSpacing.s16),
              SkeletonBox(height: 44, radius: AppRadius.mdAll),
              SizedBox(height: AppSpacing.s8),
              SkeletonBox(height: 44, radius: AppRadius.mdAll),
              SizedBox(height: AppSpacing.s12),
              SkeletonBox(height: 48, radius: AppRadius.mdAll),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.s12),
        Row(
          children: [
            Expanded(child: SkeletonBox(height: 64, radius: AppRadius.lgAll)),
            SizedBox(width: AppSpacing.s8),
            Expanded(child: SkeletonBox(height: 64, radius: AppRadius.lgAll)),
          ],
        ),
      ],
    );
  }
}
