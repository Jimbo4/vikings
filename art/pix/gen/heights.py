"""What stands on the cliffs of each world: rocks and cherry trees, peaks of ice and firs, volcanoes and columns.

A block covers w x h cells of 32 px. Its `tall` drawings rise above them, only where nobody can build there;
the `low` ones stay inside. Light comes from the upper left.
"""
import math

from ..canvas import Canvas
from ..palette import CLEAR
from .shapes import _hash, _holds

TILE = 32
RISE = 26  # how far a drawing may rise above its cells


def _stamp(out: Canvas, c: Canvas) -> None:
    """Clean, outline and lay a piece. Only the box that holds it is worked on: pictures are large."""
    rows = [j for j, row in enumerate(c.px) if any(key != CLEAR for key in row)]
    if not rows:
        return
    columns = [i for i in range(c.w) if any(c.px[j][i] != CLEAR for j in rows)]
    x0, x1 = max(0, columns[0] - 2), min(c.w, columns[-1] + 3)
    y0, y1 = max(0, rows[0] - 2), min(c.h, rows[-1] + 3)
    box = Canvas(x1 - x0, y1 - y0)
    box.px = [row[x0:x1] for row in c.px[y0:y1]]
    out.blit(box.cleaned().outlined(), x0 - 1, y0 - 1, clip=True)


def _around(out: Canvas, x: float, y: float, rx: float, ry: float) -> list[tuple[int, int]]:
    """Pixels of a box inside the canvas."""
    return [(i, j) for j in range(max(0, int(y - ry)), min(out.h, int(y + ry) + 2))
            for i in range(max(0, int(x - rx)), min(out.w, int(x + rx) + 2))]


def _block(w: int, h: int) -> Canvas:
    return Canvas(w * TILE + 4, h * TILE + RISE)


def rock(out: Canvas, x: float, y: float, w: float, d: float, high: int, tones: str, cap: str = "") -> None:
    """A boulder seen from above and in front: an uneven octagon, then its front. x, y: upper left corner."""
    cut = min(w, d) * .3
    face = [[x + cut, y], [x + w - cut * 1.3, y], [x + w, y + cut], [x + w, y + d - cut], [x + w * .68, y + d],
            [x + w * .3, y + d], [x, y + d - cut * 1.2], [x, y + cut * .9]]
    face = [[a + (_hash(k, int(x), int(y), 1) - .5) * w * .13, b + (_hash(k, int(x), int(y), 2) - .5) * d * .13] for k, (a, b) in enumerate(face)]
    top, light, dark = tones
    c = Canvas(out.w, out.h)
    for i in range(max(0, int(x - w * .1)), min(out.w, int(x + w * 1.1) + 2)):
        column = [j for j in range(max(0, int(y - d * .1) - 1), min(out.h, int(y + d * 1.1) + 2)) if _holds(face, i + .5, j + .5)]
        if column:
            for j in range(column[0], min(column[-1] + high + 1, out.h)):
                turned = i > x + w * .68 or i < x + w * .12
                grown = math.hypot((i - x - w * .36) / w, (j - y - d * .3) / d) < .36 + .05 * math.sin(i * .45)
                flat = cap if cap and grown else top
                c.set(i, j, flat if j <= column[-1] else dark if turned else light)
    _stamp(out, c)


def _balls(out: Canvas, balls: list, light: str, dark: str, spots: str = "") -> None:
    """A crown of leaves: circles lit from the upper left."""
    c = Canvas(out.w, out.h)
    for i, j in {at for x, y, r in balls for at in _around(out, x, y, r, r)}:
        if any(math.hypot(i + .5 - x, (j + .5 - y) * 1.1) < r for x, y, r in balls):
            lit = any(math.hypot(i + .5 - x + r * .28, (j + .5 - y) * 1.1 + r * .34) < r * .74 for x, y, r in balls)
            c.set(i, j, light if lit else dark)
    if spots:
        for k, (x, y, r) in enumerate(balls):
            i, j = int(x - r * .4 + 3 * (k % 2)), int(y - r * .35)
            for di, dj in ((0, 0), (1, 0), (0, 1), (1, 1)):
                c.set(i + di, j + dj, spots)
    _stamp(out, c)


