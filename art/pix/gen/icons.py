"""Small generated interface pieces that share one construction."""
from .. import sprite
from ..canvas import Canvas
from ..palette import CLEAR, INK, SHADOW


def _single(c: Canvas):
    return [c], {"idle": {"from": 0, "count": 1, "fps": 0, "loop": False}}


def rune(glyph: str, colour: str, ink: str = "6", size: int = 11, outline: bool = True):
    """Rune stone, 13x13 with the outline: one flat colour and the sign."""
    c, last = Canvas(size, size), size - 1
    for y in range(size):
        for x in range(size):
            if not (x in (0, last) and y in (0, last)):
                c.set(x, y, colour)
    rows = glyph.split()
    ox, oy = (size - len(rows[0])) // 2, (size - len(rows)) // 2
    for y, row in enumerate(rows):
        for x, bit in enumerate(row):
            if bit == "#":
                c.set(ox + x, oy + y, ink)
    return _single(c.outlined() if outline else c)


def rune_large(strokes: list[list[list[float]]], colour: str, ink: str = "6", size: int = 27, pen: int = 4):
    """The same signs drawn for a 29x29 stone: broad strokes, not an enlarged sprite."""
    c, last = Canvas(size, size), size - 1
    for y in range(size):
        for x in range(size):
            if min(x, last - x) + min(y, last - y) >= 2:
                c.set(x, y, colour)
    for line in strokes:
        for (x0, y0), (x1, y1) in zip(line, line[1:]):
            n = int(max(abs(x1 - x0), abs(y1 - y0), 1))
            for i in range(n + 1):
                x, y = round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)
                for dx in range(pen):
                    for dy in range(pen):
                        c.set(x + dx - pen // 2, y + dy - pen // 2, ink)
    return _single(c.outlined())


def silhouette(tower: str, key: str = "2"):
    """A tower not yet unlocked: its flat shape, on the feet of the real one."""
    source = sprite.load(sprite.find(f"towers/{tower}"))
    c = source.frame("idle_1").swapped({SHADOW: CLEAR})
    c.px = [[CLEAR if k == CLEAR else key for k in row] for row in c.px]
    return _single(c)


def sketch(source: str, line: str = "o", wash: str = "p"):
    """A stop of the chart nobody has reached yet: only its outlines, with the shaded sides washed."""
    c = sprite.load(sprite.find(source)).frame()
    tones = {INK: line, CLEAR: CLEAR, SHADOW: CLEAR, **dict.fromkeys("1UxneB", wash)}
    c.px = [[tones.get(k, "q") for k in row] for row in c.px]
    return _single(c)


def raft_piece(cells: list[list[int]], unit: int = 8):
    """Shape of a raft piece as an icon. Every cell is a separate square, so they can be counted at a glance."""
    w, h = (max(p[i] for p in cells) + 1 for i in (0, 1))
    c = Canvas(w * unit + 1, h * unit + 1)
    for cx, cy in cells:
        for y in range(unit + 1):
            for x in range(unit + 1):
                edge = x in (0, unit) or y in (0, unit)
                c.set(cx * unit + x, cy * unit + y, INK if edge else "o" if y > unit - 3 else "p")
    return _single(c)
