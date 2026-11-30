# ScoreX Home Screen

Flutter dashboard with live cricket scores, ICC fixtures, and match scorecards.
The dashboard uses the ScoreX brand assets and lists Tactics Soft first.

## Connect the cricket feed

For a local debug run, provide an active SportsAPI v2 key. Keep the define file
outside the project and set its JSON field to `"SPORTS_API_KEY"`.

```powershell
flutter run --dart-define-from-file=C:/path/to/scorex-dev.json
```

A release build uses an HTTPS backend. Rotate any credential previously shared
in chat, set the replacement as the server's `SPORTS_API_KEY` environment
variable, and run `python server/sports_proxy.py`. The proxy listens on
`127.0.0.1:8080`. Publish it through your HTTPS reverse proxy or API gateway
and set an appropriate request limit for your SportsAPI quota. For a web build,
serve the feed on the app's origin or configure CORS on the gateway.

```powershell
flutter build apk --dart-define=SPORTS_API_BASE_URL=https://YOUR_API_HOST/v2
```

| Feature | SportsAPI source and app behavior |
| --- | --- |
| Live scores | `GET /v2/livescores?sport=cricket`. The home card and Live scores tab refresh every minute while visible. An empty feed means there are no live matches in the provider's coverage. |
| ICC fixtures | `GET /v2/fixtures/summary` with cricket and a UTC date. The app checks today and the next six UTC days, follows each day's cursors, deduplicates matches, and displays times in the device's timezone. It includes competition names containing ICC or World Test Championship. |
| Scorecards | `GET /v2/fixtures/{id}/scorecard`. Innings appear once the provider has recorded play. |

The feed needs internet access, an active key, and a plan with sufficient quota.
HTTP 401 indicates missing or invalid credentials, 403 indicates access denied,
and 429 indicates the request limit has been reached. Use the refresh button
on the cricket screen after resolving a connection or feed error.

[SportsAPI cricket coverage](https://sportsapi.app/sports/cricket) ·
[Fixtures by date](https://sportsapi.app/docs/fixtures/summary) ·
[Scorecards](https://sportsapi.app/docs/fixtures/scorecard)

## Local development

Run `flutter pub get`, then `flutter run`. Run the tests with `flutter test`.

The Offline Scoring button opens the existing integration page in this
standalone project. Connect it to the full app's offline scoring screen when
integrating the dashboard.