def _trunk(out: Canvas, x: float, y: float, high: int, half: float) -> None:
    c = Canvas(out.w, out.h)
    for j in range(high):
        wide = half + (1.5 if j > high - 3 else 0)
        for i in range(round(x - wide), round(x + wide)):
            c.set(i, int(y) - high + 1 + j, "n" if i > x else "o")
    _stamp(out, c)


def cherry(out: Canvas, x: float, y: float, r: float) -> None:
    """A cherry tree in bloom. x, y: foot of the trunk; r: half width of the crown."""
    high = round(r * .9)
    _trunk(out, x, y, high + 4, max(2, r * .13))
    top = y - high - r * .35
    _balls(out, [(x - r * .52, top + r * .18, r * .5), (x + r * .5, top + r * .22, r * .5), (x, top + r * .34, r * .5),
                 (x - r * .22, top - r * .26, r * .5), (x + r * .28, top - r * .2, r * .46)], "b", "a", "6")


def bush(out: Canvas, x: float, y: float, r: float, light: str = "C", dark: str = "B", spots: str = "b") -> None:
    _balls(out, [(x - r * .5, y - r * .5, r * .6), (x + r * .5, y - r * .45, r * .58), (x, y - r * .8, r * .62)], light, dark, spots)


def peak(out: Canvas, x: float, foot: float, half: float, high: float, light: str = "f", mid: str = "e", dark: str = "g") -> None:
    """A mountain of ice: three facets, snow on the tip, a broken foot."""
    c = Canvas(out.w, out.h)
    for j in range(round(foot - high), round(foot) + 1):
        t = (j - foot + high) / high
        wide = half * (.1 + .9 * t ** .85)
        ridge = x + math.sin(t * 9) * half * .1 + half * .12 * t
        shoulder = x - wide + wide * (.35 + .25 * t)
        for i in range(round(x - wide), round(x + wide)):
            if j > foot - abs(math.sin(i * .45)) * 3 - (abs(i - x) / half) * 4:
                continue
            snow = t < .3 + .1 * math.sin(i * .8)
            c.set(i, j, "6" if snow else dark if i > ridge else light if i < shoulder else mid)
    _stamp(out, c)


def fir(out: Canvas, x: float, y: float, high: int) -> None:
    """A fir loaded with snow."""
    _trunk(out, x, y, 5, 2)
    for k in range(3):
        c, tall = Canvas(out.w, out.h), high * .46
        foot = y - 3 - k * high * .24
        half = high * (.36 - .075 * k)
        for j in range(round(foot - tall), round(foot)):
            t = (j - foot + tall) / tall
            for i in range(round(x - half * t - 1), round(x + half * t + 1)):
                c.set(i, j, "6" if t < .62 + .12 * math.sin(i * 1.3) else "B")
        _stamp(out, c)


def volcano(out: Canvas, x: float, foot: float, half: float, high: float, seed: int = 0) -> None:
    """A cone with a bright crater and streams of lava."""
    top, mouth = foot - high, half * .3
    c = Canvas(out.w, out.h)
    edge = lambda j: mouth + (half - mouth) * max(0, (j - top) / high) ** 1.5
    for j in range(round(top), round(foot + half * .12)):
        wide = edge(min(j, foot))
        for i in range(round(x - wide), round(x + wide)):
            if j > foot and abs(i - x) > half * (1 - ((j - foot) / (half * .12)) ** 2 * .5):
                continue
            rib = math.sin((i - x) / max(wide, 1) * 7 + seed)
            c.set(i, j, "u" if i > x + wide * .3 or rib < -.72 else "w" if i < x - wide * .62 else "v")
    for k, side in enumerate((-.32, .12, .5)[: 3 if half > 26 else 2]):
        end = (.92, .6, .78)[(k + seed) % 3]
        for j in range(round(top + 2), round(top + high * end)):
            t = (j - top) / high
            at = x + side * edge(j) * min(1.05, .5 + t * 2) + math.sin(t * 9 + k * 2 + seed) * 2
            wide = 3 if t < end - .12 else 2
            for i in range(round(at - wide), round(at + wide)):
                c.set(i, j, "y" if abs(i + .5 - at) < wide - 1.4 else "i")
    _stamp(out, c)
    c = Canvas(out.w, out.h)
    for i, j in _around(out, x, top + 1, mouth + 1, mouth * .42 + 1):
        r = math.hypot((i + .5 - x) / (mouth + 1), (j + .5 - top - 1) / (mouth * .42 + 1))
        if r < 1:
            c.set(i, j, "w" if r > .76 else "i" if r > .5 else "y")
    _stamp(out, c)


