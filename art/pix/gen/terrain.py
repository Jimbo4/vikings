"""Terrain tiles.

Land uses a dual grid: tiles are drawn half a cell off the level grid, so each tile only depends on
the four cells around one grid vertex. 16 tiles cover every shape, diagonals included.
Tile index bits: 1 = top-left cell, 2 = top-right, 4 = bottom-left, 8 = bottom-right.
"""
import math

from ..canvas import Canvas
from ..palette import CLEAR, INK

TILE = 24
HALF = TILE / 2


def _hash(*n: int) -> float:
    """Repeatable pseudo-random number in [0, 1)."""
    v = 2166136261
    for i in n:
        v = ((v ^ (i & 0xFFFF)) * 16777619) & 0xFFFFFFFF
    v ^= v >> 15
    return (v * 2246822519 & 0xFFFFFFFF) / 2**32


def _corner(dx: float, dy: float, r: float) -> float:
    """Signed distance to the quadrant dx<0, dy<0 with a rounded corner."""
    ax, ay = dx + r, dy + r
    return math.hypot(max(ax, 0), max(ay, 0)) + min(max(ax, ay), 0) - r


def _distance(mask: int, x: float, y: float, inset: float) -> float:
    """Signed distance from the coast: negative on land."""
    dx, dy = x - HALF, y - HALF
    quads = [(dx, dy), (-dx, dy), (dx, -dy), (-dx, -dy)]
    on = [q for i, q in enumerate(quads) if mask >> i & 1]
    off = [q for i, q in enumerate(quads) if not mask >> i & 1]
    if not on:
        return 99.0
    if not off:
        return -99.0
    if len(on) == 1:
        d = _corner(*on[0], 7)
    elif len(on) == 3:
        d = -_corner(*off[0], 5)
    elif mask in (3, 12):
        d = dy if mask == 3 else -dy
    elif mask in (5, 10):
        d = dx if mask == 5 else -dx
    else:
        d = min(_corner(*q, 7) for q in on)
    return d + inset


def _wobble(mask: int, x: float, y: float, amount: float) -> float:
    """Coast irregularity, fading to zero at tile borders so that neighbours always match."""
    edge = min(x, y, TILE - x, TILE - y)
    if edge <= 0:
        return 0
    n = math.sin(x * 0.9 + mask * 1.7) + math.sin(y * 1.1 + mask * 2.3) + math.sin((x + y) * 0.6 + mask)
    return n / 3 * amount * min(1, edge / 4)


