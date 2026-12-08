"""Write a single dashboard setting into config.json.

Used by the widget's settings panel. The dotted key must already exist in the
default configuration, so a typo can never add a stray key to the file.

    python3 apply_setting.py widget.always_on_top true
    python3 apply_setting.py weather.refresh_interval_minutes 30
"""

from __future__ import annotations

import json
import sys

from dashboard_config import DEFAULT_CONFIG, load_config, save_config


def _lookup(tree: dict, parts: list[str]) -> tuple[dict, str]:
    node = tree
    for part in parts[:-1]:
        child = node.get(part)
        if not isinstance(child, dict):
            raise KeyError(f"unknown setting: {'.'.join(parts)}")
        node = child
    if parts[-1] not in node:
        raise KeyError(f"unknown setting: {'.'.join(parts)}")
    return node, parts[-1]


def apply_setting(key: str, raw_value: str) -> dict:
    parts = [part for part in key.split(".") if part]
    if not parts:
        raise KeyError("empty setting name")
    reference, leaf = _lookup(DEFAULT_CONFIG, parts)
    try:
        value = json.loads(raw_value)
    except json.JSONDecodeError as exc:
        raise ValueError(f"value is not valid JSON: {raw_value}") from exc
    # Keep the type stable (a bool stays a bool, a number a number).
    if isinstance(reference[leaf], bool) and not isinstance(value, bool):
        raise ValueError(f"{key} must be true or false")
    if isinstance(reference[leaf], int) and not isinstance(value, bool) and not isinstance(value, int):
        try:
            value = int(value)
        except (TypeError, ValueError) as exc:
            raise ValueError(f"{key} must be an integer") from exc

    config = load_config()
    node, leaf_name = _lookup(config, parts)
    node[leaf_name] = value
    save_config(config)
    return config


def main(argv: list[str]) -> int:
    if len(argv) != 3:
        print("usage: apply_setting.py <dotted.key> <json-value>", file=sys.stderr)
        return 2
    try:
        apply_setting(argv[1], argv[2])
    except (KeyError, ValueError) as exc:
        print(str(exc), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
