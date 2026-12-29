"""The title and the winged V. Letters are polygons; light, thickness and wings are shared by every design."""
import math

from ..canvas import Canvas

Points = list[tuple[float, float]]


def box(x0: float, y0: float, x1: float, y1: float) -> Points:
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


class Shape(set):
    """A set of pixels."""

    def add_poly(self, points: Points, cut: bool = False) -> "Shape":
        edges = list(zip(points, points[1:] + points[:1]))
        for y in range(math.floor(min(p[1] for p in points)), math.ceil(max(p[1] for p in points))):
            xs = sorted((x1 - x0) * (y + .5 - y0) / (y1 - y0) + x0
                        for (x0, y0), (x1, y1) in edges if (y0 > y + .5) != (y1 > y + .5))
            for a, b in zip(xs[::2], xs[1::2]):
                row = {(x, y) for x in range(math.ceil(a - .5), math.ceil(b - .5))}
                self.difference_update(row) if cut else self.update(row)
        return self

    def moved(self, dx: int, dy: int) -> "Shape":
        return Shape((x + dx, y + dy) for x, y in self)

    def grown(self, steps: int = 1) -> "Shape":
        out = Shape(self)
        for _ in range(steps):
            out |= {(x + dx, y + dy) for x, y in out for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))}
        return out


class Picture(dict):
    """Pixels with a colour; whatever is painted later covers."""

    def paint(self, shape, key: str) -> None:
        self.update(dict.fromkeys(shape, key))

    def stamp(self, other: "Picture", dx: int = 0, dy: int = 0) -> None:
        self.update({(x + dx, y + dy): k for (x, y), k in other.items()})

    def canvas(self, edge: int = 2) -> Canvas:
        """Cropped, with an ink edge thick enough to stand on any background."""
        wide = Shape(self).grown(edge + 5)  # grown, then shrunk: narrow gaps between letters close
        left, top = min(x for x, _ in wide) - 1, min(y for _, y in wide) - 1
        right, low = max(x for x, _ in wide) + 1, max(y for _, y in wide) + 1
        empty = Shape((x, y) for x in range(left, right + 1) for y in range(top, low + 1) if (x, y) not in wide)
        full = Shape(self).grown(edge) | (wide - empty.grown(5))
        outside, todo = Shape(), [(left, top)]  # what the background cannot reach becomes part of the block
        while todo:
            x, y = todo.pop()
            if left <= x <= right and top <= y <= low and (x, y) not in full and (x, y) not in outside:
                outside.add((x, y))
                todo += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
        full = Shape((x, y) for x in range(left, right + 1) for y in range(top, low + 1) if (x, y) not in outside)
        left, top = min(x for x, _ in full), min(y for _, y in full)
        c = Canvas(max(x for x, _ in full) - left + 1, max(y for _, y in full) - top + 1)
        for x, y in full:
            c.set(x - left, y - top, self.get((x, y), "K"))
        return c


def carved(shape: Shape, light: str, middle: str, dark: str, reach: int = 9) -> Picture:
    """Chiselled: every pixel lies on the slope that goes down to its nearest edges. Light from the top left."""
    around = [(dx, dy, (dx * dx + dy * dy) ** -3) for dx in range(-reach, reach + 1) for dy in range(-reach, reach + 1) if dx or dy]
    facing = {}
    for x, y in shape:
        out = [(dx * w, dy * w) for dx, dy, w in around if (x + dx, y + dy) not in shape]
        nx, ny = sum(v[0] for v in out), sum(v[1] for v in out)
        facing[x, y] = (-.6 * nx - .8 * ny) / (math.hypot(nx, ny) or 1)
    tone = {p: light if v > .4 else middle if v > -.35 else dark for p, v in facing.items()}
    for _ in range(3):  # lone pixels follow the pixels around them
        now = dict(tone)
        for (x, y), key in now.items():
            near = [now[q] for q in ((x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1)) if q in now]
            most = max(sorted(set(near)), key=near.count)
            if near.count(key) <= 3:
                tone[x, y] = most
    return Picture(tone)


def solid(picture: Picture, depth: int, key: str, edge: str = "K") -> Picture:
    """Thickness below a face, separated from it by a thin line."""
    face, out = Shape(picture), Picture()
    for step in range(1, depth + 1):
        out.paint(face.moved(0, step), key)
    out.paint(face.moved(0, 1) - face, edge)
    out.stamp(picture)
    return out


# --- letters: (width, outline, holes) for a height of 1 and strokes `s` wide

