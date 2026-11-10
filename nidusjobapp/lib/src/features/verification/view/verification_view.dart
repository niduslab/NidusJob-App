import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/profile/view/profile_view.dart';
import 'package:nidusjob_mobile/src/features/verification/model/verification_model.dart';
import 'package:nidusjob_mobile/src/features/verification/provider/verification_provider.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

final _date = DateFormat('d MMM y');

/// Job-seeker profile verification (port of web /jobseeker/verification).
/// One scrolling screen instead of the web's 4-step wizard; same data, same
/// server-side rules (submission_problems decide what's missing).
class VerificationView extends ConsumerStatefulWidget {
  const VerificationView({super.key});

  static const routePath = '/verification';

  @override
  ConsumerState<VerificationView> createState() => _VerificationViewState();
}

class _VerificationViewState extends ConsumerState<VerificationView> {
  bool _busy = false;

  VerificationNotifier get _notifier => ref.read(verificationProvider.notifier);

  /// Runs an action with a shared busy flag and error snackbar.
  Future<bool> _run(Future<String?> Function() action, {String? success}) async {
    if (_busy) return false;
    setState(() => _busy = true);
    final err = await action();
    if (!mounted) return false;
    setState(() => _busy = false);
    if (err != null) {
      context.showErrorSnackBar(err);
      return false;
    }
    if (success != null) context.showSuccessSnackBar(success);
    return true;
  }

  Future<void> _pickAndUpload({String? docType, int? documentId}) async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
    );
    final file = picked?.files.firstOrNull;
    if (file == null || !mounted) return;
    await _run(
      () => _notifier.upload(file, docType: docType, documentId: documentId),
      success: 'Document uploaded',
    );
  }

  Future<void> _remove(VerificationDocument d) async {
    final ok = await confirmDestructive(
      context,
      title: 'Remove document?',
      message: '"${d.filename}" will be removed.',
      action: 'Remove',
    );
    if (ok) await _run(() => _notifier.deleteDocument(d.id));
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(verificationProvider);
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: const AppHeader(title: 'Profile verification', showBell: false),
      body: async.when(
        loading: () => const _VerificationSkeleton(),
        error: (e, _) => AppErrorState(
          message: "We couldn't load your verification right now. Check "
              'your connection and try again.',
          onRetry: () => ref.invalidate(verificationProvider),
        ),
        data: (v) => RefreshIndicator(
          color: AppColors.brand950,
          onRefresh: () => ref.refresh(verificationProvider.future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s16,
                AppSpacing.s16, AppSpacing.s32 + MediaQuery.viewPaddingOf(context).bottom),
            children: [
              _StatusCard(v: v),
              const SizedBox(height: AppSpacing.s12),
              ..._body(v),
              if (v.events.isNotEmpty) _HistoryCard(events: v.events),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _body(VerificationModel v) {
    if (v.isLocked) return [_LockedCard(v: v)];

    // Uploading / resubmitting also needs a 100% profile.
    final editable = v.isEditable && v.eligible;
    if (!editable) {
      return [
        if (v.isEditable && !v.eligible)
          _Banner(
            tone: AppTone.warning,
            icon: Icons.lock_outline_rounded,
            text: 'Your profile must be 100% complete before you can upload '
                'or resubmit. You are at ${v.profileCompletion}%.',
            action: TextButton(
              onPressed: () => context.push(ProfileView.routePath),
              child: const Text('Go to my profile'),
            ),
          ),
        _Section(
          title: 'Your documents',
          child: Column(
            children: [
              for (final d in v.documents.where((d) => d.isUploaded))
                _DocTile(doc: d, editable: false),
              if (!v.documents.any((d) => d.isUploaded))
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Nothing uploaded yet.', style: AppText.body),
                ),
            ],
          ),
        ),
      ];
    }

    final identitySlot =
        v.slots.where((s) => s.docType == identityDocType).firstOrNull;
    final otherSlots =
        v.slots.where((s) => s.docType != identityDocType).toList();

    return [
      _AboutYouCard(
        v: v,
        busy: _busy,
        onSave: (fields) =>
            _run(() => _notifier.updateSettings(fields), success: 'Saved'),
      ),
      if (identitySlot != null)
        _Section(
          step: 2,
          title: 'Identity',
          subtitle: 'A government photo ID. The name on it must match the '
              'name on your NidusJob account.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Label('Which document is this?'),
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  for (final o in identityTypeOptions)
                    FilterPill(
                      label: o.label,
                      selected: v.identityDocumentType == o.value,
                      onTap: () {
                        if (_busy || v.identityDocumentType == o.value) return;
                        _run(() => _notifier.updateSettings(
                            {'identity_document_type': o.value}));
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.s16),
              _SlotBody(
                slot: identitySlot,
                docs: v.docsOf(identityDocType),
                busy: _busy,
                onUpload: _pickAndUpload,
                onRemove: _remove,
              ),
            ],
          ),
        ),
      _Section(
        step: 3,
        title: 'Education & experience',
        subtitle: 'Certificates and letters that back up your profile. Only '
            'our review team sees them.',
        child: otherSlots.isEmpty
            ? Text('Nothing to upload here.', style: AppText.body)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, s) in otherSlots.indexed) ...[
                    if (i > 0) const Divider(height: AppSpacing.s32),
                    _SlotHeader(slot: s),
                    _SlotBody(
                      slot: s,
                      docs: v.docsOf(s.docType),
                      busy: _busy,
                      onUpload: _pickAndUpload,
                      onRemove: _remove,
                    ),
                  ],
                ],
              ),
      ),
      if (v.requestedByAdmin.isNotEmpty)
        _Section(
          title: 'Requested by our review team',
          subtitle: 'Upload these, then resubmit below.',
          child: Column(
            children: [
              for (final d in v.requestedByAdmin)
                d.isUploaded
                    ? _DocTile(
                        doc: d,
                        editable: d.isEditable && !_busy,
                        onReplace: () => _pickAndUpload(documentId: d.id),
                        onRemove: () => _remove(d),
                      )
                    : Padding(
                        padding:
                            const EdgeInsets.symmetric(vertical: AppSpacing.s4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                d.label,
                                style: AppText.body.copyWith(
                                  color: AppColors.title,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.s8),
                            OutlinedButton.icon(
                              onPressed: _busy
                                  ? null
                                  : () => _pickAndUpload(documentId: d.id),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 40),
                              ),
                              icon: const Icon(Icons.upload_rounded, size: 18),
                              label: const Text('Upload'),
                            ),
                          ],
                        ),
                      ),
            ],
          ),
        ),
      _SubmitCard(
        v: v,
        busy: _busy,
        onSubmit: () => _run(
          _notifier.submit,
          success: v.needsResubmit
              ? 'Resubmitted for review'
              : 'Submitted for review',
        ),
      ),
    ];
  }
}

