"""Slabs of ice that the player lays like rafts (D-051): one piece in any shape, whole, cracked, melting.

Turquoise and transparent with bands of light, so it is neither the snow where one builds nor the white blocks
along the banks. Bits of a mask say where the piece goes on: 1 = up, 2 = right, 4 = down, 8 = left.
"""
import math

from ..canvas import Canvas
from ..palette import CLEAR, INK
from .terrain import _hash

TILE = 32
FRONT = 6
CRACK = [(5, 6), (12, 11), (11, 17), (19, 19), (21, 25), (27, 28)]
BRANCHES = [[(12, 11), (19, 7), (23, 8)], [(19, 19), (26, 16)], [(11, 17), (5, 21)]]


def _away(x: float, y: float, line: list) -> float:
    """Distance from a broken line."""
    best = 99.0
    for (x0, y0), (x1, y1) in zip(line, line[1:]):
        t = max(0, min(1, ((x - x0) * (x1 - x0) + (y - y0) * (y1 - y0)) / ((x1 - x0) ** 2 + (y1 - y0) ** 2)))
        best = min(best, math.hypot(x - x0 - t * (x1 - x0), y - y0 - t * (y1 - y0)))
    return best


def _slab(mask: int, gap: float = 0, eaten: float = 0) -> Canvas:
    """`gap`: half width of the cracks. `eaten`: how much is gone from every side, joints included."""
    up, right, down, left = (bool(mask >> i & 1) for i in range(4))
    joint = eaten * .7 if eaten > 1 else -9
    far = lambda k, open_side, seed: (joint if open_side else 2 + eaten + int(_hash(k // 5, mask, seed) * 2) * (3 < k < 28))
    foot = 0 if down else FRONT
    out = Canvas(TILE, TILE)
    solid = set()
    for y in range(TILE):
        for x in range(TILE):
            sides = (x - far(y, left, 1), TILE - 1 - x - far(y, right, 2),
                     y - far(x, up, 3), TILE - 1 - y - foot - far(x, down, 4))
            cut = 4 + eaten
            corner = min(sides[0] + sides[2] + 99 * (left or up), sides[1] + sides[2] + 99 * (right or up),
                         sides[0] + sides[3] + 99 * (left or down), sides[1] + sides[3] + 99 * (right or down))
            if min(sides) < 0 or corner < cut:
                continue
            px = x if mask % 3 else TILE - 1 - x  # not the same crack in every cell
            if gap and min(_away(px, y, CRACK), *(_away(px, y, b) + .4 for b in BRANCHES)) < gap:
                continue
            solid.add((x, y))
    for x, y in solid:
        rim = any((x + dx, y + dy) not in solid and 0 <= x + dx < TILE and 0 <= y + dy < TILE
                  for dx, dy in ((-1, 0), (-2, 0), (0, -1), (0, -2)))
        shine = (x + y) % 32 in (9, 10, 11, 12, 13, 17, 18)
        out.set(x, y, "6" if rim else "f" if shine else "e")
    height = FRONT if not eaten else 3
    for x in range(TILE):  # the front, also inside the cracks
        for y in range(TILE - 1, -1, -1):
            if (x, y) in solid and (x, y + 1) not in solid and y + 1 < TILE:
                for k in range(1, height + 1):
                    if (x, y + k) not in solid and y + k < TILE and (not gap or eaten or y > TILE - 12):
                        out.set(x, y + k, "d")
    done = out.outlined()
    framed = Canvas(TILE, TILE)
    framed.blit(done, -1, -1, clip=True)
    if not eaten:  # what shows between the pieces is the sea
        for y in range(TILE):
            for x in range(TILE):
                if gap > 1.2 and not out.solid(x, y) and (x, y) not in solid and min(x, y, TILE - 1 - x, TILE - 1 - y - FRONT) > 4 and framed.get(x, y) != INK:
                    framed.set(x, y, "c")
    return framed


def slab():
    """One frame per mask in every state. `melt_0..3` one after the other, backwards when it forms again; `trace` in between."""
    frames, animations = [], {}
    states = {"whole": (0, 0), "crack": (1.1, 0), "melt_0": (1.8, 1), "melt_1": (2.6, 3), "melt_2": (3.6, 5), "melt_3": (4.6, 7)}
    for name, how in states.items():
        animations[name] = {"from": len(frames), "count": 16, "fps": 0, "loop": False}
        frames += [_slab(mask, *how) for mask in range(16)]
    animations["trace"] = {"from": len(frames), "count": 16, "fps": 0, "loop": False}
    for mask in range(16):  # under water, where it will be back: no ink, no front
        below = _slab(mask, 1.8, 1)
        frames.append(below.swapped({INK: CLEAR, "d": CLEAR, "6": "h", "f": "h", "e": "h"}).cleaned())
    return frames, animations


def piece(cells: list[list[int]], unit: int = 8):
    """Shape of a slab as an icon: like that of a raft, the cells can be counted."""
    w, h = (max(p[i] for p in cells) + 1 for i in (0, 1))
    c = Canvas(w * unit + 1, h * unit + 1)
    for cx, cy in cells:
        for y in range(unit + 1):
            for x in range(unit + 1):
                edge = x in (0, unit) or y in (0, unit)
                c.set(cx * unit + x, cy * unit + y, INK if edge else "d" if y > unit - 3 else "6" if x + y < 6 else "e")
    return [c], {"idle": {"from": 0, "count": 1, "fps": 0, "loop": False}}
