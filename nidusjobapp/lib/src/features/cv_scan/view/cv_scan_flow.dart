import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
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
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Review your CV'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textDark,
        elevation: 0,
      ),
      body: _saving ? _buildBusy() : _buildReview(),
    );
  }

  Widget _buildBusy() => const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppColors.primary),
            SizedBox(height: 20),
            Text('Saving to your profile…',
                style: TextStyle(color: AppColors.textMuted)),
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
            padding: const EdgeInsets.all(16),
            children: [
              _vitalCard(cv),
              const SizedBox(height: 16),
              _personalCard(cv),
              const SizedBox(height: 16),
              _workSection(cv),
              const SizedBox(height: 16),
              _educationSection(cv),
              const SizedBox(height: 16),
              _skillsSection(cv),
              const SizedBox(height: 16),
              _projectsSection(cv),
              const SizedBox(height: 16),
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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!_allVitalConfirmed)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Confirm your email, phone and address above to continue.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _allVitalConfirmed ? _save : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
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
      subtitle: 'OCR can misread these — please check each and slide to confirm.',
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle,
                style: const TextStyle(
                    color: AppColors.textMuted, fontSize: 12)),
          ],
          const SizedBox(height: 12),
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
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.grey50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.grey200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ...itemBuilder(items[i]),
                TextButton.icon(
                  onPressed: () => setState(() => onRemove(i)),
                  icon: const Icon(Icons.delete_outline,
                      size: 18, color: AppColors.error),
                  label: const Text('Remove',
                      style: TextStyle(color: AppColors.error)),
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(onAdd),
            icon: const Icon(Icons.add, color: AppColors.primary),
            label: const Text('Add', style: TextStyle(color: AppColors.primary)),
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
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        initialValue: initial,
        onChanged: onChanged,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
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
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            initialValue: value,
            onChanged: onChanged,
            decoration: InputDecoration(
              labelText: label,
              isDense: true,
              suffixIcon: valid
                  ? const Icon(Icons.check, color: AppColors.success, size: 20)
                  : const Icon(Icons.warning_amber_rounded,
                      color: AppColors.error, size: 20),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          if (!valid)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 4),
              child: Text(warning,
                  style: const TextStyle(color: AppColors.error, fontSize: 12)),
            ),
          const SizedBox(height: 8),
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