def columns(out: Canvas, x: float, y: float, spots: list, wide: int = 9) -> None:
    """Columns of basalt: x and y of the foot of the group, then column, row and height of each one."""
    for i, j, high in spots:
        c = Canvas(out.w, out.h)
        left, foot = round(x + i * (wide - 1)), round(y + j * 5)
        for b in range(wide):
            cut = 2 if b in (0, wide - 1) else 1 if b in (1, wide - 2) else 0
            for a in range(foot - high - 6 + cut, foot + 1 - cut):
                c.set(left + b, a, "w" if a < foot - high - cut else "u" if b >= wide * .6 else "v")
        _stamp(out, c)


def _spring(c, w, h, n):
    """Bare rock and fallen petals: green means that one can build there."""
    foot = c.h - 3
    if (w, h) == (3, 2):
        rock(c, 4, 30, 56, 34, 20, "321", "b"), rock(c, 52, 22, 42, 38, 22, "321")
        cherry(c, 30, 52, 23) if n % 2 else cherry(c, 72, 48, 22)
        rock(c, 60, 62, 26, 14, 9, "321"), bush(c, 22, foot - 1, 9, "b", "a", "6")
    elif (w, h) == (2, 2):
        if n % 2:
            rock(c, 6, 40, 52, 30, 14, "321", "b"), cherry(c, 33, 66, 27)
        else:
            rock(c, 3, 22, 48, 34, 24, "321", "b"), rock(c, 36, 48, 26, 20, 14, "321"), cherry(c, 22, 44, 17)
    elif (w, h) == (2, 1):
        rock(c, 4, 26, 36, 16, 11, "321"), (cherry(c, 48, foot, 15) if n % 2 else rock(c, 36, 32, 24, 12, 8, "321", "b"))
    elif (w, h) == (1, 2):
        cherry(c, 19, foot - 2, 15), rock(c, 2, 75, 11, 7, 5, "321")
    elif n % 3 == 0:
        cherry(c, 18, foot, 15)
    elif n % 3 == 1:
        rock(c, 4, 28, 26, 15, 10, "321", "b")
    else:
        rock(c, 8, 32, 20, 11, 8, "321"), bush(c, 10, foot, 7, "b", "a", "6")


def _winter(c, w, h, n):
    foot = c.h - 4
    if (w, h) == (3, 2):
        peak(c, 34 + 28 * (n % 2), foot - 12, 32, 72), peak(c, 70 - 44 * (n % 2), foot - 2, 24, 44)
        fir(c, 50, foot, 22)
    elif (w, h) == (2, 2):
        peak(c, 32, foot - 6, 29, 76), (fir(c, 53, foot, 24) if n % 2 else peak(c, 15, foot, 13, 28))
    elif (w, h) == (2, 1):
        (peak(c, 22, foot, 19, 40), fir(c, 50, foot, 26)) if n % 2 else (fir(c, 15, foot, 28), fir(c, 34, foot - 4, 22), fir(c, 52, foot, 30))
    elif (w, h) == (1, 2):
        peak(c, 18, foot - 8, 14, 62), fir(c, 25, foot, 20)
    elif n % 3 == 0:
        fir(c, 18, foot, 34)
    elif n % 3 == 1:
        peak(c, 18, foot, 14, 34)
    else:
        fir(c, 11, foot - 4, 24), fir(c, 24, foot, 20)


