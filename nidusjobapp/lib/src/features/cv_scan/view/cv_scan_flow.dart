import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/cv_scan/model/parsed_cv.dart';
import 'package:nidusjob_mobile/src/features/cv_scan/provider/cv_scan_provider.dart';
import 'package:nidusjob_mobile/src/features/cv_scan/view/widgets/slide_to_confirm.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/utils/validators.dart';

/// Review + save step for One Click Resume (PDF CV parsed by the backend):
/// editable review with forced slide-to-confirm on vital fields → save.
///
/// (The old "photograph a printed CV" camera/OCR path was removed 2026-11-08 —
/// it was never reachable and Google ML Kit added ~4–5 MB per install.)
class CvScanFlow extends ConsumerStatefulWidget {
  final ParsedCv initialCv;
  const CvScanFlow({super.key, required this.initialCv});

  @override
  ConsumerState<CvScanFlow> createState() => _CvScanFlowState();
}

class _CvScanFlowState extends ConsumerState<CvScanFlow> {
  bool _saving = false;
  ParsedCv? _cv;

  @override
  void initState() {
    super.initState();
    _cv = widget.initialCv;
  }

  // Vital-field confirmation gates.
  bool _emailOk = false;
  bool _phoneOk = false;
  bool _addressOk = false;

  bool get _allVitalConfirmed => _emailOk && _phoneOk && _addressOk;

  // ── Save ─────────────────────────────────────────────────────────────

  Future<void> _save() async {
    final cv = _cv;
    if (cv == null || !_allVitalConfirmed) return;
    setState(() => _saving = true);
    final result = await ref.read(cvImportControllerProvider).save(cv);
    if (!mounted) return;

    if (result.anyFailure) {
      context.showErrorSnackBar(
        'Saved ${result.saved}, ${result.failed} failed'
        '${result.skipped > 0 ? ', ${result.skipped} skipped' : ''}. '
        '${result.errors.isNotEmpty ? result.errors.first : ''}',
      );
    } else {
      context.showSuccessSnackBar(
        'Profile updated — ${result.saved} items saved'
        '${result.skipped > 0 ? ' (${result.skipped} incomplete skipped)' : ''}.',
      );
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: Text('Review your CV', style: AppText.title),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.title,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      body: _saving ? _buildBusy() : _buildReview(),
    );
  }

