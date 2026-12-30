"""The worlds of the levels (D-048): banks, sea and cliffs on cells of 32 px.

Land uses a dual grid: a tile lies between four cells and its index says which ones are land
(1 = top left, 2 = top right, 4 = bottom left, 8 = bottom right). Every world has three kinds of bank with the same
coastline, so any of them can stand next to any other; a boulder hides the seam. The inside of the land stays
empty: towers go there.
"""
import math

from ..canvas import NEIGHBOURS, Canvas
from ..palette import CLEAR, INK
from .shapes import _corner, _hash

TILE = 32
HALF = TILE / 2
VARIANTS = 2
MASKS = {"from": 0, "count": 16 * VARIANTS, "fps": 0, "loop": False}


def distance(mask: int, x: float, y: float, inset: float = 1, variant: int = 0) -> float:
    """Signed distance from the coast, negative on land. It wavers inside the tile, never on its border."""
    dx, dy = x - HALF, y - HALF
    quads = [(dx, dy), (-dx, dy), (dx, -dy), (-dx, -dy)]
    on = [q for i, q in enumerate(quads) if mask >> i & 1]
    off = [q for i, q in enumerate(quads) if not mask >> i & 1]
    if not on:
        return 99.0
    if not off:
        return -99.0
    if len(on) == 1:
        d = _corner(*on[0], 11)
    elif len(on) == 3:
        d = -_corner(*off[0], 8)
    elif mask in (3, 12):
        d = dy if mask == 3 else -dy
    elif mask in (5, 10):
        d = dx if mask == 5 else -dx
    else:
        d = min(_corner(*q, 11) for q in on)
    calm = max(0, min(1, min(x, TILE - x, y, TILE - y) / 7))
    turn = (x + y if mask in (3, 5, 10, 12) else x - y) / TILE * math.tau
    return d + inset + 1.6 * calm * math.sin(turn + (0, 2.4)[variant])


def _tiles(draw) -> tuple[list[Canvas], dict]:
    frames = []
    for variant in range(VARIANTS):
        for mask in range(16):
            c = Canvas(TILE, TILE)
            draw(c, mask, variant)
            frames.append(c)
    return frames, {"mask": MASKS}