def pool(out: Canvas, x: float, y: float, w: float, d: float) -> None:
    """A pool of lava in the rock."""
    c = Canvas(out.w, out.h)
    for j in range(out.h):
        for i in range(out.w):
            r = math.hypot((i + .5 - x) / w, (j + .5 - y) / d) + .07 * math.sin(i * .5 + j)
            if r < 1:
                c.set(i, j, "w" if r > .82 else "i" if r > .5 else "y")
    _stamp(out, c)


def _volcano(c, w, h, n):
    foot = c.h - 9
    if (w, h) == (3, 2):
        volcano(c, 52, foot - 6, 46, 66, n), columns(c, 4, foot + 5, [(0, 0, 12), (1, .4, 7)]), pool(c, 82, foot, 10, 5)
    elif (w, h) == (2, 2):
        volcano(c, 34, foot - 8, 31, 60, n)
        columns(c, 5, foot + 5, [(0, 0, 9), (1, .4, 5)]) if n % 2 else pool(c, 44, foot + 1, 11, 5)
    elif (w, h) == (2, 1):
        if n % 2:
            volcano(c, 24, foot, 21, 34, n), rock(c, 46, 38, 15, 8, 6, "wvu")
        else:
            rock(c, 4, 26, 30, 15, 12, "wvu"), pool(c, 48, foot - 2, 12, 6)
    elif (w, h) == (1, 2):
        rock(c, 4, 26, 27, 20, 26, "wvu"), columns(c, 6, foot + 5, [(0, 0, 14), (1, .4, 9), (2, .2, 5)])
    elif n % 3 == 0:
        columns(c, 5, foot + 5, [(0, -2, 13), (2, -2, 18), (1, 0, 9)])
    elif n % 3 == 1:
        rock(c, 5, 30, 25, 14, 9, "wvu")
    else:
        volcano(c, 18, foot + 1, 15, 24, n)


def _spring_low(c, w, h, n):
    foot = c.h - 3
    if (w, h) == (3, 2):
        rock(c, 4, 36, 50, 30, 16, "321", "b"), rock(c, 54, 32, 38, 32, 20, "321")
        cherry(c, 72 - 40 * (n % 2), foot - 6, 21), rock(c, 40, 72, 22, 9, 6, "321")
    elif (w, h) == (2, 2):
        if n % 2:
            rock(c, 6, 40, 52, 30, 14, "321", "b"), cherry(c, 33, foot - 5, 23)
        else:
            rock(c, 3, 32, 46, 28, 20, "321", "b"), rock(c, 36, 58, 26, 14, 10, "321"), cherry(c, 19, foot - 2, 14)
    elif (w, h) == (2, 1):
        rock(c, 4, 32, 34, 13, 8, "321"), (cherry(c, 48, foot, 11) if n % 2 else rock(c, 37, 36, 24, 10, 6, "321", "b"))
    elif (w, h) == (1, 2):
        _spring(c, w, h, n)
    elif n % 3 == 0:
        cherry(c, 18, foot, 11)
    elif n % 3 == 1:
        rock(c, 4, 31, 26, 13, 8, "321", "b")
    else:
        rock(c, 8, 34, 20, 10, 7, "321"), bush(c, 10, foot, 6, "b", "a", "6")


