"""Pictures for the choice of the level, one per world, seen from the sea: not the map.

360x640, centred on the screen: the subject is in the 270x480 in the middle, the rest covers long phones and
tablets. The upper third and the lower quarter stay calm: title, name and buttons go there.
"""
import math

from ..canvas import Canvas
from .heights import _stamp, cherry, columns, fir, peak, rock, volcano
from .terrain import _hash

W, H = 360, 640
HORIZON = 348


def _backdrop(sky: list, sea: str, crest: str) -> Canvas:
    """Bands of sky with a wavy edge, then the sea. `sky`: where each band ends and its colour."""
    c = Canvas(W, H)
    for y in range(H):
        for x in range(W):
            if y >= HORIZON:
                c.set(x, y, sea)
                continue
            c.set(x, y, next(key for end, key in sky if y + 3 * math.sin(x / 23 + end) < end))
    for k in range(34):
        y = HORIZON + 5 + int((k / 34) ** 1.4 * (H - HORIZON - 12))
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
    c = _backdrop([(230, "d"), (295, "e"), (999, "f")], "c", "d")
    _cloud(c, 111, 206, 13, "6"), _cloud(c, 259, 238, 10, "6"), _cloud(c, 318, 176, 11, "6"), _cloud(c, 34, 250, 9, "6")
    _ridge(c, "3", 326, 66, 2.4), _ridge(c, "2", 342, 34, 5.5)
    _cliff(c, 1, 149, 294, 386, "21", "H", 3), _cliff(c, -1, 141, 306, 402, "21", "H", 1)
    cherry(c, 281, 306, 30), cherry(c, 334, 300, 24), cherry(c, 241, 342, 19)
    cherry(c, 73, 320, 34), cherry(c, 18, 316, 26), cherry(c, 119, 352, 20)
    _foam(c, 60, 403, 90, "f"), _foam(c, 300, 387, 92, "f")
    _boat(c, 185, 426)
    rock(c, 259, 436, 34, 12, 9, "321", "H"), _foam(c, 276, 459, 24, "f")
    _scatter(c, "bab", 240, 480, 44, 4)
    return _still(c)


def winter():
    """The sea of ice: high peaks under the aurora, slabs on the water."""
    c = _backdrop([(176, "L"), (270, "M"), (999, "h")], "g", "h")
    for band, (key, y0) in enumerate((("B", 192), ("C", 200), ("V", 212))):
        for x in range(W):
            y = y0 + 15 * math.sin((x - 45) / 38 + band * .35) + 6 * math.sin((x - 45) / 15)
            for j in range(9 if band < 2 else 6):
                c.set(x, round(y) + j, key)
    _ridge(c, "5", 330, 56, 4)
    peak(c, 330, 372, 46, 104), peak(c, 20, 374, 44, 96)
    peak(c, 259, 364, 62, 148), peak(c, 97, 370, 66, 126), peak(c, 179, 360, 36, 74)
    for side, wide, top in ((-1, 133, 366), (1, 123, 360)):
        bank = Canvas(W, H)
        for k in range(wide):
            x = k if side < 0 else W - 1 - k
            thin = max(0, k - 45) // 9
            for y in range(top + round(k * .1 + 2 * math.sin(k / 6)), top + 32 - thin):
                bank.set(x, y, "6" if y < top + 18 - thin else "e" if (k + y // 2) % 15 > 5 else "g")
        _stamp(c, bank)
        _foam(c, wide // 2 if side < 0 else W - wide // 2, top + 32, wide // 2 + 8, "6")
    fir(c, 24, 378, 40), fir(c, 69, 380, 48), fir(c, 101, 382, 36), fir(c, 338, 374, 42), fir(c, 291, 376, 50), fir(c, 259, 376, 34)
    _boat(c, 179, 430, foam="6")
    for x, y, w in ((251, 430, 44), (63, 446, 50), (133, 474, 24), (300, 478, 30), (12, 420, 34)):
        rock(c, x, y, w, 11, 6, "6eg"), _foam(c, x + w // 2, y + 18, w // 2 + 6, "h")
    _scatter(c, "6", 220, 510, 60, 9)
    return _still(c)


def volcano_view():
    """The mouth of the Kraken: volcanoes awake. The Kraken at the spa is its own sprite, laid over at (173, 432)."""
    c = _backdrop([(190, "x"), (258, "r"), (312, "i"), (999, "j")], "s", "t")
    _cloud(c, 249, 200, 17, "k"), _cloud(c, 200, 180, 13, "k"), _cloud(c, 300, 178, 12, "k"), _cloud(c, 91, 238, 11, "k"), _cloud(c, 30, 210, 12, "k")
    _ridge(c, "w", 342, 40, 4)
    volcano(c, 241, 368, 76, 150, 1), volcano(c, 91, 374, 58, 108, 2)
    columns(c, 257, 380, [(0, 0, 26), (1, -.6, 40), (2, 0, 30), (3, -.6, 52), (4, 0, 38), (5, -.6, 58), (6, 0, 34),
                          (7, -.6, 66), (8, 0, 48), (9, -.6, 72), (10, 0, 56), (11, -.6, 78)], 10)
    columns(c, -4, 386, [(0, -.6, 74), (1, 0, 58), (2, -.6, 66), (3, 0, 44), (4, -.6, 50), (5, 0, 34), (6, -.6, 40), (7, 0, 22),
                         (8, 0, 14), (9, .4, 8)], 10)
    _foam(c, 45, 388, 60, "z"), _foam(c, 305, 382, 60, "z")
    for x, y, r in ((114, 430, 5), (100, 444, 4), (240, 422, 4), (252, 438, 5), (122, 452, 4)):  # hot bubbles
        for j in range(-r, r):
            for i in range(-r, r):
                if math.hypot(i + .5, j + .5) < r:
                    c.set(x + i, y + j, "z" if math.hypot(i + 2, j + 2) < r * .6 else "t")
    _scatter(c, "yi", 210, 380, 40, 6)
    return _still(c)
