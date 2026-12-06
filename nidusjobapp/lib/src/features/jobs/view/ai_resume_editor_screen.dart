import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/jobs/model/resume_template.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/pdf_viewer_screen.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/resume_template_picker.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

/// What "Use this resume" hands back: the edited data, its PDF, and the
/// template / photo it was built with.
typedef AiResumeEditorResult = ({
  Map<String, dynamic> data,
  Uint8List bytes,
  ResumeTemplate template,
  String? photo,
});

class AiResumeEditorScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> initialData;
  final Uint8List? initialBytes;
  final String jobId;
  final String jobTitle;
  final ResumeTemplate initialTemplate;
  final String? initialPhoto;

  const AiResumeEditorScreen({
    super.key,
    required this.initialData,
    required this.initialBytes,
    required this.jobId,
    required this.jobTitle,
    this.initialTemplate = ResumeTemplate.fallback,
    this.initialPhoto,
  });

  @override
  ConsumerState<AiResumeEditorScreen> createState() =>
      _AiResumeEditorScreenState();
}

class _AiResumeEditorScreenState extends ConsumerState<AiResumeEditorScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Map<String, dynamic> _data;
  Uint8List? _pdfBytes;
  bool _isRegenerating = false;

  // The PDF's look (web: template picker) and the photo-template photo.
  late ResumeTemplate _template = widget.initialTemplate;
  late String? _photo = widget.initialPhoto;

  // Personal info controllers
  late TextEditingController _nameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _cityCtrl;
  late TextEditingController _countryCtrl;
  late TextEditingController _linkedinCtrl;
  late TextEditingController _githubCtrl;

  // Summary controller
  late TextEditingController _summaryCtrl;

  // Work experience (editable list)
  late List<_WorkExpEntry> _workExperience;

  // Skills — list of {category, skills: [String]}
  late List<_SkillCategory> _skills;

  // Education
  late List<_EducationEntry> _education;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _data = Map<String, dynamic>.from(widget.initialData);
    _pdfBytes = widget.initialBytes;
    _initControllers();
  }

  void _initControllers() {
    final personal =
        (_data['personal_information'] as Map<String, dynamic>?) ?? {};
    final loc = (personal['location'] as Map<String, dynamic>?) ?? {};
    final links = (personal['links'] as Map<String, dynamic>?) ?? {};

    _nameCtrl = TextEditingController(text: personal['name'] as String? ?? '');
    _emailCtrl =
        TextEditingController(text: personal['email'] as String? ?? '');
    _phoneCtrl =
        TextEditingController(text: personal['phone'] as String? ?? '');
    _cityCtrl = TextEditingController(text: loc['city'] as String? ?? '');
    _countryCtrl =
        TextEditingController(text: loc['country'] as String? ?? '');
    _linkedinCtrl =
        TextEditingController(text: links['linkedin'] as String? ?? '');
    _githubCtrl =
        TextEditingController(text: links['github'] as String? ?? '');

    _summaryCtrl = TextEditingController(
        text: _data['professional_summary'] as String? ?? '');

    final rawExp =
        (_data['work_experience'] as List<dynamic>?) ?? const [];
    _workExperience = rawExp.map((e) {
      final m = e as Map<String, dynamic>;
      final dur = (m['duration'] as Map<String, dynamic>?) ?? {};
      return _WorkExpEntry(
        orgCtrl: TextEditingController(
            text: m['organization'] as String? ?? ''),
        posCtrl:
            TextEditingController(text: m['position'] as String? ?? ''),
        startCtrl: TextEditingController(
            text: dur['start_date'] as String? ?? ''),
        endCtrl: TextEditingController(
            text: dur['is_current'] == true
                ? 'Present'
                : dur['end_date'] as String? ?? ''),
        descCtrl:
            TextEditingController(text: m['description'] as String? ?? ''),
        isCurrent: (dur['is_current'] as bool?) ?? false,
      );
    }).toList();

    final rawSkills =
        (_data['skills'] as Map<String, dynamic>?)?['core_skills']
                as List<dynamic>? ??
            const [];
    _skills = rawSkills.map((e) {
      final m = e as Map<String, dynamic>;
      final skillList =
          ((m['skills'] as List<dynamic>?) ?? []).cast<String>();
      return _SkillCategory(
        categoryCtrl: TextEditingController(
            text: m['category'] as String? ?? ''),
        skills: skillList.toList(),
      );
    }).toList();

    final rawEdu = (_data['education'] as List<dynamic>?) ?? const [];
    _education = rawEdu.map((e) {
      final m = e as Map<String, dynamic>;
      return _EducationEntry(
        institutionCtrl: TextEditingController(
            text: m['institution'] as String? ?? ''),
        degreeCtrl:
            TextEditingController(text: m['degree'] as String? ?? ''),
        fieldCtrl: TextEditingController(
            text: m['field_of_study'] as String? ?? ''),
        gradCtrl: TextEditingController(
            text: m['graduation_date'] as String? ?? ''),
      );
    }).toList();
  }

  Map<String, dynamic> _buildUpdatedData() {
    final updated = Map<String, dynamic>.from(_data);

    final personal =
        Map<String, dynamic>.from((_data['personal_information']
                as Map<String, dynamic>?) ??
            {});
    final loc = Map<String, dynamic>.from(
        (personal['location'] as Map<String, dynamic>?) ?? {});
    final links = Map<String, dynamic>.from(
        (personal['links'] as Map<String, dynamic>?) ?? {});

    loc['city'] = _cityCtrl.text.trim();
    loc['country'] = _countryCtrl.text.trim();
    links['linkedin'] = _linkedinCtrl.text.trim();
    links['github'] = _githubCtrl.text.trim();
    personal['name'] = _nameCtrl.text.trim();
    personal['email'] = _emailCtrl.text.trim();
    personal['phone'] = _phoneCtrl.text.trim();
    personal['location'] = loc;
    personal['links'] = links;

    updated['personal_information'] = personal;
    updated['professional_summary'] = _summaryCtrl.text.trim();

    updated['work_experience'] = _workExperience.map((e) {
      final orig = (_data['work_experience'] as List<dynamic>?)
              ?.firstWhere(
                (x) =>
                    (x as Map<String, dynamic>)['organization'] ==
                    e.orgCtrl.text.trim(),
                orElse: () => <String, dynamic>{},
              ) as Map<String, dynamic>? ??
          {};
      final dur = Map<String, dynamic>.from(
          (orig['duration'] as Map<String, dynamic>?) ?? {});
      dur['start_date'] = e.startCtrl.text.trim();
      dur['is_current'] = e.isCurrent;
      dur['end_date'] = e.isCurrent ? '' : e.endCtrl.text.trim();
      return {
        ...orig,
        'organization': e.orgCtrl.text.trim(),
        'position': e.posCtrl.text.trim(),
        'description': e.descCtrl.text.trim(),
        'duration': dur,
      };
    }).toList();

    final existingSkills =
        Map<String, dynamic>.from((_data['skills'] as Map<String, dynamic>?) ?? {});
    existingSkills['core_skills'] = _skills
        .map((s) => {
              'category': s.categoryCtrl.text.trim(),
              'skills': s.skills,
            })
        .toList();
    updated['skills'] = existingSkills;

    updated['education'] = _education.map((e) {
      final orig = (_data['education'] as List<dynamic>?)
              ?.firstWhere(
                (x) =>
                    (x as Map<String, dynamic>)['institution'] ==
                    e.institutionCtrl.text.trim(),
                orElse: () => <String, dynamic>{},
              ) as Map<String, dynamic>? ??
          {};
      return {
        ...orig,
        'institution': e.institutionCtrl.text.trim(),
        'degree': e.degreeCtrl.text.trim(),
        'field_of_study': e.fieldCtrl.text.trim(),
        'graduation_date': e.gradCtrl.text.trim(),
      };
    }).toList();

    return updated;
  }

  Future<void> _regeneratePdf() async {
    setState(() => _isRegenerating = true);
    final updatedData = _buildUpdatedData();
    final repo = JobRepository(dio: ref.read(dioProvider));
    final result = await repo.renderResumePdf(updatedData,
        template: _template.id, photo: _template.photo ? _photo : null);
    if (!mounted) return;
    result.fold(
      (failure) {
        setState(() => _isRegenerating = false);
        context.showErrorSnackBar(failure.message);
      },
      (bytes) => setState(() {
        _data = updatedData;
        _pdfBytes = bytes;
        _isRegenerating = false;
        _tabController.animateTo(1);
      }),
    );
  }

  /// Switching template rebuilds the PDF (free — no AI credit), like the web.
  Future<void> _changeTemplate() async {
    final picked = await showResumeTemplatePicker(context, _template);
    if (!mounted || picked == null || picked == _template) return;
    setState(() => _template = picked);
    await _regeneratePdf();
  }

  Future<void> _pickPhoto() async {
    final photo = await pickResumePhoto();
    if (!mounted) return;
    if (photo == null) {
      context.showErrorSnackBar("Couldn't read that photo. Try another one.");
      return;
    }
    setState(() => _photo = photo);
    await _regeneratePdf();
  }

  Future<void> _removePhoto() async {
    setState(() => _photo = null);
    await _regeneratePdf();
  }

  void _useThisResume() {
    final updatedData = _buildUpdatedData();
    if (_pdfBytes == null) {
      context.showInfoSnackBar(
          'Generate the PDF first using "Regenerate PDF"');
      return;
    }
    Navigator.pop<AiResumeEditorResult>(context, (
      data: updatedData,
      bytes: _pdfBytes!,
      template: _template,
      photo: _photo,
    ));
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    _countryCtrl.dispose();
    _linkedinCtrl.dispose();
    _githubCtrl.dispose();
    _summaryCtrl.dispose();
    for (final e in _workExperience) {
      e.dispose();
    }
    for (final s in _skills) {
      s.dispose();
    }
    for (final e in _education) {
      e.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, size: 22, color: AppColors.title),
          tooltip: 'Close',
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Edit AI resume', style: AppText.subtitle),
            Text(
              widget.jobTitle,
              style: AppText.caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          if (_isRegenerating)
            const Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.s16, vertical: 14),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.brand600),
              ),
            )
          else
            TextButton.icon(
              onPressed: _regeneratePdf,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Regenerate PDF'),
            ),
          const SizedBox(width: AppSpacing.s4),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.brand950,
          unselectedLabelColor: AppColors.muted,
          indicatorColor: AppColors.brand950,
          indicatorWeight: 2.5,
          dividerColor: AppColors.border,
          labelStyle: AppText.label.copyWith(fontWeight: FontWeight.w600),
          unselectedLabelStyle: AppText.label,
          tabs: const [
            Tab(text: 'Edit'),
            Tab(text: 'Preview'),
          ],
        ),
      ),
      body: Column(
        children: [
          ResumeTemplateBar(
            template: _template,
            photo: _photo,
            busy: _isRegenerating,
            onChange: _changeTemplate,
            onPickPhoto: _pickPhoto,
            onRemovePhoto: _removePhoto,
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: TabBarView(
        controller: _tabController,
        children: [
          _EditTab(
            nameCtrl: _nameCtrl,
            emailCtrl: _emailCtrl,
            phoneCtrl: _phoneCtrl,
            cityCtrl: _cityCtrl,
            countryCtrl: _countryCtrl,
            linkedinCtrl: _linkedinCtrl,
            githubCtrl: _githubCtrl,
            summaryCtrl: _summaryCtrl,
            workExperience: _workExperience,
            skills: _skills,
            education: _education,
            onAddWorkExp: () => setState(() {
              _workExperience.add(_WorkExpEntry.empty());
            }),
            onRemoveWorkExp: (i) => setState(() {
              _workExperience[i].dispose();
              _workExperience.removeAt(i);
            }),
            onAddSkillCategory: () => setState(() {
              _skills.add(_SkillCategory.empty());
            }),
            onRemoveSkillCategory: (i) => setState(() {
              _skills[i].dispose();
              _skills.removeAt(i);
            }),
            onAddSkill: (catIndex, skill) => setState(() {
              _skills[catIndex].skills.add(skill);
            }),
            onRemoveSkill: (catIndex, skillIndex) => setState(() {
              _skills[catIndex].skills.removeAt(skillIndex);
            }),
            onAddEducation: () => setState(() {
              _education.add(_EducationEntry.empty());
            }),
            onRemoveEducation: (i) => setState(() {
              _education[i].dispose();
              _education.removeAt(i);
            }),
            onToggleCurrent: (i, val) => setState(() {
              _workExperience[i] = _WorkExpEntry(
                orgCtrl: _workExperience[i].orgCtrl,
                posCtrl: _workExperience[i].posCtrl,
                startCtrl: _workExperience[i].startCtrl,
                endCtrl: _workExperience[i].endCtrl,
                descCtrl: _workExperience[i].descCtrl,
                isCurrent: val,
              );
            }),
          ),
          _PreviewTab(pdfBytes: _pdfBytes),
        ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s12,
                AppSpacing.s16, AppSpacing.s12),
            child: FilledButton.icon(
              onPressed: _isRegenerating ? null : _useThisResume,
              icon: const Icon(Icons.check_rounded, size: 20),
              label: const Text('Use this resume'),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Edit tab ──────────────────────────────────────────────────────────────────

class _EditTab extends StatelessWidget {
  final TextEditingController nameCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController phoneCtrl;
  final TextEditingController cityCtrl;
  final TextEditingController countryCtrl;
  final TextEditingController linkedinCtrl;
  final TextEditingController githubCtrl;
  final TextEditingController summaryCtrl;
  final List<_WorkExpEntry> workExperience;
  final List<_SkillCategory> skills;
  final List<_EducationEntry> education;
  final VoidCallback onAddWorkExp;
  final ValueChanged<int> onRemoveWorkExp;
  final void Function(int index, bool isCurrent) onToggleCurrent;
  final VoidCallback onAddSkillCategory;
  final ValueChanged<int> onRemoveSkillCategory;
  final void Function(int catIndex, String skill) onAddSkill;
  final void Function(int catIndex, int skillIndex) onRemoveSkill;
  final VoidCallback onAddEducation;
  final ValueChanged<int> onRemoveEducation;

  const _EditTab({
    required this.nameCtrl,
    required this.emailCtrl,
    required this.phoneCtrl,
    required this.cityCtrl,
    required this.countryCtrl,
    required this.linkedinCtrl,
    required this.githubCtrl,
    required this.summaryCtrl,
    required this.workExperience,
    required this.skills,
    required this.education,
    required this.onAddWorkExp,
    required this.onRemoveWorkExp,
    required this.onToggleCurrent,
    required this.onAddSkillCategory,
    required this.onRemoveSkillCategory,
    required this.onAddSkill,
    required this.onRemoveSkill,
    required this.onAddEducation,
    required this.onRemoveEducation,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, AppSpacing.s32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SectionHeader(title: 'Personal information'),
          AppCard(
            child: Column(
              children: [
                _Field(label: 'Full name', ctrl: nameCtrl),
                _Field(
                    label: 'Email',
                    ctrl: emailCtrl,
                    keyboardType: TextInputType.emailAddress),
                _Field(
                    label: 'Phone',
                    ctrl: phoneCtrl,
                    keyboardType: TextInputType.phone),
                Row(children: [
                  Expanded(child: _Field(label: 'City', ctrl: cityCtrl)),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(child: _Field(label: 'Country', ctrl: countryCtrl)),
                ]),
                _Field(
                    label: 'LinkedIn URL',
                    ctrl: linkedinCtrl,
                    keyboardType: TextInputType.url),
                _Field(
                    label: 'GitHub URL',
                    ctrl: githubCtrl,
                    keyboardType: TextInputType.url,
                    last: true),
              ],
            ),
          ),
          const _SectionHeader(title: 'Professional summary'),
          AppCard(
            child: _MultilineField(
              label: 'Summary',
              ctrl: summaryCtrl,
              minLines: 4,
              maxLines: 8,
              last: true,
            ),
          ),
          const _SectionHeader(title: 'Work experience'),
          ...List.generate(workExperience.length, (i) {
            final e = workExperience[i];
            return _ExpandableCard(
              title: e.orgCtrl.text.isNotEmpty
                  ? e.orgCtrl.text
                  : 'Entry ${i + 1}',
              onRemove: () => onRemoveWorkExp(i),
              child: Column(
                children: [
                  _Field(label: 'Organization', ctrl: e.orgCtrl),
                  _Field(label: 'Position', ctrl: e.posCtrl),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                          child: _Field(
                              label: 'Start date (YYYY-MM)',
                              ctrl: e.startCtrl)),
                      const SizedBox(width: AppSpacing.s12),
                      Expanded(
                        child: e.isCurrent
                            ? const _Field(
                                label: 'End date',
                                initialValue: 'Present',
                                enabled: false)
                            : _Field(
                                label: 'End date (YYYY-MM)',
                                ctrl: e.endCtrl),
                      ),
                    ],
                  ),
                  _CheckRow(
                    label: 'I currently work here',
                    value: e.isCurrent,
                    onChanged: (v) => onToggleCurrent(i, v),
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  _MultilineField(
                      label: 'Description',
                      ctrl: e.descCtrl,
                      minLines: 3,
                      maxLines: 6,
                      last: true),
                ],
              ),
            );
          }),
          _AddButton(label: 'Add experience', onTap: onAddWorkExp),
          const _SectionHeader(title: 'Skills'),
          ...List.generate(skills.length, (i) {
            final cat = skills[i];
            return _ExpandableCard(
              title: cat.categoryCtrl.text.isNotEmpty
                  ? cat.categoryCtrl.text
                  : 'Category ${i + 1}',
              onRemove: () => onRemoveSkillCategory(i),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Field(label: 'Category name', ctrl: cat.categoryCtrl),
                  Wrap(
                    spacing: AppSpacing.s8,
                    runSpacing: AppSpacing.s8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ...List.generate(
                        cat.skills.length,
                        (j) => AppTagChip(
                          label: cat.skills[j],
                          onRemove: () => onRemoveSkill(i, j),
                        ),
                      ),
                      _AddSkillChip(onAdd: (skill) => onAddSkill(i, skill)),
                    ],
                  ),
                ],
              ),
            );
          }),
          _AddButton(label: 'Add skill category', onTap: onAddSkillCategory),
          const _SectionHeader(title: 'Education'),
          ...List.generate(education.length, (i) {
            final e = education[i];
            return _ExpandableCard(
              title: e.institutionCtrl.text.isNotEmpty
                  ? e.institutionCtrl.text
                  : 'Entry ${i + 1}',
              onRemove: () => onRemoveEducation(i),
              child: Column(
                children: [
                  _Field(label: 'Institution', ctrl: e.institutionCtrl),
                  _Field(label: 'Degree', ctrl: e.degreeCtrl),
                  _Field(label: 'Field of study', ctrl: e.fieldCtrl),
                  _Field(
                      label: 'Graduation date (YYYY-MM)',
                      ctrl: e.gradCtrl,
                      last: true),
                ],
              ),
            );
          }),
          _AddButton(label: 'Add education', onTap: onAddEducation),
        ],
      ),
    );
  }
}

