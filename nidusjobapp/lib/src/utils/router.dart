import 'package:nidusjob_mobile/src/features/feed/view/feed_view.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

GoRouter goRouter(Ref ref) => GoRouter(
  routes: [GoRoute(path: '/', builder: (context, state) => const FeedView())],
);
