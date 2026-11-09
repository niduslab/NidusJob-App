import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nidusjob_mobile/src/features/companies/model/company_model.dart';
import 'package:nidusjob_mobile/src/features/companies/view/company_detail_view.dart';
import 'package:nidusjob_mobile/src/network/dio_provider.dart';

/// Real shape of `GET /auth/profile/company/{slug}/` (trimmed).
const _detail = {
  'success': true,
  'data': {
    'company_id': 238,
    'company_slug': 'nidus-job',
    'company_name': 'Nidus Job With A Fairly Long Company Name Ltd',
    'company_logo': null,
    'company_cover_image': null,
    'company_description':
        '<p>At NidusJob, we believe finding the right job shouldn’t be complicated. '
            'That’s why we’ve built an AI-powered platform that understands your goals, '
            'skills and preferences, then connects you with the right opportunities.</p>'
            '<p>Second paragraph about the company culture and the team.</p>'
            '<p>Third paragraph so the text is long enough to collapse.</p>',
    'location': 'Dhaka, Dhaka Division, 1212, Bangladesh',
    'company_size': '11-50',
    'founded': 2024,
    'industry': 'it_software',
    'social_urls': {
      'website': 'https://nidusjob.com',
      'linkedin': 'https://www.linkedin.com/company/nidusjob',
      'facebook': 'https://www.facebook.com/nidusjob',
      'twitter': 'https://twitter.com/nidusjob',
    },
    'mission': '<p>To revolutionize the job market by combining AI with '
        'human-centered design.</p>',
    'benefits_list': [
      'Competitive Salary',
      'Dynamic and Innovative Work Environment',
      'Career Growth & Development Opportunities',
      'Weekly Holiday',
      'Performance Bonuses',
      'Sick Leave',
    ],
    'applicant_instructions': '<p>We welcome applications from passionate and '
        'talented individuals. Only shortlisted candidates will be contacted.</p>',
    'major_achievements': '<p>Served over 500+ clients since founding | Awarded '
        'Best Employer 2023 | Expanded to 2 countries | Achieved 95% client '
        'satisfaction rate | Completed 100+ successful projects.</p>',
    'memberships': '<p>BASIS, Dhaka Chamber of Commerce and Industry (DCCI), '
        'Bangladesh Association of Software and Information Services (BASIS), '
        'ICT Division Partner</p>',
    'open_positions': 57,
    'company_url': 'https://nidusjob.com',
    'headquarters_location':
        'Ga 27/4, Shahjadpur, 4th Floor (West) Gulshan, Dhaka, Bangladesh, 1212',
    'company_type': 'private',
    'followers_count': 19,
    'is_following': false,
    'is_verified': true,
  },
};

class _FakeAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final body = options.path.contains('/auth/profile/company/')
        ? _detail
        : {'success': true, 'data': [], 'results': [], 'count': 0};
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  Future<void> pumpPage(WidgetTester t, Size size) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'))
      ..httpClientAdapter = _FakeAdapter();
    await t.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(dio)],
        child: MaterialApp(
          home: CompanyDetailView(
            company: CompanyModel(
              id: 238,
              slug: 'nidus-job',
              name: 'Nidus Job',
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  for (final size in const [Size(360, 740), Size(412, 900)]) {
    testWidgets('about tab renders every section without overflow at $size',
        (t) async {
      await pumpPage(t, size);

      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Followers'), findsOneWidget);
      expect(find.text('19'), findsOneWidget);
      expect(find.text('Jobs (57)'), findsOneWidget);
      expect(find.byTooltip('Verified Company'), findsOneWidget);

      // Scroll through the whole tab — any overflow throws.
      final aboutList = find.byType(ListView).first;
      final list = find
          .descendant(of: aboutList, matching: find.byType(Scrollable))
          .first;
      // In page order. Achievements split on "|" into rows; memberships
      // into chips (a comma inside "(…)" doesn't split). The list is lazy,
      // so each text is checked when scrolled into view.
      for (final text in [
        'About',
        'Mission',
        'Perks & benefits',
        'Major achievements',
        'Awarded Best Employer 2023',
        'Completed 100+ successful projects.',
        'Memberships',
        'Dhaka Chamber of Commerce and Industry (DCCI)',
        'ICT Division Partner',
        'How to apply',
        'Connect',
        'Website',
        'LinkedIn',
        'Facebook',
        'Twitter',
      ]) {
        final inList =
            find.descendant(of: aboutList, matching: find.text(text));
        await t.scrollUntilVisible(inList, 150, scrollable: list);
        expect(inList, findsOneWidget, reason: text);
      }
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('follow button toggles to Following', (t) async {
    await pumpPage(t, const Size(390, 844));
    await t.tap(find.text('Follow company'));
    await t.pumpAndSettle();
    expect(find.text('Following'), findsOneWidget);
  });
}
