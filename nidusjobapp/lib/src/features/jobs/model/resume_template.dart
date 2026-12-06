import 'dart:ui';

import 'package:nidusjob_mobile/src/const/app_colors.dart';

/// The AI resume's look. Each id maps 1:1 to a backend template
/// (`/ai/resume-builder/generate-pdf/`, `template`); same list as the web's
/// resumeTemplates.ts. Photo templates take an optional profile photo.
enum ResumeTemplate {
  minimal('Minimal ATS',
      'Clean single-column layout optimised for applicant tracking systems.',
      AppColors.resumeMinimal),
  modern('Modern Professional',
      'Accent colour bar with clean sans-serif headings.', AppColors.resumeModern),
  executive('Executive', 'Refined serif typography with generous spacing.',
      AppColors.resumeExecutive),
  creative('Creative', 'Subtle two-tone accents while staying ATS-friendly.',
      AppColors.resumeCreative),
  classic('Classic Corporate', 'Traditional centred header with divider rules.',
      AppColors.resumeClassic),
  finance('Finance', 'Modern executive design with a restrained wine accent.',
      AppColors.resumeFinance,
      fieldSpecific: true, photo: true),
  sales('Sales', 'Deep navy with a bronze accent.', AppColors.resumeSales,
      fieldSpecific: true, photo: true),
  marketing('Marketing', 'Vibrant teal accent.', AppColors.resumeMarketing,
      fieldSpecific: true, photo: true),
  government('Government', 'Formal serif layout.', AppColors.resumeGovernment,
      fieldSpecific: true, photo: true),
  federal('Federal (US)', 'Plain formal Times serif.', AppColors.resumeFederal,
      fieldSpecific: true, photo: true),
  software('Software Engineer',
      'Dark navy and slate grey with a subtle blue accent.', AppColors.resumeSoftware,
      fieldSpecific: true),
  datascience('Data Science', 'Analytical layout with a teal accent.',
      AppColors.resumeDataScience,
      fieldSpecific: true),
  product('Product Manager', 'Modern executive design with an indigo accent.',
      AppColors.resumeProduct,
      fieldSpecific: true),
  uiux('UI/UX Designer', 'Design-forward layout with a magenta accent.',
      AppColors.resumeUiUx,
      fieldSpecific: true);

  final String label;
  final String description;

  /// Swatch colour for the picker.
  final Color accent;
  final bool fieldSpecific;

  /// Takes an optional profile photo.
  final bool photo;

  const ResumeTemplate(this.label, this.description, this.accent,
      {this.fieldSpecific = false, this.photo = false});

  /// Reproduces the original single template.
  static const fallback = minimal;

  /// The id the backend expects.
  String get id => name;
}
