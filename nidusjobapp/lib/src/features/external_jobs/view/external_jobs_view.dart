import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';
import 'package:nidusjob_mobile/src/const/app_colors.dart';
import 'package:nidusjob_mobile/src/const/app_text.dart';
import 'package:nidusjob_mobile/src/const/app_tokens.dart';
import 'package:nidusjob_mobile/src/features/external_jobs/model/external_job_model.dart';
import 'package:nidusjob_mobile/src/features/external_jobs/provider/external_jobs_provider.dart';
import 'package:nidusjob_mobile/src/features/jobs/view/job_card.dart';
import 'package:nidusjob_mobile/src/utils/paginated_list.dart';
import 'package:nidusjob_mobile/src/utils/search_debounce.dart';
import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';
import 'package:nidusjob_mobile/src/widgets/app_states.dart';
import 'package:nidusjob_mobile/src/widgets/search_app_header.dart';
import 'package:url_launcher/url_launcher.dart';

class ExternalJobsView extends ConsumerStatefulWidget {
  const ExternalJobsView({super.key});

  static const routePath = '/jobs/external';

  @override
  ConsumerState<ExternalJobsView> createState() => _ExternalJobsViewState();
}

class _ExternalJobsViewState extends ConsumerState<ExternalJobsView>
    with SearchDebounceMixin {
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(externalJobsProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      ref.read(externalJobsProvider.notifier).loadMore();
    }
  }

  void _onSearchChanged(String value) {
    debounceSearch(value, ref.read(externalJobsProvider.notifier).setSearch);
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      context.showErrorSnackBar('Could not open the link');
    }
  }

  Future<void> _deleteJob(ExternalJobModel job) async {
    final confirmed = await confirmDestructive(
      context,
      title: 'Remove saved job?',
      message: 'Remove "${job.jobTitle}" at ${job.companyName} from your '
          'external jobs?',
      action: 'Remove',
    );
    if (confirmed && mounted) {
      final err =
          await ref.read(externalJobsProvider.notifier).removeJob(job.id);
      if (err != null && mounted) {
        context.showErrorSnackBar(err);
      }
    }
  }

  Future<void> _showAddSheet() async {
    final added = await _AddExternalJobSheet.show(context);
    if (added == true && mounted) {
      context.showSuccessSnackBar('External job saved');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(externalJobsProvider);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: SearchAppHeader(
        title: 'External jobs',
        hintText: 'Search external jobs…',
        controller: _searchCtrl,
        onChanged: _onSearchChanged,
        onClear: () {
          _searchCtrl.clear();
          ref.read(externalJobsProvider.notifier).setSearch('');
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddSheet,
        tooltip: 'Save an external job',
        child: const Icon(Icons.add_rounded),
      ),
      body: _buildBody(state),
    );
  }

  Widget _buildBody(BackendPaginatedState<ExternalJobModel> state) {
    if (state.isLoading) return const JobListSkeleton(count: 3);
    if (state.error != null && state.items.isEmpty) {
      return AppErrorState(
        message: state.error!,
        onRetry: () => ref.read(externalJobsProvider.notifier).refresh(),
      );
    }
    if (state.items.isEmpty) {
      return state.search.isEmpty
          ? AppEmptyState(
              icon: Icons.open_in_new_rounded,
              title: 'No external jobs saved',
              message: 'Save jobs from LinkedIn, Indeed and other sites to '
                  'keep them in one place.',
              actionLabel: 'Add a job',
              onAction: _showAddSheet,
            )
          : AppEmptyState(
              icon: Icons.search_off_rounded,
              title: 'No results for "${state.search}"',
              message: 'Try a different search term.',
            );
    }

    return RefreshIndicator(
      color: AppColors.brand950,
      onRefresh: () => ref.read(externalJobsProvider.notifier).refresh(),
      child: ListView.builder(
        controller: _scrollCtrl,
        padding: EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s12,
            AppSpacing.s16, 100 + MediaQuery.paddingOf(context).bottom),
        itemCount: state.items.length + (state.isLoadingMore ? 1 : 0) + 1,
        itemBuilder: (ctx, i) {
          // Count header row
          if (i == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s12),
              child: Text(
                '${state.items.length}${state.hasMore ? '+' : ''} saved',
                style: AppText.caption,
              ),
            );
          }
          final idx = i - 1;
          if (idx == state.items.length) return const JobCardSkeleton();
          return _ExternalJobCard(
            job: state.items[idx],
            onTap: () => _openUrl(state.items[idx].originalJobUrl),
            onDelete: () => _deleteJob(state.items[idx]),
          );
        },
      ),
    );
  }
}

