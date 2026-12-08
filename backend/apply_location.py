"""Persist a location chosen in the widget's change-location panel.

The panel passes the exact geocoder result as JSON in argv[1]; coordinates are
stored once so the weather client never has to geocode during a refresh.

    python3 apply_location.py '{"name":"Križ","region":"Zagreb County", ...}'
"""

from __future__ import annotations

import json
import sys

from dashboard_config import load_config, save_config

FIELDS = ("name", "region", "country", "country_code", "latitude", "longitude", "timezone")


def clean(result: dict) -> dict:
    location = {}
    for field in FIELDS:
        value = result.get(field)
        if field in ("latitude", "longitude"):
            if not isinstance(value, (int, float)) or isinstance(value, bool):
                raise ValueError(f"missing {field}")
            location[field] = float(value)
        else:
            location[field] = str(value).strip() if isinstance(value, str) else ""
    if not location["name"]:
        raise ValueError("missing name")
    if not -90.0 <= location["latitude"] <= 90.0:
        raise ValueError("latitude out of range")
    if not -180.0 <= location["longitude"] <= 180.0:
        raise ValueError("longitude out of range")
    if not location["timezone"]:
        location["timezone"] = "Europe/Zagreb"
    return location


def apply_location(result: dict) -> dict:
    location = clean(result)
    config = load_config()
    config["location"] = location
    save_config(config)
    return config


def main(argv: list[str]) -> int:
    if len(argv) != 2:
        print("usage: apply_location.py '<json>'", file=sys.stderr)
        return 2
    try:
        result = json.loads(argv[1])
        if not isinstance(result, dict):
            raise ValueError("location must be a JSON object")
        apply_location(result)
    except (ValueError, json.JSONDecodeError) as exc:
        print(str(exc), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
