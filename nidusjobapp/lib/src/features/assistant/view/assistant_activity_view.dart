import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/applications/view/applied_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/model/autopilot_models.dart';
import 'package:nidusjob_mobile/src/features/assistant/provider/assistant_provider.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/assistant_view.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/autopilot_widgets.dart';
import 'package:nidusjob_mobile/src/features/assistant/view/nijo_widgets.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

/// Everything Nijo did — from chat and from autopilot (web:
/// `/jobseeker/assistant/activity`).
class AssistantActivityView extends ConsumerStatefulWidget {
  static const routePath = '/assistant/activity';
  const AssistantActivityView({super.key});

  @override
  ConsumerState<AssistantActivityView> createState() =>
      _AssistantActivityViewState();
}

class _AssistantActivityViewState extends ConsumerState<AssistantActivityView> {
  static const _sources = [(null, 'Everything'), ('chat', 'From chat'), ('rule', 'Autopilot')];

  final _scroll = ScrollController();
  String? _source;
  final _items = <AssistantAction>[];
  ActivityCounts? _counts;
  int _page = 1;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) {
        _load(more: true);
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    if (more && (!_hasMore || _loadingMore || _loading)) return;
    final source = _source;
    setState(() {
      if (more) {
        _loadingMore = true;
      } else {
        _loading = true;
        _error = null;
      }
    });
    final page = more ? _page + 1 : 1;
    final result = await ref
        .read(assistantRepositoryProvider)
        .getActivity(page: page, source: source);
    if (!mounted || source != _source) return;
    result.fold(
      (f) => setState(() {
        _loading = false;
        _loadingMore = false;
        if (!more) _error = f.message;
      }),
      (r) => setState(() {
        if (!more) _items.clear();
        _items.addAll(r.items);
        _page = page;
        _hasMore = r.hasMore;
        _counts = r.counts ?? _counts;
        _loading = false;
        _loadingMore = false;
      }),
    );
  }

  void _setSource(String? s) {
    if (s == _source) return;
    setState(() => _source = s);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const AppHeader(title: "Nijo's activity", showBell: false),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, AppSpacing.s32),
          children: [
            if (_counts != null) ...[
              _Stats(counts: _counts!),
              const SizedBox(height: AppSpacing.s16),
            ],
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                for (final (key, label) in _sources)
                  FilterPill(
                    label: label,
                    selected: _source == key,
                    onTap: () => _setSource(key),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.s16),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.s32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              AppErrorState(message: _error!, onRetry: _load)
            else if (_items.isEmpty)
              AppEmptyState(
                icon: Icons.list_alt_rounded,
                title: _source == null ? 'Nothing yet' : 'Nothing here for this filter',
                message: _source == null
                    ? 'Applications, profile changes and everything else Nijo does for you will show up here.'
                    : 'Try another filter, or show everything.',
                actionLabel: _source == null ? 'Ask Nijo' : 'Show everything',
                onAction: _source == null
                    ? () => context.push(AssistantView.routePath)
                    : () => _setSource(null),
              )
            else
              ..._grouped(),
            if (_loadingMore)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.s16),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _grouped() {
    final out = <Widget>[];
    String? current;
    var group = <AssistantAction>[];
    void flush() {
      if (group.isEmpty) return;
      out
        ..add(Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s8, bottom: AppSpacing.s8),
          child: Text(current!.toUpperCase(),
              style: AppText.micro.copyWith(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6)),
        ))
        ..add(AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, a) in group.indexed) ...[
                if (i > 0) const Divider(height: 1, color: AppColors.border),
                _ActionRow(action: a),
              ],
            ],
          ),
        ))
        ..add(const SizedBox(height: AppSpacing.s8));
      group = [];
    }

    for (final a in _items) {
      final label = a.createdAt == null ? 'Earlier' : dayGroupLabel(a.createdAt!);
      if (label != current) {
        flush();
        current = label;
      }
      group.add(a);
    }
    flush();
    return out;
  }
}

class _Stats extends StatelessWidget {
  final ActivityCounts counts;
  const _Stats({required this.counts});

  @override
  Widget build(BuildContext context) {
    Widget tile(String label, int value, AppTone tone) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.s12, horizontal: AppSpacing.s4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Text('$value', style: AppText.headline.copyWith(color: tone.text)),
                Text(label,
                    textAlign: TextAlign.center,
                    style: AppText.caption.copyWith(color: AppColors.muted)),
              ],
            ),
          ),
        );
    return Row(
      children: [
        tile('All', counts.total, AppTone.neutral),
        const SizedBox(width: AppSpacing.s8),
        tile('Done', counts.done, AppTone.success),
        const SizedBox(width: AppSpacing.s8),
        tile('Waiting', counts.pending, AppTone.warning),
        const SizedBox(width: AppSpacing.s8),
        tile('Failed', counts.failed, AppTone.error),
      ],
    );
  }
}

class _ActionRow extends ConsumerWidget {
  final AssistantAction action;
  const _ActionRow({required this.action});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = action;
    final (label, tone, icon) = switch (a.status) {
      'failed' => ('Failed', AppTone.error, Icons.error_outline_rounded),
      'pending' => ('Waiting for you', AppTone.warning, Icons.hourglass_empty_rounded),
      'cancelled' => ('Cancelled', AppTone.neutral, Icons.block_rounded),
      _ => ('Done', AppTone.success, Icons.check_circle_outline_rounded),
    };
    final waiting = a.status == 'pending' && a.conversationId != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s12, AppSpacing.s12, AppSpacing.s12, AppSpacing.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconTile(icon, size: 32, color: tone.text, background: tone.soft),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.summary.isNotEmpty ? a.summary : a.tool.replaceAll('_', ' '),
                  style: AppText.label.copyWith(
                      color: AppColors.title, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: AppSpacing.s4),
                Wrap(
                  spacing: AppSpacing.s4,
                  runSpacing: AppSpacing.s4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AppStatusChip(label: label, tone: tone),
                    AppStatusChip(
                      label: a.source == 'rule' ? 'Autopilot' : 'Chat',
                      icon: a.source == 'rule'
                          ? Icons.rocket_launch_outlined
                          : Icons.chat_bubble_outline_rounded,
                    ),
                    if (a.createdAt != null)
                      Text(timeLabel(a.createdAt!),
                          style: AppText.caption.copyWith(color: AppColors.muted)),
                  ],
                ),
                if (a.status == 'failed' && a.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s4),
                    child: Text(a.error!,
                        style: AppText.caption.copyWith(color: AppColors.errorText)),
                  ),
                Wrap(
                  children: [
                    if (waiting)
                      _Link('Open chat',
                          () => context.push(AssistantView.location(
                              conversationId: a.conversationId))),
                    if (a.jobId != null)
                      _Link('View job',
                          () => openAssistantLink(context, ref, null, jobId: a.jobId)),
                    if (a.applicationId != null)
                      _Link('View application',
                          () => context.push(AppliedJobsView.routePath)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Link extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _Link(this.label, this.onTap);

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.brand700,
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
          textStyle: AppText.caption.copyWith(fontWeight: FontWeight.w600),
        ),
        child: Text(label),
      );
}
