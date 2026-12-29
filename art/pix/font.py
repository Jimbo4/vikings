"""Bitmap font from a text file."""
from functools import cache

from . import ART
from .canvas import Canvas

HEIGHT = 7


@cache
def glyphs(name: str = "saga") -> dict[str, list[str]]:
    out, current = {}, None
    for line in (ART / "fonts" / f"{name}.txt").read_text().splitlines():
        if line.startswith("= "):
            current = out.setdefault(line[2:3] or " ", [])
        elif line and not line.startswith(";"):
            current.append(line)
    return out


def text(string: str, colour: str = "6", outline: str | None = "K", spacing: int = 1) -> Canvas:
    table = glyphs()
    if missing := set(string) - set(table):
        raise ValueError(f"font has no glyph for {sorted(missing)}")
    width = sum(len(table[ch][0]) + spacing for ch in string) - spacing
    c, x = Canvas(width, HEIGHT), 0
    for ch in string:
        for y, row in enumerate(table[ch]):
            for dx, bit in enumerate(row):
                if bit == "#":
                    c.set(x + dx, y, colour)
        x += len(table[ch][0]) + spacing
    return c.outlined(outline) if outline else c