// ── Preview tab ───────────────────────────────────────────────────────────────

class _PreviewTab extends StatelessWidget {
  final Uint8List? pdfBytes;
  const _PreviewTab({required this.pdfBytes});

  @override
  Widget build(BuildContext context) {
    if (pdfBytes == null) {
      return const AppEmptyState(
        icon: Icons.picture_as_pdf_outlined,
        title: 'No preview yet',
        message: 'Tap "Regenerate PDF" to see your edits.',
      );
    }
    return PdfViewerScreen.inline(bytes: pdfBytes!);
  }
}

// ── Form helpers ──────────────────────────────────────────────────────────────

/// Section title above a card (no accent stripe).
class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          const EdgeInsets.only(top: AppSpacing.s16, bottom: AppSpacing.s8),
      child: Text(title, style: AppText.title),
    );
  }
}

/// Themed text field (12px radius, floating label teal only on focus).
/// Pass [ctrl], or [initialValue] for a read-only value.
class _Field extends StatelessWidget {
  final String label;
  final TextEditingController? ctrl;
  final String? initialValue;
  final TextInputType? keyboardType;
  final bool enabled;
  final bool last;

  const _Field({
    required this.label,
    this.ctrl,
    this.initialValue,
    this.keyboardType,
    this.enabled = true,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : AppSpacing.s12),
      child: TextFormField(
        controller: ctrl,
        initialValue: ctrl == null ? initialValue : null,
        enabled: enabled,
        keyboardType: keyboardType,
        style: AppText.body.copyWith(
            color: enabled ? AppColors.title : AppColors.muted),
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s12, vertical: AppSpacing.s12),
        ),
      ),
    );
  }
}

