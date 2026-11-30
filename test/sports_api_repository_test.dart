import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:score_x_home_screen/services/sports_api_repository.dart';

void main() {
  test(
    'SportsAPI repository loads cricket data with the bearer header',
    () async {
      final requests = <http.BaseRequest>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path.endsWith('/livescores')) {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 1,
                  'home': {'name': 'A'},
                  'away': {'name': 'B'},
                },
              ],
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/fixtures/summary')) {
          if (request.url.queryParameters['cursor'] == 'next-page') {
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    'id': 2,
                    'league': {'name': 'ICC Champions Trophy'},
                  },
                  {
                    'id': 4,
                    'startTime': '2025-02-03T08:00:00.000Z',
                    'league': {'name': 'World Test Championship'},
                  },
                ],
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'meta': {'complete': true, 'nextCursor': 'next-page'},
              'data': [
                {
                  'id': 2,
                  'startTime': '2025-02-03T10:00:00.000Z',
                  'league': {'name': 'ICC Champions Trophy'},
                },
                {
                  'id': 3,
                  'league': {'name': 'Domestic League'},
                },
              ],
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/fixtures/2/scorecard')) {
          return http.Response(
            jsonEncode({
              'data': {
                'innings': [
                  {'runs': 120},
                ],
              },
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });
      final repository = SportsApiRepository(
        client: client,
        apiKey: 'test-key',
      );

      final liveScores = await repository.fetchLiveScores();
      final fixtures = await repository.fetchIccFixtures(
        startDate: DateTime.utc(2025, 2, 3),
        days: 1,
      );
      final scorecard = await repository.fetchScorecard(2);

      expect(liveScores, hasLength(1));
      expect(fixtures.map((fixture) => fixture['id']), [4, 2]);
      expect(scorecard['innings'], hasLength(1));
      expect(requests, hasLength(4));
      expect(
        requests.every(
          (request) => request.headers['Authorization'] == 'Bearer test-key',
        ),
        isTrue,
      );
      expect(requests.first.url.queryParameters['sport'], 'cricket');
      expect(requests[1].url.queryParameters['date'], '2025-02-03');
      expect(requests[2].url.queryParameters['cursor'], 'next-page');
    },
  );

  test('SportsAPI does not make requests without a configured key', () async {
    var requested = false;
    final repository = SportsApiRepository(
      client: MockClient((_) async {
        requested = true;
        return http.Response('{}', 200);
      }),
      apiKey: '',
    );

    expect(repository.isConfigured, isFalse);
    await expectLater(repository.fetchLiveScores(), throwsStateError);
    expect(requested, isFalse);
  });
}
