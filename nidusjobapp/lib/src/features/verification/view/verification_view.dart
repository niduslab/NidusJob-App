import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/profile/view/profile_view.dart';
import 'package:nidusjob_mobile/src/features/verification/model/verification_model.dart';
import 'package:nidusjob_mobile/src/features/verification/provider/verification_provider.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';

const _teal = Color(0xFF0F5F5A);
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
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove document?'),
        content: Text('"${d.filename}" will be removed.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Remove', style: TextStyle(color: Colors.red.shade600)),
          ),
        ],
      ),
    );
    if (ok == true) await _run(() => _notifier.deleteDocument(d.id));
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(verificationProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: const AppHeader(title: 'Profile Verification', showBell: false),
      body: async.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text("We couldn't load your verification right now.",
                  style: TextStyle(color: AppColors.grey600)),
              TextButton(
                onPressed: () => ref.invalidate(verificationProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (v) => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => ref.refresh(verificationProvider.future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
                16, 16, 16, 32 + MediaQuery.viewPaddingOf(context).bottom),
            children: [
              _StatusCard(v: v),
              const SizedBox(height: 12),
              ..._body(v),
              if (v.events.isNotEmpty) ...[
                const SizedBox(height: 12),
                _HistoryCard(events: v.events),
              ],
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
            color: const Color(0xFF92400E),
            bg: const Color(0xFFFFFBEB),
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
                Text('Nothing uploaded yet.',
                    style: TextStyle(color: AppColors.grey500)),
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
          title: '2. Identity',
          subtitle: 'A government photo ID. The name on it must match the '
              'name on your NidusJob account.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Which document is this?',
                  style:
                      TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final o in identityTypeOptions)
                    ChoiceChip(
                      label: Text(o.label),
                      selected: v.identityDocumentType == o.value,
                      onSelected: _busy || v.identityDocumentType == o.value
                          ? null
                          : (_) => _run(() => _notifier.updateSettings(
                              {'identity_document_type': o.value})),
                      showCheckmark: false,
                      selectedColor: _teal,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: v.identityDocumentType == o.value
                            ? Colors.white
                            : AppColors.grey700,
                      ),
                      backgroundColor: Colors.white,
                      side: BorderSide(color: AppColors.grey200),
                    ),
                ],
              ),
              const SizedBox(height: 10),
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
        title: '3. Education & experience',
        subtitle: 'Certificates and letters that back up your profile. Only '
            'our review team sees them.',
        child: otherSlots.isEmpty
            ? Text('Nothing to upload here.',
                style: TextStyle(color: AppColors.grey500))
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, s) in otherSlots.indexed) ...[
                    if (i > 0) const Divider(height: 24),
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
                    : ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(d.label,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600)),
                        trailing: OutlinedButton.icon(
                          onPressed: _busy
                              ? null
                              : () => _pickAndUpload(documentId: d.id),
                          icon: const Icon(Icons.upload_rounded, size: 16),
                          label: const Text('Upload'),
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

class _StatusCard extends StatelessWidget {
  final VerificationModel v;
  const _StatusCard({required this.v});

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg, IconData icon, String title, String body) =
        switch (v.status) {
      'verified' => (
          const Color(0xFF065F46),
          const Color(0xFFECFDF5),
          Icons.verified_rounded,
          'You are verified',
          'Employers see the verified badge beside your name'
              '${v.verifiedAt != null ? ' since ${_date.format(v.verifiedAt!)}' : ''}.',
        ),
      'pending' || 'under_review' => (
          _teal,
          const Color(0xFFE6F4F2),
          Icons.hourglass_top_rounded,
          'Under review',
          'Submitted${v.submittedAt != null ? ' ${_date.format(v.submittedAt!)}' : ''}. '
              'Our team usually reviews within 1–3 business days.',
        ),
      'rejected' => (
          const Color(0xFFB91C1C),
          const Color(0xFFFEF2F2),
          Icons.cancel_outlined,
          'Not approved',
          v.adminMessage.isNotEmpty
              ? v.adminMessage
              : 'Address the reason below, then resubmit.',
        ),
      'additional_required' => (
          const Color(0xFF92400E),
          const Color(0xFFFFFBEB),
          Icons.upload_file_rounded,
          'More documents needed',
          [
            if (v.adminMessage.isNotEmpty) v.adminMessage,
            if (v.additionalDeadline != null)
              'Please upload by ${_date.format(v.additionalDeadline!)}.',
          ].join(' ').trim(),
        ),
      _ => (
          const Color(0xFF475569),
          const Color(0xFFF1F5F9),
          Icons.verified_outlined,
          'Get the verified badge',
          'Verified profiles show a badge beside your name wherever '
              'employers see you.',
        ),
    };
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: fg),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800, color: fg)),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(body,
                      style: TextStyle(fontSize: 13, height: 1.4, color: fg)),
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
        color: Color(0xFF475569),
        bg: Color(0xFFF1F5F9),
        icon: Icons.info_outline_rounded,
        text: 'Verification is not available yet. Please check back soon.',
      );
    }
    return _Section(
      title: 'Finish your profile to unlock verification',
      subtitle: '${v.missingFields.length} mandatory field'
          '${v.missingFields.length == 1 ? '' : 's'} left',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: v.profileCompletion / 100,
                    minHeight: 8,
                    color: AppColors.primary,
                    backgroundColor: AppColors.grey100,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('${v.profileCompletion}%',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 10),
          for (final f in v.missingFields)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Icon(Icons.radio_button_unchecked_rounded,
                      size: 14, color: AppColors.grey400),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(f,
                        style: TextStyle(
                            fontSize: 13, color: AppColors.grey700)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: () => context.push(ProfileView.routePath),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryDark,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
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

  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint,
        isDense: true,
        filled: true,
        fillColor: const Color(0xFFF4F6F9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return _Section(
      title: '1. About you',
      subtitle: 'Two quick details that decide which documents we ask for.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _licensed,
            activeThumbColor: _teal,
            onChanged: widget.busy ? null : (b) => setState(() => _licensed = b),
            title: const Text('I am a licensed or certified professional',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            subtitle: Text(
              'Doctor, engineer, lawyer, accountant and similar.',
              style: TextStyle(fontSize: 12, color: AppColors.grey500),
            ),
          ),
          if (_licensed) ...[
            const SizedBox(height: 6),
            const _Label('Issuing organisation *'),
            TextField(
              controller: _issuer,
              onChanged: (_) => setState(() {}),
              decoration: _dec('e.g. Bangladesh Medical & Dental Council'),
            ),
            const SizedBox(height: 10),
            const _Label('Credential or licence number *'),
            TextField(
              controller: _credId,
              onChanged: (_) => setState(() {}),
              decoration: _dec('e.g. BMDC-12345'),
            ),
          ],
          const SizedBox(height: 10),
          const _Label('Social profile (LinkedIn or Facebook) — optional'),
          TextField(
            controller: _social,
            keyboardType: TextInputType.url,
            onChanged: (_) => setState(() {}),
            decoration: _dec('https://linkedin.com/in/…'),
          ),
          const SizedBox(height: 4),
          Text('Helps our team confirm your identity faster. Never shown to '
              'employers.',
              style: TextStyle(fontSize: 11, color: AppColors.grey500)),
          if (_dirty) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: widget.busy
                    ? null
                    : () => widget.onSave({
                          'is_licensed_professional': _licensed,
                          'credential_issuer': _issuer.text.trim(),
                          'credential_id': _credId.text.trim(),
                          'social_profile_url': _social.text.trim(),
                        }),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryDark,
                  foregroundColor: Colors.white,
                  elevation: 0,
                ),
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
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(slot.label,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
              ),
              Text(
                slot.isRequired ? 'Required' : 'Optional',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: slot.isRequired
                      ? const Color(0xFFB45309)
                      : AppColors.grey500,
                ),
              ),
            ],
          ),
          if (slot.accepted.isNotEmpty)
            Text('Any one of: ${slot.accepted.join(' · ')}',
                style: TextStyle(fontSize: 11.5, color: AppColors.grey500)),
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
            icon: Icon(uploaded.isEmpty ? Icons.upload_rounded : Icons.add,
                size: 16),
            label: Text(uploaded.isEmpty ? 'Upload (PDF, JPG, PNG)' : 'Add another'),
            style: OutlinedButton.styleFrom(
              foregroundColor: _teal,
              side: BorderSide(color: AppColors.grey300),
            ),
          ),
      ],
    );
  }
}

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
    final (Color fg, Color bg, String label) = switch (doc.status) {
      'accepted' => (const Color(0xFF065F46), const Color(0xFFECFDF5), 'Accepted'),
      'rejected' => (const Color(0xFFB91C1C), const Color(0xFFFEF2F2), 'Rejected'),
      _ => (_teal, const Color(0xFFE6F4F2), 'Pending review'),
    };
    final kb = doc.sizeBytes / 1024;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: doc.needsReplacing ? const Color(0xFFFEF2F2) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.description_outlined, size: 18, color: AppColors.grey600),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc.filename.isNotEmpty ? doc.filename : doc.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    if (doc.sizeBytes > 0)
                      Text(
                        kb >= 1024
                            ? '${(kb / 1024).toStringAsFixed(1)} MB'
                            : '${kb.round()} KB',
                        style: TextStyle(fontSize: 11, color: AppColors.grey500),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                    color: bg, borderRadius: BorderRadius.circular(10)),
                child: Text(label,
                    style: TextStyle(
                        fontSize: 10.5, fontWeight: FontWeight.w700, color: fg)),
              ),
            ],
          ),
          if (doc.adminRemark.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Reviewer: ${doc.adminRemark}',
                style: TextStyle(fontSize: 12, color: Colors.red.shade700)),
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
                    child: Text('Remove',
                        style: TextStyle(color: Colors.red.shade600)),
                  ),
              ],
            ),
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
      title: v.needsResubmit ? '4. Resubmit' : '4. Review & submit',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!ready) ...[
            Text('Before you can submit:',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.grey700)),
            const SizedBox(height: 4),
            for (final p in v.problems)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.error_outline_rounded,
                        size: 15, color: Colors.orange.shade700),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(p,
                          style: TextStyle(
                              fontSize: 12.5, color: AppColors.grey700)),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
          ],
          Text(
            'By submitting you confirm these documents are genuine and belong '
            'to you. Our team usually reviews within 1–3 business days.',
            style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.grey500),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: ready && !busy ? onSubmit : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryDark,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.grey200,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : Text(v.needsResubmit ? 'Resubmit for review' : 'Submit for review',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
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
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.circle, size: 8, color: AppColors.grey400),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.typeDisplay,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600)),
                        if (e.message.isNotEmpty)
                          Text(e.message,
                              style: TextStyle(
                                  fontSize: 12, color: AppColors.grey600)),
                      ],
                    ),
                  ),
                  if (e.createdAt != null)
                    Text(_date.format(e.createdAt!),
                        style: TextStyle(fontSize: 11, color: AppColors.grey500)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ── Small shared widgets ─────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  const _Section({required this.title, this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(subtitle!,
                  style: TextStyle(fontSize: 12, color: AppColors.grey500)),
            ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  final Color color;
  final Color bg;
  final IconData icon;
  final String text;
  final Widget? action;

  const _Banner({
    required this.color,
    required this.bg,
    required this.icon,
    required this.text,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(text,
                    style: TextStyle(fontSize: 13, height: 1.4, color: color)),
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
    // Red, larger star for required fields — same as the profile forms.
    final required = text.endsWith(' *');
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text.rich(
        TextSpan(
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF3A4A5C)),
          children: [
            TextSpan(
                text: required ? text.substring(0, text.length - 2) : text),
            if (required)
              TextSpan(
                text: ' *',
                style: TextStyle(
                  color: Colors.red.shade600,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  height: 1,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
