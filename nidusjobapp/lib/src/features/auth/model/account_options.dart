/// What the signed-in job seeker can do with their own account
/// (`GET /auth/account/deactivate/`; web `services/auth/account.ts`).
///
/// Deactivate = a reversible break (signing in again offers Reactivate).
/// Delete = the account is closed; NidusJob keeps a record (support can
/// restore it) and the email is free for a new sign-up.
class AccountOptions {
  final bool canDeactivate;

  /// False for Google / LinkedIn-only accounts: they confirm by typing a word.
  final bool hasPassword;
  final String deactivateWord;
  final String deleteWord;

  const AccountOptions({
    this.canDeactivate = true,
    this.hasPassword = true,
    this.deactivateWord = 'DEACTIVATE',
    this.deleteWord = 'DELETE',
  });

  factory AccountOptions.fromJson(Map<String, dynamic> j) {
    final words = j['confirm_words'];
    String word(String key, String fallback) {
      final v = words is Map ? words[key]?.toString().trim() ?? '' : '';
      return v.isEmpty ? fallback : v.toUpperCase();
    }

    return AccountOptions(
      canDeactivate: j['can_deactivate'] != false,
      hasPassword: j['has_password'] != false,
      deactivateWord: word('deactivate', 'DEACTIVATE'),
      deleteWord: word('delete', 'DELETE'),
    );
  }
}

/// How the user confirms: their password, or the typed word (social-only
/// accounts). [reason] is optional.
class AccountConfirm {
  final String? password;
  final String? confirmText;
  final String? reason;

  const AccountConfirm({this.password, this.confirmText, this.reason});

  Map<String, dynamic> toJson() => {
        if (password != null && password!.isNotEmpty) 'password': password,
        if (confirmText != null && confirmText!.isNotEmpty)
          'confirm_text': confirmText,
        if (reason != null && reason!.trim().isNotEmpty) 'reason': reason!.trim(),
      };
}
