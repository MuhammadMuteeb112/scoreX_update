"""Serve ScoreX's three cricket reads with the SportsAPI key on the server."""

import argparse
import os
import re
from datetime import date, timedelta
from functools import lru_cache
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from time import monotonic
from urllib.error import HTTPError, URLError
from urllib.parse import parse_qs, urlencode, urlsplit
from urllib.request import Request, urlopen


def upstream_path(target):
    url = urlsplit(target)
    query = parse_qs(url.query, max_num_fields=4)
    if url.path == "/v2/livescores" and query == {"sport": ["cricket"]}:
        return "/v2/livescores?sport=cricket", 30
    if re.fullmatch(r"/v2/fixtures/[1-9][0-9]{0,14}/scorecard", url.path) and not query:
        return url.path, 15
    if url.path != "/v2/fixtures/summary" or not query.keys() <= {"sport", "date", "tz", "cursor"}:
        raise ValueError()
    if query.get("sport") != ["cricket"] or "date" not in query:
        raise ValueError()
    if any(len(values) != 1 for values in query.values()):
        raise ValueError()
    day = date.fromisoformat(query["date"][0])
    if not date.today() - timedelta(days=7) <= day <= date.today() + timedelta(days=366):
        raise ValueError()
    query["date"] = [day.isoformat()]
    if "tz" in query and not re.fullmatch(r"[+-]\d{2}:\d{2}", query["tz"][0]):
        raise ValueError()
    if "cursor" in query and len(query["cursor"][0]) > 512:
        raise ValueError()
    return "/v2/fixtures/summary?" + urlencode(sorted(query.items()), doseq=True), 900


class ProxyHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        try:
            path, ttl = upstream_path(self.path)
        except ValueError:
            self.send_error(400, "Unsupported cricket request")
            return
        try:
            body = self.server.fetch(path, int(monotonic() / ttl))
        except HTTPError as error:
            status = error.code if error.code in (401, 403, 429) else 502
            self.send_error(status, "SportsAPI unavailable")
            return
        except (URLError, TimeoutError):
            self.send_error(502, "SportsAPI unavailable")
            return
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", f"public, max-age={ttl // 2}")
        self.end_headers()
        self.wfile.write(body)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=8080)
    args = parser.parse_args()
    key = os.environ.get("SPORTS_API_KEY")
    if not key:
        parser.error("Set the server's SPORTS_API_KEY environment variable.")

    @lru_cache(maxsize=256)
    def fetch(path, _cache_window):
        request = Request(
            "https://api.sportsapi.app" + path,
            headers={"Authorization": f"Bearer {key}", "Accept": "application/json"},
        )
        with urlopen(request, timeout=8) as response:
            return response.read()

    with ThreadingHTTPServer(("127.0.0.1", args.port), ProxyHandler) as server:
        server.fetch = fetch
        server.serve_forever()


if __name__ == "__main__":
    main()