// ── Status ───────────────────────────────────────────────────────────────────

/// Where the user stands: tone-coloured icon tile, title, status chip and
/// one line of detail, on a plain card (no coloured border).
class _StatusCard extends StatelessWidget {
  final VerificationModel v;
  const _StatusCard({required this.v});

  @override
  Widget build(BuildContext context) {
    final (AppTone tone, String chip, IconData icon, String title, String body) =
        switch (v.status) {
      'verified' => (
          AppTone.success,
          'Verified',
          Icons.verified_rounded,
          'You are verified',
          'Employers see the verified badge beside your name'
              '${v.verifiedAt != null ? ' since ${_date.format(v.verifiedAt!)}' : ''}.',
        ),
      'pending' || 'under_review' => (
          AppTone.warning,
          'In review',
          Icons.hourglass_top_rounded,
          "We're checking your documents",
          'Submitted${v.submittedAt != null ? ' ${_date.format(v.submittedAt!)}' : ''}. '
              'Our team usually reviews within 1–3 business days.',
        ),
      'rejected' => (
          AppTone.error,
          'Rejected',
          Icons.cancel_outlined,
          'Changes needed',
          v.adminMessage.isNotEmpty
              ? v.adminMessage
              : 'Address the reason below, then resubmit.',
        ),
      'additional_required' => (
          AppTone.warning,
          'Action needed',
          Icons.upload_file_rounded,
          'More documents needed',
          [
            if (v.adminMessage.isNotEmpty) v.adminMessage,
            if (v.additionalDeadline != null)
              'Please upload by ${_date.format(v.additionalDeadline!)}.',
          ].join(' ').trim(),
        ),
      _ => (
          AppTone.neutral,
          'Not started',
          Icons.verified_outlined,
          'Get the verified badge',
          'Verified profiles show a badge beside your name wherever '
              'employers see you.',
        ),
    };
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconTile(icon,
              color: tone == AppTone.neutral ? AppColors.brand950 : tone.text,
              background: tone.soft),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.s8,
                  runSpacing: AppSpacing.s4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(title, style: AppText.subtitle),
                    AppStatusChip(label: chip, tone: tone),
                  ],
                ),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s4),
                  Text(body, style: AppText.body),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LockedCard extends StatelessWidget {
  final VerificationModel v;
  const _LockedCard({required this.v});

  @override
  Widget build(BuildContext context) {
    if (v.notConfigured) {
      return const _Banner(
        tone: AppTone.neutral,
        icon: Icons.info_outline_rounded,
        text: 'Verification is not available yet. Please check back soon.',
      );
    }
    return _Section(
      title: 'Finish your profile to unlock verification',
      subtitle: '${v.missingFields.length} mandatory field'
          '${v.missingFields.length == 1 ? '' : 's'} left',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: AppRadius.fullAll,
                  child: LinearProgressIndicator(
                    value: v.profileCompletion / 100,
                    minHeight: 8,
                    color: AppColors.brand600,
                    backgroundColor: AppColors.sunken,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Text(
                '${v.profileCompletion}%',
                style: AppText.label.copyWith(
                  color: AppColors.title,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          for (final f in v.missingFields)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  const Icon(Icons.radio_button_unchecked_rounded,
                      size: 16, color: AppColors.muted),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(child: Text(f, style: AppText.body)),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.s16),
          FilledButton(
            onPressed: () => context.push(ProfileView.routePath),
            child: const Text('Go to my profile'),
          ),
        ],
      ),
    );
  }
}

