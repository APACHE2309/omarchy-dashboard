"""Fetch, validate and cache the weather snapshot for the dashboard.

Run directly:
    python3 collect.py            # fetch, write ~/.local/state/.../weather.json
    python3 collect.py --print    # fetch, print the snapshot JSON to stdout
    python3 collect.py --print --file PATH   # read a saved API payload instead

Every value written here is derived from an Open-Meteo response; nothing is
invented. Failures never overwrite a previously good snapshot: the old data is
kept and flagged ``stale``.
"""

from __future__ import annotations

import argparse
import json
import math
import sys
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime, timedelta, timezone
from pathlib import Path
from zoneinfo import ZoneInfo

import astro
import wmo
from dashboard_config import load_config, weather_path

API_URL = "https://api.open-meteo.com/v1/forecast"
USER_AGENT = "omarchy-dashboard (+https://github.com/omacom/omarchy)"
MAX_RESPONSE_BYTES = 512 * 1024
TIMEOUT_SECONDS = 12

CURRENT_FIELDS = [
    "temperature_2m",
    "relative_humidity_2m",
    "apparent_temperature",
    "is_day",
    "precipitation",
    "weather_code",
    "cloud_cover",
    "pressure_msl",
    "surface_pressure",
    "wind_speed_10m",
    "wind_direction_10m",
    "wind_gusts_10m",
]
HOURLY_FIELDS = [
    "temperature_2m",
    "apparent_temperature",
    "precipitation_probability",
    "relative_humidity_2m",
    "pressure_msl",
    "visibility",
    "wind_speed_10m",
    "wind_direction_10m",
    "wind_gusts_10m",
    "uv_index",
    "weather_code",
]
DAILY_FIELDS = [
    "weather_code",
    "temperature_2m_max",
    "temperature_2m_min",
    "sunrise",
    "sunset",
    "daylight_duration",
    "sunshine_duration",
    "uv_index_max",
    "precipitation_probability_max",
    "wind_speed_10m_max",
    "wind_gusts_10m_max",
    "moonrise",
    "moonset",
    "moon_phase",
]


# --------------------------------------------------------------------------- #
# Small typed helpers
# --------------------------------------------------------------------------- #
def as_float(value: object) -> float | None:
    if isinstance(value, bool) or value is None:
        return None
    try:
        number = float(value)  # type: ignore[arg-type]
    except (TypeError, ValueError):
        return None
    if not math.isfinite(number):
        return None
    return number


def as_int(value: object) -> int | None:
    number = as_float(value)
    if number is None:
        return None
    return int(round(number))


def parse_local(value: object) -> datetime | None:
    if not isinstance(value, str) or not value:
        return None
    try:
        return datetime.fromisoformat(value)
    except ValueError:
        return None


def clock(value: object) -> str | None:
    """'2026-12-07T07:20' -> '07:20' (empty/invalid -> None)."""
    dt = parse_local(value)
    return dt.strftime("%H:%M") if dt else None


def hour_key(dt: datetime) -> str:
    return dt.replace(minute=0, second=0, microsecond=0).strftime("%Y-%m-%dT%H:%M")


def find_hour_index(times: list[str], target: datetime) -> int | None:
    """Index of the hourly entry at or before ``target`` (nearest fallback)."""
    if not times:
        return None
    parsed: list[datetime | None] = [parse_local(t) for t in times]
    best: int | None = None
    for i, dt in enumerate(parsed):
        if dt is None:
            continue
        if dt <= target:
            best = i
        else:
            if best is None:
                return i
            break
    return best if best is not None else 0


def daily_value(daily: dict, key: str, index: int = 0):
    series = daily.get(key)
    if isinstance(series, list) and 0 <= index < len(series):
        return series[index]
    return None


def hourly_value(hourly: dict, key: str, index: int | None):
    if index is None:
        return None
    series = hourly.get(key)
    if isinstance(series, list) and 0 <= index < len(series):
        return series[index]
    return None


# --------------------------------------------------------------------------- #
# Networking
# --------------------------------------------------------------------------- #
def build_url(cfg: dict) -> str:
    loc = cfg["location"]
    params = {
        "latitude": loc["latitude"],
        "longitude": loc["longitude"],
        "timezone": loc.get("timezone", "Europe/Zagreb"),
        "current": ",".join(CURRENT_FIELDS),
        "hourly": ",".join(HOURLY_FIELDS),
        "daily": ",".join(DAILY_FIELDS),
        "forecast_days": 2,
        "past_hours": 6,
    }
    return API_URL + "?" + urllib.parse.urlencode(params)


