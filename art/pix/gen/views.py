"""Pictures for the choice of the level, one per world: a page of 270x480 seen from the sea, not the map.

The upper third and the lower quarter stay calm: title, name and buttons go there.
"""
import math

from ..canvas import Canvas
from .heights import _stamp, cherry, columns, fir, peak, rock, volcano
from .terrain import _hash

W, H = 270, 480
HORIZON = 268


def _backdrop(sky: list, sea: str, crest: str) -> Canvas:
    """Bands of sky with a wavy edge, then the sea. `sky`: where each band ends and its colour."""
    c = Canvas(W, H)
    for y in range(H):
        for x in range(W):
            if y >= HORIZON:
                c.set(x, y, sea)
                continue
            c.set(x, y, next(key for end, key in sky if y + 3 * math.sin(x / 23 + end) < end))
    for k in range(26):
        y = HORIZON + 5 + int((k / 26) ** 1.4 * (H - HORIZON - 12))
        length = 8 + (y - HORIZON) // 7
        x = int(_hash(k, 5) * (W - length))
        for i in range(length):
            c.set(x + i, y, crest), c.set(x + i, y + 1, crest)
    return c


def _ridge(c: Canvas, key: str, base: float, tall: float, seed: int, foot: int = HORIZON) -> None:
    """Far mountains, one flat colour."""
    for x in range(W):
        top = base - tall * (abs(math.sin(x / 31 + seed)) * .7 + abs(math.sin(x / 13 + seed * 2)) * .3)
        for y in range(round(top), foot):
            c.set(x, y, key)


def _cloud(c: Canvas, x: int, y: int, size: float, key: str) -> None:
    for j in range(-int(size), 1):
        for i in range(-int(size * 3), int(size * 3)):
            if any(math.hypot(i - a * size, (j + b * size) * 1.1) < r * size for a, b, r in ((-1.4, .1, .7), (-.3, .4, .9), (.9, .2, .8), (1.9, 0, .5))):
                c.set(x + i, y + j, key)


