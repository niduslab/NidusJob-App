import 'package:nidusjob_mobile/src/widgets/app_blocks.dart';

/// Match bands shown to job seekers; the web's cut-offs (user guide 5.10).
enum MatchTier {
  excellent('Excellent', '90%+', AppTone.success),
  good('Good', '70–89%', AppTone.brand),
  partial('Partial', '50–69%', AppTone.warning),
  low('Low', 'Below 50%', AppTone.error);

  final String label;
  final String range;
  final AppTone tone;
  const MatchTier(this.label, this.range, this.tone);

  static MatchTier of(int? percent) {
    final s = percent ?? 0;
    if (s >= 90) return excellent;
    if (s >= 70) return good;
    if (s >= 50) return partial;
    return low;
  }
}

/// How the recommended list is ordered (web: Sort by).
enum RecommendedSort {
  match('Best match'),
  newest('Newest first'),
  applicants('Fewest applicants');

  final String label;
  const RecommendedSort(this.label);
}
