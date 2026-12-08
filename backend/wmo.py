"""WMO weather-code descriptions and small unit/format helpers (English only)."""

from __future__ import annotations

# Complete WMO 4677 weather-code -> English description mapping used by
# Open-Meteo. Every code the API can return has an entry so no raw number is
# ever shown to the user.
WMO_DESCRIPTIONS: dict[int, str] = {
    0: "Clear sky",
    1: "Mainly clear",
    2: "Partly cloudy",
    3: "Overcast",
    45: "Fog",
    48: "Depositing rime fog",
    51: "Light drizzle",
    53: "Moderate drizzle",
    55: "Dense drizzle",
    56: "Light freezing drizzle",
    57: "Dense freezing drizzle",
    61: "Slight rain",
    63: "Moderate rain",
    65: "Heavy rain",
    66: "Light freezing rain",
    67: "Heavy freezing rain",
    71: "Slight snow fall",
    73: "Moderate snow fall",
    75: "Heavy snow fall",
    77: "Snow grains",
    80: "Slight rain showers",
    81: "Moderate rain showers",
    82: "Violent rain showers",
    85: "Slight snow showers",
    86: "Heavy snow showers",
    95: "Thunderstorm",
    96: "Thunderstorm with slight hail",
    99: "Thunderstorm with heavy hail",
}


def describe_code(code: int | None) -> str:
    if code is None:
        return "Unknown"
    try:
        return WMO_DESCRIPTIONS.get(int(code), "Unknown")
    except (TypeError, ValueError):
        return "Unknown"


# Standard UV index categories (WHO).
def uv_category(value: float | None) -> str:
    if value is None:
        return "Unknown"
    try:
        v = float(value)
    except (TypeError, ValueError):
        return "Unknown"
    if v < 3:
        return "Low"
    if v < 6:
        return "Moderate"
    if v < 8:
        return "High"
    if v < 11:
        return "Very High"
    return "Extreme"


# 16-point compass, used for wind direction. Eight-point (N, NE, E, ...) is a
# subset, so this satisfies both levels of detail the spec allows.
_COMPASS_16 = [
    "N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE",
    "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW",
]


def compass(degrees: float | None) -> str:
    if degrees is None:
        return "N/A"
    try:
        d = float(degrees) % 360.0
    except (TypeError, ValueError):
        return "N/A"
    index = int((d + 11.25) // 22.5) % 16
    return _COMPASS_16[index]


def pressure_trend(delta: float | None, threshold: float = 0.5) -> str | None:
    """Classify a pressure change in hPa over roughly three hours.

    None means there was not enough history to judge, so no trend is shown.
    """
    if delta is None:
        return None
    try:
        d = float(delta)
    except (TypeError, ValueError):
        return None
    if d >= threshold:
        return "Rising"
    if d <= -threshold:
        return "Falling"
    return "Stable"
