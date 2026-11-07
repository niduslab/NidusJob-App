import 'dart:io';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:nidusjob_mobile/src/features/profile/model/certification_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/education_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/project_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/skill_model.dart';
import 'package:nidusjob_mobile/src/features/profile/model/work_experience_model.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/features/auth/model/user_model.dart';
import 'package:nidusjob_mobile/src/features/auth/provider/auth_provider.dart';
import 'package:nidusjob_mobile/src/features/profile/model/profile_model.dart';
import 'package:nidusjob_mobile/src/features/profile/provider/field_rules_provider.dart';
import 'package:nidusjob_mobile/src/features/profile/provider/profile_provider.dart';
import 'package:nidusjob_mobile/src/features/applications/provider/applications_provider.dart';
import 'package:nidusjob_mobile/src/features/applications/view/applied_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/cv_scan/model/parsed_cv.dart';
import 'package:nidusjob_mobile/src/features/cv_scan/view/cv_scan_flow.dart';
import 'package:nidusjob_mobile/src/features/resume/provider/resume_provider.dart';
import 'package:nidusjob_mobile/src/features/resume/view/resume_view.dart';
import 'package:nidusjob_mobile/src/features/saved_jobs/provider/saved_jobs_provider.dart';
import 'package:nidusjob_mobile/src/features/saved_jobs/view/saved_jobs_view.dart';
import 'package:nidusjob_mobile/src/features/companies/provider/following_companies_provider.dart';
import 'package:nidusjob_mobile/src/features/companies/view/following_companies_view.dart';
import 'package:nidusjob_mobile/src/features/companies/view/saved_companies_view.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text_styles.dart';
import 'package:nidusjob_mobile/src/utils/cv_text_check.dart';
import 'package:nidusjob_mobile/src/utils/quill_html.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/utils/validators.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/widgets/verified_badge.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';

const _primary = Color(0xFF2CB977);
const _primaryDark = Color(0xFF184840);
const _primaryDarkest = Color(0xFF112823);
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
    final resumes = ref.watch(resumeProvider);
    final savedJobsState = ref.watch(savedJobsProvider);
    final applicationsState = ref.watch(applicationsProvider);
    final followingState = ref.watch(followingCompaniesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      extendBody: true,
      appBar: const AppHeader(title: 'My Profile', showBackButton: false),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(profileProvider);
          ref.invalidate(workExperienceProvider);
          ref.invalidate(educationProvider);
          ref.invalidate(skillProvider);
          ref.invalidate(projectProvider);
          ref.invalidate(certificationProvider);
          ref.invalidate(resumeProvider);
          ref.invalidate(savedJobsProvider);
          ref.invalidate(applicationsProvider);
          ref.invalidate(followingCompaniesProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── User Info Card ──
              Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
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
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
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
                              ? Image.network(
                                  p!.profileImage!,
                                  fit: BoxFit.cover,
                                )
                              : Center(
                                  child: Text(
                                    () {
                                      final n = p?.fullName ?? user?.name ?? '';
                                      return n.isNotEmpty
                                          ? n[0].toUpperCase()
                                          : 'U';
                                    }(),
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
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    p?.fullName ?? user?.name ?? '',
                                    style: AppTextStyles.heading2,
                                  ),
                                ),
                                if (p?.isVerified == true) ...[
                                  const SizedBox(width: 6),
                                  const VerifiedBadge(size: 20),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.mail_outline,
                                  size: 16,
                                  color: AppColors.grey500,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    p?.email ?? '',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.blue.shade700,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            if (p?.professionalHeadline != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                p!.professionalHeadline!,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.grey600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                _EditPersonalInfoPage(profile: p, user: user),
                          ),
                        ),
                        child: Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: AppColors.grey400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // ── Profile Completion Card ──
              _ProfileCompletionCard(profile: profile.asData?.value),

              const SizedBox(height: 12),

              // ── Upgrade Banner (free/expired plan only) ──
              _UpgradeBannerSection(),

              const SizedBox(height: 12),

              // ── AI Resume Banner ──
              _AIResumeBannerSection(
                alreadyUsed:
                    profile.asData?.value?.oneClickProfileCreationDone ?? false,
              ),

              const SizedBox(height: 12),

              // ── Scan printed CV with camera ── (disabled, keep code for later)
              // Padding(
              //   padding: const EdgeInsets.symmetric(horizontal: 16),
              //   child: OutlinedButton.icon(
              //     onPressed: () => context.push(CvScanFlow.routePath),
              //     icon: const Icon(Icons.document_scanner_outlined),
              //     label: const Text('Scan printed CV with camera'),
              //     style: OutlinedButton.styleFrom(
              //       minimumSize: const Size.fromHeight(48),
              //     ),
              //   ),
              // ),

              // const SizedBox(height: 8),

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

              const SizedBox(height: 8),

              // ── Resumes Section ──
              _ResumesTile(
                count: resumes.asData?.value.length ?? 0,
                onTap: () => context.push(ResumeView.routePath),
              ),

              const SizedBox(height: 8),

              // ── My Activity Section ──
              _MyActivitySection(
                savedCount: savedJobsState.isLoading
                    ? null
                    : savedJobsState.allItems.length,
                appliedCount: applicationsState.isLoading
                    ? null
                    : ref
                          .read(applicationsProvider.notifier)
                          .statusCounts()['all'],
                followingCount: followingState.isLoading
                    ? null
                    : followingState.allItems.length,
                onSavedTap: () => context.push(SavedJobsView.routePath),
                onAppliedTap: () => context.push(AppliedJobsView.routePath),
                onFollowingTap: () =>
                    context.push(FollowingCompaniesView.routePath),
                onSavedCompaniesTap: () =>
                    context.push(SavedCompaniesView.routePath),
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
      onAdd: () => _showAboutPage(context, existing: summary),
      children: summary != null && summary!.isNotEmpty
          ? [
              _ItemRow(
                icon: Icons.person_outline,
                content: _QuillHtmlPreview(
                  summary!,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.grey700,
                    height: 1.5,
                  ),
                ),
                // No delete: About is a required profile field (server
                // rejects empty), and the web only offers edit too.
                onEdit: () => _showAboutPage(context, existing: summary),
              ),
            ]
          : [],
    );
  }

  void _showAboutPage(BuildContext context, {String? existing}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _AboutPage(existing: existing)),
    );
  }
}

class _AboutPage extends ConsumerStatefulWidget {
  final String? existing;
  const _AboutPage({this.existing});

  @override
  ConsumerState<_AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends ConsumerState<_AboutPage> {
  late final quill.QuillController _ctrl;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ctrl = quill.QuillController.basic();
    _ctrl.document = QuillHtml.documentFromSaved(widget.existing);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_ctrl.document.toPlainText().trim().isEmpty) return;
    final html = QuillHtml.htmlFromDocument(_ctrl.document);
    setState(() { _loading = true; _error = null; });
    final err = await ref.read(profileProvider.notifier).updateAbout(html);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _loading = false;
        _error = err;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _FormPage(
      title: 'About',
      loading: _loading,
      error: _error,
      onSave: _save,
      scrollable: false,
      child: _QuillField(
        controller: _ctrl,
        label: 'Professional summary',
        expand: true,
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
      onAdd: () => _showPage(context),
      children: items
          .map(
            (e) => _ItemRow(
              icon: Icons.work_outline,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.jobTitle,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${e.companyName} • ${WorkExperienceModel.labelFor(e.employmentType)}',
                    style: TextStyle(fontSize: 12, color: AppColors.grey600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _dateRange(e.startDate, e.endDate, e.isCurrent),
                    style: const TextStyle(
                      fontSize: 11,
                      color: _primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (e.description != null && e.description!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      e.description!,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.grey700,
                        height: 1.4,
                      ),
                    ),
                    if (e.description != null && e.description!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      _QuillHtmlPreview(e.description!,
                          style: TextStyle(
                              fontSize: 12, color: AppColors.grey700, height: 1.4)),
                    ],
                  ],
                ],
              ),
              onEdit: () => _showPage(context, existing: e),
              onDelete: () => ref
                  .read(workExperienceProvider.notifier)
                  .delete(e.experienceId),
            ),
          )
          .toList(),
    );
  }

  void _showPage(BuildContext context, {WorkExperienceModel? existing}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _WorkExperiencePage(existing: existing),
      ),
    );
  }
}

class _WorkExperiencePage extends ConsumerStatefulWidget {
  final WorkExperienceModel? existing;
  const _WorkExperiencePage({this.existing});

  @override
  ConsumerState<_WorkExperiencePage> createState() =>
      _WorkExperiencePageState();
}