def _cliff(c: Canvas, side: int, wide: int, top: int, foot: int, tones: str, grass: str, seed: int) -> None:
    """A wall of rock on one side of the picture, in steps, with ground on top of each."""
    wall = Canvas(W, H)
    light, dark = tones
    for y in range(top, foot):
        step = (y - top) // 34
        reach = wide * (.45 + .55 * min(1, (step + 1) / max(1, (foot - top) // 34))) + _hash(step, seed) * 10
        for k in range(int(reach)):
            x = k if side < 0 else W - 1 - k
            face = (k + step * 7) % 23
            into = (y - top) % 34
            key = grass if into < 9 + 2 * math.sin(k / 4) else dark if face > 15 or k > reach - 7 else light
            wall.set(x, y, key)
    _stamp(c, wall)


def _foam(c: Canvas, x: int, y: int, wide: int, key: str) -> None:
    for i in range(-wide, wide):
        for j in range(3):
            if abs(i) + j * 3 < wide:
                c.set(x + i, y + j, key)


def _boat(c: Canvas, x: int, y: int, sail: str = "6", stripe: str = "L", foam: str = "f") -> None:
    """The ship of the crew seen from the side: curled ends, shields, a striped sail."""
    hull = Canvas(W, H)
    for i in range(-30, 31):
        up = 15 * (abs(i) / 30) ** 3.2
        for j in range(12):
            if abs(i) < 30 - j * .8:
                hull.set(x + i, round(y - 10 - up + j), "p" if j < 4 else "o")
    for side in (-1, 1):  # curled ends
        for j in range(9):
            for i in range(4):
                hull.set(x + side * 29 + i - 2, y - 32 + j, "p")
        for i in range(6):
            for j in range(3):
                hull.set(x + side * (25 + i), y - 34 + j, "p")
    _stamp(c, hull)
    mast = Canvas(W, H)
    for j in range(46):
        for i in range(3):
            mast.set(x - 1 + i, y - 56 + j, "o")
    _stamp(c, mast)
    cloth = Canvas(W, H)
    for j in range(29):
        half = 19 + 3 * math.sin(j / 29 * math.pi)
        for i in range(round(-half), round(half)):
            cloth.set(x + i, y - 52 + j + (abs(i) < 9), stripe if (i + 30) // 8 % 2 else sail)
    _stamp(c, cloth)
    for k, key in enumerate(("L", "j", "r", "j", "L")):
        shield = Canvas(W, H)
        for j in range(7):
            for i in range(7):
                if math.hypot(i - 3, j - 3) < 3.6:
                    shield.set(x - 21 + k * 9 + i, y - 11 + j, "6" if 2 <= i <= 4 and 2 <= j <= 4 else key)
        _stamp(c, shield)
    _foam(c, x, y + 1, 34, foam)


def _scatter(c: Canvas, keys: str, top: int, bottom: int, count: int, seed: int) -> None:
    """Petals, snowflakes or sparks in the air."""
    for k in range(count):
        x, y = int(_hash(k, seed, 1) * (W - 3)), top + int(_hash(k, seed, 2) * (bottom - top))
        for i in range(2 + k % 2):
            for j in range(2):
                c.set(x + i, y + j, keys[k % len(keys)])


def _still(c: Canvas):
    return [c], {"idle": {"from": 0, "count": 1, "fps": 0, "loop": False}}


def spring():
    """The home fjord: cherry trees in bloom on both sides, the crew leaves."""
    c = _backdrop([(150, "d"), (215, "e"), (999, "f")], "c", "d")
    _cloud(c, 66, 126, 13, "6"), _cloud(c, 214, 158, 10, "6")
    _ridge(c, "3", 246, 66, 2), _ridge(c, "2", 262, 34, 5)
    _cliff(c, 1, 104, 214, 306, "21", "H", 3), _cliff(c, -1, 96, 226, 322, "21", "H", 1)
    cherry(c, 236, 226, 30), cherry(c, 196, 262, 19)
    cherry(c, 28, 240, 34), cherry(c, 74, 272, 20)
    _foam(c, 30, 323, 74, "f"), _foam(c, 238, 307, 78, "f")
    _boat(c, 140, 346)
    rock(c, 214, 356, 34, 12, 9, "321", "H"), _foam(c, 231, 379, 24, "f")
    _scatter(c, "bab", 160, 400, 34, 4)
    return _still(c)


def winter():
    """The sea of ice: high peaks under the aurora, slabs on the water."""
    c = _backdrop([(96, "L"), (190, "M"), (999, "h")], "g", "h")
    for band, (key, y0) in enumerate((("B", 112), ("C", 120), ("V", 132))):
        for x in range(W):
            y = y0 + 15 * math.sin(x / 38 + band * .35) + 6 * math.sin(x / 15)
            for j in range(9 if band < 2 else 6):
                c.set(x, round(y) + j, key)
    _ridge(c, "5", 250, 56, 4)
    peak(c, 214, 284, 62, 148), peak(c, 52, 290, 66, 126), peak(c, 134, 280, 36, 74), peak(c, 254, 296, 34, 70), peak(c, 6, 300, 34, 76)
    for side, wide, top in ((-1, 88, 286), (1, 78, 280)):
        bank = Canvas(W, H)
        for k in range(wide):
            x = k if side < 0 else W - 1 - k
            for y in range(top + round(k * .12 + 2 * math.sin(k / 6)), top + 30 - k // 9):
                bank.set(x, y, "6" if y < top + 16 - k // 9 else "e" if (k + y // 2) % 15 > 5 else "g")
        _stamp(c, bank)
        _foam(c, wide // 2 if side < 0 else W - wide // 2, top + 30, wide // 2 + 8, "6")
    fir(c, 24, 300, 48), fir(c, 56, 302, 36), fir(c, 246, 296, 50), fir(c, 214, 296, 34)
    _boat(c, 134, 350, foam="6")
    for x, y, w in ((206, 350, 44), (18, 366, 50), (88, 388, 24), (232, 392, 26)):
        rock(c, x, y, w, 11, 6, "6eg"), _foam(c, x + w // 2, y + 18, w // 2 + 6, "h")
    _scatter(c, "6", 130, 420, 46, 9)
    return _still(c)


def volcano_view():
    """The mouth of the Kraken: volcanoes awake, and somebody at the spa."""
    c = _backdrop([(110, "x"), (178, "r"), (232, "i"), (999, "j")], "s", "t")
    _cloud(c, 204, 116, 17, "k"), _cloud(c, 160, 96, 13, "k"), _cloud(c, 238, 92, 12, "k"), _cloud(c, 46, 158, 11, "k")
    _ridge(c, "w", 262, 40, 3)
    volcano(c, 196, 288, 76, 150, 1), volcano(c, 46, 294, 58, 108, 2)
    columns(c, 212, 300, [(0, 0, 26), (1, -.6, 40), (2, 0, 30), (3, -.6, 52), (4, 0, 38), (5, -.6, 58), (6, 0, 34)], 10)
    columns(c, -4, 306, [(0, -.6, 50), (1, 0, 34), (2, -.6, 40), (3, 0, 22), (4, 0, 14), (5, .4, 8)], 10)
    _foam(c, 30, 308, 40, "z"), _foam(c, 242, 302, 42, "z")
    _scatter(c, "yi", 130, 300, 30, 6)
    return _still(c)
