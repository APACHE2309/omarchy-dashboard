"""Backend tests for the Omarchy dashboard data pipeline.

Run with:
    cd ~/.config/quickshell/omarchy-dashboard
    python3 -m unittest discover -s tests -v
"""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "backend"))

import astro  # noqa: E402
import collect  # noqa: E402
import dashboard_config  # noqa: E402
import wmo  # noqa: E402

FIXTURE = Path(__file__).resolve().parent / "fixtures" / "openmeteo.json"


class WmoTests(unittest.TestCase):
    def test_every_likely_code_has_a_description(self):
        for code in [
            0, 1, 2, 3, 45, 48, 51, 53, 55, 56, 57, 61, 63, 65, 66, 67,
            71, 73, 75, 77, 80, 81, 82, 85, 86, 95, 96, 99,
        ]:
            self.assertNotEqual(wmo.describe_code(code), "Unknown", code)

    def test_unknown_code_is_not_a_raw_number(self):
        self.assertEqual(wmo.describe_code(12345), "Unknown")

    def test_uv_categories(self):
        self.assertEqual(wmo.uv_category(0), "Low")
        self.assertEqual(wmo.uv_category(2.9), "Low")
        self.assertEqual(wmo.uv_category(3), "Moderate")
        self.assertEqual(wmo.uv_category(6), "High")
        self.assertEqual(wmo.uv_category(9), "Very High")
        self.assertEqual(wmo.uv_category(11), "Extreme")

    def test_compass(self):
        self.assertEqual(wmo.compass(0), "N")
        self.assertEqual(wmo.compass(90), "E")
        self.assertEqual(wmo.compass(180), "S")
        self.assertEqual(wmo.compass(270), "W")
        self.assertEqual(wmo.compass(225), "SW")
        self.assertEqual(wmo.compass(None), "N/A")

    def test_pressure_trend_threshold(self):
        self.assertEqual(wmo.pressure_trend(1.2), "Rising")
        self.assertEqual(wmo.pressure_trend(-1.2), "Falling")
        self.assertEqual(wmo.pressure_trend(0.2), "Stable")
        self.assertIsNone(wmo.pressure_trend(None))


class AstroTests(unittest.TestCase):
    def test_phase_names(self):
        cases = {
            0.0: "New Moon",
            0.02: "New Moon",
            0.12: "Waxing Crescent",
            0.25: "First Quarter",
            0.37: "Waxing Gibbous",
            0.5: "Full Moon",
            0.62: "Waning Gibbous",
            0.75: "Last Quarter",
            0.87: "Waning Crescent",
            0.952: "Waning Crescent",
            0.99: "New Moon",
        }
        for fraction, expected in cases.items():
            self.assertEqual(astro.phase_name(fraction), expected, fraction)

    def test_illumination_endpoints(self):
        self.assertEqual(astro.illumination(0.0), 0)
        self.assertEqual(astro.illumination(0.5), 100)
        self.assertAlmostEqual(astro.illumination(0.25), 50, delta=1)

    def test_waxing_flag(self):
        self.assertTrue(astro.is_waxing(0.2))
        self.assertFalse(astro.is_waxing(0.8))
        self.assertIsNone(astro.is_waxing(None))


class CollectTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.cfg = dashboard_config.load_config()
        cls.payload = json.loads(FIXTURE.read_text(encoding="utf-8"))

    def test_validate_accepts_real_payload(self):
        collect.validate(self.payload)

    def test_validate_rejects_missing_current(self):
        with self.assertRaises(RuntimeError):
            collect.validate({"hourly": {"time": []}, "daily": {"time": []}})

    def test_snapshot_shape_and_values(self):
        snap = collect.build_snapshot(self.payload, self.cfg)
        self.assertTrue(snap["ok"])
        self.assertFalse(snap["stale"])
        self.assertEqual(snap["location"]["name"], "Križ")
        self.assertIn("Zagreb County", snap["location"]["label"])
        self.assertIsInstance(snap["current"]["temp"], int)
        self.assertIsInstance(snap["current"]["description"], str)
        self.assertNotEqual(snap["current"]["description"], "Unknown")
        # high/low are today's actual min/max
        self.assertLessEqual(snap["today"]["low"], snap["today"]["high"])
        # visibility converted to km with two decimals
        self.assertIsNotNone(snap["visibility_km"])
        self.assertGreater(snap["visibility_km"], 0)
        self.assertLess(snap["visibility_km"], 400)
        # pressure trend derived from history
        self.assertIn(snap["pressure"]["trend"], ("Rising", "Falling", "Stable"))
        # sun + moon
        self.assertRegex(snap["sun"]["sunrise"], r"^\d{2}:\d{2}$")
        self.assertRegex(snap["sun"]["sunset"], r"^\d{2}:\d{2}$")
        self.assertRegex(snap["sun"]["day_length"], r"^\d+h \d{2}m$")
        self.assertIn(snap["moon"]["name"], astro.PHASE_NAMES)
        self.assertIsInstance(snap["moon"]["illumination"], int)

    def test_snapshot_is_json_serialisable(self):
        snap = collect.build_snapshot(self.payload, self.cfg)
        json.dumps(snap)


class ConfigTests(unittest.TestCase):
    def test_default_location_is_kriz(self):
        cfg = dashboard_config.load_config()
        self.assertEqual(cfg["location"]["name"], "Križ")
        self.assertAlmostEqual(cfg["location"]["latitude"], 45.665, places=3)
        self.assertAlmostEqual(cfg["location"]["longitude"], 16.52333, places=3)
        self.assertEqual(cfg["location"]["region"], "Zagreb County")
        self.assertEqual(cfg["location"]["timezone"], "Europe/Zagreb")

    def test_deep_merge_keeps_defaults(self):
        merged = dashboard_config._deep_merge(
            dashboard_config.DEFAULT_CONFIG, {"widget": {"width": 500}}
        )
        self.assertEqual(merged["widget"]["width"], 500)
        self.assertEqual(merged["widget"]["height"], 338)


if __name__ == "__main__":
    unittest.main(verbosity=2)