class _WorkExperiencePageState extends ConsumerState<_WorkExperiencePage> {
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
    _descCtrl.document = QuillHtml.documentFromSaved(e?.description);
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
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    final company = _companyCtrl.text.trim();
    if (title.isEmpty ||
        company.isEmpty ||
        _employmentType == null ||
        _startDate == null) {
      setState(() => _error = 'Fill all required fields');
      return;
    }
    if (!_isCurrent && _endDate == null) {
      setState(() => _error = 'Enter end date or mark as current');
      return;
    }
    final descText = _descCtrl.document.toPlainText().trim();
    final missing = _readRules(ref).missing({
      'work_experience.description': ('Description', descText.isEmpty),
    });
    if (missing.isNotEmpty) {
      setState(() => _error = _requiredMsg(missing));
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    final startStr = DateFormat('yyyy-MM-dd').format(_startDate!);
    final endStr = _isCurrent
        ? null
        : DateFormat('yyyy-MM-dd').format(_endDate!);
    final desc = descText.isEmpty ? null : QuillHtml.htmlFromDocument(_descCtrl.document);

    String? err;
    final existing = widget.existing;
    if (existing != null) {
      err = await ref
          .read(workExperienceProvider.notifier)
          .edit(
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
      err = await ref
          .read(workExperienceProvider.notifier)
          .create(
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
      setState(() {
        _loading = false;
        _error = err;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rules = _watchRules(ref);
    return _FormPage(
      title: widget.existing != null
          ? 'Edit Work Experience'
          : 'Add Work Experience',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: Column(
        children: [
          TextField(
            controller: _titleCtrl,
            decoration: _inputDec('Job Title *'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _companyCtrl,
            decoration: _inputDec('Company Name *'),
          ),
          const SizedBox(height: 12),
          _DropdownField(
            label: 'Employment Type *',
            value: _employmentType != null
                ? WorkExperienceModel.labelFor(_employmentType!)
                : null,
            isExpanded: _typeExpanded,
            options: WorkExperienceModel.typeOptions
                .map((o) => o['label']!)
                .toList(),
            onToggle: () => setState(() => _typeExpanded = !_typeExpanded),
            onSelect: (label) {
              final match = WorkExperienceModel.typeOptions.firstWhere(
                (o) => o['label'] == label,
                orElse: () => {'value': label},
              );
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
              const Text(
                'I currently work here',
                style: TextStyle(fontSize: 14),
              ),
            ],
          ),
          if (!_isCurrent) ...[
            const SizedBox(height: 4),
            _DateField(
              // Required unless "currently here" — validated in _save.
              label: 'End Date *',
              date: _endDate,
              onTap: () => _pickDate(false),
            ),
            const SizedBox(height: 12),
          ],
          _QuillField(
            controller: _descCtrl,
            label: rules.label('work_experience.description', 'Description'),
          ),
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
      onAdd: () => _showPage(context),
      children: items
          .map(
            (e) => _ItemRow(
              icon: Icons.school_outlined,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${EducationModel.labelFor(e.degree)} in ${e.major}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    e.institutionName +
                        (e.grade != null && e.grade!.isNotEmpty
                            ? ' • Grade: ${e.grade}'
                            : ''),
                    style: TextStyle(fontSize: 12, color: AppColors.grey600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _dateRange(e.startDate, e.endDate, e.isCurrent),
                    style: const TextStyle(
                      fontSize: 11,
                      color: _primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (e.description != null && e.description!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      e.description!,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.grey700,
                        height: 1.4,
                      ),
                    ),
                    if (e.description != null && e.description!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      _QuillHtmlPreview(e.description!,
                          style: TextStyle(
                              fontSize: 12, color: AppColors.grey700, height: 1.4)),
                    ],
                  ],
                ],
              ),
              onEdit: () => _showPage(context, existing: e),
              onDelete: () =>
                  ref.read(educationProvider.notifier).delete(e.educationId),
            ),
          )
          .toList(),
    );
  }

  void _showPage(BuildContext context, {EducationModel? existing}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _EducationPage(existing: existing)),
    );
  }
}

class _EducationPage extends ConsumerStatefulWidget {
  final EducationModel? existing;
  const _EducationPage({this.existing});

  @override
  ConsumerState<_EducationPage> createState() => _EducationPageState();
}

class _EducationPageState extends ConsumerState<_EducationPage> {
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
    _descCtrl.document = QuillHtml.documentFromSaved(e?.description);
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
    if (school.isEmpty ||
        _degree == null ||
        _selectedMajor == null ||
        _startDate == null) {
      setState(() => _error = 'Fill all required fields');
      return;
    }
    if (!_isCurrent && _endDate == null) {
      setState(() => _error = 'Enter end date or mark as current');
      return;
    }
    final descText = _descCtrl.document.toPlainText().trim();
    final missing = _readRules(ref).missing({
      'education.grade': ('Grade', _gradeCtrl.text.trim().isEmpty),
      'education.description': ('Description', descText.isEmpty),
    });
    if (missing.isNotEmpty) {
      setState(() => _error = _requiredMsg(missing));
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    final startStr = DateFormat('yyyy-MM-dd').format(_startDate!);
    final endStr = _isCurrent
        ? null
        : DateFormat('yyyy-MM-dd').format(_endDate!);
    final grade = _gradeCtrl.text.trim().isEmpty
        ? null
        : _gradeCtrl.text.trim();
    final desc = descText.isEmpty ? null : QuillHtml.htmlFromDocument(_descCtrl.document);

    String? err;
    final existing = widget.existing;
    if (existing != null) {
      err = await ref
          .read(educationProvider.notifier)
          .edit(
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
      err = await ref
          .read(educationProvider.notifier)
          .create(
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
      setState(() {
        _loading = false;
        _error = err;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rules = _watchRules(ref);
    return _FormPage(
      title: widget.existing != null ? 'Edit Education' : 'Add Education',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: Column(
        children: [
          TextField(
            controller: _schoolCtrl,
            decoration: _inputDec('Institution Name *'),
          ),
          const SizedBox(height: 12),
          _DropdownField(
            label: 'Degree *',
            value: _degree != null ? EducationModel.labelFor(_degree!) : null,
            isExpanded: _degreeExpanded,
            options: EducationModel.degreeOptions
                .map((o) => o['label']!)
                .toList(),
            onToggle: () => setState(() => _degreeExpanded = !_degreeExpanded),
            onSelect: (label) {
              final match = EducationModel.degreeOptions.firstWhere(
                (o) => o['label'] == label,
                orElse: () => {'value': label},
              );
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
                onToggle: () =>
                    setState(() => _majorExpanded = !_majorExpanded),
                onSelect: (v) => setState(() {
                  _selectedMajor = v;
                  _majorExpanded = false;
                }),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _gradeCtrl,
            decoration: _inputDec(rules.isRequired('education.grade')
                ? 'Grade *'
                : 'Grade (optional)'),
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
              const Text(
                'Currently studying here',
                style: TextStyle(fontSize: 14),
              ),
            ],
          ),
          if (!_isCurrent) ...[
            const SizedBox(height: 4),
            _DateField(
              // Required unless "currently studying" — validated in _save.
              label: 'End Date *',
              date: _endDate,
              onTap: () => _pickDate(false),
            ),
            const SizedBox(height: 12),
          ],
          _QuillField(
            controller: _descCtrl,
            label: rules.label('education.description', 'Description'),
          ),
        ],
      ),
    );
  }
}

// ── Admin-configured required fields ─────────────────────────────────────────

/// For labels (rebuilds when the rules arrive).
FieldRules _watchRules(WidgetRef ref) =>
    ref.watch(fieldRulesProvider).asData?.value ?? FieldRules.none;

/// For save handlers.
FieldRules _readRules(WidgetRef ref) =>
    ref.read(fieldRulesProvider).asData?.value ?? FieldRules.none;

/// Renders a form label; a trailing " *" becomes a red, larger star so
/// required fields stand out (plain-text `*` was too small to notice).
/// [style] null = inherit (InputDecoration label/floating styles).
Widget _labelText(String label, {TextStyle? style}) {
  final required = label.endsWith(' *');
  final text = required ? label.substring(0, label.length - 2) : label;
  final base = style?.fontSize ?? 14;
  return Text.rich(
    TextSpan(
      style: style,
      children: [
        TextSpan(text: text),
        if (required)
          TextSpan(
            text: ' *',
            style: TextStyle(
              color: Colors.red.shade600,
              fontWeight: FontWeight.w800,
              fontSize: base + 4,
              height: 1,
            ),
          ),
      ],
    ),
  );
}

/// "Text *" when the admin requires it, otherwise "Text (optional)".
String _optLabel(FieldRules rules, String key, String text) =>
    rules.isRequired(key) ? '$text *' : '$text (optional)';

String _requiredMsg(List<String> missing) =>
    'Please fill the required field${missing.length == 1 ? '' : 's'}: '
    '${missing.join(', ')}';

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
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(12),
              ),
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
                            color: hasItems ? _primary : AppColors.grey300,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.black87,
                          ),
                        ),
                        if (hasItems && widget.title != 'About') ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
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
                      color: AppColors.grey400,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_expanded) ...[
            Divider(color: AppColors.grey100, height: 1, thickness: 1),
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
                        border: Border.all(
                          color: _primary.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          widget.title == 'About'
                              ? '+ Add Bio'
                              : '+ Add ${widget.title}',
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
  // Null hides the delete button (e.g. required fields like About).
  final Future<String?> Function()? onDelete;

  const _ItemRow({
    required this.icon,
    required this.content,
    required this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.grey100, width: 1)),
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
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.grey100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.edit_outlined,
                    size: 20,
                    color: AppColors.grey500,
                  ),
                ),
              ),
              if (onDelete != null) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () async {
                    final err = await onDelete!();
                    if (err != null && context.mounted) context.showErrorSnackBar(err);
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: Colors.red.shade400,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _FormPage extends StatelessWidget {
  final String title;
  final bool loading;
  final String? error;
  final VoidCallback onSave;
  final Widget child;
  final bool scrollable;

  const _FormPage({
    required this.title,
    required this.loading,
    this.error,
    required this.onSave,
    required this.child,
    this.scrollable = true,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppColors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: AppColors.black87,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              onPressed: loading ? null : onSave,
              child: loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _primary,
                      ),
                    )
                  : const Text(
                      'Save',
                      style: TextStyle(
                        color: _primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (error != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: Colors.red.shade50,
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 16,
                    color: Colors.red.shade700,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: scrollable
                ? SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: child,
                  )
                : Padding(padding: const EdgeInsets.all(20), child: child),
          ),
        ],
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
        _labelText(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.grey600,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.grey300),
          ),
          child: Column(
            children: [
              GestureDetector(
                onTap: onToggle,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        value ?? 'Select $label',
                        style: TextStyle(
                          color: value == null
                              ? AppColors.grey400
                              : AppColors.black87,
                          fontSize: 14,
                        ),
                      ),
                      AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          Icons.keyboard_arrow_down,
                          color: AppColors.grey400,
                        ),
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
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(color: AppColors.grey100),
                          ),
                        ),
                        child: Column(
                          children: options.map((opt) {
                            final isSelected = opt == value;
                            return InkWell(
                              onTap: () => onSelect(opt),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                color: isSelected
                                    ? _primary.withValues(alpha: 0.05)
                                    : Colors.transparent,
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      opt,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: isSelected
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                        color: isSelected
                                            ? _primaryDark
                                            : AppColors.black87,
                                      ),
                                    ),
                                    if (isSelected)
                                      const Icon(
                                        Icons.check,
                                        size: 16,
                                        color: _primaryDark,
                                      ),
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
          label: _labelText(label),
          labelStyle: TextStyle(color: AppColors.grey500, fontSize: 14),
          floatingLabelStyle: const TextStyle(color: _primary, fontSize: 13),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: AppColors.grey300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(color: AppColors.grey300),
          ),
          suffixIcon: Icon(
            Icons.calendar_today_outlined,
            size: 18,
            color: AppColors.grey400,
          ),
        ),
        child: hasDate
            ? Text(
                DateFormat('MMM yyyy').format(date!),
                style: const TextStyle(fontSize: 14, color: AppColors.black87),
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}

InputDecoration _inputDec(String label) => InputDecoration(
  label: _labelText(label),
  labelStyle: TextStyle(color: AppColors.grey500, fontSize: 14),
  floatingLabelStyle: const TextStyle(color: _primary, fontSize: 13),
  filled: true,
  fillColor: Colors.white,
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: AppColors.grey300),
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: AppColors.grey300),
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
      onAdd: () => _showPage(context),
      children: items
          .map(
            (e) => _ItemRow(
              icon: Icons.code_outlined,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.skillName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.black87,
                    ),
                  ),
                  if (e.proficiencyLevel != null || e.skillsCategory != null)
                    Text(
                      [
                        if (e.proficiencyLevel != null)
                          _capitalize(e.proficiencyLevel!),
                        SkillModel.categoryLabelFromValue(e.skillsCategory),
                      ].whereType<String>().join(' • '),
                      style: TextStyle(fontSize: 12, color: AppColors.grey600),
                    ),
                  if (e.yearsOfExperience != null)
                    Text(
                      '${e.yearsOfExperience} yr${e.yearsOfExperience! > 1 ? 's' : ''} experience',
                      style: const TextStyle(
                        fontSize: 11,
                        color: _primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              onEdit: () => _showPage(context, existing: e),
              onDelete: () =>
                  ref.read(skillProvider.notifier).delete(e.skillId),
            ),
          )
          .toList(),
    );
  }

