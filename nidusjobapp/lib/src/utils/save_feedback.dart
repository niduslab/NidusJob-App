import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nidusjob_mobile/src/features/companies/view/saved_companies_view.dart';
import 'package:nidusjob_mobile/src/features/saved_jobs/view/saved_jobs_view.dart';
import 'package:nidusjob_mobile/src/utils/snack_utils.dart';

enum SavedThing { job, company }

/// Toast after a bookmark tap succeeds — same wording everywhere.
///
/// - saved   → "Job saved" / "Company saved" + **View** (opens the saved list,
///             so people learn where saved items live). Pass `showView: false`
///             when already on that list.
/// - removed → "Removed from saved jobs/companies" + **Undo** when [onUndo]
///             is given (protects against accidental taps).
///
/// Errors are not handled here — callers keep showing their error toast.
extension SaveFeedback on BuildContext {
  void showSaveToast({
    required SavedThing thing,
    required bool saved,
    VoidCallback? onUndo,
    bool showView = true,
  }) {
    if (!mounted) return;
    final isJob = thing == SavedThing.job;
    if (saved) {
      // Grab the router now: the toast can outlive this widget.
      final router = GoRouter.maybeOf(this);
      final route =
          isJob ? SavedJobsView.routePath : SavedCompaniesView.routePath;
      showSuccessSnackBar(
        isJob ? 'Job saved' : 'Company saved',
        action: showView && router != null
            ? SnackBarAction(label: 'View', onPressed: () => router.push(route))
            : null,
      );
    } else {
      showInfoSnackBar(
        isJob ? 'Removed from saved jobs' : 'Removed from saved companies',
        action: onUndo == null
            ? null
            : SnackBarAction(label: 'Undo', onPressed: onUndo),
      );
    }
  }
}
