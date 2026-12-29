"""Small generated interface pieces that share one construction."""
from ..canvas import Canvas


def _single(c: Canvas):
    return [c], {"idle": {"from": 0, "count": 1, "fps": 0, "loop": False}}


def rune(glyph: str, colour: str, ink: str = "6", size: int = 11):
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
    return _single(c.outlined())


def raft_piece(cells: list[list[int]], unit: int = 8, box: int = 26):
    """Shape of a raft piece as an icon: one plank per cell, drawn for this size, never a shrunk sprite."""
    w, h = (max(p[i] for p in cells) + 1 for i in (0, 1))
    c = Canvas(w * unit, h * unit)
    for cx, cy in cells:
        for y in range(unit):
            for x in range(unit):
                c.set(cx * unit + x, cy * unit + y, "o" if y >= unit - 2 else "p")
    c = c.outlined()
    out = Canvas(box, box)
    out.blit(c, (box - c.w) // 2, (box - c.h) // 2)
    return _single(out)
