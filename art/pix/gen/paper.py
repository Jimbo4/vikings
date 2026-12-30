"""Pages of the Lost Edda: old parchment with worn edges."""
from ..canvas import Canvas

WEAR = (0, 0, 0, 1, 1, 2, 2, 1, 1, 0, 0, 0, 1, 1, 1, 0, 0, 0, 0, 1, 1, 0, 0, 0)  # repeats every 24 px
TEAR = (0, 2, 5, 7, 6, 9, 12, 14, 12, 9, 10, 7, 3, 1, 4, 6, 9, 8, 5, 2)  # points of the torn edge, 7 px apart


def _still(c: Canvas):
    return [c], {"idle": {"from": 0, "count": 1, "fps": 0, "loop": False}}


def page(size: int = 48, light: str = "q", dark: str = "p", edge: str = "n"):
    """Nine-patch with margins of 12 px: the worn border repeats, the inside is flat."""
    c, last = Canvas(size, size), size - 1
    for y in range(size):
        for x in range(size):
            deep = min(x - WEAR[y % 24], last - x - WEAR[(y + 7) % 24], y - WEAR[(x + 3) % 24], last - y - WEAR[(x + 13) % 24])
            corner = min(x, last - x) + min(y, last - y) < 4
            if deep >= 1 and not corner:
                c.set(x, y, dark if deep < 4 else light)
    return _still(c.cleaned().outlined(edge).trimmed())


def torn(size: list[int], light: str = "q", dark: str = "p", edge: str = "n"):
    """What is left of a page: the upper part, ending in a tear with its thick fibre in sight."""
    w, h = size
    c = Canvas(w, h)
    for x in range(w):
        a, b = TEAR[x // 7 % len(TEAR)], TEAR[(x // 7 + 1) % len(TEAR)]
        end = h - 18 + round(a + (b - a) * (x % 7) / 7) - round(14 * x / w)
        for y in range(end):
            deep = min(x - WEAR[y % 24], w - 1 - x - WEAR[(y + 7) % 24], y - WEAR[(x + 3) % 24])
            if deep >= 1:
                c.set(x, y, "6" if y >= end - 3 else dark if deep < 4 else light)
    return _still(c.cleaned().outlined(edge))


def fold(width: int = 28, light: str = "q", dark: str = "p", edge: str = "n"):
    """The back of a page being turned: a nine-patch as tall as the book, with its shadow on the next page."""
    h, shade = 48, 8
    c = Canvas(width + shade, h)
    for y in range(h):
        lift = max(0, 6 - min(y, h - 1 - y))  # rounded ends
        for x in range(width + shade):
            if x < width and lift <= x < width - lift // 2:
                c.set(x, y, dark if x < 8 or x >= width - 4 else light)
            elif x >= width - lift // 2 and 3 <= y < h - 3:
                c.set(x, y, "~")
    return _still(c.outlined(edge))
