import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class SportsApiRepository {
  SportsApiRepository({http.Client? client, String? apiKey, String? baseUrl})
    : _client = client ?? http.Client(),
      _apiKey = (apiKey ?? _debugKey).trim(),
      _proxy = (baseUrl ?? const String.fromEnvironment('SPORTS_API_BASE_URL'))
          .trim();

  static const _debugKey = kDebugMode
      ? String.fromEnvironment('SPORTS_API_KEY')
      : '';
  static final _iccCompetition = RegExp(
    r'\bICC\b|\bWorld Test Championship\b',
    caseSensitive: false,
  );
  final http.Client _client;
  final String _apiKey;
  final String _proxy;

  bool get isConfigured => _proxy.isNotEmpty || _apiKey.isNotEmpty;

  Future<List<Map<String, dynamic>>> fetchLiveScores() async {
    final response = await _get('livescores', const {'sport': 'cricket'});
    return _listFromResponse(response);
  }

  Future<List<Map<String, dynamic>>> fetchIccFixtures({
    required DateTime startDate,
    int days = 7,
  }) async {
    final fixtures = <Map<String, dynamic>>[];
    final seenIds = <int>{};
    final utc = startDate.toUtc();
    for (var index = 0; index < days; index++) {
      final day = utc
          .add(Duration(days: index))
          .toIso8601String()
          .split('T')
          .first;
      final cursors = <String>{};
      String? cursor;
      do {
        final response = await _get('fixtures/summary', {
          'sport': 'cricket',
          'date': day,
          'cursor': ?cursor,
        });
        final meta = response['meta'];
        if (meta is Map && meta['complete'] == false) {
          throw const SportsApiException(
            'The fixture feed is incomplete. Try again shortly.',
          );
        }
        for (final fixture in _listFromResponse(response)) {
          final league = fixture['league'];
          final id = fixture['id'];
          if (league is Map &&
              _iccCompetition.hasMatch('${league['name'] ?? ''}') &&
              id is int &&
              seenIds.add(id)) {
            fixtures.add(fixture);
          }
        }
        cursor = meta is Map ? meta['nextCursor'] as String? : null;
      } while (cursor != null && cursors.add(cursor));
      if (cursor != null) {
        throw const FormatException(
          'SportsAPI returned repeated fixture pages.',
        );
      }
    }
    fixtures.sort(
      (first, second) => '${first['startTime'] ?? ''}'.compareTo(
        '${second['startTime'] ?? ''}',
      ),
    );
    return fixtures;
  }

  Future<Map<String, dynamic>> fetchScorecard(int fixtureId) async {
    if (fixtureId <= 0) {
      throw ArgumentError.value(fixtureId, 'fixtureId', 'Must be positive.');
    }
    final response = await _get('fixtures/$fixtureId/scorecard');
    final data = response['data'];
    if (data is! Map) {
      throw const FormatException('SportsAPI returned an invalid scorecard.');
    }
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> _get(
    String endpoint, [
    Map<String, String>? query,
  ]) async {
    if (!isConfigured) {
      throw StateError('The cricket feed has not been configured.');
    }
    final base = _proxy.isEmpty
        ? Uri.https('api.sportsapi.app', '/v2/')
        : Uri.parse(_proxy.endsWith('/') ? _proxy : '$_proxy/');
    final uri = base.resolve(endpoint).replace(queryParameters: query);
    final http.Response response;
    try {
      response = await _client
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              if (_proxy.isEmpty) 'Authorization': 'Bearer $_apiKey',
            },
          )
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const SportsApiException('The cricket feed timed out. Try again.');
    } on http.ClientException {
      throw const SportsApiException(
        'Could not connect to the cricket feed. Check your connection and try again.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = switch (response.statusCode) {
        401 => 'The cricket feed credentials are missing or invalid (401).',
        403 => 'The cricket feed denied access. Check the key permissions and plan (403).',
        429 => 'The cricket feed request limit was reached (429). Try again shortly.',
        _ =>
          'The cricket feed is unavailable (${response.statusCode}). Try again shortly.',
      };
      throw SportsApiException(message);
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('SportsAPI returned an invalid response.');
    }
    return decoded;
  }

  List<Map<String, dynamic>> _listFromResponse(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is! List) {
      throw const FormatException('SportsAPI returned an invalid match list.');
    }
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  void close() => _client.close();
}

class SportsApiException implements Exception {
  const SportsApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