// ── Add external job sheet ────────────────────────────────────────────────────

class _AddExternalJobSheet extends ConsumerStatefulWidget {
  const _AddExternalJobSheet();

  static Future<bool?> show(BuildContext context) {
    final container = ProviderScope.containerOf(context);
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => UncontrolledProviderScope(
        container: container,
        child: const _AddExternalJobSheet(),
      ),
    );
  }

  @override
  ConsumerState<_AddExternalJobSheet> createState() =>
      _AddExternalJobSheetState();
}

class _AddExternalJobSheetState extends ConsumerState<_AddExternalJobSheet> {
  final _titleCtrl = TextEditingController();
  final _companyCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _companyCtrl.dispose();
    _urlCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    final err = await ref.read(externalJobsProvider.notifier).addJob(
          jobTitle: _titleCtrl.text.trim(),
          originalJobUrl: _urlCtrl.text.trim(),
          companyName: _companyCtrl.text.trim(),
          jobDescription:
              _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
        );
    if (!mounted) return;
    if (err != null) {
      setState(() => _isSubmitting = false);
      context.showErrorSnackBar(err);
    } else {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollCtrl) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius:
                BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
          ),
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.s12),
                child: AppSheetHandle(),
              ),
              // Scrollable form
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollCtrl,
                  padding: EdgeInsets.fromLTRB(AppSpacing.s24, AppSpacing.s16,
                      AppSpacing.s24, AppSpacing.s24 + bottomInset),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header
                        const Row(
                          children: [
                            AppIconTile(Icons.open_in_new_rounded),
                            SizedBox(width: AppSpacing.s12),
                            Expanded(
                              child: Text('Save an external job',
                                  style: AppText.title),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.s8),
                        const Text(
                          'Save up to 5 jobs from any other job site.',
                          style: AppText.caption,
                        ),
                        const SizedBox(height: AppSpacing.s24),
                        _FormField(
                          controller: _titleCtrl,
                          label: 'Job title',
                          hint: 'e.g. Senior Flutter Developer',
                          icon: Icons.work_outline_rounded,
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: AppSpacing.s16),
                        _FormField(
                          controller: _companyCtrl,
                          label: 'Company name',
                          hint: 'e.g. Google',
                          icon: Icons.business_outlined,
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: AppSpacing.s16),
                        _FormField(
                          controller: _urlCtrl,
                          label: 'Job link',
                          hint: 'https://linkedin.com/jobs/…',
                          icon: Icons.link_rounded,
                          keyboardType: TextInputType.url,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Required';
                            final uri = Uri.tryParse(v.trim());
                            if (uri == null || !uri.hasScheme) {
                              return 'Enter a valid link (starting with https://)';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.s16),
                        _FormField(
                          controller: _descCtrl,
                          label: 'Description (optional)',
                          hint: 'Paste the job description…',
                          icon: Icons.description_outlined,
                          maxLines: 3,
                        ),
                        const SizedBox(height: AppSpacing.s24),
                        FilledButton(
                          onPressed: _isSubmitting ? null : _submit,
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      color: AppColors.surface,
                                      strokeWidth: 2),
                                )
                              : const Text('Save job'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Labelled form field: `label` above, `sunken` field, `brand600` focus
/// ring, `errorText` on error.
class _FormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final int maxLines;

  const _FormField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.validator,
    this.keyboardType,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color? c, [double w = 1]) => OutlineInputBorder(
          borderRadius: AppRadius.mdAll,
          borderSide: c == null ? BorderSide.none : BorderSide(color: c, width: w),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppText.label
              .copyWith(color: AppColors.title, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: AppSpacing.s8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          style: AppText.body.copyWith(color: AppColors.title),
          inputFormatters: keyboardType == TextInputType.url
              ? [FilteringTextInputFormatter.deny(RegExp(r'\s'))]
              : null,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppText.body.copyWith(color: AppColors.subtle),
            prefixIcon: Icon(icon, size: 20, color: AppColors.muted),
            filled: true,
            fillColor: AppColors.sunken,
            contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s12, vertical: AppSpacing.s12),
            border: border(null),
            enabledBorder: border(null),
            errorBorder: border(AppColors.errorText),
            focusedErrorBorder: border(AppColors.errorText, 1.5),
            focusedBorder: border(AppColors.brand600, 1.5),
          ),
        ),
      ],
    );
  }
}

