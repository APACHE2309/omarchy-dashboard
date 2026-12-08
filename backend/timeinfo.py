"""Emit the time-zone facts the widget cannot get from QML's JS engine.

Quickshell's engine has no Intl API, so the clock is rendered by shifting the
current epoch by this offset and reading UTC fields. The offset and the next
New Year instant are recomputed when the widget starts and every 20 minutes,
which is enough to cross a DST change correctly.
"""

from __future__ import annotations

import json
import sys
from datetime import datetime, timezone
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from dashboard_config import load_config


def payload() -> dict:
    config = load_config()
    name = config.get("location", {}).get("timezone") or "Europe/Zagreb"
    try:
        tz = ZoneInfo(name)
    except (ZoneInfoNotFoundError, ValueError):
        name = "Europe/Zagreb"
        tz = ZoneInfo(name)

    now = datetime.now(timezone.utc)
    local = now.astimezone(tz)
    offset = local.utcoffset()
    offset_seconds = int(offset.total_seconds()) if offset is not None else 0

    year = local.year + 1
    new_year = datetime(year, 1, 1, tzinfo=tz)
    return {
        "timezone": name,
        "abbreviation": local.tzname() or name,
        "offset_seconds": offset_seconds,
        "now_epoch": int(now.timestamp()),
        "new_year_epoch": int(new_year.timestamp()),
        "new_year_year": year,
    }


def main() -> int:
    print(json.dumps(payload(), ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
