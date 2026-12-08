"""Open-Meteo geocoding client used to resolve and change the weather location.

The saved configuration always stores the coordinates once resolved, so the
widget never geocodes on every refresh.
"""

from __future__ import annotations

import argparse
import json
import sys
import urllib.error
import urllib.parse
import urllib.request

from dashboard_config import load_config, save_config

GEOCODE_URL = "https://geocoding-api.open-meteo.com/v1/search"
USER_AGENT = "omarchy-dashboard (+https://github.com/omacom/omarchy)"
TIMEOUT_SECONDS = 10
MAX_RESULTS = 10


def _clean(value: object) -> str:
    return value.strip() if isinstance(value, str) else ""


def search(name: str, country_code: str | None = None, language: str = "en") -> list[dict]:
    query = _clean(name)
    if len(query) < 2:
        return []
    params = {"name": query, "count": MAX_RESULTS, "language": language, "format": "json"}
    url = GEOCODE_URL + "?" + urllib.parse.urlencode(params)
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    try:
        with urllib.request.urlopen(request, timeout=TIMEOUT_SECONDS) as response:
            data = json.loads(response.read(256 * 1024).decode("utf-8"))
    except (urllib.error.URLError, urllib.error.HTTPError, ValueError) as exc:
        raise RuntimeError(f"geocoding failed: {exc}") from exc

    raw_results = data.get("results") if isinstance(data, dict) else None
    if not isinstance(raw_results, list):
        return []

    wanted = _clean(country_code).upper() or None
    results: list[dict] = []
    for item in raw_results:
        if not isinstance(item, dict):
            continue
        lat, lon = item.get("latitude"), item.get("longitude")
        if not isinstance(lat, (int, float)) or not isinstance(lon, (int, float)):
            continue
        code = _clean(item.get("country_code")).upper()
        if wanted and code != wanted:
            continue
        results.append(
            {
                "name": _clean(item.get("name")),
                "region": _clean(item.get("admin1")),
                "municipality": _clean(item.get("admin2")),
                "country": _clean(item.get("country")),
                "country_code": code,
                "latitude": float(lat),
                "longitude": float(lon),
                "timezone": _clean(item.get("timezone")),
            }
        )
    return results


def resolve(name: str, country_code: str | None = None) -> dict | None:
    results = search(name, country_code)
    if not results:
        return None
    if country_code:
        for result in results:
            if result["country_code"] == country_code.upper():
                return result
    return results[0]


def save_location(result: dict) -> dict:
    cfg = load_config()
    cfg["location"] = {
        "name": result["name"],
        "region": result["region"],
        "country": result["country"],
        "country_code": result["country_code"],
        "latitude": result["latitude"],
        "longitude": result["longitude"],
        "timezone": result["timezone"] or cfg["location"].get("timezone", "Europe/Zagreb"),
    }
    save_config(cfg)
    return cfg


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Resolve and save the dashboard weather location")
    parser.add_argument("name", help="Place name to geocode")
    parser.add_argument("--country", help="Two-letter ISO country code to disambiguate (e.g. HR)")
    parser.add_argument("--save", action="store_true", help="Write the resolved location to config.json")
    parser.add_argument("--select", type=int, metavar="INDEX",
                        help="Save the result at this zero-based index instead of the best match")
    args = parser.parse_args(argv)

    try:
        results = search(args.name, args.country)
    except RuntimeError as exc:
        print(json.dumps({"ok": False, "error": str(exc)}), file=sys.stderr)
        return 2

    if not results:
        print(json.dumps({"ok": False, "error": "No matching place found"}), file=sys.stderr)
        return 1

    if args.select is not None:
        if not 0 <= args.select < len(results):
            print(json.dumps({"ok": False, "error": "Selection out of range"}), file=sys.stderr)
            return 1
        best = results[args.select]
    else:
        best = resolve(args.name, args.country) or results[0]

    if args.save:
        save_location(best)
        print(json.dumps({"ok": True, "saved": best}, ensure_ascii=False))
    else:
        print(json.dumps({"ok": True, "results": results, "best": best}, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
