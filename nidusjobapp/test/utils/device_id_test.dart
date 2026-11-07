import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/utils/device_id.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('device id is a v4 UUID and stays the same across calls', () async {
    SharedPreferences.setMockInitialValues({});
    final first = await getDeviceId();
    final second = await getDeviceId();
    expect(first, isNotNull);
    expect(second, first);
    expect(
      RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')
          .hasMatch(first!),
      isTrue,
    );
  });
}
