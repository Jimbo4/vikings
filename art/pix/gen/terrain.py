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

    `foot` colours the lower half of the face, two tones at most. Seen straight from above there is no face: height -1.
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
    """Each peak is apex x, apex y, left foot, right foot, foot y, snow depth (0 = none), half width of a flat top.
    Two flat sides and a single cap of snow: nothing else. Every variant gives two frames, itself and its mirror
    image, always lit from the left.
    """
    frames, w = [], size[0]
    both = [side for peaks in variants for side in (peaks, [[w - p[0], p[1], w - p[3], w - p[2], *p[4:]] for p in peaks])]
    for peaks in both:
        out = Canvas(*size)
        for ax, ay, x0, x1, y1, cap, *top in peaks:
            flat = top[0] if top else 0
            c = Canvas(*size)
            for y in range(ay, y1):
                t = (y - ay + 1.5) / (y1 - ay)
                bulge = min(1, t * 1.4)  # steep shoulders, vertical feet
                level = flat * min(1, (y - ay + 1) / 3)  # rounded corners of a flat top
                left, right = min(ax - level, ax - (ax - x0) * bulge), max(ax + level, ax + (x1 - ax) * bulge)
                ridge = ax + 1 + (x1 - ax) * .3 * min(1, t * 1.4)
                for x in range(round(left), max(round(right), round(left) + 2)):
                    # The snow ends in one broad tooth, lower on the lit side.
                    edge = ay + cap + (cap // 3 if x < ridge - 1 else 0)
                    c.set(x, y, snow if cap and y < edge else light if x < ridge else dark)
            out.blit(c.outlined(), -1, -1, clip=True)
        frames.append(out.cleaned())
    return frames, {"variant": {"from": 0, "count": len(frames), "fps": 0, "loop": False}}


def _holds(points: list[list[int]], x: float, y: float) -> bool:
    """Whether a polygon contains a point."""
    inside = False
    for (x0, y0), (x1, y1) in zip(points, points[1:] + points[:1]):
        if (y0 > y) != (y1 > y) and x < x0 + (y - y0) * (x1 - x0) / (y1 - y0):
            inside = not inside
    return inside


def massif(variants: list[list[list]], size: list[int], top: str = "3", light: str = "2", dark: str = "1"):
    """Rocks seen from above and in front. Each one is a height, the polygon of its top and, if any, of its snow.

    The front is the top moved down by the height: facets that look right are dark. Every variant gives two
    frames, itself and its mirror image, always lit from the left.
    """
    frames, w = [], size[0]
    for rocks in variants:
        for flip in (False, True):
            out = Canvas(*size)
            for height, *shapes in rocks:
                face, *snow = [[[w - x, y] for x, y in shape] if flip else shape for shape in shapes]
                c = Canvas(*size)
                for x in range(w):
                    column = [y for y in range(size[1]) if _holds(face, x + .5, y + .5)]
                    if not column:
                        continue
                    edge = [max((y for y in range(size[1]) if _holds(face, x + d + .5, y + .5)), default=None) for d in (-2, 2)]
                    turns = edge[1] is None or edge[0] is not None and edge[1] < edge[0] - 1
                    for y in range(column[0], min(column[-1] + height + 1, size[1])):
                        white = any(_holds(s, x + .5, y + .5) for s in snow)
                        c.set(x, y, (("6" if white else top) if y <= column[-1] else dark if turns else light))
                out.blit(c.cleaned().outlined(), -1, -1, clip=True)
            frames.append(out)
    return frames, {"variant": {"from": 0, "count": len(frames), "fps": 0, "loop": False}}


def _nearest(line: list[list[int]], x: float, y: float) -> tuple[float, int]:
    """Distance from an open line, and which of its segments is the nearest."""
    found = []
    for i, ((x0, y0), (x1, y1)) in enumerate(zip(line, line[1:])):
        dx, dy = x1 - x0, y1 - y0
        k = min(1, max(0, ((x - x0) * dx + (y - y0) * dy) / (dx * dx + dy * dy)))
        found.append((math.dist((x0 + k * dx, y0 + k * dy), (x, y)), i))
    return min(found)


def crest(variants: list[list[list]], size: list[int], snow: float = .42):
    """Mountains seen straight from above: each one is its outline and the line of its crest.

    Every side of the outline is one slope, light if it looks up or left. Snow lies along the crest and ends in
    broad teeth. Every variant gives two frames, itself and its mirror image, always lit from the left.
    """
    frames, w = [], size[0]
    for peaks in variants:
        for flip in (False, True):
            out = Canvas(*size)
            for shapes in peaks:
                # A mirrored outline is read backwards, so that its sides keep the same direction.
                foot, top = [[[w - x, y] for x, y in shape][::-1] if flip else shape for shape in shapes]
                sides = [*foot, foot[0]]
                c = Canvas(*size)
                for y in range(size[1]):
                    for x in range(w):
                        if not _holds(foot, x + .5, y + .5):
                            continue
                        up, down = _nearest(top, x + .5, y + .5)[0], _nearest(sides, x + .5, y + .5)
                        (x0, y0), (x1, y1) = sides[down[1]], sides[down[1] + 1]
                        light = (y1 - y0) * 1.0 - (x1 - x0) * .8 < 0  # the side looks up or left
                        tooth = abs((x + y if light else x - y) % 10 - 5) / 5 - .5
                        white = up / (up + down[0]) < snow + .16 * tooth
                        c.set(x, y, ("6" if light else "3") if white else "2" if light else "1")
                out.blit(c.cleaned().outlined(), -1, -1, clip=True)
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


def raft(front: int = 4):
    """Raft cell: one square platform per cell, tied to the next ones with rope, so cells can be counted.
    Seen straight from above there is no front: -1.

    Index bits say where the same piece continues: 1 = up, 2 = right, 4 = down, 8 = left.
    """
    frames, middle = [], (HALF - 3, HALF + 3)
    for mask in range(16):
        up, right, down, left = (bool(mask >> i & 1) for i in range(4))
        x0, x1, y0, y1 = 1 if left else 2, TILE - 1 if right else TILE - 2, 1 if up else 2, TILE - 1
        c = Canvas(TILE - 2, TILE - 2)
        for y in range(y0, y1):
            for x in range(x0, x1):
                corner = x in (x0, x1 - 1) and y in (y0, y1 - 1)
                if not corner:
                    c.set(x - 1, y - 1, "o" if y >= y1 - front - 1 else "p")
        out = c.outlined()
        for k in range(TILE):
            if middle[0] <= k < middle[1]:
                for tied, x, y in ((left, 0, k), (left, 1, k), (right, TILE - 1, k), (right, TILE - 2, k),
                                   (up, k, 0), (up, k, 1), (down, k, TILE - 1), (down, k, TILE - 2)):
                    if tied:
                        out.set(x, y, "q")
        frames.append(out)
    return frames, {"mask": {"from": 0, "count": 16, "fps": 0, "loop": False}}


# Corner cuts (top left, top right, bottom left, bottom right) and the middles of the pieces it breaks into.
FLOES = [((7, 2, 3, 5), [(6, 6), (17, 8), (7, 17), (17, 18)]),
         ((2, 5, 6, 2), [(8, 5), (18, 11), (5, 14), (14, 19)]),
         ((3, 7, 2, 4), [(5, 9), (15, 5), (18, 16), (8, 19)])]
SLAB = TILE - 2


def _slab(cuts, seeds, gap: float = 0, part: bool = False) -> Canvas:
    """One slab, broken where two pieces are nearer than `gap`; `part` opens only the first crack."""
    def inside(x, y, gap):
        u, v = (x, SLAB - 1 - x), (y, SLAB - 1 - y)
        if min(u + v) < 0 or any(u[i % 2] + v[i // 2] < cut for i, cut in enumerate(cuts)):
            return False
        (a, i), (b, j) = sorted((math.dist((x, y), s), i) for i, s in enumerate(seeds))[:2]
        return part and i + j > 2 or (b * b - a * a) / (2 * math.dist(seeds[i], seeds[j])) >= gap

    c, whole = Canvas(SLAB, SLAB), gap < 2  # a cracked slab still holds: water shows in the cracks
    for y in range(SLAB):
        for x in range(SLAB):
            if inside(x, y, gap):
                c.set(x, y, "f" if inside(x, y + (5 if whole else 3), 0 if whole else gap) else "e")
            elif whole and inside(x, y, 0):
                c.set(x, y, "c")
    return c


def floe():
    """A slab of ice, one per cell, in three shapes. The ink outline says it is solid, unlike a frozen zone.

    For each shape: `whole`, `crack` (one frame per warning), `melt`, `trace` (where it will be back), `form`.
    """
    def under(c: Canvas) -> Canvas:
        out = Canvas(TILE, TILE)
        out.blit(c.swapped({"f": "d", "e": "d"}), 1, 1)
        return out

    frames, animations = [], {}
    for n, shape in enumerate(FLOES, 1):
        whole, first, cracked, *apart = (_slab(*shape, *how).cleaned() for how in
                                                ((), (1, True), (1,), (2,), (3,), (4,)))
        whole, first, cracked, *apart = (c.outlined() for c in (whole, first, cracked, *apart))
        trace = [under(_slab(*shape, gap).cleaned()) for gap in (2, 3)]
        for name, group, fps, loop in (("whole", [whole], 0, False), ("crack", [first, cracked], 0, False),
                                       ("melt", [*apart, trace[0]], 8, False), ("trace", trace, 2, True),
                                       ("form", [*apart[::-1], cracked, whole], 8, False)):
            animations[f"{name}_{n}"] = {"from": len(frames), "count": len(group), "fps": fps, "loop": loop}
            frames += group
    return frames, animations
