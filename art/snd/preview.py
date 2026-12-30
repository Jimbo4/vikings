"""Pictures of the sounds: wave on top, spectrum below (up to 8 kHz)."""
import math
import random

from PIL import Image, ImageDraw

from . import RATE

# Seconds between two plays of each sound with about ten towers in the field.
BATTLE = {"fire_spearman": .4, "hit_spearman": .4, "fire_archer": .5, "hit_archer": .5,
          "fire_stone_idol": .5, "hit_stone_idol": .5, "fire_storm_totem": 1.5, "hit_storm_totem": 1.5, "kill_eel": 2.5,
          "fire_catapult": 1.1, "hit_catapult": 1.1, "fire_brazier": .6, "hit_brazier": .6,
          "fire_eagle_peak": .8, "hit_eagle_peak": .8, "lightning": .35, "hit_shard": .3, "status_frozen": 1.2, "shatter": 2.5,
          "kill_skiff": 1.0, "kill_shield_ship": 5, "kill_hel_raven": 1.5, "kill_sea_serpent_part": 3, "viking_leap": 6,
          "zone_steam": 2, "zone_burning": 2, "conduct": 2}
SECOND, TOP, HIGH, BANDS = 260, 40, 96, 48


def moments(rng: random.Random, every: float, seconds: float) -> list[float]:
    t, out = rng.uniform(0, every), []
    while t < seconds:
        out.append(t)
        t += every * rng.uniform(.6, 1.4)
    return out


def _spectrum(samples: list[float], width: int) -> list[list[float]]:
    """Strength of BANDS frequencies in each column (Goertzel, 23 ms windows)."""
    size, out = 512, []
    freqs = [80 * (8000 / 80) ** (b / (BANDS - 1)) for b in range(BANDS)]
    for col in range(width):
        first = max(0, int(col * len(samples) / width) - size // 2)
        part = [v * math.sin(math.pi * i / size) for i, v in enumerate(samples[first:first + size])]
        column = []
        for f in freqs:
            k, a, b = 2 * math.cos(math.tau * f / RATE), 0.0, 0.0
            for v in part:
                a, b = v + k * a - b, a
            column.append(math.sqrt(max(a * a + b * b - k * a * b, 0)) / size)
        out.append(column)
    return out


def sheet(sounds: list[tuple[str, list[float]]], columns: int = 5, wide: int = 270, second: int = SECOND) -> Image.Image:
    cell_w, cell_h = wide, TOP * 2 + HIGH + 26
    out = Image.new("RGB", (cell_w * columns, cell_h * math.ceil(len(sounds) / columns)), (26, 22, 54))
    draw = ImageDraw.Draw(out)
    for n, (name, samples) in enumerate(sounds):
        x0, y0 = n % columns * cell_w + 5, n // columns * cell_h
        width = min(cell_w - 10, max(8, round(len(samples) / RATE * second)))
        draw.text((x0, y0 + 3), f"{name}  {len(samples) / RATE:.2f} s", fill=(246, 249, 253))
        for col in range(width):
            part = samples[int(col * len(samples) / width):int((col + 1) * len(samples) / width) + 1]
            draw.line((x0 + col, y0 + 18 + TOP - max(part) * TOP, x0 + col, y0 + 18 + TOP - min(part) * TOP), fill=(252, 184, 62))
        step = 4
        for col, column in enumerate(_spectrum(samples, max(1, width // step))):
            for band, v in enumerate(column):
                light = min(1, max(0, (20 * math.log10(v + 1e-9) + 75) / 50))
                y = y0 + 20 + TOP * 2 + HIGH - (band + 1) * HIGH // BANDS
                draw.rectangle((x0 + col * step, y, x0 + col * step + step - 1, y + HIGH // BANDS - 1),
                               fill=tuple(round(a + (b - a) * light) for a, b in zip((38, 34, 72), (120, 235, 245))))
    return out
