import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/features/profile/model/certification_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/education_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/project_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/skill_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/work_experience_model.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/profile/provider/profile_provider.dart';
import 'package:nidusjob_mobile/src/widgets/floating_nav_bar.dart';

const _primary = Color(0xFF2CB977);
const _primaryDark = Color(0xFF184840);
const _background = Color(0xFFE8F7EE);

class ProfileView extends ConsumerWidget {
  const ProfileView({super.key});
  static const routePath = '/profile';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final user = ref.watch(authProvider).asData?.value;
    final experiences = ref.watch(workExperienceProvider);
    final educations = ref.watch(educationProvider);
    final skills = ref.watch(skillProvider);
    final projects = ref.watch(projectProvider);
    final certifications = ref.watch(certificationProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      extendBody: true,
      bottomNavigationBar: const SafeArea(child: FloatingNavBar(currentIndex: 2)),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'My Profile',
          style: TextStyle(color: Colors.black87, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(profileProvider);
          ref.invalidate(workExperienceProvider);
          ref.invalidate(educationProvider);
          ref.invalidate(skillProvider);
          ref.invalidate(projectProvider);
          ref.invalidate(certificationProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── User Info Card ──
              Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: profile.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, s) => const Text('Failed to load profile'),
                  data: (p) => Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: Colors.orange.shade100,
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: p?.profileImage != null
                              ? Image.network(p!.profileImage!, fit: BoxFit.cover)
                              : Center(
                                  child: Text(
                                    (user?.name.isNotEmpty == true)
                                        ? user!.name[0].toUpperCase()
                                        : 'U',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.deepOrange.shade700,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.name ?? '',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(Icons.mail_outline, size: 16, color: Colors.grey.shade500),
                                const SizedBox(width: 6),
                                Text(
                                  p?.email ?? '',
                                  style: TextStyle(fontSize: 14, color: Colors.blue.shade700),
                                ),
                              ],
                            ),
                            if (p?.professionalHeadline != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                p!.professionalHeadline!,
                                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ── About Section ──
              _AboutSection(
                summary: profile.asData?.value?.professionalSummary,
              ),

              const SizedBox(height: 8),

              // ── Work Experience Section ──
              _WorkExperienceSection(
                items: experiences.asData?.value ?? [],
                isLoading: experiences.isLoading,
              ),

              const SizedBox(height: 8),

              // ── Education Section ──
              _EducationSection(
                items: educations.asData?.value ?? [],
                isLoading: educations.isLoading,
              ),

              const SizedBox(height: 8),

              // ── Skills Section ──
              _SkillsSection(
                items: skills.asData?.value ?? [],
                isLoading: skills.isLoading,
              ),

              const SizedBox(height: 8),

              // ── Projects Section ──
              _ProjectsSection(
                items: projects.asData?.value ?? [],
                isLoading: projects.isLoading,
              ),

              const SizedBox(height: 8),

              // ── Certifications Section ──
              _CertificationsSection(
                items: certifications.asData?.value ?? [],
                isLoading: certifications.isLoading,
              ),

              const SizedBox(height: 120),
            ],
          ),
        ),
      ),
    );
  }
}

// ── About Section ─────────────────────────────────────────────────────────────

class _AboutSection extends ConsumerWidget {
  final String? summary;
  const _AboutSection({this.summary});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _ExpandableCard(
      title: 'About',
      count: summary != null && summary!.isNotEmpty ? 1 : 0,
      onAdd: () => _showAboutSheet(context, ref, existing: summary),
      children: summary != null && summary!.isNotEmpty
          ? [
              _ItemRow(
                icon: Icons.person_outline,
                content: Text(
                  summary!,
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade700, height: 1.5),
                ),
                onEdit: () => _showAboutSheet(context, ref, existing: summary),
                onDelete: () => ref.read(profileProvider.notifier).updateAbout(''),
              ),
            ]
          : [],
    );
  }

  void _showAboutSheet(BuildContext context, WidgetRef ref, {String? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AboutSheet(existing: existing, ref: ref),
    );
  }
}

class _AboutSheet extends StatefulWidget {
  final String? existing;
  final WidgetRef ref;
  const _AboutSheet({this.existing, required this.ref});

  @override
  State<_AboutSheet> createState() => _AboutSheetState();
}

class _AboutSheetState extends State<_AboutSheet> {
  late final TextEditingController _ctrl;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.existing ?? '');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    setState(() { _loading = true; _error = null; });
    final err = await widget.ref.read(profileProvider.notifier).updateAbout(text);
    if (!mounted) return;
    if (err != null) {
      setState(() { _loading = false; _error = err; });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _Sheet(
      title: 'About',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: TextField(
        controller: _ctrl,
        maxLines: 6,
        decoration: _inputDec('Professional summary'),
      ),
    );
  }
}

// ── Work Experience Section ───────────────────────────────────────────────────

