"""The title. Broad letters built from bars, so it stays readable when it is small."""
from .. import font
from ..canvas import Canvas

CAP, X, STEM = 30, 20, 6  # heights of tall and short letters, width of a stroke

# Bars of each letter: x0, y0, x1, y1 in pixels from the top of a tall letter.
TOP = CAP - X
LETTERS = {
    "a": (17, [(2, TOP, 17, TOP + 5), (11, TOP, 17, CAP), (0, TOP + 8, 17, TOP + 12), (0, TOP + 8, 6, CAP), (0, CAP - 5, 17, CAP)]),
    "l": (6, [(0, 0, STEM, CAP)]),
    "h": (17, [(0, 0, STEM, CAP), (0, TOP, 17, TOP + 5), (11, TOP, 17, CAP)]),
}
V_WIDTH = 28


def _letter(ch: str) -> Canvas:
    if ch == "V":
        c = Canvas(V_WIDTH, CAP)
        for y in range(CAP):
            left = round(y * (V_WIDTH / 2 - 4) / (CAP - 1))
            for x in range(8):
                c.set(left + x, y, "j")
                c.set(V_WIDTH - 1 - left - x, y, "j")
        return c
    width, bars = LETTERS[ch]
    c = Canvas(width, CAP)
    for x0, y0, x1, y1 in bars:
        for y in range(y0, y1):
            for x in range(x0, x1):
                c.set(x, y, "j")
    return _soft(c)


def _soft(c: Canvas) -> Canvas:
    """Cut one pixel from every outer corner."""
    out = c.swapped({})
    for y in range(c.h):
        for x in range(c.w):
            across = c.solid(x - 1, y) + c.solid(x + 1, y)
            along = c.solid(x, y - 1) + c.solid(x, y + 1)
            if c.solid(x, y) and across == along == 1:
                out.set(x, y, ".")
    return out


def _horn(c: Canvas, x: int, y: int, side: int) -> None:
    """A pale horn that grows outwards and up from the tip of the V."""
    for dy, start, length in ((0, 0, 7), (-1, 1, 8), (-2, 2, 8), (-3, 4, 7), (-4, 6, 6), (-5, 7, 5), (-6, 8, 4),
                              (-7, 9, 3), (-8, 9, 3), (-9, 9, 2), (-10, 9, 2)):
        for i in range(start, start + length):
            c.set(x + side * i, y + dy, "6")


def title(small: str = "Next Stop", large: str = "Valhalla"):
    letters = [_letter(ch) for ch in large]
    width = sum(c.w + 3 for c in letters) - 3
    margin, top = 14, 19
    out = Canvas(width + 2 * margin, top + CAP + 2)
    x = margin
    for c in letters:
        out.blit(c, x, top)
        x += c.w + 3
    for y in range(top + CAP - 9, top + CAP):  # one flat shade along the bottom
        for i in range(out.w):
            if out.get(i, y) == "j":
                out.set(i, y, "i")
    _horn(out, margin + 5, top + 5, -1)
    _horn(out, margin + V_WIDTH - 6, top + 5, 1)
    line = font.text(small, outline=None, name="skald")
    left = margin + V_WIDTH + 23
    for y in range(line.h):  # strokes two pixels wide, like the smallest detail of a sprite
        for i in range(line.w):
            if line.get(i, y) == "6":
                for dy in range(2):
                    for dx in range(2):
                        out.set(left + i * 2 + dx, (y - font.ABOVE) * 2 + dy + 1, "6")
    return [out.outlined().outlined()], {"idle": {"from": 0, "count": 1, "fps": 0, "loop": False}}