class _MultilineField extends StatelessWidget {
  final String label;
  final TextEditingController ctrl;
  final int minLines;
  final int maxLines;
  final bool last;

  const _MultilineField({
    required this.label,
    required this.ctrl,
    required this.minLines,
    required this.maxLines,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : AppSpacing.s12),
      child: TextField(
        controller: ctrl,
        minLines: minLines,
        maxLines: maxLines,
        textCapitalization: TextCapitalization.sentences,
        style: AppText.body.copyWith(color: AppColors.title),
        decoration: InputDecoration(
          labelText: label,
          alignLabelWithHint: true,
          contentPadding: const EdgeInsets.all(AppSpacing.s12),
        ),
      ),
    );
  }
}

/// Checkbox with a tappable label, 44px tall.
class _CheckRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _CheckRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: AppRadius.smAll,
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            Checkbox(
              value: value,
              onChanged: (v) => onChanged(v ?? false),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            const SizedBox(width: AppSpacing.s4),
            Text(label, style: AppText.label),
          ],
        ),
      ),
    );
  }
}

/// Collapsible entry card (a job, a skill group, a school) with a remove
/// button. Open by default.
class _ExpandableCard extends StatefulWidget {
  final String title;
  final VoidCallback onRemove;
  final Widget child;

  const _ExpandableCard({
    required this.title,
    required this.onRemove,
    required this.child,
  });