  Widget _buildBusy() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.brand600),
            const SizedBox(height: AppSpacing.s16),
            Text('Saving to your profile…', style: AppText.body),
          ],
        ),
      );

  // ── Review ──────────────────────────────────────────────────────────

  Widget _buildReview() {
    final cv = _cv!;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.s16),
            children: [
              _vitalCard(cv),
              const SizedBox(height: AppSpacing.s12),
              _personalCard(cv),
              const SizedBox(height: AppSpacing.s12),
              _workSection(cv),
              const SizedBox(height: AppSpacing.s12),
              _educationSection(cv),
              const SizedBox(height: AppSpacing.s12),
              _skillsSection(cv),
              const SizedBox(height: AppSpacing.s12),
              _projectsSection(cv),
              const SizedBox(height: AppSpacing.s12),
              _certificationsSection(cv),
              const SizedBox(height: 24),
            ],
          ),
        ),
        _saveBar(),
      ],
    );
  }

  Widget _saveBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s12,
          AppSpacing.s16, AppSpacing.s16 + MediaQuery.paddingOf(context).bottom),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!_allVitalConfirmed)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s8),
              child: Text(
                'Confirm your email, phone and address above to continue.',
                textAlign: TextAlign.center,
                style: AppText.caption,
              ),
            ),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _allVitalConfirmed ? _save : null,
              child: const Text('Save to profile'),
            ),
          ),
        ],
      ),
    );
  }

  // ── Cards ─────────────────────────────────────────────────────────────

  Widget _vitalCard(ParsedCv cv) {
    return _card(
      title: 'Verify your contact details',
      subtitle: 'We read these from your CV. Check each one and slide to confirm.',
      children: [
        _field('Full name', cv.fullName, (v) => cv.fullName = v),
        _vitalField(
          label: 'Email',
          value: cv.email,
          onChanged: (v) => setState(() {
            cv.email = v;
            _emailOk = false;
          }),
          valid: Validators.isValidEmail(cv.email),
          warning: 'Enter a valid email (name@example.com)',
          confirmed: _emailOk,
          onConfirmed: () => setState(() => _emailOk = true),
        ),
        _vitalField(
          label: 'Phone',
          value: cv.phoneNumber,
          onChanged: (v) => setState(() {
            cv.phoneNumber = v;
            _phoneOk = false;
          }),
          valid: Validators.isValidPhone(cv.phoneNumber),
          warning: 'Enter a valid phone number',
          confirmed: _phoneOk,
          onConfirmed: () => setState(() => _phoneOk = true),
        ),
        _vitalField(
          label: 'Address',
          value: cv.address,
          onChanged: (v) => setState(() {
            cv.address = v;
            _addressOk = false;
          }),
          valid: Validators.isNotBlank(cv.address),
          warning: 'Address cannot be empty',
          confirmed: _addressOk,
          onConfirmed: () => setState(() => _addressOk = true),
        ),
        Row(
          children: [
            Expanded(child: _field('City', cv.city, (v) => cv.city = v)),
            const SizedBox(width: 12),
            Expanded(child: _field('State', cv.state, (v) => cv.state = v)),
          ],
        ),
      ],
    );
  }

  Widget _personalCard(ParsedCv cv) {
    return _card(
      title: 'About you',
      children: [
        _field('Headline', cv.professionalHeadline,
            (v) => cv.professionalHeadline = v),
        _field('Professional summary', cv.professionalSummary,
            (v) => cv.professionalSummary = v,
            maxLines: 4),
        Row(
          children: [
            Expanded(
              child: _field('Current title', cv.currentJobTitle,
                  (v) => cv.currentJobTitle = v),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _field('Company', cv.currentCompany,
                  (v) => cv.currentCompany = v),
            ),
          ],
        ),
        _field('LinkedIn URL', cv.linkedinUrl, (v) => cv.linkedinUrl = v),
        _field('GitHub URL', cv.githubUrl, (v) => cv.githubUrl = v),
      ],
    );
  }

  Widget _workSection(ParsedCv cv) {
    return _listCard<CvWork>(
      title: 'Work experience',
      items: cv.work,
      onAdd: () => cv.work.add(CvWork()),
      onRemove: (i) => cv.work.removeAt(i),
      itemBuilder: (w) => [
        _field('Job title', w.jobTitle, (v) => w.jobTitle = v),
        _field('Company', w.companyName, (v) => w.companyName = v),
        Row(
          children: [
            Expanded(
                child: _field('Start (YYYY-MM)', w.startDate,
                    (v) => w.startDate = v)),
            const SizedBox(width: 12),
            Expanded(
                child: _field('End (YYYY-MM)', w.endDate, (v) => w.endDate = v)),
          ],
        ),
        _field('Description', w.description, (v) => w.description = v,
            maxLines: 3),
      ],
    );
  }

  Widget _educationSection(ParsedCv cv) {
    return _listCard<CvEducation>(
      title: 'Education',
      items: cv.education,
      onAdd: () => cv.education.add(CvEducation()),
      onRemove: (i) => cv.education.removeAt(i),
      itemBuilder: (e) => [
        _field('Institution', e.institutionName,
            (v) => e.institutionName = v),
        Row(
          children: [
            Expanded(child: _field('Degree', e.degree, (v) => e.degree = v)),
            const SizedBox(width: 12),
            Expanded(
                child: _field('Field of study', e.fieldOfStudy,
                    (v) => e.fieldOfStudy = v)),
          ],
        ),
        Row(
          children: [
            Expanded(
                child: _field('Start (YYYY-MM)', e.startDate,
                    (v) => e.startDate = v)),
            const SizedBox(width: 12),
            Expanded(
                child: _field('End (YYYY-MM)', e.endDate, (v) => e.endDate = v)),
          ],
        ),
      ],
    );
  }

  Widget _skillsSection(ParsedCv cv) {
    return _listCard<CvSkill>(
      title: 'Skills',
      items: cv.skills,
      onAdd: () => cv.skills.add(CvSkill()),
      onRemove: (i) => cv.skills.removeAt(i),
      itemBuilder: (s) => [
        _field('Skill', s.skillName, (v) => s.skillName = v),
        _field('Category', s.skillsCategory, (v) => s.skillsCategory = v),
      ],
    );
  }

  Widget _projectsSection(ParsedCv cv) {
    return _listCard<CvProject>(
      title: 'Projects',
      items: cv.projects,
      onAdd: () => cv.projects.add(CvProject()),
      onRemove: (i) => cv.projects.removeAt(i),
      itemBuilder: (p) => [
        _field('Name', p.projectName, (v) => p.projectName = v),
        _field('Description', p.projectDescription,
            (v) => p.projectDescription = v,
            maxLines: 2),
        _field('Start (YYYY-MM)', p.startDate, (v) => p.startDate = v),
      ],
    );
  }

  Widget _certificationsSection(ParsedCv cv) {
    return _listCard<CvCertification>(
      title: 'Certifications',
      items: cv.certifications,
      onAdd: () => cv.certifications.add(CvCertification()),
      onRemove: (i) => cv.certifications.removeAt(i),
      itemBuilder: (c) => [
        _field('Name', c.certificationName, (v) => c.certificationName = v),
        _field('Issuer', c.issuingOrganization,
            (v) => c.issuingOrganization = v),
        _field('Issued (YYYY-MM)', c.issuedDate, (v) => c.issuedDate = v),
      ],
    );
  }

  // ── Reusable pieces ─────────────────────────────────────────────────

  Widget _card({
    required String title,
    String? subtitle,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.title),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.s4),
            Text(subtitle, style: AppText.caption),
          ],
          const SizedBox(height: AppSpacing.s16),
          ...children,
        ],
      ),
    );
  }

  Widget _listCard<T>({
    required String title,
    required List<T> items,
    required VoidCallback onAdd,
    required void Function(int) onRemove,
    required List<Widget> Function(T) itemBuilder,
  }) {
    return _card(
      title: title,
      children: [
        for (var i = 0; i < items.length; i++)
          Container(
            key: ObjectKey(items[i]),
            margin: const EdgeInsets.only(bottom: AppSpacing.s12),
            padding: const EdgeInsets.all(AppSpacing.s12),
            decoration: BoxDecoration(
              color: AppColors.canvas,
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ...itemBuilder(items[i]),
                TextButton.icon(
                  onPressed: () => setState(() => onRemove(i)),
                  style: TextButton.styleFrom(
                      foregroundColor: AppColors.errorText),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Remove'),
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(onAdd),
            icon: const Icon(Icons.add_rounded, size: 20),
            label: const Text('Add'),
          ),
        ),
      ],
    );
  }

  Widget _field(
    String label,
    String initial,
    ValueChanged<String> onChanged, {
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: TextFormField(
        initialValue: initial,
        onChanged: onChanged,
        maxLines: maxLines,
        style: AppText.body.copyWith(color: AppColors.title),
        decoration: InputDecoration(labelText: label, isDense: true),
      ),
    );
  }

  Widget _vitalField({
    required String label,
    required String value,
    required ValueChanged<String> onChanged,
    required bool valid,
    required String warning,
    required bool confirmed,
    required VoidCallback onConfirmed,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            initialValue: value,
            onChanged: onChanged,
            style: AppText.body.copyWith(color: AppColors.title),
            decoration: InputDecoration(
              labelText: label,
              isDense: true,
              suffixIcon: valid
                  ? const Icon(Icons.check_circle_rounded,
                      color: AppColors.success, size: 20)
                  : const Icon(Icons.warning_amber_rounded,
                      color: AppColors.errorText, size: 20),
            ),
          ),
          if (!valid)
            Padding(
              padding: const EdgeInsets.only(
                  top: AppSpacing.s4, left: AppSpacing.s4),
              child: Text(warning,
                  style: AppText.caption.copyWith(color: AppColors.errorText)),
            ),
          const SizedBox(height: AppSpacing.s8),
          SlideToConfirm(
            confirmed: confirmed,
            enabled: valid,
            onConfirmed: onConfirmed,
            label: 'Slide to confirm $label',
          ),
        ],
      ),
    );
  }
}