def land(top: str = "C", light: str = "D", shade: str = "B", lip: str = "A", face: str = "321",
         height: int = 6, inset: float = 1, tufts: float = 0.02):
    """Raised ground: flat top, vertical face towards the viewer, ink outline."""
    frames = []
    for mask in range(16):
        def inside(x, y):
            return _distance(mask, x + .5, y + .5, inset) + _wobble(mask, x + .5, y + .5, 1.3) < 0

        c = Canvas(TILE, TILE)
        for y in range(TILE):
            for x in range(TILE):
                if not inside(x, y):
                    if any(inside(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                        c.set(x, y, INK)
                    continue
                depth = next((h for h in range(height + 1) if not inside(x, y + h)), None)
                if depth is not None:  # front face; depth 1 is the waterline
                    row = height - depth
                    crack = _hash(x // 5, mask, 5) * 5
                    key = face[0] if row < 2 else face[1]
                    if depth == 1 or int(crack) == x % 5:
                        key = face[2]
                    if row == 0 or (row == 1 and _hash(x // 2, mask, 9) < .45):
                        key = lip
                    c.set(x, y, key)
                    continue
                key = top
                if not inside(x, y - 1) or not inside(x - 1, y):
                    key = light
                elif not inside(x, y + height + 1) or not inside(x + 1, y):
                    key = shade
                else:
                    # Tufts: a light blade with its shade to the right.
                    if _hash(x, y, mask, 3) < tufts:
                        key = light
                    elif _hash(x - 1, y, mask, 3) < tufts:
                        key = shade
                c.set(x, y, key)
        frames.append(c)
    return frames, {"mask": {"from": 0, "count": 16, "fps": 0, "loop": False}}


def coast(steps: int = 4, inset: float = 1):
    """Shallow water and foam around any land. One 16-tile set per animation step."""
    frames, animations = [], {}
    for step in range(steps):
        phase = step / steps * math.tau
        animations[f"step_{step}"] = {"from": len(frames), "count": 16, "fps": 0, "loop": False}
        for mask in range(16):
            c = Canvas(TILE, TILE)
            for y in range(TILE):
                for x in range(TILE):
                    d = _distance(mask, x + .5, y + .5, inset) + _wobble(mask, x + .5, y + .5, 1.3)
                    if d < -2 or d > 20:
                        continue
                    # Period 12 along both axes keeps the ripple continuous between tiles.
                    along = math.sin((x - y) * math.tau / 12 + phase)
                    key = CLEAR
                    if d < 2.1 + 0.5 * along:
                        key = "f"
                    elif d < 5.6 + 0.7 * math.sin((x + y) * math.tau / 24 + phase):
                        key = "d"
                    elif d < 6.6 + 0.7 * math.sin((x + y) * math.tau / 24 + phase) and along > .3:
                        key = "e"
                    c.set(x, y, key)
            frames.append(c)
    return frames, animations


CRESTS = [  # x, y, length; the pattern wraps around
    (6, 7, 9), (41, 3, 6), (56, 17, 14), (22, 21, 7), (3, 33, 6), (36, 31, 16),
    (63, 43, 6), (14, 46, 12), (46, 55, 7), (4, 61, 8), (28, 66, 6), (60, 66, 9),
]


def water(size: int = 72, steps: int = 4):
    """Open sea, repeating every 3 cells. Low contrast on purpose: it is the background."""
    frames = []
    for step in range(steps):
        c = Canvas(size, size)
        c.px = [["c"] * size for _ in range(size)]
        for i, (x, y, n) in enumerate(CRESTS):
            t = (step + i) % steps
            shift, grow = (0, 1, 2, 1)[t], (0, 1, 0, -1)[t]
            n += grow
            for k in range(n):
                rise = 0 if 1 < k < n - 3 else 1
                px, py = (x + k + shift) % size, (y + rise) % size
                c.set(px, py, "d")
                if rise == 0:
                    c.set(px, (py + 1) % size, "b")
            if t == 1:
                c.set((x + shift + 3) % size, y, "e")
        frames.append(c)
    return frames, {"idle": {"from": 0, "count": steps, "fps": 3, "loop": True}}


def raft(logs: int = 5):
    """Raft cell. Index bits say where the same piece continues: 1 = up, 2 = right, 4 = down, 8 = left."""
    frames = []
    for mask in range(16):
        up, right, down, left = (bool(mask >> i & 1) for i in range(4))
        x0, x1 = 0 if left else 2, TILE if right else TILE - 2
        y0, y1 = 0 if up else 2, TILE if down else TILE - 1
        c = Canvas(TILE, TILE)
        for y in range(y0, y1):
            for x in range(x0, x1):
                log, row = divmod(y, 4)
                # Log ends are staggered, so the short sides look hand made.
                cut = 1 if log % 2 else 0
                if (not left and x < x0 + cut) or (not right and x >= x1 - cut):
                    continue
                key = "qppo"[row]
                if not down and y >= y1 - 3:
                    key = "onm"[y - (y1 - 3)]
                elif row == 1 and _hash(x // 3, log, mask) < .16:
                    key = "o"
                elif row == 0 and _hash(x // 4, log, 7) < .25:
                    key = "s"
                if (not left and x == x0 + cut) or (not right and x == x1 - cut - 1):
                    key = "s" if row in (0, 1) and y < y1 - 3 else "o"
                c.set(x, y, key)
        # Rope lashings.
        for x in (5, 18):
            for y in range(y0, y1 - (0 if down else 1)):
                row = y % 4
                c.set(x, y, "4" if row != 3 else "2")
                c.set(x + 1, y, "3" if row != 3 else "1")
        out = Canvas(TILE, TILE)
        for y in range(TILE):
            for x in range(TILE):
                key = c.get(x, y)
                if key == CLEAR:
                    near = [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
                    if any(c.solid(*n) for n in near):
                        key = INK
                out.set(x, y, key)
        frames.append(out)
    return frames, {"mask": {"from": 0, "count": 16, "fps": 0, "loop": False}}


def boulder(shapes: list[dict]):
    """Faceted boulders with snow, for cliffs that cannot be built on. One frame per shape."""
    frames = []
    for i, s in enumerate(shapes):
        w, h = s["frame"]
        c = Canvas(w, h)
        for rock in s["rocks"]:
            _rock(c, *rock, seed=i * 31 + rock[0], snow=s.get("snow", True))
        frames.append(c)
    return frames, {"variant": {"from": 0, "count": len(frames), "fps": 0, "loop": False}}


def _polygon(points, x, y) -> bool:
    hit = False
    for (x1, y1), (x2, y2) in zip(points, points[1:] + points[:1]):
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            hit = not hit
    return hit


def _rock(c: Canvas, x0: int, y0: int, w: int, h: int, seed: int, snow: bool) -> None:
    def j(n, amount):
        return (_hash(seed, n) - .5) * amount

    at = lambda u, v: (x0 + u * w, y0 + v * h)
    # Shared corners: the facets meet at `peak`, `brow` and `knee`.
    west, shoulder = at(.02, .5 + j(1, .1)), at(.17 + j(2, .06), .2 + j(2, .1))
    peak, crest = at(.46 + j(3, .16), 0), at(.74 + j(4, .06), .1 + j(4, .1))
    east, brow = at(.97, .46 + j(5, .14)), at(.66 + j(6, .1), .4 + j(6, .1))
    knee, notch = at(.36 + j(7, .1), .54 + j(7, .1)), at(.14, .5)
    foot = at(.6 + j(8, .12), 1.1)
    hull = [at(.0, .8), west, shoulder, peak, crest, east, at(1, .84), at(.88, 1), at(.12, 1)]
    ridge = [west, shoulder, peak, crest, brow, knee, notch]
    side = [brow, crest, east, at(1.1, .8), at(1, 1.1), foot]
    fold = [knee, brow, foot, at(.4, 1.1)]

    def inside(x, y):
        return _polygon(hull, x + .5, y + .5)

    for y in range(y0 - 1, y0 + h + 2):
        for x in range(x0 - 1, x0 + w + 2):
            if not inside(x, y):
                if any(inside(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    c.set(x, y, INK)
                continue
            p = (x + .5, y + .5)
            if _polygon(ridge, *p):
                key = "3"
            elif _polygon(side, *p):
                key = "k"
            elif _polygon(fold, *p):
                key = "1"
            else:
                key = "2"
            if y > y0 + h * .86 and key != "k":
                key = "1" if key == "2" else "k"
            if snow and _polygon(ridge, *p):
                drip = round(math.sin((x + seed) * 1.1) + math.sin((x + seed) * .47))
                key = "6" if _polygon(ridge, p[0], p[1] + 2 + drip) else "4"
                if not inside(x + 1, y) or not _polygon(ridge, p[0] + 2, p[1]):
                    key = "4"
            elif not inside(x - 1, y) or not inside(x, y - 1):
                key = "3" if key in "12" else "2"
            c.set(x, y, key)
