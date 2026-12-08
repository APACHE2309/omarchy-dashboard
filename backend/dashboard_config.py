"""Configuration handling for the Omarchy system dashboard.

Preferences live in ~/.config/omarchy-dashboard/config.json so they are
independent of the Quickshell config directory. The file is created on first
use with the defaults below and is never rewritten except by explicit save.
"""

from __future__ import annotations

import copy
import json
import os
from pathlib import Path
from typing import Any

DEFAULT_CONFIG: dict[str, Any] = {
    "location": {
        "name": "Križ",
        "region": "Zagreb County",
        "country": "Croatia",
        "country_code": "HR",
        "latitude": 45.665,
        "longitude": 16.52333,
        "timezone": "Europe/Zagreb",
    },
    "appearance": {
        "follow_theme": True,
        "show_seconds": True,
    },
    "widget": {
        "width": 408,
        "height": 338,
        "position": "top-left",
        "margin": 8,
        "margin_top": 40,
        "margin_left": 8,
        "margin_right": 8,
        "margin_bottom": 8,
        "always_on_top": False,
        "start_on_login": True,
    },
    "weather": {
        "refresh_interval_minutes": 15,
        "show_pressure_trend": True,
        "show_wind_direction": True,
    },
    # Optional per-day events, keyed by ISO date, e.g.
    # "2026-12-24": ["Christmas Eve"]. Days with entries get a dot in the
    # calendar; hovering the day shows how many there are.
    "calendar": {
        "events": {},
    },
}


def _home() -> Path:
    return Path(os.environ.get("HOME", str(Path.home())))


def config_dir() -> Path:
    base = os.environ.get("XDG_CONFIG_HOME")
    root = Path(base) if base else _home() / ".config"
    return root / "omarchy-dashboard"


def state_dir() -> Path:
    base = os.environ.get("XDG_STATE_HOME")
    root = Path(base) if base else _home() / ".local" / "state"
    return root / "omarchy-dashboard"


def config_path() -> Path:
    return config_dir() / "config.json"


def weather_path() -> Path:
    return state_dir() / "weather.json"


def _deep_merge(base: dict[str, Any], override: dict[str, Any]) -> dict[str, Any]:
    """Return base with override merged recursively; override wins on scalars."""
    result: dict[str, Any] = copy.deepcopy(base)
    for key, value in (override or {}).items():
        if isinstance(value, dict) and isinstance(result.get(key), dict):
            result[key] = _deep_merge(result[key], value)
        else:
            result[key] = copy.deepcopy(value)
    return result


def load_config() -> dict[str, Any]:
    """Load merged config, writing the default file when it does not exist."""
    path = config_path()
    if not path.exists():
        save_config(DEFAULT_CONFIG)
        return copy.deepcopy(DEFAULT_CONFIG)
    try:
        raw = json.loads(path.read_text(encoding="utf-8"))
        if not isinstance(raw, dict):
            raise ValueError("config root is not an object")
    except (OSError, ValueError):
        # A corrupt file must not stop the widget; fall back to defaults.
        return copy.deepcopy(DEFAULT_CONFIG)
    return _deep_merge(DEFAULT_CONFIG, raw)


def save_config(config: dict[str, Any]) -> None:
    path = config_path()
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".json.tmp")
    tmp.write_text(json.dumps(config, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    tmp.replace(path)


if __name__ == "__main__":  # pragma: no cover - convenience
    print(json.dumps(load_config(), indent=2, ensure_ascii=False))
