"""Astronomy helpers: moon phase naming and illumination from a phase fraction.

Open-Meteo's ``moon_phase`` daily variable is a fraction of the synodic cycle in
``[0, 1)`` where 0 is new moon, 0.25 first quarter, 0.5 full moon and 0.75 last
quarter. These helpers turn that number into the phase name and the illuminated
fraction used by the moon drawing.
"""

from __future__ import annotations

import math


PHASE_NAMES = [
    "New Moon",
    "Waxing Crescent",
    "First Quarter",
    "Waxing Gibbous",
    "Full Moon",
    "Waning Gibbous",
    "Last Quarter",
    "Waning Crescent",
]

# The eight phases each span 1/8 of the cycle; the principal phases (new,
# quarters, full) get a small band of their own so they are not lost between
# the crescents/gibbous labels.
_PRINCIPAL_BAND = 0.03


def phase_name(fraction: float | None) -> str:
    if fraction is None:
        return "Unknown"
    try:
        f = float(fraction) % 1.0
    except (TypeError, ValueError):
        return "Unknown"
    # Explicit sectors: the principal phases get a narrow band so a moon one
    # day either side of new/full is still a crescent/gibbous rather than
    # being rounded onto the principal phase.
    if f < _PRINCIPAL_BAND or f >= 1.0 - _PRINCIPAL_BAND:
        return "New Moon"
    if f < 0.25 - _PRINCIPAL_BAND:
        return "Waxing Crescent"
    if f < 0.25 + _PRINCIPAL_BAND:
        return "First Quarter"
    if f < 0.5 - _PRINCIPAL_BAND:
        return "Waxing Gibbous"
    if f < 0.5 + _PRINCIPAL_BAND:
        return "Full Moon"
    if f < 0.75 - _PRINCIPAL_BAND:
        return "Waning Gibbous"
    if f < 0.75 + _PRINCIPAL_BAND:
        return "Last Quarter"
    return "Waning Crescent"


def illumination(fraction: float | None) -> int | None:
    """Illuminated fraction of the disc in percent (0..100)."""
    if fraction is None:
        return None
    try:
        f = float(fraction) % 1.0
    except (TypeError, ValueError):
        return None
    return round(50.0 * (1.0 - math.cos(2.0 * math.pi * f)))


def is_waxing(fraction: float | None) -> bool | None:
    if fraction is None:
        return None
    try:
        f = float(fraction) % 1.0
    except (TypeError, ValueError):
        return None
    return f < 0.5
