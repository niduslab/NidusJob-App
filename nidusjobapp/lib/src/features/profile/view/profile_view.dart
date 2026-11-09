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
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/utils/cv_text_check.dart';
import 'package:nidusjob_mobile/src/utils/quill_html.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/utils/validators.dart';
import 'package:nidusjob_mobile/src/features/subscription/provider/subscription_provider.dart';
import 'package:nidusjob_mobile/src/features/subscription/view/plans_view.dart';
import 'package:nidusjob_mobile/src/widgets/verified_badge.dart';
import 'package:nidusjob_mobile/src/widgets/app_header.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';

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
      backgroundColor: AppColors.canvas,
      extendBody: true,
      appBar: const AppHeader(title: 'My profile', showBackButton: false),
      body: RefreshIndicator(
        color: AppColors.brand950,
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
          // Bottom room clears the floating nav bar.
          padding: const EdgeInsets.only(top: AppSpacing.s16, bottom: 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Who you are ──
              _Card(
                padding: const EdgeInsets.fromLTRB(AppSpacing.s16,
                    AppSpacing.s16, AppSpacing.s4, AppSpacing.s16),
                child: profile.when(
                  loading: () => const _HeaderSkeleton(),
                  error: (e, s) => _HeaderError(
                    onRetry: () => ref.invalidate(profileProvider),
                  ),
                  data: (p) => _ProfileHeader(profile: p, user: user),
                ),
              ),
              const SizedBox(height: AppSpacing.s12),

              // ── Profile completion ──
              _ProfileCompletionCard(profile: profile.asData?.value),
              const SizedBox(height: AppSpacing.s24),

              // ── Plans (free/expired plan only) + One Click Resume ──
              const _UpgradeBannerSection(),
              _AIResumeBannerSection(
                alreadyUsed:
                    profile.asData?.value?.oneClickProfileCreationDone ?? false,
              ),
              const SizedBox(height: AppSpacing.s24),

              // ── Profile sections ──
              _AboutSection(
                summary: profile.asData?.value?.professionalSummary,
              ),
              const SizedBox(height: AppSpacing.s12),
              _WorkExperienceSection(
                items: experiences.asData?.value ?? [],
                isLoading: experiences.isLoading,
              ),
              const SizedBox(height: AppSpacing.s12),
              _EducationSection(
                items: educations.asData?.value ?? [],
                isLoading: educations.isLoading,
              ),
              const SizedBox(height: AppSpacing.s12),
              _SkillsSection(
                items: skills.asData?.value ?? [],
                isLoading: skills.isLoading,
              ),
              const SizedBox(height: AppSpacing.s12),
              _ProjectsSection(
                items: projects.asData?.value ?? [],
                isLoading: projects.isLoading,
              ),
              const SizedBox(height: AppSpacing.s12),
              _CertificationsSection(
                items: certifications.asData?.value ?? [],
                isLoading: certifications.isLoading,
              ),
              const SizedBox(height: AppSpacing.s24),

              // ── Resumes + activity ──
              _ResumesTile(
                count: resumes.asData?.value.length ?? 0,
                onTap: () => context.push(ResumeView.routePath),
              ),
              const SizedBox(height: AppSpacing.s12),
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
            ],
          ),
        ),
      ),
    );
  }
}

// ── Profile header ────────────────────────────────────────────────────────────

/// Photo, name (+ verified seal), headline, email and the edit button.
class _ProfileHeader extends StatelessWidget {
  final ProfileModel? profile;
  final UserModel? user;

  const _ProfileHeader({required this.profile, required this.user});

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final name = p?.fullName ?? user?.name ?? '';
    final headline = p?.professionalHeadline;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Avatar(size: 64, name: name, imageUrl: p?.profileImage),
        const SizedBox(width: AppSpacing.s16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The seal follows the last word, even when the name wraps.
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: name),
                    if (p?.isVerified == true) ...const [
                      TextSpan(text: ' '),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: VerifiedBadge(size: 20),
                      ),
                    ],
                  ],
                ),
                style: AppText.headline,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (headline != null && headline.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  headline,
                  style: AppText.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: AppSpacing.s4),
              Row(
                children: [
                  const Icon(Icons.mail_outline_rounded,
                      size: 16, color: AppColors.muted),
                  const SizedBox(width: AppSpacing.s4),
                  Flexible(
                    child: Text(
                      p?.email ?? '',
                      style: AppText.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Edit personal info',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => _EditPersonalInfoPage(profile: p, user: user),
            ),
          ),
          constraints: const BoxConstraints.tightFor(width: 44, height: 44),
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.edit_outlined,
              size: 20, color: AppColors.muted),
        ),
      ],
    );
  }
}

/// Round photo on `sunken` with a hairline edge; first letter in `brand950`
/// when there is no photo. [filePath] (a just-picked photo) wins over
/// [imageUrl].
class _Avatar extends StatelessWidget {
  final double size;
  final String name;
  final String? imageUrl;
  final String? filePath;

  const _Avatar({
    required this.size,
    required this.name,
    this.imageUrl,
    this.filePath,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = Center(
      child: Text(
        trimmed.isNotEmpty ? trimmed[0].toUpperCase() : 'U',
        style: (size >= 80 ? AppText.display : AppText.headline)
            .copyWith(color: AppColors.brand950),
      ),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.sunken,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
      child: ClipOval(
        child: filePath != null
            ? Image.file(File(filePath!), fit: BoxFit.cover)
            : imageUrl != null
                ? Image.network(
                    imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stack) => initial,
                  )
                : initial,
      ),
    );
  }
}

class _HeaderSkeleton extends StatelessWidget {
  const _HeaderSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SkeletonBox(width: 64, height: 64, radius: AppRadius.fullAll),
        SizedBox(width: AppSpacing.s16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: AppSpacing.s4),
              SkeletonBox(width: 160, height: 20),
              SizedBox(height: AppSpacing.s8),
              SkeletonBox(width: 200, height: 14),
              SizedBox(height: AppSpacing.s8),
              SkeletonBox(width: 140, height: 12),
            ],
          ),
        ),
        SizedBox(width: AppSpacing.s12),
      ],
    );
  }
}