def fetch_payload(url: str) -> dict:
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=TIMEOUT_SECONDS) as response:
        status = getattr(response, "status", 200)
        if status != 200:
            raise RuntimeError(f"HTTP {status}")
        raw = response.read(MAX_RESPONSE_BYTES + 1)
    if len(raw) > MAX_RESPONSE_BYTES:
        raise RuntimeError("response too large")
    data = json.loads(raw.decode("utf-8"))
    if not isinstance(data, dict):
        raise RuntimeError("response is not a JSON object")
    return data


def validate(data: dict) -> None:
    current = data.get("current")
    hourly = data.get("hourly")
    daily = data.get("daily")
    if not isinstance(current, dict):
        raise RuntimeError("missing current block")
    if as_float(current.get("temperature_2m")) is None:
        raise RuntimeError("missing current temperature")
    if not isinstance(hourly, dict) or not isinstance(hourly.get("time"), list):
        raise RuntimeError("missing hourly block")
    if not isinstance(daily, dict) or not isinstance(daily.get("time"), list):
        raise RuntimeError("missing daily block")


# --------------------------------------------------------------------------- #
# Snapshot building
# --------------------------------------------------------------------------- #
def build_snapshot(data: dict, cfg: dict) -> dict:
    tz = ZoneInfo(cfg["location"].get("timezone", "Europe/Zagreb"))
    now = datetime.now(tz)

    current = data["current"]
    hourly = data["hourly"]
    daily = data["daily"]
    times: list[str] = list(hourly.get("time") or [])

    current_dt = parse_local(current.get("time")) or now
    idx = find_hour_index(times, current_dt)

    code = as_int(current.get("weather_code"))
    is_day_raw = as_int(current.get("is_day"))
    is_day = bool(is_day_raw) if is_day_raw is not None else None

    temp = as_int(current.get("temperature_2m"))
    feels = as_int(current.get("apparent_temperature"))
    humidity = as_int(current.get("relative_humidity_2m"))

    high = as_int(daily_value(daily, "temperature_2m_max", 0))
    low = as_int(daily_value(daily, "temperature_2m_min", 0))

    # Pressure + three-hour tendency from the hourly series.
    pressure = as_float(current.get("pressure_msl"))
    if pressure is None:
        pressure = as_float(hourly_value(hourly, "pressure_msl", idx))
    delta: float | None = None
    if idx is not None and idx - 3 >= 0:
        past_pressure = as_float(hourly_value(hourly, "pressure_msl", idx - 3))
        if past_pressure is not None and pressure is not None:
            delta = pressure - past_pressure
    trend = wmo.pressure_trend(delta) if cfg["weather"].get("show_pressure_trend", True) else None

    # Visibility (metres -> km, two decimals).
    visibility_km: float | None = None
    vis = as_float(hourly_value(hourly, "visibility", idx))
    if vis is not None:
        visibility_km = round(vis / 1000.0, 2)

    # UV at the current hour.
    uv_value = as_float(hourly_value(hourly, "uv_index", idx))
    uv = None
    if uv_value is not None:
        uv = {
            "value": round(uv_value, 1),
            "category": wmo.uv_category(uv_value),
            "fraction": max(0.0, min(1.0, uv_value / 11.0)),
        }

    # Precipitation probability for the next hour (falls back to this hour).
    next_idx = idx + 1 if idx is not None else None
    precip_prob = as_int(hourly_value(hourly, "precipitation_probability", next_idx))
    if precip_prob is None:
        precip_prob = as_int(hourly_value(hourly, "precipitation_probability", idx))

    def daily_epoch(key: str) -> float | None:
        dt = parse_local(daily_value(daily, key, 0))
        if dt is None:
            return None
        return dt.replace(tzinfo=tz).timestamp()

    sunrise = clock(daily_value(daily, "sunrise", 0))
    sunset = clock(daily_value(daily, "sunset", 0))
    day_seconds = as_float(daily_value(daily, "daylight_duration", 0))
    day_length = None
    if day_seconds is not None:
        total = int(round(day_seconds))
        day_length = f"{total // 3600}h {(total % 3600) // 60:02d}m"

    moon_frac = as_float(daily_value(daily, "moon_phase", 0))
    moonrise_epoch = daily_epoch("moonrise")
    moonset_epoch = daily_epoch("moonset")
    moon_up = None
    if moonrise_epoch is not None and moonset_epoch is not None:
        now_epoch = now.timestamp()
        moon_up = moonrise_epoch <= now_epoch <= moonset_epoch

    location = cfg["location"]
    country = location.get("country", "Croatia")
    region = location.get("region", "")
    label = f"{location.get('name', '')}, {region}" if region else str(location.get("name", ""))

    snapshot = {
        "ok": True,
        "stale": False,
        "error": None,
        "fetched_at": int(datetime.now(timezone.utc).timestamp()),
        "updated_at": now.strftime("%b %-d, %Y %H:%M %Z"),
        "timezone": cfg["location"].get("timezone", "Europe/Zagreb"),
        "location": {
            "name": location.get("name", ""),
            "region": region,
            "country": country,
            "label": label,
        },
        "current": {
            "time": current.get("time"),
            "temp": temp,
            "feels": feels,
            "humidity": humidity,
            "is_day": is_day,
            "code": code,
            "description": wmo.describe_code(code),
        },
        "today": {"high": high, "low": low, "code": as_int(daily_value(daily, "weather_code", 0))},
        "visibility_km": visibility_km,
        "pressure": {
            "value": round(pressure, 2) if pressure is not None else None,
            "trend": trend,
            "delta": round(delta, 2) if delta is not None else None,
        },
        "wind": {
            "speed": as_int(current.get("wind_speed_10m")),
            "gust": as_int(current.get("wind_gusts_10m")),
            "dir_deg": as_int(current.get("wind_direction_10m")),
            "dir": wmo.compass(as_float(current.get("wind_direction_10m"))),
        },
        "uv": uv,
        "precip_prob": precip_prob,
        "sun": {
            "sunrise": sunrise,
            "sunset": sunset,
            "sunrise_epoch": daily_epoch("sunrise"),
            "sunset_epoch": daily_epoch("sunset"),
            "day_length": day_length,
        },
        "moon": {
            "fraction": moon_frac,
            "name": astro.phase_name(moon_frac),
            "illumination": astro.illumination(moon_frac),
            "waxing": astro.is_waxing(moon_frac),
            "rise": clock(daily_value(daily, "moonrise", 0)),
            "set": clock(daily_value(daily, "moonset", 0)),
            "rise_epoch": moonrise_epoch,
            "set_epoch": moonset_epoch,
            "up": moon_up,
        },
    }
    return snapshot


