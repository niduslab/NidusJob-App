import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nidusjob_mobile/src/features/app_version/repository/app_version_repository.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

final appVersionRepositoryProvider = Provider<AppVersionRepository>(
  (ref) => AppVersionRepository(dio: ref.read(dioProvider)),
);