class _HeaderError extends StatelessWidget {
  final VoidCallback onRetry;

  const _HeaderError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: AppColors.errorSoft,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.wifi_off_rounded,
              size: 20, color: AppColors.errorText),
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Couldn't load your profile",
                style: AppText.label.copyWith(
                    color: AppColors.title, fontWeight: FontWeight.w600),
              ),
              const Text('Check your connection and try again.',
                  style: AppText.caption),
            ],
          ),
        ),
        TextButton(onPressed: onRetry, child: const Text('Try again')),
      ],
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
      addLabel: 'Add bio',
      count: summary != null && summary!.isNotEmpty ? 1 : 0,
      onAdd: () => _showAboutPage(context, existing: summary),
      children: summary != null && summary!.isNotEmpty
          ? [
              _ItemRow(
                icon: Icons.person_outline_rounded,
                content: _QuillHtmlPreview(summary!, style: AppText.body),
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
      title: 'Work experience',
      addLabel: 'Add work experience',
      count: items.length,
      isLoading: isLoading,
      onAdd: () => _showPage(context),
      children: items
          .map(
            (e) => _ItemRow(
              icon: Icons.work_outline_rounded,
              name: e.jobTitle,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.jobTitle, style: AppText.subtitle),
                  Text(
                    '${e.companyName} · ${WorkExperienceModel.labelFor(e.employmentType)}',
                    style: _metaStyle,
                  ),
                  Text(
                    _dateRange(e.startDate, e.endDate, e.isCurrent),
                    style: AppText.caption,
                  ),
                  if (e.description != null && e.description!.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.s4),
                    _QuillHtmlPreview(e.description!, style: _descStyle),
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
          ? 'Edit work experience'
          : 'Add work experience',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: Column(
        children: [
          TextField(
            controller: _titleCtrl,
            decoration: _inputDec('Job title *'),
          ),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _companyCtrl,
            decoration: _inputDec('Company name *'),
          ),
          const SizedBox(height: AppSpacing.s12),
          _DropdownField(
            label: 'Employment type *',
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
          const SizedBox(height: AppSpacing.s12),
          _DateField(
            label: 'Start date *',
            date: _startDate,
            onTap: () => _pickDate(true),
          ),
          const SizedBox(height: AppSpacing.s12),
          _CheckRow(
            value: _isCurrent,
            label: 'I currently work here',
            onChanged: (v) => setState(() {
              _isCurrent = v;
              if (_isCurrent) _endDate = null;
            }),
          ),
          if (!_isCurrent) ...[
            const SizedBox(height: AppSpacing.s4),
            _DateField(
              // Required unless "currently here" — validated in _save.
              label: 'End date *',
              date: _endDate,
              onTap: () => _pickDate(false),
            ),
            const SizedBox(height: AppSpacing.s12),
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
      addLabel: 'Add education',
      count: items.length,
      isLoading: isLoading,
      onAdd: () => _showPage(context),
      children: items.map((e) {
        final title = '${EducationModel.labelFor(e.degree)} in ${e.major}';
        return _ItemRow(
          icon: Icons.school_outlined,
          name: title,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppText.subtitle),
              Text(
                e.institutionName +
                    (e.grade != null && e.grade!.isNotEmpty
                        ? ' · Grade: ${e.grade}'
                        : ''),
                style: _metaStyle,
              ),
              Text(
                _dateRange(e.startDate, e.endDate, e.isCurrent),
                style: AppText.caption,
              ),
              if (e.description != null && e.description!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s4),
                _QuillHtmlPreview(e.description!, style: _descStyle),
              ],
            ],
          ),
          onEdit: () => _showPage(context, existing: e),
          onDelete: () =>
              ref.read(educationProvider.notifier).delete(e.educationId),
        );
      }).toList(),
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
      title: widget.existing != null ? 'Edit education' : 'Add education',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: Column(
        children: [
          TextField(
            controller: _schoolCtrl,
            decoration: _inputDec('Institution name *'),
          ),
          const SizedBox(height: AppSpacing.s12),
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
          const SizedBox(height: AppSpacing.s12),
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
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _gradeCtrl,
            decoration: _inputDec(rules.isRequired('education.grade')
                ? 'Grade *'
                : 'Grade (optional)'),
          ),
          const SizedBox(height: AppSpacing.s12),
          _DateField(
            label: 'Start date *',
            date: _startDate,
            onTap: () => _pickDate(true),
          ),
          const SizedBox(height: AppSpacing.s12),
          _CheckRow(
            value: _isCurrent,
            label: 'Currently studying here',
            onChanged: (v) => setState(() {
              _isCurrent = v;
              if (_isCurrent) _endDate = null;
            }),
          ),
          if (!_isCurrent) ...[
            const SizedBox(height: AppSpacing.s4),
            _DateField(
              // Required unless "currently studying" — validated in _save.
              label: 'End date *',
              date: _endDate,
              onTap: () => _pickDate(false),
            ),
            const SizedBox(height: AppSpacing.s12),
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
              color: AppColors.errorText,
              fontWeight: FontWeight.w700,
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

/// Item rows: meta line (company · type) and description text.
final _metaStyle = AppText.label.copyWith(color: AppColors.muted);
final _descStyle = AppText.label.copyWith(fontWeight: FontWeight.w400);

/// Left edge of row text (gutter + 40px icon tile + gap): where row
/// dividers start.
const double _rowIndent = AppSpacing.s16 + 40 + AppSpacing.s12;

/// Profile card: `surface` + 1px `border` + `shadow-card`, `radius-lg`, inset
/// by the screen gutter. Taps inside ripple and stay clipped to the card.
class _Card extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const _Card({required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.screen,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          borderRadius: AppRadius.lgAll,
          boxShadow: AppShadows.card,
        ),
        child: Material(
          color: AppColors.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: AppRadius.lgAll,
            side: BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: padding == null
              ? child
              : Padding(padding: padding!, child: child),
        ),
      ),
    );
  }
}

/// 40×40 `sunken` tile with a `brand950` icon: the leading mark of rows.
class _IconTile extends StatelessWidget {
  final IconData icon;

  const _IconTile(this.icon);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        borderRadius: AppRadius.smAll,
      ),
      child: Icon(icon, size: 20, color: AppColors.brand950),
    );
  }
}