# --------------------------------------------------------------------------- #
# Cache handling
# --------------------------------------------------------------------------- #
def write_json(path: Path, payload: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".json.tmp")
    tmp.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    tmp.replace(path)


def read_cached() -> dict | None:
    try:
        data = json.loads(weather_path().read_text(encoding="utf-8"))
        return data if isinstance(data, dict) else None
    except (OSError, ValueError):
        return None


def collect(cfg: dict | None = None) -> tuple[dict, int]:
    cfg = cfg or load_config()
    try:
        data = fetch_payload(build_url(cfg))
        validate(data)
        snapshot = build_snapshot(data, cfg)
        write_json(weather_path(), snapshot)
        return snapshot, 0
    except (urllib.error.URLError, urllib.error.HTTPError, RuntimeError, ValueError, OSError) as exc:
        message = f"{type(exc).__name__}: {exc}"
        cached = read_cached()
        if cached and cached.get("ok"):
            cached["stale"] = True
            cached["error"] = message
            write_json(weather_path(), cached)
            return cached, 2
        unavailable = {
            "ok": False,
            "stale": True,
            "error": message,
            "updated_at": None,
            "location": {"name": cfg["location"].get("name", ""), "label": cfg["location"].get("name", "")},
        }
        write_json(weather_path(), unavailable)
        return unavailable, 2


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Collect the dashboard weather snapshot")
    parser.add_argument("--print", action="store_true", dest="print_only")
    parser.add_argument("--file", help="Read a saved Open-Meteo JSON payload instead of fetching")
    args = parser.parse_args(argv)

    cfg = load_config()
    if args.file:
        data = json.loads(Path(args.file).read_text(encoding="utf-8"))
        validate(data)
        snapshot = build_snapshot(data, cfg)
        if args.print_only:
            print(json.dumps(snapshot, indent=2, ensure_ascii=False))
        else:
            write_json(weather_path(), snapshot)
        return 0

    snapshot, code = collect(cfg)
    if args.print_only:
        print(json.dumps(snapshot, indent=2, ensure_ascii=False))
    return code


if __name__ == "__main__":
    sys.exit(main())
