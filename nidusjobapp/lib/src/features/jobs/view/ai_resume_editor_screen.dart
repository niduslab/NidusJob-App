import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/features/jobs/repository/job_repository.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/pdf_viewer_screen.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

typedef _EditorResult = ({Map<String, dynamic> data, Uint8List bytes});

class AiResumeEditorScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> initialData;
  final Uint8List? initialBytes;
  final String jobId;
  final String jobTitle;

  const AiResumeEditorScreen({
    super.key,
    required this.initialData,
    required this.initialBytes,
    required this.jobId,
    required this.jobTitle,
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
    final result = await repo.renderResumePdf(updatedData);
    if (!mounted) return;
    result.fold(
      (failure) {
        setState(() => _isRegenerating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failure.message),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        );
      },
      (bytes) => setState(() {
        _data = updatedData;
        _pdfBytes = bytes;
        _isRegenerating = false;
        _tabController.animateTo(1);
      }),
    );
  }

  void _useThisResume() {
    final updatedData = _buildUpdatedData();
    if (_pdfBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
              'Generate the PDF first using "Regenerate PDF"'),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }
    Navigator.pop<_EditorResult>(
        context, (data: updatedData, bytes: _pdfBytes!));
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
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, size: 22),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Edit AI Resume',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            Text(
              widget.jobTitle,
              style: TextStyle(fontSize: 11, color: AppColors.grey500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        actions: [
          if (_isRegenerating)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.primary),
              ),
            )
          else
            TextButton.icon(
              onPressed: _regeneratePdf,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Regenerate PDF'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                textStyle: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.grey500,
          indicatorColor: AppColors.primary,
          indicatorWeight: 2.5,
          labelStyle: const TextStyle(
              fontSize: 13, fontWeight: FontWeight.w600),
          tabs: const [
            Tab(text: 'Edit'),
            Tab(text: 'Preview'),
          ],
        ),
      ),
      body: TabBarView(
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
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _isRegenerating ? null : _useThisResume,
              icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
              label: const Text('Use This Resume'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryDark,
                disabledBackgroundColor: const Color(0xFFE0E5EE),
                padding: const EdgeInsets.symmetric(vertical: 14),
                textStyle: const TextStyle(
                    fontSize: 15, fontWeight: FontWeight.w600),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(40)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Edit Tab ───────────────────────────────────────────────────────────────────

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
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(title: 'Personal Information'),
          const SizedBox(height: 12),
          _Field(label: 'Full Name', ctrl: nameCtrl),
          _Field(label: 'Email', ctrl: emailCtrl,
              keyboardType: TextInputType.emailAddress),
          _Field(label: 'Phone', ctrl: phoneCtrl,
              keyboardType: TextInputType.phone),
          Row(children: [
            Expanded(child: _Field(label: 'City', ctrl: cityCtrl)),
            const SizedBox(width: 12),
            Expanded(child: _Field(label: 'Country', ctrl: countryCtrl)),
          ]),
          _Field(label: 'LinkedIn URL', ctrl: linkedinCtrl,
              keyboardType: TextInputType.url),
          _Field(label: 'GitHub URL', ctrl: githubCtrl,
              keyboardType: TextInputType.url),
          const SizedBox(height: 20),
          _SectionHeader(title: 'Professional Summary'),
          const SizedBox(height: 12),
          _MultilineField(
            label: 'Summary',
            ctrl: summaryCtrl,
            minLines: 4,
            maxLines: 8,
          ),
          const SizedBox(height: 20),
          _SectionHeader(title: 'Work Experience'),
          const SizedBox(height: 12),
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
                  Row(children: [
                    Expanded(
                        child: _Field(
                            label: 'Start Date (YYYY-MM)',
                            ctrl: e.startCtrl)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: e.isCurrent
                          ? _Field(
                              label: 'End Date',
                              ctrl: TextEditingController(text: 'Present'),
                              enabled: false)
                          : _Field(
                              label: 'End Date (YYYY-MM)',
                              ctrl: e.endCtrl),
                    ),
                  ]),
                  Row(
                    children: [
                      Checkbox(
                        value: e.isCurrent,
                        onChanged: (v) => onToggleCurrent(i, v ?? false),
                        activeColor: AppColors.primary,
                        materialTapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                      ),
                      Text('Currently working here',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.grey600)),
                    ],
                  ),
                  _MultilineField(
                      label: 'Description',
                      ctrl: e.descCtrl,
                      minLines: 3,
                      maxLines: 6),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          _AddButton(label: 'Add Experience', onTap: onAddWorkExp),
          const SizedBox(height: 20),
          _SectionHeader(title: 'Skills'),
          const SizedBox(height: 12),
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
                  _Field(label: 'Category Name', ctrl: cat.categoryCtrl),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ...List.generate(cat.skills.length, (j) {
                        return Chip(
                          label: Text(cat.skills[j],
                              style: const TextStyle(fontSize: 12)),
                          deleteIcon: const Icon(Icons.close, size: 14),
                          onDeleted: () => onRemoveSkill(i, j),
                          backgroundColor:
                              AppColors.primary.withValues(alpha: 0.08),
                          side: BorderSide(
                              color: AppColors.primary.withValues(alpha: 0.2)),
                          labelStyle: TextStyle(color: AppColors.primary),
                          deleteIconColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        );
                      }),
                      _AddSkillChip(
                          onAdd: (skill) => onAddSkill(i, skill)),
                    ],
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          _AddButton(label: 'Add Skill Category', onTap: onAddSkillCategory),
          const SizedBox(height: 20),
          _SectionHeader(title: 'Education'),
          const SizedBox(height: 12),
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
                  _Field(label: 'Field of Study', ctrl: e.fieldCtrl),
                  _Field(
                      label: 'Graduation Date (YYYY-MM)',
                      ctrl: e.gradCtrl),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          _AddButton(label: 'Add Education', onTap: onAddEducation),
        ],
      ),
    );
  }
}