// ── 1. About you ─────────────────────────────────────────────────────────────

class _AboutYouCard extends StatefulWidget {
  final VerificationModel v;
  final bool busy;
  final Future<bool> Function(Map<String, dynamic> fields) onSave;

  const _AboutYouCard({
    required this.v,
    required this.busy,
    required this.onSave,
  });

  @override
  State<_AboutYouCard> createState() => _AboutYouCardState();
}

class _AboutYouCardState extends State<_AboutYouCard> {
  late bool _licensed = widget.v.isLicensedProfessional;
  late final _issuer = TextEditingController(text: widget.v.credentialIssuer);
  late final _credId = TextEditingController(text: widget.v.credentialId);
  late final _social = TextEditingController(text: widget.v.socialProfileUrl);

  @override
  void dispose() {
    _issuer.dispose();
    _credId.dispose();
    _social.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _licensed != widget.v.isLicensedProfessional ||
      _issuer.text.trim() != widget.v.credentialIssuer ||
      _credId.text.trim() != widget.v.credentialId ||
      _social.text.trim() != widget.v.socialProfileUrl;

  @override
  Widget build(BuildContext context) {
    return _Section(
      step: 1,
      title: 'About you',
      subtitle: 'Two quick details that decide which documents we ask for.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _licensed,
            onChanged: widget.busy ? null : (b) => setState(() => _licensed = b),
            title: Text(
              'I am a licensed or certified professional',
              style: AppText.body.copyWith(
                color: AppColors.title,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              'Doctor, engineer, lawyer, accountant and similar.',
              style: AppText.caption,
            ),
          ),
          if (_licensed) ...[
            const SizedBox(height: AppSpacing.s8),
            const _Label('Issuing organisation *'),
            TextField(
              controller: _issuer,
              onChanged: (_) => setState(() {}),
              style: AppText.body.copyWith(color: AppColors.title),
              decoration: _fieldDec('e.g. Bangladesh Medical & Dental Council'),
            ),
            const SizedBox(height: AppSpacing.s12),
            const _Label('Credential or licence number *'),
            TextField(
              controller: _credId,
              onChanged: (_) => setState(() {}),
              style: AppText.body.copyWith(color: AppColors.title),
              decoration: _fieldDec('e.g. BMDC-12345'),
            ),
          ],
          const SizedBox(height: AppSpacing.s12),
          const _Label('Social profile (LinkedIn or Facebook) — optional'),
          TextField(
            controller: _social,
            keyboardType: TextInputType.url,
            onChanged: (_) => setState(() {}),
            style: AppText.body.copyWith(color: AppColors.title),
            decoration: _fieldDec('https://linkedin.com/in/…'),
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            'Helps our team confirm your identity faster. Never shown to '
            'employers.',
            style: AppText.caption,
          ),
          if (_dirty) ...[
            const SizedBox(height: AppSpacing.s12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: widget.busy
                    ? null
                    : () => widget.onSave({
                          'is_licensed_professional': _licensed,
                          'credential_issuer': _issuer.text.trim(),
                          'credential_id': _credId.text.trim(),
                          'social_profile_url': _social.text.trim(),
                        }),
                child: const Text('Save details'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Documents ────────────────────────────────────────────────────────────────

class _SlotHeader extends StatelessWidget {
  final VerificationSlot slot;
  const _SlotHeader({required this.slot});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  slot.label,
                  style: AppText.body.copyWith(
                    color: AppColors.title,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              AppStatusChip(
                label: slot.isRequired ? 'Required' : 'Optional',
                tone: slot.isRequired ? AppTone.warning : AppTone.neutral,
              ),
            ],
          ),
          if (slot.accepted.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text('Any one of: ${slot.accepted.join(' · ')}',
                style: AppText.caption),
          ],
        ],
      ),
    );
  }
}

class _SlotBody extends StatelessWidget {
  final VerificationSlot slot;
  final List<VerificationDocument> docs;
  final bool busy;
  final Future<void> Function({String? docType, int? documentId}) onUpload;
  final Future<void> Function(VerificationDocument) onRemove;

  const _SlotBody({
    required this.slot,
    required this.docs,
    required this.busy,
    required this.onUpload,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final uploaded = docs.where((d) => d.isUploaded).toList();
    final canAdd = uploaded.isEmpty || slot.allowsMultiple;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final d in uploaded)
          _DocTile(
            doc: d,
            editable: d.isEditable && !busy,
            onReplace: () => onUpload(documentId: d.id),
            onRemove: () => onRemove(d),
          ),
        if (canAdd)
          OutlinedButton.icon(
            onPressed: busy ? null : () => onUpload(docType: slot.docType),
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
            icon: Icon(
                uploaded.isEmpty ? Icons.upload_rounded : Icons.add_rounded,
                size: 18),
            label: Text(
                uploaded.isEmpty ? 'Upload (PDF, JPG, PNG)' : 'Add another'),
          ),
      ],
    );
  }
}

