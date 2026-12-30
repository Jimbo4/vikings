"""A grid of palette keys with the few operations pixel art needs."""
from PIL import Image

from . import palette
from .palette import CLEAR, INK, SHADOW

NEIGHBOURS = ((1, 0), (-1, 0), (0, 1), (0, -1))


class Canvas:
    def __init__(self, w: int, h: int):
        self.w, self.h = w, h
        self.px = [[CLEAR] * w for _ in range(h)]

    @classmethod
    def from_text(cls, text: str, mirror: str = "") -> "Canvas":
        """Parse a grid. mirror="even" repeats the left half; "odd" shares the middle column."""
        rows = [line.strip() for line in text.strip().splitlines()]
        if not rows:
            raise ValueError("empty grid")
        w = max(map(len, rows))
        for i, row in enumerate(rows):
            if len(row) != w:
                raise ValueError(f"row {i + 1} is {len(row)} wide, expected {w}: {row}")
        if mirror == "even":
            rows = [r + r[::-1] for r in rows]
        elif mirror == "odd":
            rows = [r + r[-2::-1] for r in rows]
        elif mirror:
            raise ValueError(f"unknown mirror mode {mirror!r}")
        known = palette.load()
        c = cls(len(rows[0]), len(rows))
        for y, row in enumerate(rows):
            for x, key in enumerate(row):
                if key != CLEAR and key not in known:
                    raise ValueError(f"unknown palette key {key!r} at row {y + 1}, column {x + 1}")
                c.px[y][x] = key
        return c

    def get(self, x: int, y: int) -> str:
        return self.px[y][x] if 0 <= x < self.w and 0 <= y < self.h else CLEAR

    def set(self, x: int, y: int, key: str) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = key

    def solid(self, x: int, y: int) -> bool:
        return self.get(x, y) not in (CLEAR, SHADOW)

    def blit(self, other: "Canvas", ox: int, oy: int, clip: bool = False) -> None:
        for y, row in enumerate(other.px):
            for x, key in enumerate(row):
                if key == CLEAR:
                    continue
                inside = 0 <= x + ox < self.w and 0 <= y + oy < self.h
                if not inside and not clip:
                    raise ValueError(f"pixel ({x + ox},{y + oy}) falls outside the {self.w}x{self.h} frame")
                if key == SHADOW and self.get(x + ox, y + oy) != CLEAR:
                    continue
                self.set(x + ox, y + oy, key)

    def swapped(self, table: dict[str, str]) -> "Canvas":
        c = Canvas(self.w, self.h)
        c.px = [[table.get(k, k) for k in row] for row in self.px]
        return c

    def bounds(self) -> tuple[int, int, int, int]:
        """Left, top, right and bottom of the drawing; the last two are just outside it."""
        cells = [(x, y) for y, row in enumerate(self.px) for x, key in enumerate(row) if key != CLEAR]
        xs, ys = zip(*cells)
        return min(xs), min(ys), max(xs) + 1, max(ys) + 1

    def trimmed(self) -> "Canvas":
        """Without the empty rows and columns around the drawing."""
        x0, y0, x1, y1 = self.bounds()
        c = Canvas(x1 - x0, y1 - y0)
        c.px = [row[x0:x1] for row in self.px[y0:y1]]
        return c

    def flipped(self) -> "Canvas":
        c = Canvas(self.w, self.h)
        c.px = [row[::-1] for row in self.px]
        return c

    def upended(self) -> "Canvas":
        c = Canvas(self.w, self.h)
        c.px = [list(row) for row in reversed(self.px)]
        return c

    def above(self, row: int) -> "Canvas":
        """Only the rows before this one."""
        c = Canvas(self.w, self.h)
        c.px = [list(line) if y < row else [CLEAR] * self.w for y, line in enumerate(self.px)]
        return c

    def outlined(self, key: str = INK) -> "Canvas":
        """Grow by one pixel on each side and add a 4-connected outline."""
        c = Canvas(self.w + 2, self.h + 2)
        for y in range(c.h):
            for x in range(c.w):
                here = self.get(x - 1, y - 1)
                if here == CLEAR and any(self.solid(x - 1 + dx, y - 1 + dy) for dx, dy in NEIGHBOURS):
                    here = key
                c.px[y][x] = here
        return c

    def cleaned(self) -> "Canvas":
        """For generated shapes: pixels outside any 2x2 square of their colour take the colour around them.

        Ink is left alone, because outlines are 1 px wide.
        """
        c = self.swapped({})
        for _ in range(6):
            todo = []
            for y in range(c.h):
                for x in range(c.w):
                    key = c.get(x, y)
                    if key in (CLEAR, INK) or any(all(c.get(x + dx + i, y + dy + j) == key for i in (0, 1) for j in (0, 1))
                                                  for dx in (-1, 0) for dy in (-1, 0)):
                        continue
                    around = [c.get(x + dx, y + dy) for dx, dy in NEIGHBOURS]
                    todo.append((x, y, max(sorted(set(around)), key=around.count)))
            for x, y, key in todo:
                c.set(x, y, key)
        return c

    def to_image(self) -> Image.Image:
        img = Image.new("RGBA", (self.w, self.h))
        img.putdata([palette.rgba(k) for row in self.px for k in row])
        return img