def _winter_low(c, w, h, n):
    foot = c.h - 4
    if (w, h) == (3, 2):
        peak(c, 34 + 28 * (n % 2), foot - 6, 30, 50), peak(c, 72 - 46 * (n % 2), foot, 22, 36), fir(c, 50, foot, 22)
    elif (w, h) == (2, 2):
        peak(c, 32, foot - 4, 28, 52), (fir(c, 53, foot, 24) if n % 2 else peak(c, 15, foot, 13, 28))
    elif (w, h) == (2, 1):
        if n == 0:
            fir(c, 14, foot - 1, 18), rock(c, 26, 33, 28, 12, 8, "7eg", "6"), fir(c, 56, foot, 22)
        elif n == 1:
            peak(c, 22, foot, 18, 24), fir(c, 50, foot, 22)
        elif n == 2:
            fir(c, 13, foot, 23), fir(c, 25, foot - 3, 17), peak(c, 48, foot, 14, 19)
        else:
            rock(c, 5, 34, 20, 10, 7, "7eg", "6"), fir(c, 36, foot, 23), fir(c, 53, foot - 3, 17)
    elif (w, h) == (1, 2):
        if n == 0:
            peak(c, 18, foot - 8, 14, 46), fir(c, 25, foot, 20)
        elif n == 1:
            fir(c, 24, foot - 26, 21), rock(c, 5, 58, 25, 15, 11, "7eg", "6")
        elif n == 2:
            fir(c, 12, foot - 25, 18), peak(c, 20, foot, 14, 32)
        else:
            rock(c, 9, 34, 20, 11, 8, "7eg", "6"), fir(c, 13, foot - 3, 23), fir(c, 25, foot, 18)
    elif n % 3 == 0:
        fir(c, 18, foot, 22)
    elif n % 3 == 1:
        peak(c, 18, foot, 14, 24)
    else:
        fir(c, 11, foot - 2, 18), fir(c, 24, foot, 20)


def _volcano_low(c, w, h, n):
    foot = c.h - 9
    if (w, h) == (3, 2):
        volcano(c, 52, foot - 6, 44, 38, n), columns(c, 4, foot + 5, [(0, 0, 12), (1, .4, 7)]), pool(c, 82, foot, 10, 5)
    elif (w, h) == (2, 2):
        volcano(c, 34, foot - 8, 30, 38, n)
        columns(c, 5, foot + 5, [(0, 0, 9), (1, .4, 5)]) if n % 2 else pool(c, 44, foot + 1, 11, 5)
    elif (w, h) == (2, 1):
        if n % 2:
            rock(c, 28, 32, 32, 13, 8, "wvu"), columns(c, 5, foot + 4, [(0, 0, 12), (1, .4, 8), (2, .2, 4)])
        else:
            rock(c, 4, 32, 30, 13, 8, "wvu"), pool(c, 48, foot - 2, 12, 6)
    elif (w, h) == (1, 2):
        rock(c, 4, 32, 27, 20, 22, "wvu"), columns(c, 6, foot + 5, [(0, 0, 14), (1, .4, 9), (2, .2, 5)])
    elif n % 3 == 0:
        columns(c, 5, foot + 4, [(0, -1, 9), (2, -1, 12), (1, 0, 6)])
    elif n % 3 == 1:
        rock(c, 5, 32, 25, 13, 8, "wvu")
    else:
        pool(c, 18, foot - 3, 12, 7)


# Where smoke comes out of a tall block: size and variant -> offset from its pivot. Other blocks have no crater.
CRATERS = {(w, h, n): at for (w, h), variants, at in (((3, 2), (0, 1, 2, 3), (2, -49)), ((2, 2), (0, 1, 2, 3), (0, -45)),
                                                     ((2, 1), (1, 3), (-10, -27)), ((1, 1), (2,), (0, -16))) for n in variants}
WORLDS = {"spring": (_spring, _spring_low), "winter": (_winter, _winter_low), "volcano": (_volcano, _volcano_low)}


