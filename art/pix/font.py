"""Bitmap fonts from text files: `saga` for titles and numbers, `skald` for sentences."""
from functools import cache

from . import ART
from .canvas import Canvas

NAMES = ("saga", "skald")
ABOVE = 3  # rows over the cap line, for accents on capitals
BELOW = 2  # rows under the baseline
CAP = 7
HEIGHT = ABOVE + CAP + BELOW
ACCENTS = {"grave": ["#.", ".#"], "acute": [".#", "#."], "dots": ["#.#", "..."], "ring": [".#.", "#.#", ".#."]}


def _accented(base: list[str], letter: str, accent: str) -> list[str]:
    w, rows = len(base[0]), [["."] * len(base[0]) for _ in range(ABOVE)] + [list(r) for r in base]
    mark = ACCENTS[accent]
    if letter == "i":
        rows[ABOVE] = ["."] * w  # the accent replaces the dot
    if w < len(mark[0]):
        rows = [["."] * (len(mark[0]) - w) + r for r in rows]
        w = len(mark[0])
    first = next(i for i, r in enumerate(rows) if "#" in r)
    for y, row in enumerate(mark):
        for x, bit in enumerate(row):
            if bit == "#":
                rows[first - 1 - len(mark) + y + (accent == "ring")][(w - len(row) + 1) // 2 + x] = "#"
    return ["".join(r) for r in rows]


@cache
def glyphs(name: str = "saga") -> dict[str, list[str]]:
    """Rows of every glyph, HEIGHT each, from the tallest accent to the lowest descender."""
    out, current, built = {}, None, []
    for line in (ART / "fonts" / f"{name}.txt").read_text().splitlines():
        if line.startswith("= "):
            current = out.setdefault(line[2:3] or " ", [])
        elif line.startswith("~ "):
            built.append(line.split()[1:])
        elif line and not line.startswith(";"):
            current.append(line)
    accented = {letter: _accented(out[base], base, accent) for letter, base, accent in built}
    out = {ch: ["." * len(rows[0])] * ABOVE + rows for ch, rows in out.items()} | accented
    return {ch: (rows + ["." * len(rows[0])] * HEIGHT)[:HEIGHT] for ch, rows in out.items()}


def text(string: str, colour: str = "6", outline: str | None = "K", spacing: int = 1, name: str = "saga") -> Canvas:
    """One line. The cap line is ABOVE rows down, plus one when there is an outline."""
    table = glyphs(name)
    if missing := set(string) - set(table):
        raise ValueError(f"font {name} has no glyph for {sorted(missing)}")
    width = sum(len(table[ch][0]) + spacing for ch in string) - spacing
    c, x = Canvas(width, HEIGHT), 0
    for ch in string:
        for y, row in enumerate(table[ch]):
            for dx, bit in enumerate(row):
                if bit == "#":
                    c.set(x + dx, y, colour)
        x += len(table[ch][0]) + spacing
    return c.outlined(outline) if outline else c


def wrapped(string: str, width: int, name: str = "skald") -> list[str]:
    """Split a sentence in lines not wider than `width`."""
    lines = [""]
    for word in string.split(" "):
        longer = f"{lines[-1]} {word}".strip()
        if lines[-1] and text(longer, outline=None, name=name).w > width:
            lines.append(word)
        else:
            lines[-1] = longer
    return lines
