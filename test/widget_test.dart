import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:score_x_home_screen/home/home_bloc.dart';
import 'package:score_x_home_screen/home/home_page.dart';
import 'package:score_x_home_screen/main.dart';
import 'package:score_x_home_screen/services/sports_api_repository.dart';

void main() {
  testWidgets('home screen opens the offline scoring integration point', (
    tester,
  ) async {
    await tester.pumpWidget(const ScoreXApp());
    await tester.pumpAndSettle();

    expect(find.text('Offline Scoring'), findsOneWidget);
    await tester.tap(find.text('Open Now'));
    await tester.pumpAndSettle();

    expect(find.text('Offline Scoring'), findsOneWidget);
    expect(
      find.textContaining('Connect your existing offline-scoring screen'),
      findsOneWidget,
    );
  });

  testWidgets('ICC fixtures card opens the cricket hub', (tester) async {
    await tester.pumpWidget(const ScoreXApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('ICC\nfixtures'));
    await tester.pumpAndSettle();

    expect(find.text('Live scores'), findsOneWidget);
    expect(find.text('ICC fixtures'), findsOneWidget);
    expect(
      find.text('The cricket feed has not been configured.'),
      findsOneWidget,
    );
  });

  testWidgets('live scores and fixtures show feed data and open a scorecard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final requests = <Uri>[];
    final match = {
      'id': 42,
      'league': {'name': 'ICC Champions Trophy'},
      'home': {'name': 'Pakistan'},
      'away': {'name': 'New Zealand'},
      'homeScore': {
        'innings': {
          'inning1': {'runs': 128, 'wickets': 3, 'overs': 15.2},
        },
      },
      'awayScore': {'current': 167},
    };
    final repository = SportsApiRepository(
      baseUrl: 'https://scorex.example/v2',
      apiKey: 'test-key',
      client: MockClient((request) async {
        requests.add(request.url);
        expect(request.headers, isNot(contains('Authorization')));
        final data = request.url.path.endsWith('/scorecard')
            ? {
                'innings': [
                  {'battingTeam': match['home'], 'runs': 128, 'wickets': 3},
                ],
              }
            : [match];
        return http.Response(jsonEncode({'data': data}), 200);
      }),
    );
    addTearDown(repository.close);
    await tester.pumpWidget(
      BlocProvider(
        create: (_) =>
            HomeBloc(repository: repository)..add(const HomeStarted()),
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('128/3 (15.2 ov)'), findsOneWidget);
    await tester.tap(find.text('All scores'));
    await tester.pumpAndSettle();
    expect(find.text('Pakistan vs New Zealand'), findsOneWidget);
    expect(find.textContaining('128/3 (15.2 ov) vs 167'), findsOneWidget);
    expect(requests.any((uri) => uri.path.endsWith('/summary')), isFalse);

    await tester.tap(find.text('ICC fixtures'));
    await tester.pumpAndSettle();
    expect(find.text('Pakistan vs New Zealand'), findsOneWidget);
    expect(
      requests.where((uri) => uri.path.endsWith('/summary')),
      hasLength(7),
    );
    await tester.tap(find.text('Pakistan vs New Zealand'));
    await tester.pumpAndSettle();
    expect(find.text('Pakistan  128/3'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