/// Confirm before a destructive action. True only when [action] is tapped.
Future<bool> _confirmDestructive(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          style: TextButton.styleFrom(foregroundColor: AppColors.title),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(foregroundColor: AppColors.errorText),
          child: Text(action),
        ),
      ],
    ),
  );
  return ok == true;
}

/// A profile section (About, Work experience…): title + count, collapsed by
/// default; opens to its rows and an "Add …" button.
class _ExpandableCard extends StatefulWidget {
  final String title;
  final String addLabel;
  final int count;
  final bool isLoading;
  final VoidCallback onAdd;
  final List<Widget> children;

  const _ExpandableCard({
    required this.title,
    required this.addLabel,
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
    final isAbout = widget.title == 'About';
    final hideAdd = isAbout && hasItems;
    final motion = AppMotion.reduced(context) ? Duration.zero : AppMotion.base;

    return _Card(
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s16,
                  AppSpacing.s16, AppSpacing.s12, AppSpacing.s16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                widget.title,
                                style: AppText.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (hasItems && !isAbout) ...[
                              const SizedBox(width: AppSpacing.s8),
                              _CountBadge(widget.count),
                            ],
                          ],
                        ),
                        if (!hasItems && !widget.isLoading)
                          const Text('Not added yet', style: AppText.caption),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: motion,
                    curve: AppMotion.enter,
                    child: const Icon(Icons.keyboard_arrow_down_rounded,
                        color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: motion,
            curve: AppMotion.enter,
            alignment: Alignment.topCenter,
            child: !_expanded
                ? const SizedBox(width: double.infinity)
                : Column(
                    children: [
                      const Divider(height: 1),
                      if (widget.isLoading)
                        ...const [_ItemRowSkeleton(), _ItemRowSkeleton()]
                      else ...[
                        for (var i = 0; i < widget.children.length; i++) ...[
                          if (i > 0)
                            const Divider(height: 1, indent: _rowIndent),
                          widget.children[i],
                        ],
                        if (!hideAdd)
                          Padding(
                            padding: const EdgeInsets.all(AppSpacing.s16),
                            child: SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: widget.onAdd,
                                icon: const Icon(Icons.add_rounded, size: 20),
                                label: Text(widget.addLabel),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Small count pill next to a section title.
class _CountBadge extends StatelessWidget {
  final int count;

  const _CountBadge(this.count);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: 2),
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        borderRadius: AppRadius.fullAll,
      ),
      child: Text('$count', style: AppText.micro.copyWith(color: AppColors.body)),
    );
  }
}

/// One entry in a section. The whole row opens the editor; the trailing
/// buttons edit or delete (delete asks first).
class _ItemRow extends StatelessWidget {
  final IconData icon;
  final Widget content;
  final VoidCallback onEdit;
  // Null hides the delete button (e.g. required fields like About).
  final Future<String?> Function()? onDelete;

  /// Named in the delete confirmation: Delete "Flutter"?
  final String? name;

  const _ItemRow({
    required this.icon,
    required this.content,
    required this.onEdit,
    this.onDelete,
    this.name,
  });

  Future<void> _delete(BuildContext context) async {
    final ok = await _confirmDestructive(
      context,
      title: name == null ? 'Delete this item?' : 'Delete "$name"?',
      message: 'It will be removed from your profile.',
      action: 'Delete',
    );
    if (!ok || !context.mounted) return;
    final err = await onDelete!();
    if (err != null && context.mounted) context.showErrorSnackBar(err);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onEdit,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16, AppSpacing.s12, AppSpacing.s4, AppSpacing.s12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _IconTile(icon),
            const SizedBox(width: AppSpacing.s12),
            Expanded(child: content),
            IconButton(
              tooltip: 'Edit',
              onPressed: onEdit,
              constraints: const BoxConstraints.tightFor(width: 44, height: 44),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.edit_outlined,
                  size: 20, color: AppColors.muted),
            ),
            if (onDelete != null)
              IconButton(
                tooltip: 'Delete',
                onPressed: () => _delete(context),
                constraints:
                    const BoxConstraints.tightFor(width: 44, height: 44),
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 20, color: AppColors.muted),
              ),
          ],
        ),
      ),
    );
  }
}

class _ItemRowSkeleton extends StatelessWidget {
  const _ItemRowSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, AppSpacing.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: 40, height: 40),
          SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 160, height: 14),
                SizedBox(height: AppSpacing.s8),
                SkeletonBox(width: 110, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-screen editor: close (×), title, "Save"; an error strip on top.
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
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close_rounded, color: AppColors.title),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: Text(title),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.s8),
            child: TextButton(
              onPressed: loading ? null : onSave,
              child: loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      'Save',
                      style: AppText.subtitle
                          .copyWith(color: AppColors.brand700),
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
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s16,
                vertical: AppSpacing.s12,
              ),
              color: AppColors.errorSoft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(Icons.error_outline_rounded,
                        size: 18, color: AppColors.errorText),
                  ),
                  const SizedBox(width: AppSpacing.s8),
                  Expanded(
                    child: Text(
                      error!,
                      style: AppText.label.copyWith(color: AppColors.errorText),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: scrollable
                ? SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.s16,
                        AppSpacing.s24, AppSpacing.s16, AppSpacing.s32),
                    child: child,
                  )
                : Padding(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    child: child,
                  ),
          ),
        ],
      ),
    );
  }
}

