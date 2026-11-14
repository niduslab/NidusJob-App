import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/auth/model/account_options.dart';
import 'package:nidusjob_mobile/src/features/auth/repository/auth_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

/// Settings → Deactivate / Delete: password or typed word, confirm words.
final accountOptionsProvider =
    FutureProvider.autoDispose<AccountOptions>((ref) async {
  final repo = AuthRepository(
    dio: ref.watch(dioProvider),
    cookieJar: ref.watch(cookieJarProvider),
  );
  final result = await repo.getAccountOptions();
  return result.fold((f) => throw f.message, (o) => o);
});
