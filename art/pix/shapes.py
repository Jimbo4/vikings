"""Parts described as shapes instead of a grid, for what is too large to type: a boss, a whale.

Coordinates are those of the whole frame, so a layer is usually ["part", 0, 0], and "flip" mirrors around the middle.
A name that starts with `on_` only paints over what is already there. The key "." cuts.
"""
from .canvas import Canvas
from .palette import CLEAR


def _oval(cx, cy, rx, ry, power=2.3):
    return lambda x, y: abs((x - cx) / rx) ** power + abs((y - cy) / ry) ** power <= 1


def _poly(*numbers):
    points = list(zip(numbers[::2], numbers[1::2]))

    def inside(x, y):
        odd = False
        for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
            if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax:
                odd = not odd
        return odd
    return inside


SHAPES = {
    "oval": _oval,                                                              # cx, cy, rx, ry[, power]: 2 is an ellipse, 4 almost a box
    "box": lambda x0, y0, w, h: lambda x, y: x0 <= x < x0 + w and y0 <= y < y0 + h,
    "poly": _poly,                                                              # x, y, x, y, ...
    "outside": lambda *oval: lambda x, y: not _oval(*oval)(x, y),               # with `on_`: the side in the shade
}


def draw(size: tuple[int, int], shapes: list[list]) -> Canvas:
    """`shapes`: ["oval", "o", 48, 36, 25, 18], one after the other: name, colour, numbers."""
    c = Canvas(*size)
    for name, key, *numbers in shapes:
        kind = name.removeprefix("on_")
        if kind not in SHAPES:
            raise ValueError(f"unknown shape {name!r}, use one of {list(SHAPES)}")
        inside = SHAPES[kind](*numbers)
        for y in range(c.h):
            for x in range(c.w):
                if inside(x + .5, y + .5) and (kind == name or c.get(x, y) != CLEAR):
                    c.set(x, y, key)
    return c