def block(world: str, w: int, h: int, variants: int = 4):
    """What covers w x h cells of cliff, in some variants, tall and low, and the crater of each: none smokes when low."""
    frames = []
    for draw in WORLDS[world]:
        for n in range(variants):
            c = _block(w, h)
            draw(c, w, h, n)
            frames.append(c)
    still = {"count": variants, "fps": 0, "loop": False}
    craters = [CRATERS.get((w, h, n)) for n in range(variants)] + [None] * variants
    mounts = [at and (w * TILE // 2 + 2 + at[0], RISE + h * TILE // 2 + at[1]) for at in craters] if world == "volcano" else None
    return frames, {"tall": {"from": 0, **still}, "low": {"from": variants, **still}}, mounts


def boulder(tones: str, cap: str = ""):
    """Small rocks where two kinds of bank meet."""
    frames = []
    for w, d, high in ((14, 7, 5), (11, 6, 6), (17, 7, 4)):
        c = Canvas(24, 20)
        rock(c, 12 - w / 2, 3, w, d, high, tones, cap)
        frames.append(c)
    return frames, {"variant": {"from": 0, "count": 3, "fps": 0, "loop": False}}


def jetty():
    """A narrow landing stage: too small to be taken for a raft."""
    c = Canvas(20, 34)
    for y in range(2, 30):
        for x in range(4, 16):
            c.set(x, y, "o" if y > 26 or y % 6 in (0, 1) else "p")
    for x, y in ((2, 9), (15, 9), (2, 24), (15, 24)):
        for j in range(8):
            for i in range(3):
                c.set(x + i, y - 3 + j, "p" if j < 2 else "o")
    return [c.outlined()], {"idle": {"from": 0, "count": 1, "fps": 0, "loop": False}}


def drift(kind: str, steps: int = 4):
    """What floats on the water near the land: petals, snow, hot bubbles. Few pixels; four drawings, each animated."""
    frames, animations = [], {}
    for n in range(4):
        animations[f"idle_{n + 1}"] = {"from": len(frames), "count": steps, "fps": 3, "loop": True}
        for step in range(steps):
            c = Canvas(28, 20)
            for k in range(3 if kind == "bubbles" else 4):
                x, y = 1 + k % 2 * 13 + int(_hash(n, k, 1) * 7), 1 + k // 2 * 9 + int(_hash(n, k, 2) * 5)
                if kind == "bubbles":  # each one swells, then bursts
                    for j, row in enumerate(((), ("zz", "zz"), (".zz.", "zzzz", "tttt", ".tt."), ("zz..zz", "zz..zz"))[(step + k) % steps]):
                        for i, key in enumerate(row):
                            c.set(x + i, y + j, key)
                else:
                    sway = (0, 1, 2, 1)[(step + k) % steps]
                    for i in range(2 + k % 2):
                        for j in (0, 1):
                            c.set(x + sway + i, y + j, {"petals": "ab"[k % 2], "snow": "6"}[kind])
            frames.append(c)
    return frames, animations


def speck(kind: str):
    """What crosses the air, one at a time: a petal that tumbles, a flake, a spark that dies, a puff of smoke."""
    shapes = {"petal": (["bb.", "bbb", ".ab"], ["bbb", "abb"], [".bb", "bbb", "ba."], ["bb", "bb", "aa"]),
              "flake": (["66", "66"], ["666", "666", "666"]),
              "spark": (["yy", "yy"], ["yy", "ii"], ["ii", "ii"], ["rr", "rr"])}
    frames = []
    if kind == "smoke":
        for step in range(6):
            c, r = Canvas(20, 20), (2.5, 4, 5.5, 6.5, 6, 4)[step]
            for y in range(20):
                for x in range(20):
                    blobs = [math.hypot(x + .5 - 10 - dx * r, y + .5 - 10 - dy * r) < q * r for dx, dy, q in ((-.4, .2, .8), (.45, 0, .75), (0, -.4, .7))]
                    if any(blobs) and (step < 4 or (x // 3 + y // 3) % 2 == 0):
                        c.set(x, y, "w")
            frames.append(c)
    else:
        for rows in shapes[kind]:
            c = Canvas(5, 5)
            for y, row in enumerate(rows):
                for x, key in enumerate(row):
                    c.set(1 + x, 1 + y, key)
            frames.append(c)
    return frames, {"idle": {"from": 0, "count": len(frames), "fps": 6, "loop": kind != "smoke"}}