  @override
  State<_ExpandableCard> createState() => _ExpandableCardState();
}

class _ExpandableCardState extends State<_ExpandableCard> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      padding: null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s12, AppSpacing.s4, AppSpacing.s4, AppSpacing.s4),
              child: Row(
                children: [
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: AppMotion.base,
                    child: const Icon(Icons.keyboard_arrow_down_rounded,
                        size: 22, color: AppColors.muted),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: AppText.label.copyWith(
                        color: AppColors.title,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onRemove,
                    icon: const Icon(Icons.delete_outline_rounded,
                        size: 20, color: AppColors.muted),
                    tooltip: 'Remove',
                  ),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: widget.child,
            ),
          ],
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _AddButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: const Icon(Icons.add_rounded, size: 20),
      label: Text(label),
    );
  }
}

/// "+ Add" chip that turns into a small field; Enter adds the skill.
class _AddSkillChip extends StatefulWidget {
  final ValueChanged<String> onAdd;
  const _AddSkillChip({required this.onAdd});

  @override
  State<_AddSkillChip> createState() => _AddSkillChipState();
}

class _AddSkillChipState extends State<_AddSkillChip> {
  bool _editing = false;
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_editing) {
      return ActionChip(
        avatar: const Icon(Icons.add_rounded, size: 16, color: AppColors.brand700),
        label: Text('Add skill',
            style: AppText.label.copyWith(
              color: AppColors.brand700,
              fontWeight: FontWeight.w600,
            )),
        onPressed: () => setState(() => _editing = true),
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.borderStrong),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
      );
    }
    return SizedBox(
      width: 160,
      child: TextField(
        controller: _ctrl,
        autofocus: true,
        style: AppText.label.copyWith(color: AppColors.title),
        textInputAction: TextInputAction.done,
        decoration: const InputDecoration(
          hintText: 'Skill name',
          isDense: true,
          contentPadding: EdgeInsets.symmetric(
              horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
        ),
        onSubmitted: (val) {
          if (val.trim().isNotEmpty) {
            widget.onAdd(val.trim());
          }
          _ctrl.clear();
          setState(() => _editing = false);
        },
      ),
    );
  }
}