class _WorkExperienceSection extends ConsumerWidget {
  final List<WorkExperienceModel> items;
  final bool isLoading;
  const _WorkExperienceSection({required this.items, required this.isLoading});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _ExpandableCard(
      title: 'Work Experience',
      count: items.length,
      isLoading: isLoading,
      onAdd: () => _showSheet(context, ref),
      children: items
          .map((e) => _ItemRow(
                icon: Icons.work_outline,
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.jobTitle,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
                    const SizedBox(height: 2),
                    Text(
                      '${e.companyName} • ${WorkExperienceModel.labelFor(e.employmentType)}',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _dateRange(e.startDate, e.endDate, e.isCurrent),
                      style: const TextStyle(
                          fontSize: 11, color: _primary, fontWeight: FontWeight.w600),
                    ),
                    if (e.description != null && e.description!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(e.description!,
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade700, height: 1.4)),
                    ],
                  ],
                ),
                onEdit: () => _showSheet(context, ref, existing: e),
                onDelete: () => ref.read(workExperienceProvider.notifier).delete(e.experienceId),
              ))
          .toList(),
    );
  }

  void _showSheet(BuildContext context, WidgetRef ref, {WorkExperienceModel? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _WorkExperienceSheet(existing: existing, ref: ref),
    );
  }
}

class _WorkExperienceSheet extends StatefulWidget {
  final WorkExperienceModel? existing;
  final WidgetRef ref;
  const _WorkExperienceSheet({this.existing, required this.ref});

  @override
  State<_WorkExperienceSheet> createState() => _WorkExperienceSheetState();
}

class _WorkExperienceSheetState extends State<_WorkExperienceSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _companyCtrl;
  late final quill.QuillController _descCtrl;
  String? _employmentType;
  bool _isCurrent = false;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _loading = false;
  bool _typeExpanded = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.jobTitle ?? '');
    _companyCtrl = TextEditingController(text: e?.companyName ?? '');
    _descCtrl = quill.QuillController.basic();
    if (e?.description != null && e!.description!.isNotEmpty) {
      _descCtrl.document = quill.Document()..insert(0, e.description!);
    }
    _employmentType = e?.employmentType;
    _isCurrent = e?.isCurrent ?? false;
    if (e?.startDate != null) _startDate = DateTime.tryParse(e!.startDate);
    if (e?.endDate != null) _endDate = DateTime.tryParse(e!.endDate!);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _companyCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1960),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (picked != null) {
      setState(() {
        if (isStart) { _startDate = picked; } else { _endDate = picked; }
      });
    }
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    final company = _companyCtrl.text.trim();
    if (title.isEmpty || company.isEmpty || _employmentType == null || _startDate == null) {
      setState(() => _error = 'Fill all required fields');
      return;
    }
    if (!_isCurrent && _endDate == null) {
      setState(() => _error = 'Enter end date or mark as current');
      return;
    }

    setState(() { _loading = true; _error = null; });
    final startStr = DateFormat('yyyy-MM-dd').format(_startDate!);
    final endStr = _isCurrent ? null : DateFormat('yyyy-MM-dd').format(_endDate!);
    final descText = _descCtrl.document.toPlainText().trim();
    final desc = descText.isEmpty ? null : descText;

    String? err;
    final existing = widget.existing;
    if (existing != null) {
      err = await widget.ref.read(workExperienceProvider.notifier).edit(
            id: existing.experienceId,
            jobTitle: title,
            companyName: company,
            employmentType: _employmentType!,
            isCurrent: _isCurrent,
            startDate: startStr,
            endDate: endStr,
            description: desc,
          );
    } else {
      err = await widget.ref.read(workExperienceProvider.notifier).create(
            jobTitle: title,
            companyName: company,
            employmentType: _employmentType!,
            isCurrent: _isCurrent,
            startDate: startStr,
            endDate: endStr,
            description: desc,
          );
    }

    if (!mounted) return;
    if (err != null) {
      setState(() { _loading = false; _error = err; });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _Sheet(
      title: widget.existing != null ? 'Edit Work Experience' : 'Add Work Experience',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: Column(
        children: [
          TextField(controller: _titleCtrl, decoration: _inputDec('Job Title *')),
          const SizedBox(height: 12),
          TextField(controller: _companyCtrl, decoration: _inputDec('Company Name *')),
          const SizedBox(height: 12),
          _DropdownField(
            label: 'Employment Type *',
            value: _employmentType != null
                ? WorkExperienceModel.labelFor(_employmentType!)
                : null,
            isExpanded: _typeExpanded,
            options: WorkExperienceModel.typeOptions.map((o) => o['label']!).toList(),
            onToggle: () => setState(() => _typeExpanded = !_typeExpanded),
            onSelect: (label) {
              final match = WorkExperienceModel.typeOptions
                  .firstWhere((o) => o['label'] == label, orElse: () => {'value': label});
              setState(() {
                _employmentType = match['value'];
                _typeExpanded = false;
              });
            },
          ),
          const SizedBox(height: 12),
          _DateField(
            label: 'Start Date *',
            date: _startDate,
            onTap: () => _pickDate(true),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Checkbox(
                value: _isCurrent,
                activeColor: _primary,
                onChanged: (v) => setState(() {
                  _isCurrent = v ?? false;
                  if (_isCurrent) _endDate = null;
                }),
              ),
              const Text('I currently work here', style: TextStyle(fontSize: 14)),
            ],
          ),
          if (!_isCurrent) ...[
            const SizedBox(height: 4),
            _DateField(
              label: 'End Date',
              date: _endDate,
              onTap: () => _pickDate(false),
            ),
            const SizedBox(height: 12),
          ],
          _QuillField(controller: _descCtrl, label: 'Description'),
        ],
      ),
    );
  }
}