/// An uploaded document: neutral `sunken` tile (`errorSoft` when it has to
/// be replaced), file name, size and a status chip.
class _DocTile extends StatelessWidget {
  final VerificationDocument doc;
  final bool editable;
  final VoidCallback? onReplace;
  final VoidCallback? onRemove;

  const _DocTile({
    required this.doc,
    required this.editable,
    this.onReplace,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final (AppTone tone, String label) = switch (doc.status) {
      'accepted' => (AppTone.success, 'Accepted'),
      'rejected' => (AppTone.error, 'Rejected'),
      _ => (AppTone.warning, 'Pending review'),
    };
    final kb = doc.sizeBytes / 1024;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.s8),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s12, AppSpacing.s12, AppSpacing.s12, AppSpacing.s4),
      decoration: BoxDecoration(
        color: doc.needsReplacing ? AppColors.errorSoft : AppColors.sunken,
        borderRadius: AppRadius.mdAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppIconTile(Icons.description_outlined,
                  size: 36, background: AppColors.surface),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc.filename.isNotEmpty ? doc.filename : doc.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.label.copyWith(
                        color: AppColors.title,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (doc.sizeBytes > 0)
                      Text(
                        kb >= 1024
                            ? '${(kb / 1024).toStringAsFixed(1)} MB'
                            : '${kb.round()} KB',
                        style: AppText.caption,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              AppStatusChip(label: label, tone: tone),
            ],
          ),
          if (doc.adminRemark.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s8),
            Text('Reviewer: ${doc.adminRemark}',
                style: AppText.caption.copyWith(color: AppColors.errorText)),
          ],
          if (editable && (onReplace != null || onRemove != null))
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (onReplace != null)
                  TextButton(onPressed: onReplace, child: const Text('Replace')),
                if (onRemove != null)
                  TextButton(
                    onPressed: onRemove,
                    style: TextButton.styleFrom(
                        foregroundColor: AppColors.errorText),
                    child: const Text('Remove'),
                  ),
              ],
            )
          else
            const SizedBox(height: AppSpacing.s8),
        ],
      ),
    );
  }
}

// ── Submit ───────────────────────────────────────────────────────────────────

class _SubmitCard extends StatelessWidget {
  final VerificationModel v;
  final bool busy;
  final VoidCallback onSubmit;