// ── External job card ─────────────────────────────────────────────────────────

/// External job row (design system: job card): initial tile, title,
/// company, location + source site, neutral fact chips, skills. Tapping
/// the card opens the original posting.
class _ExternalJobCard extends StatelessWidget {
  final ExternalJobModel job;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _ExternalJobCard(
      {required this.job, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.s16, AppSpacing.s16, AppSpacing.s4, AppSpacing.s16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          JobCompanyLogo(url: null, name: job.companyName),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  job.jobTitle,
                  style: AppText.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  job.companyName,
                  style: AppText.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.s8),
                // Location + source site
                Row(
                  children: [
                    if (job.parsedLocation != null) ...[
                      const Icon(Icons.location_on_outlined,
                          size: 15, color: AppColors.muted),
                      const SizedBox(width: AppSpacing.s4),
                      Flexible(
                        child: Text(
                          job.parsedLocation!,
                          style: AppText.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s8),
                    ],
                    Flexible(child: _SourceChip(domain: job.urlDomain)),
                  ],
                ),
                // Job type + experience chips
                if (job.parsedJobType != null ||
                    job.parsedExperience != null) ...[
                  const SizedBox(height: AppSpacing.s8),
                  Wrap(
                    spacing: AppSpacing.s8,
                    runSpacing: AppSpacing.s8,
                    children: [
                      if (job.parsedJobType != null)
                        _MetaChip(
                          icon: Icons.work_outline_rounded,
                          label: job.parsedJobType!,
                        ),
                      if (job.parsedExperience != null)
                        _MetaChip(
                          icon: Icons.schedule_rounded,
                          label: job.parsedExperience!,
                        ),
                    ],
                  ),
                ],
                if (job.parsedSkills.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: job.parsedSkills
                          .take(3)
                          .map((s) => JobSkillChip(label: s))
                          .toList(),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 40,
                height: 40,
                child: Icon(Icons.open_in_new_rounded,
                    size: 20, color: AppColors.muted),
              ),
              IconButton(
                tooltip: 'Remove',
                onPressed: onDelete,
                visualDensity: VisualDensity.compact,
                constraints:
                    const BoxConstraints.tightFor(width: 40, height: 40),
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 20, color: AppColors.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Neutral fact chip with a small icon (`sunken`, `body`).
class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: 3),
      decoration: const BoxDecoration(
        color: AppColors.sunken,
        borderRadius: AppRadius.smAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.muted),
          const SizedBox(width: AppSpacing.s4),
          Text(label, style: AppText.label),
        ],
      ),
    );
  }
}

/// Where the job lives ("linkedin.com"): `brand700` link mark.
class _SourceChip extends StatelessWidget {
  final String domain;
  const _SourceChip({required this.domain});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.link_rounded, size: 15, color: AppColors.brand700),
        const SizedBox(width: AppSpacing.s4),
        Flexible(
          child: Text(
            domain,
            style: AppText.caption.copyWith(
                color: AppColors.brand700, fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
