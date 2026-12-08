# Omarchy Dashboard

A polished desktop dashboard panel for [Omarchy](https://omarchy.org/) (4.6+): clock, calendar with holidays, live weather, sun/moon details, and real system stats in a single compact surface.

It keeps the original widget's look and behavior, packaged as a proper Omarchy bar-widget plugin (one bar icon opens the dashboard panel).

## Features

- Large local clock with seconds (toggleable) and timezone abbreviation.
- English long date, day of year, ISO week, and quarter.
- Real system uptime (`/proc/uptime`) and real session/login duration (`loginctl`).
- New Year countdown (local timezone).
- Monthly calendar (Sunday-first) with month navigation, today marker, and holiday highlights.
- Croatian public holidays (fixed + Easter-based) highlighted subtly in green (holiday name in tooltip).
- Live weather from Open-Meteo (no API key): condition, temperature, feels-like, high/low, humidity, visibility, pressure + trend, wind/gusts, UV, precipitation chance.
- Drawn weather icon that changes by actual condition and day/night (with restrained animation).
- Sun arc (sunrise/sunset/day length) and moon phase/illumination/rise/set.
- Manual refresh, automatic refresh (configurable, max 60 min), stale/offline handling with cached snapshot fallback.
- Location search (Open-Meteo geocoding) with saved coordinates/timezone; default location is **Križ, Zagrebačka županija, Croatia**.
- Draggable panel; position/visibility are session-friendly and config is preserved.
- Follows the active Omarchy theme colors (with readable semantic status colors).

## Requirements

- Omarchy 4.6+ with the built-in shell (Quickshell).
- Python 3 (`python3`) for weather/geocoding/time helpers (standard library only).
- Network access for weather/geocoding (the panel still shows cached data when offline).

No extra Python packages, no API keys, no sudo, no separate Quickshell process.

## Install

From a published GitHub repo:

```bash
omarchy plugin add https://github.com/APACHE2309/omarchy-dashboard.git --enable
omarchy bar put com.renatojelencic.dashboard
```

For local development/testing (copy or symlink the plugin folder into your Omarchy plugins directory, then rescan):

```bash
omarchy-shell shell rescanPlugins
omarchy plugin list --json
omarchy bar put com.renatojelencic.dashboard
```

## Usage

- Click the dashboard bar icon to open/close the panel.
- Drag the top grip to move the panel.
- Use the `–` button to hide the panel; click the bar icon to bring it back.
- Right-click inside the panel for refresh/settings/location actions.
- `Esc` closes the panel.

## Configuration

User config is stored at:

`~/.config/omarchy-dashboard/config.json`

It is created automatically on first run and preserved across plugin updates.

Example:

```json
{
  "location": {
    "name": "Križ",
    "region": "Zagreb County",
    "country": "Croatia",
    "country_code": "HR",
    "latitude": 45.665,
    "longitude": 16.52333,
    "timezone": "Europe/Zagreb"
  },
  "appearance": { "follow_theme": true, "show_seconds": true },
  "weather": {
    "refresh_interval_minutes": 15,
    "show_pressure_trend": true,
    "show_wind_direction": true
  },
  "calendar": { "events": {} }
}
```

### Change location

Use the panel menu -> **Change Location**, search for a city/town, and select a result. The plugin saves the resolved name, coordinates, country, and timezone. Coordinates are stored so normal weather refreshes do not geocode repeatedly.

## Data sources & privacy

- Weather: `https://api.open-meteo.com` (Open-Meteo forecast API).
- Location search: `https://geocoding-api.open-meteo.com` (Open-Meteo geocoding API).
- System stats/time: local system interfaces (`/proc/uptime`, `loginctl`, local clock/timezone).

The plugin sends only the configured/searched location data needed for weather/geocoding requests. It does not collect telemetry, does not require credentials, and does not access personal files beyond its own config/state.

## Troubleshooting

- **No weather / OFFLINE:** check internet connectivity; the panel will keep showing the last cached snapshot when available.
- **Wrong location:** open *Change Location* and pick the exact result; confirm timezone in `config.json`.
- **Plugin not visible:** run `omarchy plugin list --json` and ensure `com.renatojelencic.dashboard` is enabled, then `omarchy bar put com.renatojelencic.dashboard`.
- **After update:** rescan/reload with `omarchy-shell shell rescanPlugins`.

## Update / Remove

```bash
omarchy plugin update com.renatojelencic.dashboard
omarchy plugin remove com.renatojelencic.dashboard
```

## License

MIT (see `LICENSE`).
