"""Automatic checks on built sprites. The rules are explained in STYLE.md."""
import tomllib
from functools import cache

from . import ART, palette
from .canvas import NEIGHBOURS, Canvas
from .palette import CLEAR, INK, SHADOW
from .sprite import Sprite

MAX_COLOURS = 14
MAX_TONES = 2
DETAIL = 2  # smallest side of any patch of colour
# Categories whose silhouette must be closed by the ink outline.
OUTLINED = {"towers", "enemies", "vikings"}
# Categories that must declare a size class.
SIZED = {"towers", "enemies", "vikings"}
EYES = {INK, "F"}
FOAM = "f"  # never outlined


@cache
def sizes() -> dict:
    return tomllib.loads((ART / "sizes.toml").read_text())


def patches(c: Canvas):
    """Connected areas of one colour (diagonals included) as sets of points."""
    seen = set()
    for y in range(c.h):
        for x in range(c.w):
            key = c.get(x, y)
            if (x, y) in seen or key in (CLEAR, SHADOW):
                continue
            area, stack = set(), [(x, y)]
            while stack:
                px, py = stack.pop()
                if (px, py) in area or c.get(px, py) != key:
                    continue
                area.add((px, py))
                stack += [(px + dx, py + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1)]
            seen |= area
            yield key, area


def too_small(c: Canvas, edge: str = "", tile: bool = False) -> list[tuple]:
    """Patches that never reach DETAIL x DETAIL pixels. Eyes and the colour used as outline (`edge`) are exempt.

    In a `tile`, patches that touch the border are skipped: they go on in the next one.
    """
    return [(key, *min(area)) for key, area in patches(c) if key not in EYES and key != edge
            and not (tile and any(x in (0, c.w - 1) or y in (0, c.h - 1) for x, y in area))
            and not any({(x + 1, y), (x, y + 1), (x + 1, y + 1)} <= area for x, y in area)]


def check(s: Sprite) -> list[str]:
    """Return problems. A source can opt out of a rule with [lint] rule = "reason"."""
    out = []
    px, py = s.pivot
    if not (0 <= px <= s.size[0] and 0 <= py <= s.size[1]):
        out.append(f"pivot {s.pivot} outside frame {s.size}")
    for i, f in enumerate(s.frames):
        if (f.w, f.h) != tuple(s.size):
            out.append(f"frame {i}: size {(f.w, f.h)} differs from {s.size}")
        if s.category in OUTLINED and "outline" not in s.lint:
            holes = [(x, y) for y in range(f.h) for x in range(f.w)
                     if f.solid(x, y) and f.get(x, y) not in (INK, FOAM)
                     and any(not f.solid(x + dx, y + dy) for dx, dy in NEIGHBOURS)]
            if holes:
                out.append(f"frame {i}: outline open at {holes[:3]} ({len(holes)} px)")
    return out + _simple(s) + _size(s)


def _simple(s: Sprite) -> list[str]:
    out = []
    colours = {k for f in s.frames for row in f.px for k in row} - {CLEAR, SHADOW}
    if len(colours) > MAX_COLOURS and "colours" not in s.lint:
        out.append(f"{len(colours)} colours, limit {MAX_COLOURS}")
    groups = palette.groups()
    # Generated sprites have no parts: their frames are checked instead. [lint] edge = "V" names a coloured outline.
    drawn = s.parts or {f"frame {i}": f for i, f in enumerate(s.frames)}
    for name, part in drawn.items():
        used = {k for row in part.px for k in row}
        for group, keys in groups.items():
            if group != "ink" and "tones" not in s.lint and len(used & set(keys)) > MAX_TONES:
                out.append(f"part {name}: {len(used & set(keys))} tones of {group}, limit {MAX_TONES}")
        if "detail" not in s.lint and (small := too_small(part, s.lint.get("edge", ""), not s.parts)):
            out.append(f"part {name}: details under {DETAIL} px at {small[:3]}")
    return out


def _size(s: Sprite) -> list[str]:
    out = []
    for name, (w, h) in sizes()["parts"].items():
        part = s.parts.get(name)
        if part and (part.w, part.h) != (w, h):
            out.append(f"part {name} is {part.w}x{part.h}, must be {w}x{h} everywhere")
    if s.category not in SIZED:
        return out
    if s.size_class not in sizes()["classes"]:
        return [*out, f"size class {s.size_class!r} is not one of {list(sizes()['classes'])}"]
    for name, (w, h) in s.extent.items():
        size = "seated" if s.size_class == "person" and name.startswith("sit") else s.size_class
        w0, w1, h0, h1 = sizes()["classes"][size]
        if not (w0 <= w <= w1 and h0 <= h <= h1):
            out.append(f"{name}: {w}x{h} does not fit class {size} ({w0}-{w1} x {h0}-{h1})")
    return out
