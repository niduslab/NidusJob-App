import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';

/// Backend report reason codes — same list for job posts and employer
/// profiles (web `ReportReason` / `JobReportReason`).
const reportReasons = <({String value, String label})>[
  (value: 'spam', label: 'Spam'),
  (value: 'scam', label: 'Scam'),
  (value: 'inappropriate', label: 'Inappropriate'),
  (value: 'duplicate', label: 'Duplicate'),
  (value: 'incorrect_info', label: 'Incorrect info'),
  (value: 'discriminatory', label: 'Discriminatory'),
  (value: 'harassment', label: 'Harassment'),
  (value: 'copyright', label: 'Copyright'),
  (value: 'other', label: 'Other'),
];

/// Same minimum as the web form.
const _minDescription = 10;

/// Report a job post or a company. [onSubmit] gets the reason code and the
/// description and returns null on success or an error message — on error
/// the sheet stays open so the user can fix and retry.
class ReportSheet extends StatefulWidget {
  final String title;
  final Future<String?> Function(String reason, String description) onSubmit;

  const ReportSheet({super.key, required this.title, required this.onSubmit});

  /// True when a report was sent.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required Future<String?> Function(String reason, String description)
        onSubmit,
  }) async {
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReportSheet(title: title, onSubmit: onSubmit),
    );
    return sent == true;
  }

  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<ReportSheet> {
  final _ctrl = TextEditingController();
  String? _reason;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  bool get _descOk => _ctrl.text.trim().length >= _minDescription;

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final err = await widget.onSubmit(_reason!, _ctrl.text.trim());
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _loading = false;
        _error = err;
      });
    } else {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit = !_loading && _reason != null && _descOk;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        // Never taller than the space above the keyboard; content scrolls
        // instead of overflowing at the bottom.
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9 -
              MediaQuery.viewInsetsOf(context).bottom,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(AppSpacing.s24, AppSpacing.s12,
              AppSpacing.s24, AppSpacing.s24 + MediaQuery.viewPaddingOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: AppSheetHandle()),
              const SizedBox(height: AppSpacing.s16),
              Text(widget.title, style: AppText.headline),
              const SizedBox(height: AppSpacing.s4),
              Text('Help us keep the platform safe', style: AppText.body),
              const SizedBox(height: AppSpacing.s16),
              Text(
                'Reason',
                style: AppText.label.copyWith(
                  color: AppColors.title,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.s8),
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  for (final r in reportReasons)
                    FilterPill(
                      label: r.label,
                      selected: _reason == r.value,
                      onTap: _loading
                          ? () {}
                          : () => setState(() => _reason = r.value),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.s16),
              TextField(
                controller: _ctrl,
                enabled: !_loading,
                minLines: 3,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                style: AppText.body.copyWith(color: AppColors.title),
                decoration: const InputDecoration(
                  hintText: 'Describe the problem (at least $_minDescription '
                      'characters)',
                  filled: true,
                  fillColor: AppColors.surface,
                  counterText: '',
                ),
              ),
              if (_ctrl.text.trim().isNotEmpty && !_descOk)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s4),
                  child: Text(
                    '${_minDescription - _ctrl.text.trim().length} more '
                    'characters needed',
                    style: AppText.caption,
                  ),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s8),
                  child: Text(_error!,
                      style:
                          AppText.caption.copyWith(color: AppColors.errorText)),
                ),
              const SizedBox(height: AppSpacing.s24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: canSubmit ? _submit : (_loading ? () {} : null),
                  child: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.surface),
                        )
                      : const Text('Submit report'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