/// Select field: looks like the other fields (floating label, brand edge
/// while open); its options open underneath in a floating menu card.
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
    final motion = AppMotion.reduced(context) ? Duration.zero : AppMotion.base;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          onTap: onToggle,
          behavior: HitTestBehavior.opaque,
          child: InputDecorator(
            isEmpty: value == null,
            isFocused: isExpanded,
            decoration: _inputDec(label).copyWith(
              suffixIcon: AnimatedRotation(
                turns: isExpanded ? 0.5 : 0,
                duration: motion,
                curve: AppMotion.enter,
                child: const Icon(Icons.keyboard_arrow_down_rounded,
                    color: AppColors.muted),
              ),
            ),
            child: value == null
                ? const SizedBox.shrink()
                : Text(
                    value!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body.copyWith(color: AppColors.title),
                  ),
          ),
        ),
        AnimatedSize(
          duration: motion,
          curve: AppMotion.enter,
          alignment: Alignment.topCenter,
          child: !isExpanded
              ? const SizedBox(width: double.infinity)
              : Padding(
                  // Bottom room keeps the shadow inside AnimatedSize's clip.
                  padding: const EdgeInsets.only(
                      top: AppSpacing.s4, bottom: AppSpacing.s4),
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.mdAll,
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppShadows.card,
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: Column(
                        children: [for (final opt in options) _option(opt)],
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _option(String opt) {
    final selected = opt == value;
    return InkWell(
      onTap: () => onSelect(opt),
      child: Container(
        width: double.infinity,
        color: selected ? AppColors.brand50 : null,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s12,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                opt,
                style: AppText.body.copyWith(
                  color: selected ? AppColors.brand950 : AppColors.title,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (selected)
              const Icon(Icons.check_rounded,
                  size: 18, color: AppColors.brand950),
          ],
        ),
      ),
    );
  }
}

/// Month + year field that opens the date picker.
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
        decoration: _inputDec(label).copyWith(
          suffixIcon: const Icon(Icons.calendar_today_outlined,
              size: 20, color: AppColors.muted),
        ),
        child: hasDate
            ? Text(
                DateFormat('MMM yyyy').format(date!),
                style: AppText.body.copyWith(color: AppColors.title),
              )
            : const SizedBox.shrink(),
      ),
    );
  }
}

OutlineInputBorder _fieldBorder(Color color, [double width = 1]) =>
    OutlineInputBorder(
      borderRadius: AppRadius.mdAll,
      borderSide: BorderSide(color: color, width: width),
    );

/// Outlined text field: floating label, `surface` fill, `border-strong`
/// edge that turns `brand-600` on focus.
InputDecoration _inputDec(String label) => InputDecoration(
      label: _labelText(label),
      labelStyle: AppText.body.copyWith(color: AppColors.muted),
      floatingLabelStyle: WidgetStateTextStyle.resolveWith(
        (states) => AppText.label.copyWith(
          color: states.contains(WidgetState.focused)
              ? AppColors.brand700
              : AppColors.muted,
        ),
      ),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.all(AppSpacing.s16),
      border: _fieldBorder(AppColors.borderStrong),
      enabledBorder: _fieldBorder(AppColors.borderStrong),
      focusedBorder: _fieldBorder(AppColors.brand600, 1.5),
    );

/// Checkbox whose label is tappable too ("I currently work here").
class _CheckRow extends StatelessWidget {
  final bool value;
  final String label;
  final ValueChanged<bool> onChanged;

  const _CheckRow({
    required this.value,
    required this.label,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: AppRadius.smAll,
      child: Row(
        children: [
          Checkbox(value: value, onChanged: (v) => onChanged(v ?? false)),
          Flexible(
            child: Text(
              label,
              style: AppText.body.copyWith(color: AppColors.title),
            ),
          ),
        ],
      ),
    );
  }
}

/// Removable tag (a technology, a preferred location): neutral chip.
class _TagChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _TagChip({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label, style: AppText.label),
      deleteIcon: const Icon(Icons.close_rounded, size: 16),
      deleteIconColor: AppColors.muted,
      deleteButtonTooltipMessage: 'Remove',
      onDeleted: onRemove,
      backgroundColor: AppColors.sunken,
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
    );
  }
}

