import 'package:flutter/material.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';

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
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, 20 + MediaQuery.viewPaddingOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.title,
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Help us keep the platform safe',
                  style: TextStyle(fontSize: 13, color: AppColors.grey500)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in reportReasons)
                    ChoiceChip(
                      label: Text(r.label),
                      selected: _reason == r.value,
                      onSelected: _loading
                          ? null
                          : (_) => setState(() => _reason = r.value),
                      showCheckmark: false,
                      selectedColor: AppColors.primaryDark,
                      backgroundColor: AppColors.grey100,
                      labelStyle: TextStyle(
                        fontSize: 13,
                        color: _reason == r.value
                            ? Colors.white
                            : AppColors.grey700,
                      ),
                      side: BorderSide(
                        color: _reason == r.value
                            ? AppColors.primaryDark
                            : AppColors.grey200,
                      ),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _ctrl,
                enabled: !_loading,
                minLines: 3,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Describe the problem (at least $_minDescription '
                      'characters)',
                  hintStyle: TextStyle(color: AppColors.grey400, fontSize: 13),
                  filled: true,
                  fillColor: const Color(0xFFF4F6F9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  counterText: '',
                ),
              ),
              if (_ctrl.text.trim().isNotEmpty && !_descOk)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${_minDescription - _ctrl.text.trim().length} more '
                    'characters needed',
                    style: TextStyle(fontSize: 11, color: AppColors.grey500),
                  ),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_error!,
                      style:
                          TextStyle(fontSize: 12, color: Colors.red.shade700)),
                ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: canSubmit ? _submit : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade600,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.grey200,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Submit Report',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