// ── Education Section ─────────────────────────────────────────────────────────

class _EducationSection extends ConsumerWidget {
  final List<EducationModel> items;
  final bool isLoading;
  const _EducationSection({required this.items, required this.isLoading});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _ExpandableCard(
      title: 'Education',
      count: items.length,
      isLoading: isLoading,
      onAdd: () => _showSheet(context, ref),
      children: items
          .map((e) => _ItemRow(
                icon: Icons.school_outlined,
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${EducationModel.labelFor(e.degree)} in ${e.major}',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      e.institutionName +
                          (e.grade != null && e.grade!.isNotEmpty ? ' • Grade: ${e.grade}' : ''),
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _dateRange(e.startDate, e.endDate, e.isCurrent),
                      style: const TextStyle(
                          fontSize: 11, color: _primary, fontWeight: FontWeight.w600),
                    ),
                    if (e.description != null && e.description!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(e.description!,
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade700, height: 1.4)),
                    ],
                  ],
                ),
                onEdit: () => _showSheet(context, ref, existing: e),
                onDelete: () => ref.read(educationProvider.notifier).delete(e.educationId),
              ))
          .toList(),
    );
  }

  void _showSheet(BuildContext context, WidgetRef ref, {EducationModel? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EducationSheet(existing: existing, ref: ref),
    );
  }
}

class _EducationSheet extends StatefulWidget {
  final EducationModel? existing;
  final WidgetRef ref;
  const _EducationSheet({this.existing, required this.ref});

  @override
  State<_EducationSheet> createState() => _EducationSheetState();
}

