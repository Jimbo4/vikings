"""Terrain tiles.

Land uses a dual grid: tiles are drawn half a cell off the level grid, so each tile only depends on
the four cells around one grid vertex. 16 tiles cover every shape, diagonals included.
Tile index bits: 1 = top-left cell, 2 = top-right, 4 = bottom-left, 8 = bottom-right.
"""
import math

from ..canvas import NEIGHBOURS, Canvas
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


def land(top: str, face: str, foot: str = "", height: int = 6, inset: float = 1):
    """Raised ground: flat top, plain vertical face towards the viewer, ink outline.

    `foot` colours the lower half of the face, two tones at most.
    """
    frames = []
    for mask in range(16):
        def inside(x, y):
            return _distance(mask, x + .5, y + .5, inset) < 0

        c = Canvas(TILE, TILE)
        for y in range(TILE):
            for x in range(TILE):
                if not inside(x, y):
                    if any(inside(x + dx, y + dy) for dx, dy in NEIGHBOURS):
                        c.set(x, y, INK)
                elif inside(x, y + height + 1):
                    c.set(x, y, top)
                elif inside(x, y + height):  # rim between top and face
                    c.set(x, y, INK)
                else:
                    c.set(x, y, foot if foot and not inside(x, y + (height + 1) // 2) else face)
        frames.append(c)
    return frames, {"mask": {"from": 0, "count": 16, "fps": 0, "loop": False}}


def mountain(variants: list[list[list[int]]], size: list[int], light: str = "2", dark: str = "1", snow: str = "6"):
    """One mountain per frame, drawn per cell over `scree`. Each peak is apex x, apex y, left foot, right foot,
    foot y, snow depth (0 = none). Two flat sides and a single cap of snow: nothing else.
    """
    frames = []
    for peaks in variants:
        out = Canvas(*size)
        for ax, ay, x0, x1, y1, cap in peaks:
            c = Canvas(*size)
            for y in range(ay, y1):
                t = (y - ay + 1.5) / (y1 - ay)
                bulge = min(1, t * 1.25)  # steep shoulders, vertical feet
                left, right = ax - (ax - x0) * bulge, ax + (x1 - ax) * bulge
                ridge = ax + 1 + (x1 - ax) * .3 * min(1, t * 1.4)
                for x in range(round(left), max(round(right), round(left) + 2)):
                    # The snow ends in one broad tooth, lower on the lit side.
                    edge = ay + cap + (3 if x < ridge - 1 else 0)
                    c.set(x, y, snow if cap and y < edge else light if x < ridge else dark)
            grown = c.outlined()
            out.blit(grown, -1, -1, clip=True)
        frames.append(out)
    return frames, {"variant": {"from": 0, "count": len(frames), "fps": 0, "loop": False}}


def coast(steps: int = 4, inset: float = 1):
    """A ring of foam and one of shallow water around any land. One 16-tile set per animation step."""
    frames, animations = [], {}
    for step in range(steps):
        swell = (0, .5, 1, .5)[step % 4]
        animations[f"step_{step}"] = {"from": len(frames), "count": 16, "fps": 0, "loop": False}
        for mask in range(16):
            c = Canvas(TILE, TILE)
            for y in range(TILE):
                for x in range(TILE):
                    d = _distance(mask, x + .5, y + .5, inset)
                    if -2 < d < 3:
                        c.set(x, y, "f")
                    elif 3 <= d < 6 + swell:
                        c.set(x, y, "d")
            frames.append(c)
    return frames, animations


CRESTS = [(8, 10, 10), (46, 30, 14), (20, 54, 12)]  # x, y, length; the pattern wraps around


def water(size: int = 72, steps: int = 4):
    """Open sea, repeating every 3 cells: flat blue and a few broad waves."""
    frames = []
    for step in range(steps):
        c = Canvas(size, size)
        c.px = [["c"] * size for _ in range(size)]
        for i, (x, y, n) in enumerate(CRESTS):
            shift = (0, 1, 2, 1)[(step + i) % steps]
            for k in range(n):
                for dy in (0, 1):
                    c.set((x + k + shift) % size, (y + dy) % size, "d")
        frames.append(c)
    return frames, {"idle": {"from": 0, "count": steps, "fps": 3, "loop": True}}


def raft(board: int = 8):
    """Raft cell: three broad boards. Index bits say where the same piece continues:
    1 = up, 2 = right, 4 = down, 8 = left."""
    frames = []
    for mask in range(16):
        up, right, down, left = (bool(mask >> i & 1) for i in range(4))
        x0, x1 = 0 if left else 2, TILE if right else TILE - 2
        y0, y1 = 0 if up else 2, TILE if down else TILE - 1
        c = Canvas(TILE, TILE)
        for y in range(y0, y1):
            for x in range(x0, x1):
                seam = y % board >= board - 2
                front = not down and y >= y1 - 4
                c.set(x, y, "o" if seam or front else "p")
        out = Canvas(TILE, TILE)
        for y in range(TILE):
            for x in range(TILE):
                edge = c.get(x, y) == CLEAR and any(c.solid(x + dx, y + dy) for dx, dy in NEIGHBOURS)
                out.set(x, y, INK if edge else c.get(x, y))
        frames.append(out)
    return frames, {"mask": {"from": 0, "count": 16, "fps": 0, "loop": False}}