/// Text field + square "Add" button that turns the text into a tag. The
/// button stretches to the field's height, so they line up at any text size.
class _AddTagRow extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final ValueChanged<String> onAdd;

  const _AddTagRow({
    required this.controller,
    required this.label,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              decoration: _inputDec(label),
              onSubmitted: onAdd,
              textInputAction: TextInputAction.done,
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          SizedBox(
            width: 54,
            child: IconButton.filled(
              tooltip: 'Add',
              onPressed: () => onAdd(controller.text),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.brand950,
                foregroundColor: AppColors.surface,
                shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.mdAll),
              ),
              icon: const Icon(Icons.add_rounded),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Skills Section ────────────────────────────────────────────────────────────

class _SkillsSection extends ConsumerWidget {
  final List<SkillModel> items;
  final bool isLoading;
  const _SkillsSection({required this.items, required this.isLoading});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _ExpandableCard(
      title: 'Skills',
      addLabel: 'Add skill',
      count: items.length,
      isLoading: isLoading,
      onAdd: () => _showPage(context),
      children: items
          .map(
            (e) => _ItemRow(
              icon: Icons.code_rounded,
              name: e.skillName,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.skillName, style: AppText.subtitle),
                  if (e.proficiencyLevel != null || e.skillsCategory != null)
                    Text(
                      [
                        if (e.proficiencyLevel != null)
                          _capitalize(e.proficiencyLevel!),
                        SkillModel.categoryLabelFromValue(e.skillsCategory),
                      ].whereType<String>().join(' · '),
                      style: _metaStyle,
                    ),
                  if (e.yearsOfExperience != null)
                    Text(
                      '${e.yearsOfExperience} yr${e.yearsOfExperience! > 1 ? 's' : ''} experience',
                      style: AppText.caption,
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
      title: widget.existing != null ? 'Edit skill' : 'Add skill',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: Column(
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: _inputDec('Skill name *'),
          ),
          const SizedBox(height: AppSpacing.s12),
          _DropdownField(
            label: rules.label('skills.proficiency_level', 'Proficiency level'),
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
          const SizedBox(height: AppSpacing.s12),
          _DropdownField(
            label: rules.label('skills.skills_category', 'Skill category'),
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
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _yearsCtrl,
            keyboardType: TextInputType.number,
            decoration: _inputDec(rules.label(
                'skills.years_of_experience', 'Years of experience')),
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
      addLabel: 'Add project',
      count: items.length,
      isLoading: isLoading,
      onAdd: () => _showPage(context),
      children: items
          .map(
            (e) => _ItemRow(
              icon: Icons.rocket_launch_outlined,
              name: e.projectName,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.projectName, style: AppText.subtitle),
                  Text(
                    _dateRange(e.startDate, e.endDate, e.isOngoing),
                    style: AppText.caption,
                  ),
                  if (e.technologiesUsed.isNotEmpty)
                    Text(e.technologiesUsed.join(' · '), style: _metaStyle),
                  if (e.projectDescription.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.s4),
                    _QuillHtmlPreview(e.projectDescription, style: _descStyle),
                  ],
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
      title: widget.existing != null ? 'Edit project' : 'Add project',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: _inputDec('Project name *'),
          ),
          const SizedBox(height: AppSpacing.s12),
          _QuillField(controller: _descCtrl, label: 'Description *'),
          const SizedBox(height: AppSpacing.s12),
          // Tech tag input
          _labelText('Technologies used *', style: AppText.label),
          const SizedBox(height: AppSpacing.s8),
          if (_tags.isNotEmpty) ...[
            Wrap(
              spacing: AppSpacing.s8,
              children: _tags
                  .map(
                    (t) => _TagChip(
                      label: t,
                      onRemove: () => setState(() => _tags.remove(t)),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: AppSpacing.s8),
          ],
          _AddTagRow(
            controller: _techInputCtrl,
            label: 'Add technology, press Enter',
            onAdd: _addTag,
          ),
          const SizedBox(height: AppSpacing.s12),
          _DateField(
            label: 'Start date *',
            date: _startDate,
            onTap: () => _pickDate(true),
          ),
          const SizedBox(height: AppSpacing.s12),
          _CheckRow(
            value: _isOngoing,
            label: 'Ongoing project',
            onChanged: (v) => setState(() {
              _isOngoing = v;
              if (_isOngoing) _endDate = null;
            }),
          ),
          if (!_isOngoing) ...[
            const SizedBox(height: AppSpacing.s4),
            _DateField(
              // Required unless ongoing — validated in _save.
              label: 'End date *',
              date: _endDate,
              onTap: () => _pickDate(false),
            ),
            const SizedBox(height: AppSpacing.s12),
          ],
          TextField(
            controller: _urlCtrl,
            decoration: _inputDec(
                _optLabel(rules, 'projects.project_url', 'Project URL')),
          ),
          const SizedBox(height: AppSpacing.s12),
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
      addLabel: 'Add certification',
      count: items.length,
      isLoading: isLoading,
      onAdd: () => _showPage(context),
      children: items
          .map(
            (e) => _ItemRow(
              icon: Icons.card_membership_outlined,
              name: e.certificationName,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.certificationName, style: AppText.subtitle),
                  Text(e.issuingOrganization, style: _metaStyle),
                  Text(
                    e.doesNotExpire
                        ? 'Issued ${_fmtDate(e.issueDate)} · No expiration'
                        : 'Issued ${_fmtDate(e.issueDate)}${e.expirationDate != null ? ' · Expires ${_fmtDate(e.expirationDate!)}' : ''}',
                    style: AppText.caption,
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
          ? 'Edit certification'
          : 'Add certification',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: Column(
        children: [
          TextField(
            controller: _nameCtrl,
            decoration: _inputDec('Certification name *'),
          ),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _orgCtrl,
            decoration: _inputDec('Issuing organization *'),
          ),
          const SizedBox(height: AppSpacing.s12),
          _DateField(
            label: 'Issue date *',
            date: _issueDate,
            onTap: () => _pickDate(true),
          ),
          const SizedBox(height: AppSpacing.s12),
          _CheckRow(
            value: _doesNotExpire,
            label: 'Does not expire',
            onChanged: (v) => setState(() {
              _doesNotExpire = v;
              if (_doesNotExpire) _expirationDate = null;
            }),
          ),
          if (!_doesNotExpire) ...[
            const SizedBox(height: AppSpacing.s4),
            _DateField(
              // Required unless "Does not expire" — validated in _save.
              label: 'Expiration date *',
              date: _expirationDate,
              onTap: () => _pickDate(false),
            ),
            const SizedBox(height: AppSpacing.s12),
          ],
          TextField(
            controller: _credIdCtrl,
            decoration: _inputDec(_optLabel(
                rules, 'certifications.credential_id', 'Credential ID')),
          ),
          const SizedBox(height: AppSpacing.s12),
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
    final editor = Padding(
      padding: const EdgeInsets.all(AppSpacing.s12),
      child: quill.QuillEditor.basic(
        controller: controller,
        config: const quill.QuillEditorConfig(padding: EdgeInsets.zero),
      ),
    );

    // Toolbar and editor share one 12px-radius box, split by a hairline.
    final box = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.borderStrong),
      ),
      child: Column(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        children: [
          quill.QuillSimpleToolbar(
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
          const Divider(height: 1),
          if (expand)
            Expanded(child: editor)
          else
            SizedBox(height: 120, child: editor),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _labelText(label, style: AppText.label),
        const SizedBox(height: AppSpacing.s8),
        if (expand) Expanded(child: box) else box,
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

/// Free or expired plan only: a quiet card that leads to Plans. The page's
/// one dark banner is One Click Resume below, so this one stays light.
class _UpgradeBannerSection extends ConsumerWidget {
  const _UpgradeBannerSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sub = ref.watch(subscriptionProvider);
    final currentSub = sub.asData?.value?.subscription;

    // Show banner when: free plan or no active subscription
    final isFreeOrExpired = currentSub == null ||
        currentSub.plan.finalPrice == 0 ||
        !currentSub.isActive;
    if (!isFreeOrExpired) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: _Card(
        child: InkWell(
          onTap: () => context.push(PlansView.routePath),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Row(
              children: [
                const _IconTile(Icons.workspace_premium_outlined),
                const SizedBox(width: AppSpacing.s12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Plans & credits', style: AppText.subtitle),
                      Text(
                        'Unlock AI search and unlimited applications',
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s12, vertical: 6),
                  decoration: const BoxDecoration(
                    color: AppColors.brand950,
                    borderRadius: AppRadius.fullAll,
                  ),
                  child: Text(
                    'Upgrade',
                    style: AppText.label.copyWith(
                      color: AppColors.surface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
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
        context.showErrorSnackBar('Only PDF, DOC, and DOCX files are allowed.');
      }
      return;
    }

    final path = result.files.single.path!;
    setState(() => _checkingFile = true);
    final hasText = await CvTextCheck.hasReadableText(path, ext);
    if (!mounted) return;
    setState(() => _checkingFile = false);

    if (!hasText) {
      context.showErrorSnackBar(
        "This file doesn't have readable text — it looks like a "
        'scanned image or an empty template. Please upload a '
        'text-based CV.',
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
      context.showErrorSnackBar(result.error!);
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
    final motion = AppMotion.reduced(context) ? Duration.zero : AppMotion.slow;

    // Same flat brand-950 banner as the one on Home.
    return Padding(
      padding: AppSpacing.screen,
      child: Column(
        children: [
          Material(
            color: AppColors.brand950,
            borderRadius: _expanded
                ? const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.lg))
                : AppRadius.lgAll,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.s16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'One Click Resume',
                            style:
                                AppText.title.copyWith(color: AppColors.surface),
                          ),
                          const SizedBox(height: AppSpacing.s4),
                          Text.rich(
                            const TextSpan(
                              children: [
                                TextSpan(text: 'Get '),
                                TextSpan(
                                  text: '3x',
                                  style: TextStyle(
                                    color: AppColors.mint200,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                TextSpan(
                                  text: ' more interviews. AI analyzes & '
                                      'rewrites your resume to match top '
                                      'employer criteria.',
                                ),
                              ],
                            ),
                            style: AppText.label.copyWith(
                              color: AppColors.surface.withValues(alpha: 0.8),
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.s12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.s12, vertical: 6),
                            decoration: const BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: AppRadius.fullAll,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _expanded ? 'Hide details' : 'Generate now',
                                  style: AppText.label.copyWith(
                                    color: AppColors.brand950,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.s4),
                                AnimatedRotation(
                                  turns: _expanded ? 0.5 : 0,
                                  duration: motion,
                                  curve: AppMotion.enter,
                                  child: const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: AppColors.brand950,
                                    size: 18,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    const Icon(
                      Icons.description_outlined,
                      color: AppColors.mint200,
                      size: 44,
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: motion,
            curve: AppMotion.enter,
            alignment: Alignment.topCenter,
            child: _expanded
                ? _buildExpandedContent()
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _buildAlreadyUsedBanner() {
    return _Card(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle_rounded,
              color: AppColors.success, size: 20),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'One Click Resume used',
                  style: AppText.label.copyWith(
                    color: AppColors.title,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Your profile was already created with AI. Edit the '
                  'sections below to update it.',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandedContent() {
    final hasFile = _selectedFilePath != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius:
            BorderRadius.vertical(bottom: Radius.circular(AppRadius.lg)),
        border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
        boxShadow: AppShadows.card,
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
          const SizedBox(height: AppSpacing.s4),
          // ── Drop zone ──
          Material(
            color: hasFile ? AppColors.brand50 : AppColors.sunken,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.mdAll,
              side: BorderSide(
                color: hasFile ? AppColors.brand600 : AppColors.borderStrong,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: (_parsing || _checkingFile) ? null : _pickFile,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.s24,
                  horizontal: AppSpacing.s16,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: _checkingFile
                      ? Column(
                          children: [
                            const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(height: AppSpacing.s8),
                            Text(
                              'Checking file…',
                              style: AppText.label
                                  .copyWith(color: AppColors.title),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            Icon(
                              hasFile
                                  ? Icons.description_outlined
                                  : Icons.upload_file_outlined,
                              size: 32,
                              color: hasFile
                                  ? AppColors.brand950
                                  : AppColors.muted,
                            ),
                            const SizedBox(height: AppSpacing.s8),
                            Text(
                              hasFile
                                  ? _selectedFileName!
                                  : 'Tap to select your English CV',
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.label.copyWith(
                                color: hasFile
                                    ? AppColors.brand950
                                    : AppColors.title,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.s4),
                            const Text(
                              'Supports PDF, DOC, DOCX',
                              style: AppText.caption,
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s16),
          // Without a file it still opens the picker, but looks inactive.
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _parsing ? null : _parseCV,
              style: hasFile
                  ? null
                  : FilledButton.styleFrom(
                      backgroundColor: AppColors.sunken,
                      foregroundColor: AppColors.muted,
                    ),
              child: _parsing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.muted,
                      ),
                    )
                  : Text(hasFile ? 'Parse with AI' : 'Select a file first'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstruction(IconData icon, String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconTile(icon),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppText.label.copyWith(
                    color: AppColors.title,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(description, style: AppText.caption),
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
    'basic_info': Icons.person_outline_rounded,
    'personal_details': Icons.badge_outlined,
    'professional_profile': Icons.work_outline_rounded,
    'work_experience': Icons.business_center_outlined,
    'education': Icons.school_outlined,
    'skills': Icons.code_rounded,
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
    // Marks use brand-600 / warning; the number uses the readable text shade.
    final ringColor = isComplete ? AppColors.brand600 : AppColors.warning;
    final pctColor = isComplete ? AppColors.brand950 : AppColors.warningText;
    final hasBreakdown = breakdown != null && breakdown.sections.isNotEmpty;

    return _Card(
      child: InkWell(
        onTap: (!isComplete && hasBreakdown) ? _toggle : null,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s16),
          child: AnimatedBuilder(
            animation: _anim,
            builder: (context, child) {
              final collapsed = _anim.value == 0.0;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header: title + chevron + circular ring ──
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Profile completion',
                                style: AppText.subtitle),
                            Text(
                              isComplete
                                  ? 'Your profile is complete'
                                  : 'Complete your profile to get noticed',
                              style: AppText.caption,
                            ),
                          ],
                        ),
                      ),
                      if (hasBreakdown && !isComplete) ...[
                        const SizedBox(width: AppSpacing.s8),
                        Transform.rotate(
                          angle: _anim.value * math.pi,
                          child: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                      const SizedBox(width: AppSpacing.s8),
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
                              style: AppText.caption.copyWith(
                                color: pctColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  // ── Overall progress bar ──
                  const SizedBox(height: AppSpacing.s12),
                  Stack(
                    children: [
                      Container(
                        height: 6,
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          color: AppColors.sunken,
                          borderRadius: AppRadius.fullAll,
                        ),
                      ),
                      _AnimatedProgressFill(progress: pct / 100.0),
                    ],
                  ),
                  // ── Tap hint (collapsed + not complete + has breakdown) ──
                  if (hasBreakdown && !isComplete && collapsed) ...[
                    const SizedBox(height: AppSpacing.s8),
                    const Row(
                      children: [
                        Icon(Icons.touch_app_outlined,
                            size: 14, color: AppColors.muted),
                        SizedBox(width: AppSpacing.s4),
                        Text("Tap to see what's left", style: AppText.caption),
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
                      const SizedBox(height: AppSpacing.s16),
                      const Divider(height: 1),
                      const SizedBox(height: AppSpacing.s12),
                      ...breakdown.sections.map((s) {
                        final icon =
                            _sectionIcons[s.key] ?? Icons.circle_outlined;
                        final barColor = s.isComplete
                            ? AppColors.brand600
                            : s.percentage > 0
                                ? AppColors.warning
                                : AppColors.subtle;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.s12),
                          child: Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: const BoxDecoration(
                                  color: AppColors.sunken,
                                  borderRadius: AppRadius.smAll,
                                ),
                                child: Icon(
                                  icon,
                                  size: 16,
                                  color: s.isComplete
                                      ? AppColors.brand950
                                      : AppColors.muted,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.s12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            s.label,
                                            style: AppText.label.copyWith(
                                                color: AppColors.title),
                                          ),
                                        ),
                                        if (s.isComplete)
                                          const Icon(
                                            Icons.check_circle_rounded,
                                            size: 16,
                                            color: AppColors.success,
                                          )
                                        else
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: AppSpacing.s8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: s.percentage > 0
                                                  ? AppColors.warningSoft
                                                  : AppColors.sunken,
                                              borderRadius: AppRadius.fullAll,
                                            ),
                                            child: Text(
                                              '${s.percentage}%',
                                              style: AppText.micro.copyWith(
                                                color: s.percentage > 0
                                                    ? AppColors.warningText
                                                    : AppColors.muted,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.s4),
                                    ClipRRect(
                                      borderRadius: AppRadius.fullAll,
                                      child: LinearProgressIndicator(
                                        value: s.percentage / 100.0,
                                        minHeight: 4,
                                        backgroundColor: AppColors.sunken,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          barColor,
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
      duration: const Duration(milliseconds: 400),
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
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.brand600,
              borderRadius: AppRadius.fullAll,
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
        ..color = AppColors.sunken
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
    final ok = await _confirmDestructive(
      context,
      title: 'Remove your photo?',
      message: 'Your profile will show your initial instead.',
      action: 'Remove',
    );
    if (!ok || !mounted) return;
    final err = await ref.read(profileProvider.notifier).deleteAvatar();
    if (!mounted) return;
    if (err != null) {
      context.showErrorSnackBar(err);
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
    final typedName = _fullNameCtrl.text.trim();
    final name =
        typedName.isNotEmpty ? typedName : (widget.user?.name ?? '');
    final hasPhoto =
        _imagePath != null || widget.profile?.profileImage != null;

    return _FormPage(
      title: 'Personal info',
      loading: _loading,
      error: _error,
      onSave: _save,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile photo
          Center(
            child: Semantics(
              button: true,
              label: 'Change profile photo',
              child: GestureDetector(
                onTap: _pickImage,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _Avatar(
                      size: 88,
                      name: name,
                      imageUrl: widget.profile?.profileImage,
                      filePath: _imagePath,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: AppColors.brand950,
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: AppColors.surface, width: 2),
                        ),
                        child: const Icon(
                          Icons.photo_camera_outlined,
                          size: 16,
                          color: AppColors.surface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          const Center(
            child: Text('Tap to change photo', style: AppText.caption),
          ),
          if (hasPhoto)
            Center(
              child: TextButton(
                onPressed: _removePhoto,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.errorText,
                ),
                child: const Text('Remove photo'),
              ),
            ),
          const SizedBox(height: AppSpacing.s24),

          // Basic information
          _sectionLabel('Basic information'),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _fullNameCtrl,
            decoration: _inputDec(rules.label('full_name', 'Full name')),
          ),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: _inputDec(rules.label('phone_number', 'Phone number')),
          ),
          const SizedBox(height: AppSpacing.s12),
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
          const SizedBox(height: AppSpacing.s12),
          _DateField(
            label: rules.label('date_of_birth', 'Date of birth'),
            date: _dateOfBirth,
            onTap: _pickDob,
          ),

          const SizedBox(height: AppSpacing.s32),

          // Professional details
          _sectionLabel('Professional details'),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _headlineCtrl,
            decoration: _inputDec(
                rules.label('professional_headline', 'Professional headline')),
          ),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _jobTitleCtrl,
            decoration: _inputDec(
                rules.label('current_job_title', 'Current job title')),
          ),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _companyCtrl,
            decoration:
                _inputDec(rules.label('current_company', 'Current company')),
          ),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _yearsCtrl,
            keyboardType: TextInputType.number,
            decoration: _inputDec(
                rules.label('years_of_experience', 'Years of experience')),
          ),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _currentSalaryCtrl,
            keyboardType: TextInputType.number,
            decoration: _inputDec(
                rules.label('current_salary', 'Current salary (monthly)')),
          ),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _expectedSalaryCtrl,
            keyboardType: TextInputType.number,
            decoration: _inputDec(
                rules.label('expected_salary', 'Expected salary (monthly)')),
          ),

          const SizedBox(height: AppSpacing.s32),

          // Location
          _sectionLabel('Location'),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _addressCtrl,
            decoration: _inputDec(rules.label('address', 'Address')),
          ),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _cityCtrl,
            decoration: _inputDec(rules.label('city', 'City')),
          ),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _stateCtrl,
            decoration: _inputDec(rules.label('state', 'State / province')),
          ),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _zipCtrl,
            decoration: _inputDec(rules.label('zip_code', 'ZIP code')),
          ),

          const SizedBox(height: AppSpacing.s32),

          // Social links
          _sectionLabel(rules.label('profile_urls', 'Social links')),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _linkedinCtrl,
            keyboardType: TextInputType.url,
            decoration: _inputDec('LinkedIn URL'),
          ),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _githubCtrl,
            keyboardType: TextInputType.url,
            decoration: _inputDec('GitHub URL'),
          ),
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _portfolioCtrl,
            keyboardType: TextInputType.url,
            decoration: _inputDec('Portfolio URL'),
          ),

          const SizedBox(height: AppSpacing.s32),

          // Preferences
          _sectionLabel('Preferences'),
          const SizedBox(height: AppSpacing.s12),
          _labelText(
            rules.label('preferred_job_types', 'Preferred job types'),
            style: AppText.label,
          ),
          const SizedBox(height: AppSpacing.s4),
          Wrap(
            spacing: AppSpacing.s8,
            children: _jobTypeOptions.map((label) {
              final value = _jobTypeLabelToValue[label]!;
              final selected = _preferredJobTypes.contains(value);
              return FilterChip(
                label: Text(label),
                labelStyle: AppText.label.copyWith(
                  color: selected ? AppColors.brand950 : AppColors.body,
                ),
                selected: selected,
                onSelected: (v) => setState(() {
                  if (v) {
                    _preferredJobTypes.add(value);
                  } else {
                    _preferredJobTypes.remove(value);
                  }
                }),
                selectedColor: AppColors.brand50,
                checkmarkColor: AppColors.brand950,
                backgroundColor: AppColors.surface,
                side: BorderSide(
                  color: selected ? AppColors.brand600 : AppColors.borderStrong,
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: AppSpacing.s16),
          _labelText(
            rules.label('preferred_locations', 'Preferred locations'),
            style: AppText.label,
          ),
          const SizedBox(height: AppSpacing.s4),
          if (_preferredLocations.isNotEmpty) ...[
            Wrap(
              spacing: AppSpacing.s8,
              children: _preferredLocations
                  .map(
                    (loc) => _TagChip(
                      label: loc,
                      onRemove: () =>
                          setState(() => _preferredLocations.remove(loc)),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: AppSpacing.s8),
          ],
          _AddTagRow(
            controller: _locationInputCtrl,
            label: 'Add location, press Enter',
            onAdd: _addLocation,
          ),
        ],
      ),
    );
  }
}

Widget _sectionLabel(String text) => _labelText(text, style: AppText.title);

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
    const divider = Divider(height: 1, indent: _rowIndent);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(
                AppSpacing.s16, AppSpacing.s16, AppSpacing.s16, AppSpacing.s4),
            child: Text('My activity', style: AppText.subtitle),
          ),
          _ActivityRow(
            icon: Icons.send_outlined,
            label: 'Applied jobs',
            subtitle: appliedCount == null
                ? null
                : appliedCount == 0
                    ? 'No applications yet'
                    : '$appliedCount application${appliedCount == 1 ? '' : 's'}',
            onTap: onAppliedTap,
          ),
          divider,
          _ActivityRow(
            icon: Icons.bookmark_border_rounded,
            label: 'Saved jobs',
            subtitle: savedCount == null
                ? null
                : savedCount == 0
                    ? 'No saved jobs yet'
                    : '$savedCount job${savedCount == 1 ? '' : 's'} saved',
            onTap: onSavedTap,
          ),
          divider,
          _ActivityRow(
            icon: Icons.business_outlined,
            label: 'Following',
            subtitle: followingCount == null
                ? null
                : followingCount == 0
                    ? 'Not following any companies'
                    : 'Following $followingCount ${followingCount == 1 ? 'company' : 'companies'}',
            onTap: onFollowingTap,
          ),
          divider,
          _ActivityRow(
            icon: Icons.bookmarks_outlined,
            label: 'Saved companies',
            subtitle: 'View companies you saved',
            onTap: onSavedCompaniesTap,
          ),
        ],
      ),
    );
  }
}

/// Navigation row: icon tile, title, one line of detail, chevron.
class _ActivityRow extends StatelessWidget {
  final IconData icon;
  final String label;

  /// Null while the count is loading (a skeleton line shows instead).
  final String? subtitle;
  final VoidCallback onTap;

  const _ActivityRow({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s12,
        ),
        child: Row(
          children: [
            _IconTile(icon),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppText.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle == null)
                    const Padding(
                      padding: EdgeInsets.only(top: AppSpacing.s4, bottom: 3),
                      child: SkeletonBox(width: 96, height: 12),
                    )
                  else
                    Text(
                      subtitle!,
                      style: AppText.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: AppColors.muted, size: 20),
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
    return _Card(
      child: _ActivityRow(
        icon: Icons.description_outlined,
        label: 'Resumes',
        subtitle: count == 0
            ? 'No resumes uploaded yet'
            : '$count resume${count == 1 ? '' : 's'} uploaded',
        onTap: onTap,
      ),
    );
  }
}