def letter(ch: str, w: float, h: float, s: float, spur: float = 0, blade: float = 0) -> Shape:
    """`spur` stretches the ends of the strokes into points; `blade` cuts them at an angle, like an axe."""
    out, bar = Shape(), max(3, round(s * .75))
    if ch == "V":
        tip = w / 2
        out.add_poly([(-spur, blade), (s * 1.15, 0), (tip, h - s * 1.5), (w - s * 1.15, 0), (w + spur, blade), (tip + s * .32, h - blade), (tip, h), (tip - s * .32, h - blade)])
    elif ch == "A":
        a = s * .55
        out.add_poly([(w / 2 - a, blade), (w / 2, 0), (w / 2 + a, blade * .5), (w, h - spur - blade), (w + spur, h), (w - s * 1.05, h - blade), (w - s * 1.3, h * .78),
                      (s * 1.3, h * .78), (s * 1.05, h - blade), (-spur, h), (0, h - spur - blade)])
        out.add_poly([(w / 2, h * .3), (w / 2 + w * .13, h * .78 - bar), (w / 2 - w * .13, h * .78 - bar)], cut=True)
    elif ch == "L":
        out.add_poly([(-spur, blade), (s + spur, 0), (s, spur), (s, h - bar - 1), (w - 2, h - bar - 1), (w, h - bar - 1 - spur - blade), (w, h - blade * .5), (0, h), (0, spur + blade)])
    elif ch == "H":
        out.add_poly([(-spur, blade), (s + spur, 0), (s, spur), (s, h - spur - blade), (s + spur, h - blade), (-spur, h), (0, h - spur), (0, spur + blade)])
        out |= Shape(out).moved(round(w - s), 0)
        out.add_poly(box(s - 1, h / 2 - bar / 2, w - s + 1, h / 2 + bar / 2))
    elif ch == "N":
        for p in (box(0, 0, s, h), box(w - s, 0, w, h), [(0, 0), (s, 0), (w, h), (w - s, h)]):
            out.add_poly(p)
    elif ch == "X":
        for p in ([(0, 0), (s * 1.2, 0), (w, h), (w - s * 1.2, h)], [(w, 0), (w - s * 1.2, 0), (0, h), (s * 1.2, h)]):
            out.add_poly(p)
    elif ch == "T":
        for p in (box(0, 0, w, s), box((w - s) / 2, 0, (w + s) / 2, h)):
            out.add_poly(p)
    else:
        mid = (h - s) / 2
        bars = {"E": [box(0, 0, s, h), box(0, 0, w, s), box(0, mid, w - 1, mid + s), box(0, h - s, w, h)],
                "S": [box(0, 0, w, s), box(0, 0, s, mid + s), box(0, mid, w, mid + s), box(w - s, mid, w, h), box(0, h - s, w, h)],
                "O": [box(0, 0, w, s), box(0, h - s, w, h), box(0, 0, s, h), box(w - s, 0, w, h)],
                "P": [box(0, 0, s, h), box(0, 0, w, s), box(w - s, 0, w, mid + s + 1), box(0, mid + 1, w, mid + s + 1)]}[ch]
        for p in bars:
            out.add_poly(p)
        corners = {"O": [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)], "S": [(0, 0), (w - 1, h - 1)], "P": [(w - 1, 0)], "E": []}[ch]
        out -= set(corners)
    return out


SMALL = {"N": 9, "E": 7, "X": 9, "T": 8, "S": 8, "O": 8, "P": 8}


def lettering(shape: Shape, light: str, dark: str, h: int) -> Picture:
    """Small text: one flat tone and a darker foot."""
    return Picture({(x, y): dark if y >= h - 3 else light for x, y in shape})


def small_line(text: str, h: int = 11, s: int = 3, gap: int = 2, space: int = 6, stretch: float = 1) -> tuple[Shape, int]:
    out, x = Shape(), 0
    for ch in text:
        if ch == " ":
            x += space - gap
            continue
        w = round(SMALL[ch] * stretch)
        out |= letter(ch, w, h, s).moved(x, 0)
        x += w + gap
    return out, x - gap


# --- wings

def feather(x: float, y: float, start: float, end: float, length: float, width: float, light: str, dark: str, sharp: bool) -> Picture:
    """A blade that leaves (x, y) `start` degrees off the vertical, towards the left, and bends to `end`."""
    side: dict[tuple[int, int], float] = {}
    steps = round(length * 3)
    for i in range(steps + 1):
        t = i / steps
        way = math.radians(start + (end - start) * t)
        x, y = x - math.sin(way) * length / steps, y - math.cos(way) * length / steps
        if sharp:
            r = width * (min(1, .7 + t) if t < .72 else (1 - t) / .28 + .12)
        else:
            r = width * (.62 + .38 * math.sin(math.pi * min(1, t * 1.15))) * (1 if t < .8 else math.sqrt(max(0, 1 - ((t - .8) / .23) ** 2)))
        for px in range(math.floor(x - r) - 1, math.ceil(x + r) + 2):
            for py in range(math.floor(y - r) - 1, math.ceil(y + r) + 2):
                dx, dy = px + .5 - x, py + .5 - y
                if dx * dx + dy * dy <= r * r:
                    side[px, py] = -(dx * math.cos(way) - dy * math.sin(way)) / max(r, .1)  # > 0: the lower edge
    out = Picture()
    out.paint(Shape(side).grown(), "K")
    out.update({p: dark if s > .25 else light for p, s in side.items()})
    return out


