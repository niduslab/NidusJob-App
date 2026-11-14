class Failure {
  final String message;
  final String? code;
  final StackTrace? stackTrace;

  /// Extra value that goes with [code] (e.g. the reactivation token that
  /// comes with ACCOUNT_DEACTIVATED).
  final Object? data;
  const Failure({required this.message, this.code, this.stackTrace, this.data});
}
