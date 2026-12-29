"""Small generated interface pieces that share one construction."""
import math

from ..canvas import Canvas


def _single(c: Canvas):
    return [c], {"idle": {"from": 0, "count": 1, "fps": 0, "loop": False}}


def rune(glyph: str, colours: str, ink: str = "6", size: int = 11):
    """Rune stone, 13x13 with the outline. colours = light edge, body, dark edge."""
    light, body, dark = colours
    c, last = Canvas(size, size), size - 1
    for y in range(size):
        for x in range(size):
            if x in (0, last) and y in (0, last):
                continue
            c.set(x, y, light if y == 0 or x == 0 else dark if y == last or x == last else body)
    rows = glyph.split()
    ox, oy = (size - len(rows[0])) // 2, (size - len(rows)) // 2
    marks = [(ox + x, oy + y) for y, row in enumerate(rows) for x, bit in enumerate(row) if bit == "#"]
    for x, y in marks:  # engraved shadow, then the sign itself
        c.set(min(x + 1, last), y, dark)
    for x, y in marks:
        c.set(x, y, ink)
    return _single(c.outlined())


def beam(period: int = 12, height: int = 11):
    """Carved beam with a chip-cut zigzag; repeats horizontally."""
    c = Canvas(period, height)
    rows = {0: "K", 1: "s", 2: "q", height - 3: "o", height - 2: "n", height - 1: "K"}
    for y in range(height):
        for x in range(period):
            key = rows.get(y, "p")
            wave = abs(x - period // 2)  # 0..period/2
            if 3 <= y < height - 3:
                line = 3 + wave * (height - 7) / (period / 2)
                if abs(y - line) < .75:
                    key = "m"
                elif abs(y - 1 - line) < .6:
                    key = "q"
            c.set(x, y, key)
    # Studs between the peaks.
    for x, y in ((0, 4), (period // 2, height - 5)):
        c.set(x, y, "y")
    return _single(c)


def raft_piece(cells: list[list[int]], unit: int = 7, box: int = 22):
    """Miniature of a raft piece, centred in a square icon."""
    w, h = (max(p[i] for p in cells) + 1 for i in (0, 1))
    c = Canvas(w * unit, h * unit)
    for cx, cy in cells:
        for y in range(unit):
            for x in range(unit):
                key = "o" if y in (3, 6) else "q" if y in (0, 4) else "p"
                c.set(cx * unit + x, cy * unit + y, key)
        for y in range(unit):
            c.set(cx * unit + 3, cy * unit + y, "4" if y not in (3, 6) else "2")
    c = c.outlined()
    out = Canvas(box, box)
    out.blit(c, (box - c.w) // 2, (box - c.h) // 2)
    return _single(out)