def wing(length: float, width: float, count: int, light: str, dark: str, sharp: bool = False,
         first: float = 24, spread: float = 17, bend: float = 20) -> Picture:
    """A left wing growing from (0, 0), as on a helmet: upwards and backwards, never flat."""
    out = Picture()
    for i in reversed(range(count)):
        angle = first + spread * i
        out.stamp(feather(-i * width * .25, i * width * .95, angle + bend / 2, angle - bend / 2,
                          length * (1 - .19 * i), width, light, dark, sharp))
    return out


def mirrored(picture: Picture, axis: int) -> Picture:
    return Picture({(axis - x, y): k for (x, y), k in picture.items()})


# --- designs

def _winged(v: Picture, w: int, feathers: Picture, inset: int, drop: int) -> Picture:
    """Wings behind the two arms of the V."""
    out = Picture()
    left = Picture()
    left.stamp(feathers, inset, drop)
    out.stamp(left)
    out.stamp(mirrored(left, w - 1))
    base = Shape(v).grown() - Shape(v)
    out.paint(base, "K")
    out.stamp(v)
    return out


def _gold_v(w: int = 50, h: int = 62) -> Picture:
    v = solid(carved(letter("V", w, h, 14, 3), "y", "j", "i"), 5, "x")
    return _winged(v, w, wing(36, 5, 4, "6", "e"), 7, 6)


def gold() -> Picture:
    """A. A giant carved V; the two lines hang from its side."""
    out, x = Picture(), 39
    for ch, w in zip("ALHALLA", (23, 15, 21, 23, 15, 15, 23)):
        out.stamp(solid(carved(letter(ch, w, 37, 8, 1), "y", "j", "i"), 5, "x"), x, 25)
        x += w + (1 if ch in "LA" else 2)
    line, _ = small_line("NEXT STOP", 12, 3, 3, 8, 1.15)
    out.stamp(lettering(line, "6", "e", 12), 75, 7)
    out.stamp(_gold_v())
    return out


def _ice_v(h: int = 66) -> Picture:
    v = solid(carved(letter("V", 38, h, 12, 0, 5), "6", "f", "d"), 4, "L")
    return _winged(v, 38, wing(32, 4.8, 3, "y", "i", sharp=True, first=18, spread=20, bend=4), 5, 9)


def ice() -> Picture:
    """B. A longship: the word is the hull between two high ends, "Next Stop" sits in the hollow."""
    out, word, widths = Picture(), "ALHALLA", (22, 16, 21, 23, 16, 17, 26)
    total, x = 37 + sum(widths) + 7, 37
    for ch, w in zip(word, widths):
        along = (x + w / 2) / total * 2 - 1
        top, keel = round(34 * abs(along) ** 2.6), round(15 * (1 - along ** 2))
        out.stamp(solid(carved(letter(ch, w, 24 + top + keel, 7, 0, 3), "6", "f", "d"), 4, "L"), x, 34 - top)
        x += w + 1
    line, width = small_line("NEXT STOP", 12, 3, 2, 7, 1.1)
    out.stamp(lettering(line, "y", "i", 12), 60, 12)
    out.stamp(_ice_v(), 0, 0)
    return out


def _enamel(shape: Shape) -> Picture:
    """Red enamel in a gold frame."""
    out, inner = Picture(), Shape(p for p in shape if all(q in shape for q in Shape([p]).grown()))
    out.paint(shape, "j")
    out.paint(inner, "r")
    out.paint({(x, y) for x, y in inner if (x, y + 4) not in inner}, "x")
    return out


def _red_v(w: int = 52, h: int = 60) -> Picture:
    v = solid(_enamel(letter("V", w, h, 16)), 5, "o")
    return _winged(v, w, wing(27, 6.2, 3, "6", "3", first=30, spread=20, bend=34), 8, 7)


def red() -> Picture:
    """C. A poster: two full lines of the same width, "Next Stop" cut in the beam that crosses the V."""
    out, x = Picture(), 45
    for ch, w in zip("AL", (53, 54)):
        out.stamp(solid(_enamel(letter(ch, w, 41, 15)), 5, "o"), x, 19)
        x += w + 1
    full, x = x - 1, 0
    widths = (33, 34, 25, 25, 0)
    for ch, w in zip("HALLA", widths[:4] + (full - sum(widths) - 4,)):
        out.stamp(solid(_enamel(letter(ch, w, 36, 10)), 5, "o"), x, 70)
        x += w + 1
    beam = Shape().add_poly(box(30, 0, full, 16))
    line, width = small_line("NEXT STOP", 10, 2, 2, 6, 1)
    plank = Picture({(x, y): "i" if y > 13 else "j" for x, y in beam})
    plank.paint(line.moved(full - width - 4, 3), "K")
    out.stamp(solid(plank, 2, "o"), 0, 0)
    out.stamp(_red_v(), 0, 0)
    return out


DESIGNS = {"gold": (gold, _gold_v), "ice": (ice, _ice_v), "red": (red, _red_v)}


def title(design: str):
    return _single(DESIGNS[design][0]())


def mark(design: str):
    """The winged V alone, for the icon of the app."""
    return _single(DESIGNS[design][1]())


def _single(picture: Picture):
    return [picture.canvas()], {"idle": {"from": 0, "count": 1, "fps": 0, "loop": False}}
