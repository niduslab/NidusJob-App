import 'dart:async';

import 'package:flutter/widgets.dart';

mixin SearchDebounceMixin<T extends StatefulWidget> on State<T> {
  Timer? _debounceTimer;

  static const _kDefaultDelay = Duration(milliseconds: 400);

  void debounceSearch(
    String value,
    void Function(String trimmed) onResult, {
    Duration delay = _kDefaultDelay,
  }) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(delay, () => onResult(value.trim()));
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