  const _SubmitCard({
    required this.v,
    required this.busy,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final ready = v.readyToSubmit;
    return _Section(
      step: 4,
      title: v.needsResubmit ? 'Resubmit' : 'Review & submit',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!ready) ...[
            Text(
              'Before you can submit:',
              style: AppText.label.copyWith(
                color: AppColors.title,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.s4),
            for (final p in v.problems)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(Icons.error_outline_rounded,
                          size: 16, color: AppColors.warningText),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Expanded(
                      child: Text(p,
                          style: AppText.label
                              .copyWith(fontWeight: FontWeight.w400)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.s12),
          ],
          Text(
            'By submitting you confirm these documents are genuine and belong '
            'to you. Our team usually reviews within 1–3 business days.',
            style: AppText.caption,
          ),
          const SizedBox(height: AppSpacing.s16),
          FilledButton(
            onPressed: ready && !busy ? onSubmit : null,
            child: busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    // Disabled while busy (light fill) → dark spinner.
                    child: CircularProgressIndicator(
                        color: AppColors.muted, strokeWidth: 2),
                  )
                : Text(v.needsResubmit
                    ? 'Resubmit for review'
                    : 'Submit for review'),
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final List<VerificationEvent> events;
  const _HistoryCard({required this.events});

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: 'History',
      child: Column(
        children: [
          for (final e in events.take(10))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(top: 6),
                    decoration: const BoxDecoration(
                      color: AppColors.brand600,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.typeDisplay,
                          style: AppText.label.copyWith(
                            color: AppColors.title,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (e.message.isNotEmpty)
                          Text(e.message,
                              style: AppText.caption
                                  .copyWith(color: AppColors.body)),
                      ],
                    ),
                  ),
                  if (e.createdAt != null) ...[
                    const SizedBox(width: AppSpacing.s8),
                    Text(_date.format(e.createdAt!), style: AppText.caption),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ── Small shared widgets ─────────────────────────────────────────────────────

InputDecoration _fieldDec(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: AppText.body.copyWith(color: AppColors.subtle),
      isDense: true,
      filled: true,
      fillColor: AppColors.surface,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: 14),
      enabledBorder: const OutlineInputBorder(
        borderRadius: AppRadius.mdAll,
        borderSide: BorderSide(color: AppColors.borderStrong),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: AppRadius.mdAll,
        borderSide: BorderSide(color: AppColors.brand600, width: 1.5),
      ),
    );

/// A step card: optional small number circle, `title` heading, caption.
class _Section extends StatelessWidget {
  final int? step;
  final String title;
  final String? subtitle;
  final Widget child;
  const _Section({
    this.step,
    required this.title,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (step != null) ...[
                Container(
                  width: 24,
                  height: 24,
                  margin: const EdgeInsets.only(top: 1),
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.brand950,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$step',
                    style: AppText.micro.copyWith(color: AppColors.surface),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
              ],
              Expanded(child: Text(title, style: AppText.title)),
            ],
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.s4),
              child: Text(subtitle!, style: AppText.caption),
            ),
          const SizedBox(height: AppSpacing.s16),
          child,
        ],
      ),
    );
  }
}

/// Notice in a status tone (soft fill + matching text), optional action.
class _Banner extends StatelessWidget {
  final AppTone tone;
  final IconData icon;
  final String text;
  final Widget? action;

  const _Banner({
    required this.tone,
    required this.icon,
    required this.text,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: tone.soft,
        borderRadius: AppRadius.mdAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: tone.text),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(
                  text,
                  style: AppText.label.copyWith(
                    color: tone.text,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
          if (action != null) Align(alignment: Alignment.centerRight, child: action),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    // Red star for required fields — same as the profile forms.
    final required = text.endsWith(' *');
    final base = AppText.label.copyWith(
      color: AppColors.title,
      fontWeight: FontWeight.w600,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s8),
      child: Text.rich(
        TextSpan(
          style: base,
          children: [
            TextSpan(
                text: required ? text.substring(0, text.length - 2) : text),
            if (required)
              const TextSpan(
                text: ' *',
                style: TextStyle(
                  color: AppColors.errorText,
                  fontWeight: FontWeight.w700,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Placeholder cards while verification loads.
class _VerificationSkeleton extends StatelessWidget {
  const _VerificationSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget card(int lines) => AppCard(
          margin: const EdgeInsets.only(bottom: AppSpacing.s12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  SkeletonBox(width: 40, height: 40),
                  SizedBox(width: AppSpacing.s12),
                  SkeletonBox(width: 160, height: 16),
                ],
              ),
              for (var i = 0; i < lines; i++) ...[
                const SizedBox(height: AppSpacing.s12),
                const SkeletonBox(height: 12),
              ],
            ],
          ),
        );
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.s16),
      children: [card(1), card(3), card(2)],
    );
  }
}