// ── Preview Tab ────────────────────────────────────────────────────────────────

class _PreviewTab extends StatelessWidget {
  final Uint8List? pdfBytes;
  const _PreviewTab({required this.pdfBytes});

  @override
  Widget build(BuildContext context) {
    if (pdfBytes == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.picture_as_pdf_outlined,
                size: 48, color: AppColors.grey400),
            const SizedBox(height: 16),
            Text(
              'No preview yet',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark),
            ),
            const SizedBox(height: 6),
            Text(
              'Tap "Regenerate PDF" to preview your edits',
              style: TextStyle(fontSize: 13, color: AppColors.grey500),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }
    return PdfViewerScreen.inline(bytes: pdfBytes!);
  }
}

// ── Form Helpers ───────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 18,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController ctrl;
  final TextInputType? keyboardType;
  final bool enabled;

  const _Field({
    required this.label,
    required this.ctrl,
    this.keyboardType,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: ctrl,
        enabled: enabled,
        keyboardType: keyboardType,
        style: const TextStyle(fontSize: 13, color: AppColors.textDark),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(fontSize: 12, color: AppColors.grey500),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE8EDF5)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE8EDF5)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE8EDF5)),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          isDense: true,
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

  const _MultilineField({
    required this.label,
    required this.ctrl,
    required this.minLines,
    required this.maxLines,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: ctrl,
        minLines: minLines,
        maxLines: maxLines,
        style: const TextStyle(
            fontSize: 13, color: AppColors.textDark, height: 1.5),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(fontSize: 12, color: AppColors.grey500),
          alignLabelWithHint: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE8EDF5)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFE8EDF5)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
          contentPadding: const EdgeInsets.all(12),
        ),
      ),
    );
  }
}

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
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8EDF5)),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: AppColors.grey500,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onRemove,
                    icon: const Icon(Icons.delete_outline_rounded,
                        size: 18, color: Colors.red),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    tooltip: 'Remove',
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: widget.child,
            ),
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
      icon: const Icon(Icons.add_rounded, size: 16),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.4)),
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        textStyle:
            const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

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
        label: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add, size: 14, color: AppColors.primary),
            SizedBox(width: 4),
            Text('Add', style: TextStyle(fontSize: 12, color: AppColors.primary)),
          ],
        ),
        onPressed: () => setState(() => _editing = true),
        backgroundColor: Colors.transparent,
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3),
            style: BorderStyle.solid),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      );
    }
    return SizedBox(
      width: 120,
      child: TextField(
        controller: _ctrl,
        autofocus: true,
        style: const TextStyle(fontSize: 12),
        decoration: InputDecoration(
          hintText: 'Skill…',
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide:
                BorderSide(color: AppColors.primary.withValues(alpha: 0.4)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide:
                const BorderSide(color: AppColors.primary, width: 1.5),
          ),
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