  void _showPage(BuildContext context, {SkillModel? existing}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _SkillPage(existing: existing)),
    );
  }
}

class _SkillPage extends ConsumerStatefulWidget {
  final SkillModel? existing;
  const _SkillPage({this.existing});

  @override
  ConsumerState<_SkillPage> createState() => _SkillPageState();
}

class _SkillPageState extends ConsumerState<_SkillPage> {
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
      text: e?.yearsOfExperience != null ? '${e!.yearsOfExperience}' : '',
    );
    _proficiency = e?.proficiencyLevel != null
        ? _capitalize(e!.proficiencyLevel!)
        : null;
    _selectedCategoryLabel = SkillModel.categoryLabelFromValue(
      e?.skillsCategory,
    );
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
    final missing = _readRules(ref).missing({
      'skills.proficiency_level': ('Proficiency level', _proficiency == null),
      'skills.skills_category': (
        'Skill category',
        _selectedCategoryLabel == null,
      ),
      'skills.years_of_experience': (
        'Years of experience',
        _yearsCtrl.text.trim().isEmpty,
      ),
    });
    if (missing.isNotEmpty) {
      setState(() => _error = _requiredMsg(missing));
      return;
    }
    final years = int.tryParse(_yearsCtrl.text.trim());
    setState(() {
      _loading = true;
      _error = null;
    });

    String? err;
    final existing = widget.existing;
    if (existing != null) {
      err = await ref
          .read(skillProvider.notifier)
          .edit(
            id: existing.skillId,
            skillName: name,
            proficiencyLevel: _proficiency?.toLowerCase(),
            yearsOfExperience: years,
            skillsCategory: SkillModel.categoryValueFromLabel(
              _selectedCategoryLabel,
            ),
          );
    } else {
      err = await ref
          .read(skillProvider.notifier)
          .create(
            skillName: name,
            proficiencyLevel: _proficiency?.toLowerCase(),
            yearsOfExperience: years,
            skillsCategory: SkillModel.categoryValueFromLabel(
              _selectedCategoryLabel,
            ),
          );
    }

    if (!mounted) return;
    if (err != null) {
      setState(() {
        _loading = false;
        _error = err;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rules = _watchRules(ref);
    return _FormPage(
      title: widget.existing != null ? 'Edit Skill' : 'Add Skill',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: Column(
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: _inputDec('Skill Name *'),
          ),
          const SizedBox(height: 12),
          _DropdownField(
            label: rules.label('skills.proficiency_level', 'Proficiency Level'),
            value: _proficiency,
            isExpanded: _proficiencyExpanded,
            options: SkillModel.proficiencyOptions,
            onToggle: () =>
                setState(() => _proficiencyExpanded = !_proficiencyExpanded),
            onSelect: (v) => setState(() {
              _proficiency = v;
              _proficiencyExpanded = false;
            }),
          ),
          const SizedBox(height: 12),
          _DropdownField(
            label: rules.label('skills.skills_category', 'Skill Category'),
            value: _selectedCategoryLabel,
            isExpanded: _categoryExpanded,
            options: SkillModel.categoryLabels,
            onToggle: () =>
                setState(() => _categoryExpanded = !_categoryExpanded),
            onSelect: (v) => setState(() {
              _selectedCategoryLabel = v;
              _categoryExpanded = false;
            }),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _yearsCtrl,
            keyboardType: TextInputType.number,
            decoration: _inputDec(rules.label(
                'skills.years_of_experience', 'Years of Experience')),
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
      onAdd: () => _showPage(context),
      children: items
          .map(
            (e) => _ItemRow(
              icon: Icons.rocket_launch_outlined,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.projectName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _dateRange(e.startDate, e.endDate, e.isOngoing),
                    style: const TextStyle(
                      fontSize: 11,
                      color: _primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (e.technologiesUsed.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    _QuillHtmlPreview(e.projectDescription,
                        style: TextStyle(
                            fontSize: 12, color: AppColors.grey700, height: 1.4)),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    e.projectDescription,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.grey700,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
              onEdit: () => _showPage(context, existing: e),
              onDelete: () =>
                  ref.read(projectProvider.notifier).delete(e.projectId),
            ),
          )
          .toList(),
    );
  }

  void _showPage(BuildContext context, {ProjectModel? existing}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _ProjectPage(existing: existing)),
    );
  }
}

class _ProjectPage extends ConsumerStatefulWidget {
  final ProjectModel? existing;
  const _ProjectPage({this.existing});

  @override
  ConsumerState<_ProjectPage> createState() => _ProjectPageState();
}

class _ProjectPageState extends ConsumerState<_ProjectPage> {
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
    _descCtrl.document = QuillHtml.documentFromSaved(e?.projectDescription);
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
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  void _addTag(String value) {
    final tag = value.trim();
    if (tag.isNotEmpty && !_tags.contains(tag)) {
      setState(() {
        _tags.add(tag);
        _techInputCtrl.clear();
      });
    }
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final descPlain = _descCtrl.document.toPlainText().trim();
    if (name.isEmpty || descPlain.isEmpty) {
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
    final missing = _readRules(ref).missing({
      'projects.project_url': ('Project URL', _urlCtrl.text.trim().isEmpty),
      'projects.github_url': ('GitHub URL', _githubCtrl.text.trim().isEmpty),
    });
    if (missing.isNotEmpty) {
      setState(() => _error = _requiredMsg(missing));
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    final startStr = DateFormat('yyyy-MM-dd').format(_startDate!);
    final endStr = _isOngoing ? null : DateFormat('yyyy-MM-dd').format(_endDate!);
    final desc = QuillHtml.htmlFromDocument(_descCtrl.document);

    String? err;
    final existing = widget.existing;
    if (existing != null) {
      err = await ref
          .read(projectProvider.notifier)
          .edit(
            id: existing.projectId,
            projectName: name,
            projectDescription: desc,
            technologiesUsed: _tags,
            isOngoing: _isOngoing,
            startDate: startStr,
            endDate: endStr,
            projectUrl: _urlCtrl.text.trim().isEmpty
                ? null
                : _urlCtrl.text.trim(),
            githubUrl: _githubCtrl.text.trim().isEmpty
                ? null
                : _githubCtrl.text.trim(),
          );
    } else {
      err = await ref
          .read(projectProvider.notifier)
          .create(
            projectName: name,
            projectDescription: desc,
            technologiesUsed: _tags,
            isOngoing: _isOngoing,
            startDate: startStr,
            endDate: endStr,
            projectUrl: _urlCtrl.text.trim().isEmpty
                ? null
                : _urlCtrl.text.trim(),
            githubUrl: _githubCtrl.text.trim().isEmpty
                ? null
                : _githubCtrl.text.trim(),
          );
    }

    if (!mounted) return;
    if (err != null) {
      setState(() {
        _loading = false;
        _error = err;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rules = _watchRules(ref);
    return _FormPage(
      title: widget.existing != null ? 'Edit Project' : 'Add Project',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: _inputDec('Project Name *'),
          ),
          const SizedBox(height: 12),
          _QuillField(controller: _descCtrl, label: 'Description *'),
          const SizedBox(height: 12),
          // Tech tag input
          Text(
            'Technologies Used *',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.grey600,
            ),
          ),
          const SizedBox(height: 6),
          if (_tags.isNotEmpty) ...[
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: _tags
                  .map(
                    (t) => Chip(
                      label: Text(t, style: const TextStyle(fontSize: 12)),
                      deleteIcon: const Icon(Icons.close, size: 14),
                      onDeleted: () => setState(() => _tags.remove(t)),
                      backgroundColor: _primary.withValues(alpha: 0.1),
                      side: BorderSide(color: _primary.withValues(alpha: 0.3)),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                  )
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
          _DateField(
            label: 'Start Date *',
            date: _startDate,
            onTap: () => _pickDate(true),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Checkbox(
                value: _isOngoing,
                activeColor: _primary,
                onChanged: (v) => setState(() {
                  _isOngoing = v ?? false;
                  if (_isOngoing) _endDate = null;
                }),
              ),
              const Text('Ongoing project', style: TextStyle(fontSize: 14)),
            ],
          ),
          if (!_isOngoing) ...[
            const SizedBox(height: 4),
            _DateField(
              // Required unless ongoing — validated in _save.
              label: 'End Date *',
              date: _endDate,
              onTap: () => _pickDate(false),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _urlCtrl,
            decoration: _inputDec(
                _optLabel(rules, 'projects.project_url', 'Project URL')),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _githubCtrl,
            decoration: _inputDec(
                _optLabel(rules, 'projects.github_url', 'GitHub URL')),
          ),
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
      onAdd: () => _showPage(context),
      children: items
          .map(
            (e) => _ItemRow(
              icon: Icons.verified_outlined,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.certificationName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    e.issuingOrganization,
                    style: TextStyle(fontSize: 12, color: AppColors.grey600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    e.doesNotExpire
                        ? 'Issued ${_fmtDate(e.issueDate)} • No expiration'
                        : 'Issued ${_fmtDate(e.issueDate)}${e.expirationDate != null ? ' • Expires ${_fmtDate(e.expirationDate!)}' : ''}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: _primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              onEdit: () => _showPage(context, existing: e),
              onDelete: () => ref
                  .read(certificationProvider.notifier)
                  .delete(e.certificationId),
            ),
          )
          .toList(),
    );
  }

  void _showPage(BuildContext context, {CertificationModel? existing}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _CertificationPage(existing: existing)),
    );
  }

  String _fmtDate(String d) {
    final dt = DateTime.tryParse(d);
    return dt != null ? DateFormat('MMM yyyy').format(dt) : d;
  }
}

class _CertificationPage extends ConsumerStatefulWidget {
  final CertificationModel? existing;
  const _CertificationPage({this.existing});

  @override
  ConsumerState<_CertificationPage> createState() => _CertificationPageState();
}

class _CertificationPageState extends ConsumerState<_CertificationPage> {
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
    if (e?.expirationDate != null) {
      _expirationDate = DateTime.tryParse(e!.expirationDate!);
    }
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
      setState(() {
        if (isIssue) {
          _issueDate = picked;
        } else {
          _expirationDate = picked;
        }
      });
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
      setState(
        () => _error = 'Enter expiration date or check "Does not expire"',
      );
      return;
    }
    final credUrl = _credUrlCtrl.text.trim();
    final missing = _readRules(ref).missing({
      'certifications.credential_id': (
        'Credential ID',
        _credIdCtrl.text.trim().isEmpty,
      ),
      'certifications.credential_url': ('Credential URL', credUrl.isEmpty),
    });
    if (missing.isNotEmpty) {
      setState(() => _error = _requiredMsg(missing));
      return;
    }
    if (credUrl.isNotEmpty && !Validators.isValidUrl(credUrl)) {
      setState(() => _error = 'Enter a valid URL (including http:// or https://)');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    final issueStr = DateFormat('yyyy-MM-dd').format(_issueDate!);
    final expStr = _doesNotExpire
        ? null
        : DateFormat('yyyy-MM-dd').format(_expirationDate!);

    String? err;
    final existing = widget.existing;
    if (existing != null) {
      err = await ref
          .read(certificationProvider.notifier)
          .edit(
            id: existing.certificationId,
            certificationName: name,
            issuingOrganization: org,
            issueDate: issueStr,
            doesNotExpire: _doesNotExpire,
            expirationDate: expStr,
            credentialId: _credIdCtrl.text.trim().isEmpty
                ? null
                : _credIdCtrl.text.trim(),
            credentialUrl: _credUrlCtrl.text.trim().isEmpty
                ? null
                : _credUrlCtrl.text.trim(),
          );
    } else {
      err = await ref
          .read(certificationProvider.notifier)
          .create(
            certificationName: name,
            issuingOrganization: org,
            issueDate: issueStr,
            doesNotExpire: _doesNotExpire,
            expirationDate: expStr,
            credentialId: _credIdCtrl.text.trim().isEmpty
                ? null
                : _credIdCtrl.text.trim(),
            credentialUrl: _credUrlCtrl.text.trim().isEmpty
                ? null
                : _credUrlCtrl.text.trim(),
          );
    }

    if (!mounted) return;
    if (err != null) {
      setState(() {
        _loading = false;
        _error = err;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rules = _watchRules(ref);
    return _FormPage(
      title: widget.existing != null
          ? 'Edit Certification'
          : 'Add Certification',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: Column(
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: _inputDec('Certification Name *'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _orgCtrl,
            decoration: _inputDec('Issuing Organization *'),
          ),
          const SizedBox(height: 12),
          _DateField(
            label: 'Issue Date *',
            date: _issueDate,
            onTap: () => _pickDate(true),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Checkbox(
                value: _doesNotExpire,
                activeColor: _primary,
                onChanged: (v) => setState(() {
                  _doesNotExpire = v ?? false;
                  if (_doesNotExpire) _expirationDate = null;
                }),
              ),
              const Text('Does not expire', style: TextStyle(fontSize: 14)),
            ],
          ),
          if (!_doesNotExpire) ...[
            const SizedBox(height: 4),
            _DateField(
              // Required unless "Does not expire" — validated in _save.
              label: 'Expiration Date *',
              date: _expirationDate,
              onTap: () => _pickDate(false),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _credIdCtrl,
            decoration: _inputDec(_optLabel(
                rules, 'certifications.credential_id', 'Credential ID')),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _credUrlCtrl,
            decoration: _inputDec(_optLabel(
                rules, 'certifications.credential_url', 'Credential URL')),
          ),
        ],
      ),
    );
  }
}

/// Read-only rendering of a saved description field (About/summary, work
/// experience, education, project). These are now stored as HTML — this
/// renders that formatting instead of showing raw text/tags.
class _QuillHtmlPreview extends StatelessWidget {
  final String value;
  final TextStyle style;

  const _QuillHtmlPreview(this.value, {required this.style});

  @override
  Widget build(BuildContext context) {
    final controller = quill.QuillController(
      document: QuillHtml.documentFromSaved(value),
      selection: const TextSelection.collapsed(offset: 0),
      readOnly: true,
    );
    final paragraphStyle = quill.DefaultTextBlockStyle(
      style,
      quill.HorizontalSpacing.zero,
      quill.VerticalSpacing.zero,
      quill.VerticalSpacing.zero,
      null,
    );
    return IgnorePointer(
      child: quill.QuillEditor.basic(
        controller: controller,
        config: quill.QuillEditorConfig(
          padding: EdgeInsets.zero,
          showCursor: false,
          scrollable: false,
          customStyles: quill.DefaultStyles(paragraph: paragraphStyle),
        ),
      ),
    );
  }
}

class _QuillField extends StatelessWidget {
  final quill.QuillController controller;
  final String label;
  final bool expand;

  const _QuillField({
    required this.controller,
    required this.label,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final editorDecoration = BoxDecoration(
      border: Border.all(color: AppColors.grey300),
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
      color: Colors.white,
    );

    final editorChild = quill.QuillEditor.basic(
      controller: controller,
      config: const quill.QuillEditorConfig(padding: EdgeInsets.zero),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _labelText(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.grey600,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.grey300),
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
        if (expand)
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: editorDecoration,
              child: editorChild,
            ),
          )
        else
          Container(
            height: 120,
            padding: const EdgeInsets.all(12),
            decoration: editorDecoration,
            child: editorChild,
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

// ── Upgrade Banner ────────────────────────────────────────────────────────────

class _UpgradeBannerSection extends ConsumerStatefulWidget {
  @override
  ConsumerState<_UpgradeBannerSection> createState() =>
      _UpgradeBannerSectionState();
}

class _UpgradeBannerSectionState extends ConsumerState<_UpgradeBannerSection>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800))
      ..repeat(reverse: true);
    _pulse = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sub = ref.watch(subscriptionProvider);
    final currentSub = sub.asData?.value?.subscription;

    // Show banner when: free plan or no active subscription
    final isFreeOrExpired = currentSub == null ||
        currentSub.plan.finalPrice == 0 ||
        !currentSub.isActive;
    if (!isFreeOrExpired) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: _pulse,
      builder: (context2, _) => GestureDetector(
        onTap: () => context.push(PlansView.routePath),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary
                    .withValues(alpha: 0.22 + _pulse.value * 0.28),
                blurRadius: 10 + _pulse.value * 14,
                spreadRadius: _pulse.value * 2,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Stack(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      AppColors.primaryDarkest,
                      AppColors.primaryDark,
                      Color(0xFF1E7A52)
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primary.withValues(
                        alpha: 0.25 + _pulse.value * 0.35),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(
                            alpha: 0.10 + _pulse.value * 0.06),
                        border: Border.all(
                          color: const Color(0xFFFFD700)
                              .withValues(alpha: 0.4 + _pulse.value * 0.3),
                          width: 1,
                        ),
                      ),
                      child: const Icon(Icons.workspace_premium_rounded,
                          color: Color(0xFFFFD700), size: 24),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Plans & Credits',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                letterSpacing: 0.2),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Unlock AI search & unlimited applications',
                            style: TextStyle(
                                color: Colors.white60, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedBuilder(
                      animation: _pulse,
                      builder: (ctx2, _) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 13, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(
                                  alpha: 0.4 + _pulse.value * 0.3),
                              blurRadius: 6 + _pulse.value * 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Upgrade',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 9,
                right: 88,
                child: Icon(Icons.auto_awesome,
                    size: 11,
                    color: Colors.white
                        .withValues(alpha: 0.25 + _pulse.value * 0.55)),
              ),
              Positioned(
                bottom: 10,
                right: 100,
                child: Icon(Icons.auto_awesome,
                    size: 7,
                    color: Colors.white
                        .withValues(alpha: 0.15 + _pulse.value * 0.45)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── AI Resume Banner ─────────────────────────────────────────────────────────

class _AIResumeBannerSection extends ConsumerStatefulWidget {
  final bool alreadyUsed;
  const _AIResumeBannerSection({required this.alreadyUsed});

  @override
  ConsumerState<_AIResumeBannerSection> createState() =>
      _AIResumeBannerSectionState();
}

class _AIResumeBannerSectionState
    extends ConsumerState<_AIResumeBannerSection> {
  bool _expanded = false;
  bool _parsing = false;
  bool _checkingFile = false;
  String? _selectedFileName;
  String? _selectedFilePath;

  static const _allowedExtensions = {'pdf', 'doc', 'docx'};

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx'],
    );
    if (result == null || result.files.single.path == null) return;

    final ext = (result.files.single.extension ?? '').toLowerCase();
    if (!_allowedExtensions.contains(ext)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Only PDF, DOC, and DOCX files are allowed.'),
          ),
        );
      }
      return;
    }

    final path = result.files.single.path!;
    setState(() => _checkingFile = true);
    final hasText = await CvTextCheck.hasReadableText(path, ext);
    if (!mounted) return;
    setState(() => _checkingFile = false);

    if (!hasText) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "This file doesn't have readable text — it looks like a "
            'scanned image or an empty template. Please upload a '
            'text-based CV.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _selectedFileName = result.files.single.name;
      _selectedFilePath = path;
    });
  }

  Future<void> _parseCV() async {
    if (_selectedFilePath == null) {
      await _pickFile();
      return;
    }
    setState(() => _parsing = true);
    final result =
        await ref.read(profileProvider.notifier).parseCv(_selectedFilePath!);
    if (!mounted) return;
    setState(() => _parsing = false);

    if (result.error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result.error!)));
      return;
    }

    setState(() => _expanded = false);
    final cv = ParsedCv.fromJson(result.data!);
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CvScanFlow(initialCv: cv)),
    );
    if (!mounted) return;
    // The backend flips one_click_profile_creation_done as soon as parsing
    // succeeds, regardless of whether the review below was saved — refetch
    // so the "already used" banner state stays accurate either way.
    ref.invalidate(profileProvider);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.alreadyUsed) return _buildAlreadyUsedBanner();
    return Column(
      children: [
        GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_primaryDarkest, _primaryDark, _primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: _expanded
                  ? const BorderRadius.only(
                      topLeft: Radius.circular(12),
                      topRight: Radius.circular(12),
                    )
                  : BorderRadius.circular(12),
              boxShadow: _expanded
                  ? null
                  : [
                      BoxShadow(
                        color: _primary.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'One Click Resume',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Get 3x more interviews. AI analyzes & rewrites your resume to match top employer criteria.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _expanded ? 'Hide Details' : 'Generate Now',
                              style: const TextStyle(
                                color: _primaryDark,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 4),
                            AnimatedRotation(
                              turns: _expanded ? 0.5 : 0,
                              duration: const Duration(milliseconds: 250),
                              child: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: _primaryDark,
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const _BlinkingAIIcon(size: 80),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          child: _expanded ? _buildExpandedContent() : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildAlreadyUsedBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.grey200),
      ),
      child: Row(
        children: [
          Icon(
            Icons.check_circle_outline,
            color: Colors.green.shade600,
            size: 20,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'One Click Resume Used ✓',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.black87,
                  ),
                ),
                Text(
                  'Your profile was already created via AI. Edit sections manually to update.',
                  style: TextStyle(fontSize: 12, color: AppColors.black54),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandedContent() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
        border: Border.all(color: _primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInstruction(
            Icons.auto_awesome_outlined,
            'Free one-time AI generation',
            'You can generate your full profile from a resume once at no cost.',
          ),
          _buildInstruction(
            Icons.picture_as_pdf_outlined,
            'Supported formats',
            'Upload your CV as a PDF, DOC, or DOCX file.',
          ),
          _buildInstruction(
            Icons.language_outlined,
            'English resume required',
            'Please ensure your CV is written in English for accurate parsing.',
          ),
          _buildInstruction(
            Icons.upload_file_outlined,
            'How it works',
            'Tap below to select your CV. AI extracts your experience, skills, and education automatically.',
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: (_parsing || _checkingFile) ? null : _pickFile,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
              decoration: BoxDecoration(
                color: _selectedFilePath != null
                    ? _primary.withValues(alpha: 0.04)
                    : AppColors.grey50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _selectedFilePath != null
                      ? _primary.withValues(alpha: 0.4)
                      : AppColors.grey300,
                  width: 1.5,
                ),
              ),
              child: _checkingFile
                  ? const Column(
                      children: [
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Checking file…',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        Icon(
                          _selectedFilePath != null
                              ? Icons.description_outlined
                              : Icons.cloud_upload_outlined,
                          size: 34,
                          color: _selectedFilePath != null
                              ? _primaryDark
                              : AppColors.grey400,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _selectedFilePath != null
                              ? _selectedFileName!
                              : 'Tap to select your English CV',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _selectedFilePath != null
                                ? _primaryDark
                                : AppColors.black87,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Supports PDF, DOC, DOCX',
                          style: AppTextStyles.captionSmall,
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _parsing ? null : _parseCV,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              height: 48,
              decoration: BoxDecoration(
                color: (_selectedFilePath == null || _parsing)
                    ? AppColors.grey300
                    : _primaryDark,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: _parsing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _selectedFilePath != null
                            ? 'Parse with AI'
                            : 'Select File First',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _selectedFilePath == null
                              ? Colors.black38
                              : Colors.white,
                          fontSize: 14,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstruction(IconData icon, String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 17, color: _primaryDark),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.grey600,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Profile Completion Card ───────────────────────────────────────────────────

class _ProfileCompletionCard extends StatefulWidget {
  final ProfileModel? profile;
  const _ProfileCompletionCard({this.profile});

  @override
  State<_ProfileCompletionCard> createState() => _ProfileCompletionCardState();
}

class _ProfileCompletionCardState extends State<_ProfileCompletionCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  static const _sectionIcons = <String, IconData>{
    'basic_info': Icons.person_outline,
    'personal_details': Icons.badge_outlined,
    'professional_profile': Icons.work_outline,
    'work_experience': Icons.business_center_outlined,
    'education': Icons.school_outlined,
    'skills': Icons.code_outlined,
  };

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);

    // Auto-expand after 600ms, stay open 4s, then auto-collapse
    Future.delayed(const Duration(milliseconds: 600), () async {
      if (!mounted) return;
      await _ctrl.forward();
      await Future.delayed(const Duration(seconds: 4));
      if (!mounted) return;
      await _ctrl.reverse();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_ctrl.isAnimating) return;
    _ctrl.isCompleted ? _ctrl.reverse() : _ctrl.forward();
  }

  @override
  Widget build(BuildContext context) {
    final pct = widget.profile?.profileCompleted ?? 0;
    final breakdown = widget.profile?.completionBreakdown;
    final isComplete = pct >= 100;
    final ringColor = isComplete ? _primary : const Color(0xFFFFB84D);
    final hasBreakdown = breakdown != null && breakdown.sections.isNotEmpty;

    return GestureDetector(
      onTap: (!isComplete && hasBreakdown) ? _toggle : null,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(16),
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
        child: AnimatedBuilder(
          animation: _anim,
          builder: (context, child) {
            final collapsed = _anim.value == 0.0;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header: title + chevron + circular ring ──
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Profile Completion',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.black87,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            isComplete
                                ? 'Your profile is complete!'
                                : 'Complete your profile to get noticed',
                            style: AppTextStyles.captionSmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (hasBreakdown && !isComplete)
                      Transform.rotate(
                        angle: _anim.value * 3.14159,
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: AppColors.grey400,
                        ),
                      ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 52,
                      height: 52,
                      child: CustomPaint(
                        painter: _CompletionRingPainter(
                          progress: pct / 100.0,
                          ringColor: ringColor,
                        ),
                        child: Center(
                          child: Text(
                            '$pct%',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: ringColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                // ── Overall progress bar ──
                const SizedBox(height: 12),
                Stack(
                  children: [
                    Container(
                      height: 7,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.grey200,
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                    _AnimatedProgressFill(progress: pct / 100.0),
                  ],
                ),
                // ── Tap hint (collapsed + not complete + has breakdown) ──
                if (hasBreakdown && !isComplete && collapsed) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.touch_app_outlined,
                        size: 13,
                        color: AppColors.grey400,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Tap to see what\'s left',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.grey400,
                        ),
                      ),
                    ],
                  ),
                ],
                // ── Expandable section rows ──
                if (hasBreakdown)
                  ClipRect(
                    child: Align(heightFactor: _anim.value, child: child),
                  ),
              ],
            );
          },
          // Static subtree — only clipped by the animation
          child: breakdown != null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    ...breakdown.sections.map((s) {
                      final icon =
                          _sectionIcons[s.key] ?? Icons.circle_outlined;
                      final sectionColor = s.isComplete
                          ? _primary
                          : s.percentage > 0
                          ? const Color(0xFFFFB84D)
                          : AppColors.grey400;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: s.isComplete
                                    ? _primary.withValues(alpha: 0.1)
                                    : AppColors.grey100,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(icon, size: 15, color: sectionColor),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          s.label,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.black87,
                                          ),
                                        ),
                                      ),
                                      if (s.isComplete)
                                        const Icon(
                                          Icons.check_circle,
                                          size: 14,
                                          color: _primary,
                                        )
                                      else
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: s.percentage > 0
                                                ? const Color(0xFFFFF3E0)
                                                : AppColors.grey100,
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                          child: Text(
                                            '${s.percentage}%',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: s.percentage > 0
                                                  ? const Color(0xFFE65100)
                                                  : AppColors.grey500,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: s.percentage / 100.0,
                                      minHeight: 4,
                                      backgroundColor: AppColors.grey100,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        sectionColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                )
              : const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class _AnimatedProgressFill extends StatefulWidget {
  final double progress;
  const _AnimatedProgressFill({required this.progress});

  @override
  State<_AnimatedProgressFill> createState() => _AnimatedProgressFillState();
}

class _AnimatedProgressFillState extends State<_AnimatedProgressFill>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, child) {
        final w = _anim.value * widget.progress;
        if (w <= 0) return const SizedBox.shrink();
        return FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: w,
          child: Container(
            height: 7,
            decoration: BoxDecoration(
              color: _primary,
              borderRadius: BorderRadius.circular(7),
              boxShadow: [
                BoxShadow(
                  color: _primary.withValues(alpha: 0.4),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CompletionRingPainter extends CustomPainter {
  final double progress;
  final Color ringColor;

  _CompletionRingPainter({required this.progress, required this.ringColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3;
    const strokeW = 3.5;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = const Color(0xFFEEEEEE)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW,
    );

    if (progress <= 0) return;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..color = ringColor,
    );
  }

  @override
  bool shouldRepaint(_CompletionRingPainter old) =>
      progress != old.progress || ringColor != old.ringColor;
}

// ── Edit Personal Info Page ───────────────────────────────────────────────────

class _EditPersonalInfoPage extends ConsumerStatefulWidget {
  final ProfileModel? profile;
  final UserModel? user;

  const _EditPersonalInfoPage({this.profile, this.user});

  @override
  ConsumerState<_EditPersonalInfoPage> createState() =>
      _EditPersonalInfoPageState();
}

class _EditPersonalInfoPageState extends ConsumerState<_EditPersonalInfoPage> {
  late final TextEditingController _fullNameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _headlineCtrl;
  late final TextEditingController _jobTitleCtrl;
  late final TextEditingController _companyCtrl;
  late final TextEditingController _yearsCtrl;
  late final TextEditingController _currentSalaryCtrl;
  late final TextEditingController _expectedSalaryCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _stateCtrl;
  late final TextEditingController _zipCtrl;
  late final TextEditingController _linkedinCtrl;
  late final TextEditingController _githubCtrl;
  late final TextEditingController _portfolioCtrl;
  late final TextEditingController _locationInputCtrl;

  String? _gender;
  bool _genderExpanded = false;
  DateTime? _dateOfBirth;
  List<String> _preferredJobTypes = [];
  List<String> _preferredLocations = [];
  String? _imagePath;
  bool _loading = false;
  String? _error;

  static const _genderOptions = [
    'Male',
    'Female',
    'Other',
    'Prefer not to say',
  ];
  static const _genderLabelToValue = {
    'Male': 'male',
    'Female': 'female',
    'Other': 'other',
    'Prefer not to say': 'na',
  };
  static const _genderValueToLabel = {
    'male': 'Male',
    'female': 'Female',
    'other': 'Other',
    'na': 'Prefer not to say',
  };
  static const _jobTypeOptions = [
    'Full-time',
    'Part-time',
    'Contract',
    'Internship',
    'Freelance',
    'Temporary',
    'Remote',
  ];
  static const _jobTypeLabelToValue = {
    'Full-time': 'full_time',
    'Part-time': 'part_time',
    'Contract': 'contract',
    'Internship': 'internship',
    'Freelance': 'freelance',
    'Temporary': 'temporary',
    'Remote': 'remote',
  };

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    final u = widget.user;
    _fullNameCtrl = TextEditingController(
      text: p?.fullName ?? u?.fullName ?? '',
    );
    _phoneCtrl = TextEditingController(
      text: p?.phoneNumber ?? u?.phoneNumber ?? '',
    );
    _headlineCtrl = TextEditingController(text: p?.professionalHeadline ?? '');
    _jobTitleCtrl = TextEditingController(text: p?.currentJobTitle ?? '');
    _companyCtrl = TextEditingController(text: p?.currentCompany ?? '');
    _yearsCtrl = TextEditingController(
      text: p?.yearsOfExperience != null ? '${p!.yearsOfExperience}' : '',
    );
    _currentSalaryCtrl = TextEditingController(text: p?.currentSalary ?? '');
    _expectedSalaryCtrl = TextEditingController(text: p?.expectedSalary ?? '');
    _addressCtrl = TextEditingController(text: p?.address ?? '');
    _cityCtrl = TextEditingController(text: p?.city ?? '');
    _stateCtrl = TextEditingController(text: p?.state ?? '');
    _zipCtrl = TextEditingController(text: p?.zipCode ?? '');
    _linkedinCtrl = TextEditingController(text: p?.linkedinUrl ?? '');
    _githubCtrl = TextEditingController(text: p?.githubUrl ?? '');
    _portfolioCtrl = TextEditingController(text: p?.portfolioUrl ?? '');
    _locationInputCtrl = TextEditingController();
    _gender = _genderValueToLabel[p?.gender] ?? p?.gender;
    if (p?.dateOfBirth != null) _dateOfBirth = DateTime.tryParse(p!.dateOfBirth!);
    _preferredJobTypes = List.from(p?.preferredJobTypes ?? []);
    _preferredLocations = List.from(p?.preferredLocations ?? []);
  }

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _phoneCtrl.dispose();
    _headlineCtrl.dispose();
    _jobTitleCtrl.dispose();
    _companyCtrl.dispose();
    _yearsCtrl.dispose();
    _currentSalaryCtrl.dispose();
    _expectedSalaryCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _zipCtrl.dispose();
    _linkedinCtrl.dispose();
    _githubCtrl.dispose();
    _portfolioCtrl.dispose();
    _locationInputCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result == null || result.files.single.path == null) return;
    setState(() => _imagePath = result.files.single.path);
  }

  Future<void> _removePhoto() async {
    if (_imagePath != null) {
      setState(() => _imagePath = null);
      return;
    }
    final err = await ref.read(profileProvider.notifier).deleteAvatar();
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(err)));
    }
  }

  Future<void> _pickDob() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(1990),
      firstDate: DateTime(1940),
      lastDate: DateTime.now().subtract(const Duration(days: 365 * 10)),
    );
    if (picked != null) setState(() => _dateOfBirth = picked);
  }

  void _addLocation(String value) {
    final loc = value.trim();
    if (loc.isNotEmpty && !_preferredLocations.contains(loc)) {
      setState(() {
        _preferredLocations.add(loc);
        _locationInputCtrl.clear();
      });
    }
  }

  Future<void> _save() async {
    bool empty(TextEditingController c) => c.text.trim().isEmpty;
    final missing = _readRules(ref).missing({
      'full_name': ('Full name', empty(_fullNameCtrl)),
      'phone_number': ('Phone number', empty(_phoneCtrl)),
      'gender': ('Gender', _gender == null),
      'date_of_birth': ('Date of birth', _dateOfBirth == null),
      'professional_headline': ('Professional headline', empty(_headlineCtrl)),
      'current_job_title': ('Current job title', empty(_jobTitleCtrl)),
      'current_company': ('Current company', empty(_companyCtrl)),
      'years_of_experience': ('Years of experience', empty(_yearsCtrl)),
      'current_salary': ('Current salary', empty(_currentSalaryCtrl)),
      'expected_salary': ('Expected salary', empty(_expectedSalaryCtrl)),
      'address': ('Address', empty(_addressCtrl)),
      'city': ('City', empty(_cityCtrl)),
      'state': ('State', empty(_stateCtrl)),
      'zip_code': ('ZIP code', empty(_zipCtrl)),
      // At least one link counts, like the web.
      'profile_urls': (
        'a social link',
        empty(_linkedinCtrl) && empty(_githubCtrl) && empty(_portfolioCtrl),
      ),
      'preferred_job_types': (
        'Preferred job types',
        _preferredJobTypes.isEmpty,
      ),
      'preferred_locations': (
        'Preferred locations',
        _preferredLocations.isEmpty,
      ),
      'profile_image': (
        'Profile photo',
        _imagePath == null && widget.profile?.profileImage == null,
      ),
    });
    if (missing.isNotEmpty) {
      setState(() => _error = _requiredMsg(missing));
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    final err = await ref
        .read(profileProvider.notifier)
        .updatePersonalInfo(
          fullName: _fullNameCtrl.text.trim().isEmpty
              ? null
              : _fullNameCtrl.text.trim(),
          phoneNumber: _phoneCtrl.text.trim().isEmpty
              ? null
              : _phoneCtrl.text.trim(),
          professionalHeadline: _headlineCtrl.text.trim(),
          currentJobTitle: _jobTitleCtrl.text.trim(),
          currentCompany: _companyCtrl.text.trim(),
          yearsOfExperience: int.tryParse(_yearsCtrl.text.trim()),
          currentSalary: _currentSalaryCtrl.text.trim(),
          expectedSalary: _expectedSalaryCtrl.text.trim(),
          dateOfBirth: _dateOfBirth != null
              ? DateFormat('yyyy-MM-dd').format(_dateOfBirth!)
              : null,
          gender: _genderLabelToValue[_gender] ?? _gender,
          address: _addressCtrl.text.trim(),
          city: _cityCtrl.text.trim(),
          stateProvince: _stateCtrl.text.trim(),
          zipCode: _zipCtrl.text.trim(),
          linkedinUrl: _linkedinCtrl.text.trim(),
          githubUrl: _githubCtrl.text.trim(),
          portfolioUrl: _portfolioCtrl.text.trim(),
          preferredJobTypes: _preferredJobTypes,
          preferredLocations: _preferredLocations,
          profileImagePath: _imagePath,
        );

    if (!mounted) return;
    if (err != null) {
      setState(() {
        _loading = false;
        _error = err;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rules = _watchRules(ref);
    return _FormPage(
      title: 'Personal Info',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile picture
          Center(
            child: GestureDetector(
              onTap: _pickImage,
              child: Stack(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: ClipOval(
                      child: _imagePath != null
                          ? Image.file(File(_imagePath!), fit: BoxFit.cover)
                          : widget.profile?.profileImage != null
                          ? Image.network(
                              widget.profile!.profileImage!,
                              fit: BoxFit.cover,
                            )
                          : Center(
                              child: Text(
                                () {
                                  final n = _fullNameCtrl.text.trim().isNotEmpty
                                      ? _fullNameCtrl.text.trim()
                                      : (widget.user?.name ?? '');
                                  return n.isNotEmpty
                                      ? n[0].toUpperCase()
                                      : 'U';
                                }(),
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.deepOrange.shade700,
                                ),
                              ),
                            ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: const BoxDecoration(
                        color: _primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.camera_alt,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              'Tap to change photo',
              style: AppTextStyles.captionSmall,
            ),
          ),
          if (_imagePath != null || widget.profile?.profileImage != null)
            Center(
              child: TextButton(
                onPressed: _removePhoto,
                child: Text(
                  'Remove Photo',
                  style: TextStyle(
                    color: Colors.red.shade400,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 20),

          // Basic Information
          _sectionLabel('Basic Information'),
          const SizedBox(height: 12),
          TextField(
            controller: _fullNameCtrl,
            decoration: _inputDec(rules.label('full_name', 'Full Name')),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: _inputDec(rules.label('phone_number', 'Phone Number')),
          ),
          const SizedBox(height: 12),
          _DropdownField(
            label: rules.label('gender', 'Gender'),
            value: _gender,
            isExpanded: _genderExpanded,
            options: _genderOptions,
            onToggle: () => setState(() => _genderExpanded = !_genderExpanded),
            onSelect: (v) => setState(() {
              _gender = v;
              _genderExpanded = false;
            }),
          ),
          const SizedBox(height: 12),
          _DateField(
            label: rules.label('date_of_birth', 'Date of Birth'),
            date: _dateOfBirth,
            onTap: _pickDob,
          ),

          const SizedBox(height: 20),

          // Professional Details
          _sectionLabel('Professional Details'),
          const SizedBox(height: 12),
          TextField(
            controller: _headlineCtrl,
            decoration: _inputDec(rules.label('professional_headline', 'Professional Headline')),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _jobTitleCtrl,
            decoration: _inputDec(rules.label('current_job_title', 'Current Job Title')),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _companyCtrl,
            decoration: _inputDec(rules.label('current_company', 'Current Company')),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _yearsCtrl,
            keyboardType: TextInputType.number,
            decoration: _inputDec(rules.label('years_of_experience', 'Years of Experience')),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _currentSalaryCtrl,
            keyboardType: TextInputType.number,
            decoration: _inputDec(rules.label('current_salary', 'Current Salary (Monthly)')),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _expectedSalaryCtrl,
            keyboardType: TextInputType.number,
            decoration: _inputDec(rules.label('expected_salary', 'Expected Salary (Monthly)')),
          ),

          const SizedBox(height: 20),

          // Location
          _sectionLabel('Location'),
          const SizedBox(height: 12),
          TextField(controller: _addressCtrl, decoration: _inputDec(rules.label('address', 'Address'))),
          const SizedBox(height: 12),
          TextField(controller: _cityCtrl, decoration: _inputDec(rules.label('city', 'City'))),
          const SizedBox(height: 12),
          TextField(
            controller: _stateCtrl,
            decoration: _inputDec(rules.label('state', 'State / Province')),
          ),
          const SizedBox(height: 12),
          TextField(controller: _zipCtrl, decoration: _inputDec(rules.label('zip_code', 'ZIP Code'))),

          const SizedBox(height: 20),

          // Social Links
          _sectionLabel(rules.label('profile_urls', 'Social Links')),
          const SizedBox(height: 12),
          TextField(
            controller: _linkedinCtrl,
            keyboardType: TextInputType.url,
            decoration: _inputDec('LinkedIn URL'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _githubCtrl,
            keyboardType: TextInputType.url,
            decoration: _inputDec('GitHub URL'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _portfolioCtrl,
            keyboardType: TextInputType.url,
            decoration: _inputDec('Portfolio URL'),
          ),

          const SizedBox(height: 20),

          // Preferences
          _sectionLabel('Preferences'),
          const SizedBox(height: 12),
          _labelText(
            rules.label('preferred_job_types', 'Preferred Job Types'),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.grey600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: _jobTypeOptions.map((label) {
              final value = _jobTypeLabelToValue[label]!;
              final selected = _preferredJobTypes.contains(value);
              return FilterChip(
                label: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: selected ? _primaryDark : AppColors.black87,
                  ),
                ),
                selected: selected,
                onSelected: (v) => setState(() {
                  if (v) {
                    _preferredJobTypes.add(value);
                  } else {
                    _preferredJobTypes.remove(value);
                  }
                }),
                selectedColor: _primary.withValues(alpha: 0.15),
                checkmarkColor: _primaryDark,
                backgroundColor: AppColors.grey100,
                side: BorderSide(
                  color: selected
                      ? _primary.withValues(alpha: 0.5)
                      : AppColors.grey300,
                ),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              );
            }).toList(),
          ),

          const SizedBox(height: 16),
          _labelText(
            rules.label('preferred_locations', 'Preferred Locations'),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.grey600,
            ),
          ),
          const SizedBox(height: 8),
          if (_preferredLocations.isNotEmpty) ...[
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: _preferredLocations
                  .map(
                    (loc) => Chip(
                      label: Text(loc, style: const TextStyle(fontSize: 12)),
                      deleteIcon: const Icon(Icons.close, size: 14),
                      onDeleted: () =>
                          setState(() => _preferredLocations.remove(loc)),
                      backgroundColor: _primary.withValues(alpha: 0.1),
                      side: BorderSide(color: _primary.withValues(alpha: 0.3)),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _locationInputCtrl,
                  decoration: _inputDec('Add location, press Enter'),
                  onSubmitted: _addLocation,
                  textInputAction: TextInputAction.done,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _addLocation(_locationInputCtrl.text),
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
        ],
      ),
    );
  }
}

Widget _sectionLabel(String text) => _labelText(
  text,
  style: const TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: _primaryDark,
  ),
);

// ── Blinking AI Icon ─────────────────────────────────────────────────────────

class _BlinkingAIIcon extends StatefulWidget {
  final double size;
  const _BlinkingAIIcon({this.size = 80});

  @override
  State<_BlinkingAIIcon> createState() => _BlinkingAIIconState();
}

class _BlinkingAIIconState extends State<_BlinkingAIIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _glow = Tween<double>(
      begin: 0.4,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _glow,
      builder: (context, child) {
        final g = _glow.value;
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF00E5A0).withValues(alpha: 0.15 + g * 0.25),
                const Color(0xFF00C98B).withValues(alpha: 0.10 + g * 0.20),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: const Color(
                  0xFF00E5A0,
                ).withValues(alpha: 0.15 + g * 0.40),
                blurRadius: 8 + g * 16,
                spreadRadius: g * 3,
              ),
            ],
          ),
          child: Icon(
            Icons.psychology_rounded,
            color: const Color(0xFF00E5A0).withValues(alpha: 0.5 + g * 0.5),
            size: widget.size * 0.52,
          ),
        );
      },
    );
  }
}

// ── My Activity Section ───────────────────────────────────────────────────────

class _MyActivitySection extends StatelessWidget {
  final int? savedCount;
  final int? appliedCount;
  final int? followingCount;
  final VoidCallback onSavedTap;
  final VoidCallback onAppliedTap;
  final VoidCallback onFollowingTap;
  final VoidCallback onSavedCompaniesTap;

  const _MyActivitySection({
    required this.savedCount,
    required this.appliedCount,
    required this.followingCount,
    required this.onSavedTap,
    required this.onAppliedTap,
    required this.onFollowingTap,
    required this.onSavedCompaniesTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Text(
              'My Activity',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.grey500,
                letterSpacing: 0.4,
              ),
            ),
          ),
          _ActivityRow(
            icon: Icons.send_rounded,
            iconColor: const Color(0xFF6366F1),
            label: 'Applied Jobs',
            subtitle: appliedCount == null
                ? 'Loading...'
                : appliedCount == 0
                    ? 'No applications yet'
                    : '$appliedCount application${appliedCount == 1 ? '' : 's'}',
            onTap: onAppliedTap,
            isFirst: true,
          ),
          const Divider(height: 1, indent: 56, endIndent: 16),
          _ActivityRow(
            icon: Icons.bookmark_rounded,
            iconColor: _primary,
            label: 'Saved Jobs',
            subtitle: savedCount == null
                ? 'Loading...'
                : savedCount == 0
                    ? 'No saved jobs yet'
                    : '$savedCount job${savedCount == 1 ? '' : 's'} saved',
            onTap: onSavedTap,
            isFirst: false,
          ),
          const Divider(height: 1, indent: 56, endIndent: 16),
          _ActivityRow(
            icon: Icons.business_rounded,
            iconColor: const Color(0xFF0EA5E9),
            label: 'Following',
            subtitle: followingCount == null
                ? 'Loading...'
                : followingCount == 0
                    ? 'Not following any companies'
                    : 'Following $followingCount ${followingCount == 1 ? 'company' : 'companies'}',
            onTap: onFollowingTap,
            isFirst: false,
          ),
          const Divider(height: 1, indent: 56, endIndent: 16),
          _ActivityRow(
            icon: Icons.bookmark_border_rounded,
            iconColor: const Color(0xFF8B5CF6),
            label: 'Saved Companies',
            subtitle: 'View companies you saved',
            onTap: onSavedCompaniesTap,
            isFirst: false,
          ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String subtitle;
  final VoidCallback onTap;
  final bool isFirst;

  const _ActivityRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.subtitle,
    required this.onTap,
    required this.isFirst,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, isFirst ? 4 : 12, 16, 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppTextStyles.captionSmall),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: AppColors.grey400, size: 20),
          ],
        ),
      ),
    );
  }
}

// ── Resumes Tile ──────────────────────────────────────────────────────────────

class _ResumesTile extends StatelessWidget {
  final int count;
  final VoidCallback onTap;

  const _ResumesTile({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.description_rounded,
                color: _primaryDark,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Resumes',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    count == 0
                        ? 'No resumes uploaded yet'
                        : '$count resume${count == 1 ? '' : 's'} uploaded',
                    style: AppTextStyles.captionSmall,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: AppColors.grey400,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
