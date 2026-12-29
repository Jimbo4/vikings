"""Automatic checks on built sprites."""
from .canvas import NEIGHBOURS
from .palette import CLEAR, INK, SHADOW
from .sprite import Sprite

MAX_COLOURS = 24
# Categories whose silhouette must be closed by the ink outline.
OUTLINED = {"towers", "enemies", "villagers"}


def check(s: Sprite) -> list[str]:
    """Return problems. A source can opt out of a rule with [lint] rule = "reason"."""
    out = []
    px, py = s.pivot
    if not (0 <= px <= s.size[0] and 0 <= py <= s.size[1]):
        out.append(f"pivot {s.pivot} outside frame {s.size}")
    colours = {k for f in s.frames for row in f.px for k in row} - {CLEAR, SHADOW}
    if len(colours) > MAX_COLOURS and "colours" not in s.lint:
        out.append(f"{len(colours)} colours, limit {MAX_COLOURS}")
    for i, f in enumerate(s.frames):
        if (f.w, f.h) != tuple(s.size):
            out.append(f"frame {i}: size {(f.w, f.h)} differs from {s.size}")
        if s.category in OUTLINED and "outline" not in s.lint:
            holes = [(x, y) for y in range(f.h) for x in range(f.w)
                     if f.solid(x, y) and f.get(x, y) != INK
                     and any(not f.solid(x + dx, y + dy) for dx, dy in NEIGHBOURS)]
            if holes:
                out.append(f"frame {i}: outline open at {holes[:3]} ({len(holes)} px)")
        if s.category in OUTLINED and "orphans" not in s.lint:
            lone = [(x, y) for y in range(f.h) for x in range(f.w) if f.solid(x, y)
                    and not any(f.solid(x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy)]
            if lone:
                out.append(f"frame {i}: isolated pixels at {lone[:3]}")
    return out