// ── Data Classes ───────────────────────────────────────────────────────────────

class _WorkExpEntry {
  final TextEditingController orgCtrl;
  final TextEditingController posCtrl;
  final TextEditingController startCtrl;
  final TextEditingController endCtrl;
  final TextEditingController descCtrl;
  final bool isCurrent;

  _WorkExpEntry({
    required this.orgCtrl,
    required this.posCtrl,
    required this.startCtrl,
    required this.endCtrl,
    required this.descCtrl,
    required this.isCurrent,
  });

  factory _WorkExpEntry.empty() => _WorkExpEntry(
        orgCtrl: TextEditingController(),
        posCtrl: TextEditingController(),
        startCtrl: TextEditingController(),
        endCtrl: TextEditingController(),
        descCtrl: TextEditingController(),
        isCurrent: false,
      );

  void dispose() {
    orgCtrl.dispose();
    posCtrl.dispose();
    startCtrl.dispose();
    endCtrl.dispose();
    descCtrl.dispose();
  }
}

class _SkillCategory {
  final TextEditingController categoryCtrl;
  final List<String> skills;

  _SkillCategory({required this.categoryCtrl, required this.skills});

  factory _SkillCategory.empty() => _SkillCategory(
        categoryCtrl: TextEditingController(),
        skills: [],
      );

  void dispose() => categoryCtrl.dispose();
}

class _EducationEntry {
  final TextEditingController institutionCtrl;
  final TextEditingController degreeCtrl;
  final TextEditingController fieldCtrl;
  final TextEditingController gradCtrl;

  _EducationEntry({
    required this.institutionCtrl,
    required this.degreeCtrl,
    required this.fieldCtrl,
    required this.gradCtrl,
  });

  factory _EducationEntry.empty() => _EducationEntry(
        institutionCtrl: TextEditingController(),
        degreeCtrl: TextEditingController(),
        fieldCtrl: TextEditingController(),
        gradCtrl: TextEditingController(),
      );

  void dispose() {
    institutionCtrl.dispose();
    degreeCtrl.dispose();
    fieldCtrl.dispose();
    gradCtrl.dispose();
  }
}