class _EducationSheetState extends State<_EducationSheet> {
  late final TextEditingController _schoolCtrl;
  late final TextEditingController _gradeCtrl;
  late final quill.QuillController _descCtrl;
  String? _degree;
  bool _degreeExpanded = false;
  String? _selectedMajor;
  bool _majorExpanded = false;
  bool _isCurrent = false;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _schoolCtrl = TextEditingController(text: e?.institutionName ?? '');
    _gradeCtrl = TextEditingController(text: e?.grade ?? '');
    _descCtrl = quill.QuillController.basic();
    if (e?.description != null && e!.description!.isNotEmpty) {
      _descCtrl.document = quill.Document()..insert(0, e.description!);
    }
    _degree = e?.degree;
    _selectedMajor = e?.major;
    _isCurrent = e?.isCurrent ?? false;
    if (e?.startDate != null) _startDate = DateTime.tryParse(e!.startDate);
    if (e?.endDate != null) _endDate = DateTime.tryParse(e!.endDate!);
  }

  @override
  void dispose() {
    _schoolCtrl.dispose();
    _gradeCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1960),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (picked != null) {
      setState(() => isStart ? _startDate = picked : _endDate = picked);
    }
  }

  Future<void> _save() async {
    final school = _schoolCtrl.text.trim();
    if (school.isEmpty || _degree == null || _selectedMajor == null || _startDate == null) {
      setState(() => _error = 'Fill all required fields');
      return;
    }
    if (!_isCurrent && _endDate == null) {
      setState(() => _error = 'Enter end date or mark as current');
      return;
    }

    setState(() { _loading = true; _error = null; });
    final startStr = DateFormat('yyyy-MM-dd').format(_startDate!);
    final endStr = _isCurrent ? null : DateFormat('yyyy-MM-dd').format(_endDate!);
    final grade = _gradeCtrl.text.trim().isEmpty ? null : _gradeCtrl.text.trim();
    final descText = _descCtrl.document.toPlainText().trim();
    final desc = descText.isEmpty ? null : descText;

    String? err;
    final existing = widget.existing;
    if (existing != null) {
      err = await widget.ref.read(educationProvider.notifier).edit(
            id: existing.educationId,
            degree: _degree!,
            major: _selectedMajor!,
            institutionName: school,
            isCurrent: _isCurrent,
            startDate: startStr,
            endDate: endStr,
            grade: grade,
            description: desc,
          );
    } else {
      err = await widget.ref.read(educationProvider.notifier).create(
            degree: _degree!,
            major: _selectedMajor!,
            institutionName: school,
            isCurrent: _isCurrent,
            startDate: startStr,
            endDate: endStr,
            grade: grade,
            description: desc,
          );
    }

    if (!mounted) return;
    if (err != null) {
      setState(() { _loading = false; _error = err; });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _Sheet(
      title: widget.existing != null ? 'Edit Education' : 'Add Education',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: Column(
        children: [
          TextField(controller: _schoolCtrl, decoration: _inputDec('Institution Name *')),
          const SizedBox(height: 12),
          _DropdownField(
            label: 'Degree *',
            value: _degree != null ? EducationModel.labelFor(_degree!) : null,
            isExpanded: _degreeExpanded,
            options: EducationModel.degreeOptions.map((o) => o['label']!).toList(),
            onToggle: () => setState(() => _degreeExpanded = !_degreeExpanded),
            onSelect: (label) {
              final match = EducationModel.degreeOptions
                  .firstWhere((o) => o['label'] == label, orElse: () => {'value': label});
              setState(() {
                _degree = match['value'];
                _degreeExpanded = false;
                _selectedMajor = null;
                _majorExpanded = false;
              });
            },
          ),
          const SizedBox(height: 12),
          IgnorePointer(
            ignoring: _degree == null,
            child: Opacity(
              opacity: _degree == null ? 0.45 : 1.0,
              child: _DropdownField(
                label: 'Major *',
                value: _selectedMajor,
                isExpanded: _majorExpanded,
                options: _degree != null
                    ? EducationModel.majorsForDegree(_degree!)
                    : [],
                onToggle: () => setState(() => _majorExpanded = !_majorExpanded),
                onSelect: (v) =>
                    setState(() { _selectedMajor = v; _majorExpanded = false; }),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(controller: _gradeCtrl, decoration: _inputDec('Grade (optional)')),
          const SizedBox(height: 12),
          _DateField(label: 'Start Date *', date: _startDate, onTap: () => _pickDate(true)),
          const SizedBox(height: 12),
          Row(
            children: [
              Checkbox(
                value: _isCurrent,
                activeColor: _primary,
                onChanged: (v) => setState(() {
                  _isCurrent = v ?? false;
                  if (_isCurrent) _endDate = null;
                }),
              ),
              const Text('Currently studying here', style: TextStyle(fontSize: 14)),
            ],
          ),
          if (!_isCurrent) ...[
            const SizedBox(height: 4),
            _DateField(label: 'End Date', date: _endDate, onTap: () => _pickDate(false)),
            const SizedBox(height: 12),
          ],
          _QuillField(controller: _descCtrl, label: 'Description'),
        ],
      ),
    );
  }
}

// ── Shared Widgets ────────────────────────────────────────────────────────────

class _ExpandableCard extends StatefulWidget {
  final String title;
  final int count;
  final bool isLoading;
  final VoidCallback onAdd;
  final List<Widget> children;

  const _ExpandableCard({
    required this.title,
    required this.count,
    this.isLoading = false,
    required this.onAdd,
    required this.children,
  });

  @override
  State<_ExpandableCard> createState() => _ExpandableCardState();
}

class _ExpandableCardState extends State<_ExpandableCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final hasItems = widget.count > 0;
    final hideAdd = widget.title == 'About' && hasItems;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: hasItems ? _primary : Colors.grey.shade300,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        if (hasItems && widget.title != 'About') ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: _primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${widget.count}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Icon(
                      _expanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: Colors.grey.shade400,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_expanded) ...[
            Divider(color: Colors.grey.shade100, height: 1, thickness: 1),
            if (widget.isLoading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              )
            else ...[
              ...widget.children,
              if (!hideAdd)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: GestureDetector(
                    onTap: widget.onAdd,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _primary.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: _primary.withValues(alpha: 0.2)),
                      ),
                      child: Center(
                        child: Text(
                          widget.title == 'About' ? '+ Add Bio' : '+ Add ${widget.title}',
                          style: const TextStyle(
                            color: _primaryDark,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  final IconData icon;
  final Widget content;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ItemRow({
    required this.icon,
    required this.content,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade100, width: 1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: _primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: content),
          Row(
            children: [
              GestureDetector(
                onTap: onEdit,
                child: Icon(Icons.edit_outlined, size: 18, color: Colors.grey.shade400),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: onDelete,
                child: Icon(Icons.delete_outline, size: 18, color: Colors.red.shade300),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Sheet extends StatelessWidget {
  final String title;
  final bool loading;
  final String? error;
  final VoidCallback onSave;
  final Widget child;

  const _Sheet({
    required this.title,
    required this.loading,
    this.error,
    required this.onSave,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: child,
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, size: 16, color: Colors.red),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        error!,
                        style: const TextStyle(color: Colors.red, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: loading ? null : onSave,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Save', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DropdownField extends StatelessWidget {
  final String label;
  final String? value;
  final bool isExpanded;
  final List<String> options;
  final VoidCallback onToggle;
  final void Function(String) onSelect;

  const _DropdownField({
    required this.label,
    required this.value,
    required this.isExpanded,
    required this.options,
    required this.onToggle,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade600)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Column(
            children: [
              GestureDetector(
                onTap: onToggle,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        value ?? 'Select $label',
                        style: TextStyle(
                          color: value == null ? Colors.grey.shade400 : Colors.black87,
                          fontSize: 14,
                        ),
                      ),
                      AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(Icons.keyboard_arrow_down, color: Colors.grey.shade400),
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                child: isExpanded
                    ? Container(
                        decoration:
                            BoxDecoration(border: Border(top: BorderSide(color: Colors.grey.shade100))),
                        child: Column(
                          children: options.map((opt) {
                            final isSelected = opt == value;
                            return InkWell(
                              onTap: () => onSelect(opt),
                              child: Container(
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                color: isSelected
                                    ? _primary.withValues(alpha: 0.05)
                                    : Colors.transparent,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(opt,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.normal,
                                          color: isSelected ? _primaryDark : Colors.black87,
                                        )),
                                    if (isSelected)
                                      const Icon(Icons.check, size: 16, color: _primaryDark),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final DateTime? date;
  final VoidCallback onTap;

  const _DateField({required this.label, this.date, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasDate = date != null;
    return GestureDetector(
      onTap: onTap,
      child: InputDecorator(
        isEmpty: !hasDate,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
          floatingLabelStyle: const TextStyle(color: _primary, fontSize: 13),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          suffixIcon: Icon(
            Icons.calendar_today_outlined,
            size: 18,
            color: Colors.grey.shade400,
          ),
        ),
        child: hasDate
            ? Text(
                DateFormat('MMM yyyy').format(date!),
                style: const TextStyle(fontSize: 14, color: Colors.black87),
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}

InputDecoration _inputDec(String label) => InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
      floatingLabelStyle: const TextStyle(color: _primary, fontSize: 13),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _primary, width: 1.5),
      ),
    );

// ── Skills Section ────────────────────────────────────────────────────────────

class _SkillsSection extends ConsumerWidget {
  final List<SkillModel> items;
  final bool isLoading;
  const _SkillsSection({required this.items, required this.isLoading});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _ExpandableCard(
      title: 'Skills',
      count: items.length,
      isLoading: isLoading,
      onAdd: () => _showSheet(context, ref),
      children: items
          .map((e) => _ItemRow(
                icon: Icons.code_outlined,
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.skillName,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
                    if (e.proficiencyLevel != null || e.skillsCategory != null)
                      Text(
                        [
                          if (e.proficiencyLevel != null) _capitalize(e.proficiencyLevel!),
                          SkillModel.categoryLabelFromValue(e.skillsCategory),
                        ].whereType<String>().join(' • '),
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    if (e.yearsOfExperience != null)
                      Text(
                        '${e.yearsOfExperience} yr${e.yearsOfExperience! > 1 ? 's' : ''} experience',
                        style: const TextStyle(
                            fontSize: 11, color: _primary, fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
                onEdit: () => _showSheet(context, ref, existing: e),
                onDelete: () => ref.read(skillProvider.notifier).delete(e.skillId),
              ))
          .toList(),
    );
  }

  void _showSheet(BuildContext context, WidgetRef ref, {SkillModel? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SkillSheet(existing: existing, ref: ref),
    );
  }
}

class _SkillSheet extends StatefulWidget {
  final SkillModel? existing;
  final WidgetRef ref;
  const _SkillSheet({this.existing, required this.ref});

  @override
  State<_SkillSheet> createState() => _SkillSheetState();
}

class _SkillSheetState extends State<_SkillSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _yearsCtrl;
  String? _proficiency;
  bool _proficiencyExpanded = false;
  String? _selectedCategoryLabel;
  bool _categoryExpanded = false;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.skillName ?? '');
    _yearsCtrl = TextEditingController(
        text: e?.yearsOfExperience != null ? '${e!.yearsOfExperience}' : '');
    _proficiency =
        e?.proficiencyLevel != null ? _capitalize(e!.proficiencyLevel!) : null;
    _selectedCategoryLabel = SkillModel.categoryLabelFromValue(e?.skillsCategory);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _yearsCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Skill name is required');
      return;
    }
    final years = int.tryParse(_yearsCtrl.text.trim());
    setState(() { _loading = true; _error = null; });

    String? err;
    final existing = widget.existing;
    if (existing != null) {
      err = await widget.ref.read(skillProvider.notifier).edit(
            id: existing.skillId,
            skillName: name,
            proficiencyLevel: _proficiency?.toLowerCase(),
            yearsOfExperience: years,
            skillsCategory: SkillModel.categoryValueFromLabel(_selectedCategoryLabel),
          );
    } else {
      err = await widget.ref.read(skillProvider.notifier).create(
            skillName: name,
            proficiencyLevel: _proficiency?.toLowerCase(),
            yearsOfExperience: years,
            skillsCategory: SkillModel.categoryValueFromLabel(_selectedCategoryLabel),
          );
    }

    if (!mounted) return;
    if (err != null) {
      setState(() { _loading = false; _error = err; });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _Sheet(
      title: widget.existing != null ? 'Edit Skill' : 'Add Skill',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: Column(
        children: [
          TextField(controller: _nameCtrl, decoration: _inputDec('Skill Name *')),
          const SizedBox(height: 12),
          _DropdownField(
            label: 'Proficiency Level',
            value: _proficiency,
            isExpanded: _proficiencyExpanded,
            options: SkillModel.proficiencyOptions,
            onToggle: () => setState(() => _proficiencyExpanded = !_proficiencyExpanded),
            onSelect: (v) => setState(() { _proficiency = v; _proficiencyExpanded = false; }),
          ),
          const SizedBox(height: 12),
          _DropdownField(
            label: 'Skill Category',
            value: _selectedCategoryLabel,
            isExpanded: _categoryExpanded,
            options: SkillModel.categoryLabels,
            onToggle: () => setState(() => _categoryExpanded = !_categoryExpanded),
            onSelect: (v) => setState(() { _selectedCategoryLabel = v; _categoryExpanded = false; }),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _yearsCtrl,
            keyboardType: TextInputType.number,
            decoration: _inputDec('Years of Experience'),
          ),
        ],
      ),
    );
  }
}

// ── Projects Section ──────────────────────────────────────────────────────────

class _ProjectsSection extends ConsumerWidget {
  final List<ProjectModel> items;
  final bool isLoading;
  const _ProjectsSection({required this.items, required this.isLoading});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _ExpandableCard(
      title: 'Projects',
      count: items.length,
      isLoading: isLoading,
      onAdd: () => _showSheet(context, ref),
      children: items
          .map((e) => _ItemRow(
                icon: Icons.rocket_launch_outlined,
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.projectName,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
                    const SizedBox(height: 2),
                    Text(
                      _dateRange(e.startDate, e.endDate, e.isOngoing),
                      style: const TextStyle(
                          fontSize: 11, color: _primary, fontWeight: FontWeight.w600),
                    ),
                    if (e.technologiesUsed.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(e.technologiesUsed.join(', '),
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                              fontStyle: FontStyle.italic)),
                    ],
                    const SizedBox(height: 4),
                    Text(e.projectDescription,
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade700, height: 1.4)),
                  ],
                ),
                onEdit: () => _showSheet(context, ref, existing: e),
                onDelete: () => ref.read(projectProvider.notifier).delete(e.projectId),
              ))
          .toList(),
    );
  }

  void _showSheet(BuildContext context, WidgetRef ref, {ProjectModel? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProjectSheet(existing: existing, ref: ref),
    );
  }
}

class _ProjectSheet extends StatefulWidget {
  final ProjectModel? existing;
  final WidgetRef ref;
  const _ProjectSheet({this.existing, required this.ref});

  @override
  State<_ProjectSheet> createState() => _ProjectSheetState();
}

class _ProjectSheetState extends State<_ProjectSheet> {
  late final TextEditingController _nameCtrl;
  late final quill.QuillController _descCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _githubCtrl;
  late final TextEditingController _techInputCtrl;
  List<String> _tags = [];
  bool _isOngoing = false;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.projectName ?? '');
    _descCtrl = quill.QuillController.basic();
    if (e?.projectDescription != null && e!.projectDescription.isNotEmpty) {
      _descCtrl.document = quill.Document()..insert(0, e.projectDescription);
    }
    _urlCtrl = TextEditingController(text: e?.projectUrl ?? '');
    _githubCtrl = TextEditingController(text: e?.githubUrl ?? '');
    _techInputCtrl = TextEditingController();
    _tags = List.from(e?.technologiesUsed ?? []);
    _isOngoing = e?.isOngoing ?? false;
    if (e?.startDate != null) _startDate = DateTime.tryParse(e!.startDate);
    if (e?.endDate != null) _endDate = DateTime.tryParse(e!.endDate!);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _urlCtrl.dispose();
    _githubCtrl.dispose();
    _techInputCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1990),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );
    if (picked != null) {
      setState(() { if (isStart) { _startDate = picked; } else { _endDate = picked; } });
    }
  }

  void _addTag(String value) {
    final tag = value.trim();
    if (tag.isNotEmpty && !_tags.contains(tag)) {
      setState(() { _tags.add(tag); _techInputCtrl.clear(); });
    }
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final desc = _descCtrl.document.toPlainText().trim();
    if (name.isEmpty || desc.isEmpty) {
      setState(() => _error = 'Name and description are required');
      return;
    }
    if (_tags.isEmpty) {
      setState(() => _error = 'Add at least one technology');
      return;
    }
    if (_startDate == null) {
      setState(() => _error = 'Start date is required');
      return;
    }
    if (!_isOngoing && _endDate == null) {
      setState(() => _error = 'Enter end date or mark as ongoing');
      return;
    }

    setState(() { _loading = true; _error = null; });
    final startStr = DateFormat('yyyy-MM-dd').format(_startDate!);
    final endStr = _isOngoing ? null : DateFormat('yyyy-MM-dd').format(_endDate!);

    String? err;
    final existing = widget.existing;
    if (existing != null) {
      err = await widget.ref.read(projectProvider.notifier).edit(
            id: existing.projectId,
            projectName: name,
            projectDescription: desc,
            technologiesUsed: _tags,
            isOngoing: _isOngoing,
            startDate: startStr,
            endDate: endStr,
            projectUrl: _urlCtrl.text.trim().isEmpty ? null : _urlCtrl.text.trim(),
            githubUrl: _githubCtrl.text.trim().isEmpty ? null : _githubCtrl.text.trim(),
          );
    } else {
      err = await widget.ref.read(projectProvider.notifier).create(
            projectName: name,
            projectDescription: desc,
            technologiesUsed: _tags,
            isOngoing: _isOngoing,
            startDate: startStr,
            endDate: endStr,
            projectUrl: _urlCtrl.text.trim().isEmpty ? null : _urlCtrl.text.trim(),
            githubUrl: _githubCtrl.text.trim().isEmpty ? null : _githubCtrl.text.trim(),
          );
    }

    if (!mounted) return;
    if (err != null) {
      setState(() { _loading = false; _error = err; });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _Sheet(
      title: widget.existing != null ? 'Edit Project' : 'Add Project',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(controller: _nameCtrl, decoration: _inputDec('Project Name *')),
          const SizedBox(height: 12),
          _QuillField(controller: _descCtrl, label: 'Description *'),
          const SizedBox(height: 12),
          // Tech tag input
          Text('Technologies Used *',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade600)),
          const SizedBox(height: 6),
          if (_tags.isNotEmpty) ...[
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: _tags
                  .map((t) => Chip(
                        label: Text(t, style: const TextStyle(fontSize: 12)),
                        deleteIcon: const Icon(Icons.close, size: 14),
                        onDeleted: () => setState(() => _tags.remove(t)),
                        backgroundColor: _primary.withValues(alpha: 0.1),
                        side: BorderSide(color: _primary.withValues(alpha: 0.3)),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 6),
          ],
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _techInputCtrl,
                  decoration: _inputDec('Add technology, press Enter'),
                  onSubmitted: _addTag,
                  textInputAction: TextInputAction.done,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _addTag(_techInputCtrl.text),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _DateField(label: 'Start Date *', date: _startDate, onTap: () => _pickDate(true)),
          const SizedBox(height: 12),
          Row(
            children: [
              Checkbox(
                value: _isOngoing,
                activeColor: _primary,
                onChanged: (v) => setState(() { _isOngoing = v ?? false; if (_isOngoing) _endDate = null; }),
              ),
              const Text('Ongoing project', style: TextStyle(fontSize: 14)),
            ],
          ),
          if (!_isOngoing) ...[
            const SizedBox(height: 4),
            _DateField(label: 'End Date', date: _endDate, onTap: () => _pickDate(false)),
            const SizedBox(height: 12),
          ],
          TextField(controller: _urlCtrl, decoration: _inputDec('Project URL (optional)')),
          const SizedBox(height: 12),
          TextField(controller: _githubCtrl, decoration: _inputDec('GitHub URL (optional)')),
        ],
      ),
    );
  }
}

// ── Certifications Section ────────────────────────────────────────────────────

class _CertificationsSection extends ConsumerWidget {
  final List<CertificationModel> items;
  final bool isLoading;
  const _CertificationsSection({required this.items, required this.isLoading});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _ExpandableCard(
      title: 'Certifications',
      count: items.length,
      isLoading: isLoading,
      onAdd: () => _showSheet(context, ref),
      children: items
          .map((e) => _ItemRow(
                icon: Icons.verified_outlined,
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.certificationName,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
                    const SizedBox(height: 2),
                    Text(e.issuingOrganization,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                    const SizedBox(height: 2),
                    Text(
                      e.doesNotExpire
                          ? 'Issued ${_fmtDate(e.issueDate)} • No expiration'
                          : 'Issued ${_fmtDate(e.issueDate)}${e.expirationDate != null ? ' • Expires ${_fmtDate(e.expirationDate!)}' : ''}',
                      style: const TextStyle(
                          fontSize: 11, color: _primary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                onEdit: () => _showSheet(context, ref, existing: e),
                onDelete: () =>
                    ref.read(certificationProvider.notifier).delete(e.certificationId),
              ))
          .toList(),
    );
  }

  void _showSheet(BuildContext context, WidgetRef ref, {CertificationModel? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CertificationSheet(existing: existing, ref: ref),
    );
  }

  String _fmtDate(String d) {
    final dt = DateTime.tryParse(d);
    return dt != null ? DateFormat('MMM yyyy').format(dt) : d;
  }
}

class _CertificationSheet extends StatefulWidget {
  final CertificationModel? existing;
  final WidgetRef ref;
  const _CertificationSheet({this.existing, required this.ref});

  @override
  State<_CertificationSheet> createState() => _CertificationSheetState();
}

class _CertificationSheetState extends State<_CertificationSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _orgCtrl;
  late final TextEditingController _credIdCtrl;
  late final TextEditingController _credUrlCtrl;
  bool _doesNotExpire = false;
  DateTime? _issueDate;
  DateTime? _expirationDate;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.certificationName ?? '');
    _orgCtrl = TextEditingController(text: e?.issuingOrganization ?? '');
    _credIdCtrl = TextEditingController(text: e?.credentialId ?? '');
    _credUrlCtrl = TextEditingController(text: e?.credentialUrl ?? '');
    _doesNotExpire = e?.doesNotExpire ?? false;
    if (e?.issueDate != null) _issueDate = DateTime.tryParse(e!.issueDate);
    if (e?.expirationDate != null) _expirationDate = DateTime.tryParse(e!.expirationDate!);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _orgCtrl.dispose();
    _credIdCtrl.dispose();
    _credUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isIssue) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1980),
      lastDate: DateTime.now().add(const Duration(days: 365 * 20)),
    );
    if (picked != null) {
      setState(() { if (isIssue) { _issueDate = picked; } else { _expirationDate = picked; } });
    }
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final org = _orgCtrl.text.trim();
    if (name.isEmpty || org.isEmpty) {
      setState(() => _error = 'Name and organization are required');
      return;
    }
    if (_issueDate == null) {
      setState(() => _error = 'Issue date is required');
      return;
    }
    if (!_doesNotExpire && _expirationDate == null) {
      setState(() => _error = 'Enter expiration date or check "Does not expire"');
      return;
    }

    setState(() { _loading = true; _error = null; });
    final issueStr = DateFormat('yyyy-MM-dd').format(_issueDate!);
    final expStr = _doesNotExpire ? null : DateFormat('yyyy-MM-dd').format(_expirationDate!);

    String? err;
    final existing = widget.existing;
    if (existing != null) {
      err = await widget.ref.read(certificationProvider.notifier).edit(
            id: existing.certificationId,
            certificationName: name,
            issuingOrganization: org,
            issueDate: issueStr,
            doesNotExpire: _doesNotExpire,
            expirationDate: expStr,
            credentialId: _credIdCtrl.text.trim().isEmpty ? null : _credIdCtrl.text.trim(),
            credentialUrl: _credUrlCtrl.text.trim().isEmpty ? null : _credUrlCtrl.text.trim(),
          );
    } else {
      err = await widget.ref.read(certificationProvider.notifier).create(
            certificationName: name,
            issuingOrganization: org,
            issueDate: issueStr,
            doesNotExpire: _doesNotExpire,
            expirationDate: expStr,
            credentialId: _credIdCtrl.text.trim().isEmpty ? null : _credIdCtrl.text.trim(),
            credentialUrl: _credUrlCtrl.text.trim().isEmpty ? null : _credUrlCtrl.text.trim(),
          );
    }

    if (!mounted) return;
    if (err != null) {
      setState(() { _loading = false; _error = err; });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _Sheet(
      title: widget.existing != null ? 'Edit Certification' : 'Add Certification',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: Column(
        children: [
          TextField(controller: _nameCtrl, decoration: _inputDec('Certification Name *')),
          const SizedBox(height: 12),
          TextField(controller: _orgCtrl, decoration: _inputDec('Issuing Organization *')),
          const SizedBox(height: 12),
          _DateField(label: 'Issue Date *', date: _issueDate, onTap: () => _pickDate(true)),
          const SizedBox(height: 12),
          Row(
            children: [
              Checkbox(
                value: _doesNotExpire,
                activeColor: _primary,
                onChanged: (v) => setState(() { _doesNotExpire = v ?? false; if (_doesNotExpire) _expirationDate = null; }),
              ),
              const Text('Does not expire', style: TextStyle(fontSize: 14)),
            ],
          ),
          if (!_doesNotExpire) ...[
            const SizedBox(height: 4),
            _DateField(label: 'Expiration Date', date: _expirationDate, onTap: () => _pickDate(false)),
            const SizedBox(height: 12),
          ],
          TextField(controller: _credIdCtrl, decoration: _inputDec('Credential ID (optional)')),
          const SizedBox(height: 12),
          TextField(controller: _credUrlCtrl, decoration: _inputDec('Credential URL (optional)')),
        ],
      ),
    );
  }
}

class _QuillField extends StatelessWidget {
  final quill.QuillController controller;
  final String label;

  const _QuillField({required this.controller, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600)),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            color: Colors.white,
          ),
          child: quill.QuillSimpleToolbar(
            controller: controller,
            config: const quill.QuillSimpleToolbarConfig(
              showFontFamily: false,
              showFontSize: false,
              showColorButton: false,
              showBackgroundColorButton: false,
              showClearFormat: false,
              showStrikeThrough: false,
              showInlineCode: false,
              showCodeBlock: false,
              showSearchButton: false,
              showSubscript: false,
              showSuperscript: false,
              showListCheck: false,
            ),
          ),
        ),
        Container(
          height: 120,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius:
                const BorderRadius.vertical(bottom: Radius.circular(8)),
            color: Colors.white,
          ),
          child: quill.QuillEditor.basic(
            controller: controller,
            config: const quill.QuillEditorConfig(padding: EdgeInsets.zero),
          ),
        ),
      ],
    );
  }
}

String _capitalize(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

String _dateRange(String start, String? end, bool isCurrent) {
  String fmt(String d) {
    final dt = DateTime.tryParse(d);
    return dt != null ? DateFormat('MMM yyyy').format(dt) : d;
  }

  return '${fmt(start)} – ${isCurrent ? 'Present' : (end != null ? fmt(end) : '')}';
}
