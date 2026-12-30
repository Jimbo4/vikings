"""The beach of each world, where the crew waits. A strip at the scale of the interface, as wide as a tablet.

The middle of the strip is calm: ten vikings stand there. Details stay along the water and at the two ends.
"""
import math

from ..canvas import Canvas
from .terrain import _hash

W, H, STEPS = 360, 72, 4
GROUND = {"spring": ("q", "p", "f", "d"), "winter": ("7", "5", "6", "h"), "volcano": ("v", "u", "z", "t")}  # ground, wet, foam, sea


def _edge(x: int, step: int) -> float:
    swell = (0, .7, 1.4, .7)[step]
    return 5 + 1.6 * math.sin(x / 17) + 1.1 * math.sin(x / 7 + 1) - swell


def shore(world: str):
    ground, wet, foam, sea = GROUND[world]
    frames = []
    for step in range(STEPS):
        c = Canvas(W, H)
        for x in range(W):
            line = _edge(x, step)
            for y in range(H):
                if y < line - 2:
                    c.set(x, y, sea)
                else:
                    c.set(x, y, foam if y < line else wet if y < 9 + 1.5 * math.sin(x / 11) else ground)
        DETAILS[world](c, step)
        frames.append(c)
    return frames, {"idle": {"from": 0, "count": STEPS, "fps": 3, "loop": True}}


def _spots(c: Canvas, keys: str, count: int, seed: int, top: int = 13) -> None:
    for k in range(count):
        x, y = int(_hash(k, seed, 1) * (W - 4)), top + int(_hash(k, seed, 2) * (H - top - 3))
        for i in range(2 + k % 2):
            for j in range(2):
                c.set(x + i, y + j, keys[k % len(keys)])


def _spring(c: Canvas, step: int) -> None:
    _spots(c, "ba", 44, 3)


def _winter(c: Canvas, step: int) -> None:
    """The aurora lights the snow: two bands that move slowly."""
    for key, base, tall, slow in (("N", 27, 9, 0), ("O", 42, 7, 1.3)):
        for x in range(W):
            y = base + 7 * math.sin(x / 47 + slow) + 1.5 * math.sin(x / 19 + step * math.tau / STEPS)
            for j in range(round(y), round(y + tall + 3 * math.sin(x / 29))):
                c.set(x, j, key)
    _spots(c, "6", 26, 5)


def _volcano(c: Canvas, step: int) -> None:
    """Embers under the ash, at the two ends: they swell and fade."""
    for side in (0, 1):
        for k in range(3):
            y = 20 + 17 * k
            for i in range((40, 58, 66)[k]):
                x = i if side == 0 else W - 1 - i
                for j in range(2 + (i < 50)):
                    c.set(x, y + j + round(3 * math.sin(i / 5 + k + side)), "y" if j == 0 and (i + step * 3) % 12 < 6 and i < 54 else "i")
    _spots(c, "w", 34, 7)


DETAILS = {"spring": _spring, "winter": _winter, "volcano": _volcano}