def _notch(x: int, variant: int, width: int = 4, most: int = 3) -> int:
    """How far the edge of the grass hangs over the front in this column."""
    return int(_hash(x // width, variant, 5) * (most + 1))


def _ripple(x: int, y: int) -> float:
    """From 0 to 2: how much an edge drawn on the ground wavers. It changes by less than a pixel per pixel,
    or bits of the edge come off, and it repeats with the tiles."""
    turn = math.tau * 4 / TILE
    return 1 + math.sin(x * turn) * math.cos(y * turn)


# Fronts: colour of a pixel `up` px over the water on a front `high` px tall.

def _rock(x, up, high, variant, a, b):
    block = (x + 3 * variant) // 9
    split = high * (.35 + .3 * _hash(block, variant, 1))
    return b if (x + 3 * variant) % 9 >= 7 or up < split - ((x + 3 * variant) % 9) * .4 else a


def _columns(x, up, high, variant, a, b):
    return b if x % 8 >= 5 else a


def _ice(x, up, high, variant, a, b):
    k = (x + up // 2 + 5 * variant) % 16
    return b if k < 5 or up < 3 else a


def _soft(x, up, high, variant, a, b):
    return b if up <= high * .45 + math.sin((x + 9 * variant) / 5) * 1.4 else a


FRONTS = {"rock": _rock, "columns": _columns, "ice": _ice, "soft": _soft}


def bank(top: str, rim: str, front: str, tones: str, height: int = 13, beside: str = "", glow: bool = False):
    """Ground that ends with a front. `beside` names what stands in the water along it, `glow` lets lava run along the edge and over it."""
    def draw(c, mask, variant):
        def inside(x, y):
            return distance(mask, x + .5, y + .5, variant=variant) < 0

        for y in range(TILE):
            for x in range(TILE):
                if not inside(x, y):
                    if any(inside(x + dx, y + dy) for dx, dy in NEIGHBOURS):
                        c.set(x, y, INK)
                    continue
                up = next((k for k in range(1, height + 1) if not inside(x, y + k)), 0)
                if up:
                    hang = min(_notch(x, variant), height // 4)
                    c.set(x, y, rim if up > height - hang else INK if up == height - hang
                          else FRONTS[front](x, up, height, variant, *tones))
                else:
                    if glow and distance(mask, x + .5, y + .5, variant=variant) > -2.4 - _ripple(x, y):
                        c.set(x, y, "i")
                        continue
                    near = distance(mask, x + .5, y + .5, variant=variant) > -3 - _ripple(x, y) / 2
                    c.set(x, y, rim if near or not inside(x, y + height + 2) else top)
        if glow and mask == 3:  # only where the front is as wide as the tile: at a corner it would fall on dry land
            _lava_fall(c, inside, height, 9 + 6 * variant)
        if beside:
            BESIDE[beside](c, mask, variant)

    return _tiles(draw)


def _lava_fall(c: Canvas, inside, height: int, at: int) -> None:
    """A pool in the ground that runs over the front and spreads on the water."""
    foot = next((y for y in range(TILE - 1, -1, -1) if inside(at, y)), 0)
    for y in range(TILE):
        for x in range(TILE):
            aside = abs(x + .5 - at)
            source = math.hypot(aside / 8, (y + .5 - foot + height + 2) / 5)
            splash = math.hypot(aside / 7, (y + .5 - foot - 1) / 3)
            stream = aside / 4 if foot - height - 1 <= y <= foot else 9
            depth = min(source, splash, stream)
            if depth <= 1:
                c.set(x, y, "y" if depth < .55 else "i")


def _reeds(c: Canvas, mask: int, variant: int) -> None:
    """Tufts of reeds with their feet in the water."""
    tufts = 0
    for k in range(60):
        x, y = 5 + int(_hash(k, variant, 7) * 20), 14 + int(_hash(k, variant, 6) * 15)
        if tufts == 2 or not 2 < distance(mask, x + 1, y, variant=variant) < 7:
            continue
        tufts += 1
        for i, tall, lean in ((-4, 8, -1), (0, 13, 0), (4, 10, 1)):
            for j in range(tall):
                at = x + i + (lean if j > tall * .6 else 0)
                for d in (0, 1):
                    c.set(at + d, y - j, "o" if i == 0 and j >= tall - 5 else "B" if j < 3 else "C")


def _shards(c: Canvas, mask: int, variant: int) -> None:
    """Pieces of broken ice along the bank."""
    for k in range(5):
        x, y = 3 + int(_hash(k, variant, mask, 3) * 26), 3 + int(_hash(k, variant, mask, 4) * 26)
        size = 2 + int(_hash(k, variant, 9) * 3)
        if not size + 2 < distance(mask, x, y, variant=variant) < 11 or min(x, y, TILE - x, TILE - y) < size + 2:
            continue
        for j in range(-size + 1, size + 1):
            for i in range(-size - 1, size + 2):
                if abs(i) + abs(j) <= size + 1:
                    c.set(x + i, y + j, "6" if j < size - 1 else "5")


BESIDE = {"reeds": _reeds, "shards": _shards}


def beach(top: str, rim: str, sand: str, wet: str, depth: int = 9):
    """Ground that slopes into the sea: no front and no ink, a strip of sand instead."""
    def draw(c, mask, variant):
        for y in range(TILE):
            for x in range(TILE):
                d = distance(mask, x + .5, y + .5, -1, variant)
                edge = depth + _ripple(x, y)
                if d < 0:
                    c.set(x, y, wet if d > -3 else sand if d > -edge else rim if d > -edge - 3 else top)
    return _tiles(draw)


def coast(foam: str, shallow: str, steps: int = 4):
    """A ring of foam and one of shallow water around any land. One set of tiles per step of the animation."""
    frames, animations = [], {}
    for step in range(steps):
        swell = (0, .6, 1.2, .6)[step % 4]

        def draw(c, mask, variant):
            for y in range(TILE):
                for x in range(TILE):
                    d = distance(mask, x + .5, y + .5, variant=variant)
                    if -3 < d < 2.4 + swell / 2:
                        c.set(x, y, foam)
                    elif 2.4 <= d < 8 + swell:
                        c.set(x, y, shallow)

        animations[f"step_{step}"] = {**MASKS, "from": len(frames)}
        frames += _tiles(draw)[0]
    return frames, animations


def deep():
    """Deep water: the sea seen through a flat shadow."""
    def draw(c, mask, variant):
        for y in range(TILE):
            for x in range(TILE):
                if distance(mask, x + .5, y + .5, variant=variant) < 0:
                    c.set(x, y, "~")
    return _tiles(draw)


CRESTS = [(10, 14, 13), (62, 42, 18), (30, 74, 15)]  # x, y, length; the pattern repeats every three cells


def sea(water: str, crest: str, steps: int = 4):
    """Open sea: flat, with a few broad waves."""
    size, frames = TILE * 3, []
    for step in range(steps):
        c = Canvas(size, size)
        c.px = [[water] * size for _ in range(size)]
        for i, (x, y, n) in enumerate(CRESTS):
            for k in range(n):
                for dy in (0, 1):
                    c.set((x + k + (0, 1, 2, 1)[(step + i) % steps]) % size, y + dy, crest)
        frames.append(c)
    return frames, {"idle": {"from": 0, "count": steps, "fps": 3, "loop": True}}


def raft(plank: str = "p", side: str = "o", cover: str = "", front: int = 7):
    """Raft cell: three planks and a rope. Bits say where the piece goes on: 1 = up, 2 = right, 4 = down, 8 = left."""
    frames, middle = [], (HALF - 3, HALF + 3)
    for mask in range(16):
        up, right, down, left = (bool(mask >> i & 1) for i in range(4))
        x0, x1, y0, y1 = 0 if left else 2, TILE if right else TILE - 2, 0 if up else 2, TILE - 1
        c = Canvas(TILE, TILE)
        for y in range(y0, y1):
            for x in range(x0, x1):
                corner = min(x - x0, x1 - 1 - x) + min(y - y0, y1 - 1 - y) < 2
                rim = x in (x0, x1 - 1) or y in (y0, y1 - 1)
                if corner and not (x in (x0, x1 - 1) and y in (y0, y1 - 1)):
                    c.set(x, y, INK)
                elif not corner:
                    plank_edge = (x - 1) % 10 == 9 and y < y1 - front
                    c.set(x, y, INK if rim or y == y1 - front else side if y > y1 - front or plank_edge else plank)
        if cover:  # snow or ash in two corners
            for y in range(y0 + 1, y1 - front):
                for x in range(x0 + 1, x1 - 1):
                    if x + y < x0 + y0 + 12 or x + y > x1 + y1 - front - 9:
                        c.set(x, y, cover)
        for k in range(int(middle[0]), int(middle[1])):
            for tied, x, y in ((left, 0, k), (left, 1, k), (right, TILE - 1, k), (right, TILE - 2, k),
                               (up, k, 0), (up, k, 1), (down, k, TILE - 1), (down, k, TILE - 2)):
                if tied:
                    c.set(x, y, "q")
        frames.append(c)
    return frames, {"mask": {"from": 0, "count": 16, "fps": 0, "loop": False}}


BITES = [(0, [(6, 3, 6), (25, 4, 7)]), (10, [(4, 10, 5), (16, 9, 7), (28, 11, 5)]), (17, [(3, 18, 5), (14, 17, 5), (26, 17, 7)])]


def raft_gnawed():
    """The raft while King Beaver eats it: the 16 masks of `raft` in three stages, fresh wood along the bites.

    He eats from the far side only, so a strip is left: holes all around would leave hooked shapes (D-006).
    """
    whole, frames = raft()[0], []
    for gone, bites in BITES:
        for mask, cell in enumerate(whole):
            c = Canvas(TILE, TILE)
            for y in range(TILE):
                for x in range(TILE):
                    px = x if mask % 3 else TILE - 1 - x  # not the same bites in every cell
                    away = min(math.hypot(px - bx, y - by) - r for bx, by, r in bites)
                    away = min(away, y - gone) if gone else away
                    if away >= 0 and cell.solid(x, y):
                        c.set(x, y, INK if away < 1.2 else "q" if away < 3 and cell.get(x, y) != INK else cell.get(x, y))
            frames.append(c)
    return frames, {f"bite_{k}": {"from": 16 * k, "count": 16, "fps": 0, "loop": False} for k in range(3)}
