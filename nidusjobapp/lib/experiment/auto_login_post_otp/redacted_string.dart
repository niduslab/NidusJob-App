/// Wraps a sensitive string so it can never be serialised into crash logs,
/// debug output, or any [toString] call. The raw value is only accessible
/// via [value] — callers are expected to read it once, use it, and let the
/// object go out of scope immediately.
class RedactedString {
  final String _value;

  const RedactedString(this._value);

  /// The actual sensitive value. Read once, then discard the reference.
  String get value => _value;

  /// Always returns '[REDACTED]' so crash reporters, print statements, and
  /// Flutter's error widgets can never capture the real content.
  @override
  String toString() => '[REDACTED]';
}
