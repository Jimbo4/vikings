"""The title, the winged V and the icon of the app (D-025). Letters are polygons with carved light and thickness."""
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

def letter(ch: str, w: float, h: float, s: float, spur: float = 0) -> Shape:
    """`spur` stretches the ends of the strokes into points."""
    out, bar = Shape(), max(3, round(s * .75))
    if ch == "V":
        tip = w / 2
        out.add_poly([(-spur, 0), (s * 1.15, 0), (tip, h - s * 1.5), (w - s * 1.15, 0), (w + spur, 0),
                      (tip + s * .32, h), (tip - s * .32, h)])
    elif ch == "A":
        a = s * .55
        out.add_poly([(w / 2 - a, 0), (w / 2 + a, 0), (w, h - spur), (w + spur, h), (w - s * 1.05, h), (w - s * 1.3, h * .78),
                      (s * 1.3, h * .78), (s * 1.05, h), (-spur, h), (0, h - spur)])
        out.add_poly([(w / 2, h * .3), (w / 2 + w * .13, h * .78 - bar), (w / 2 - w * .13, h * .78 - bar)], cut=True)
    elif ch == "L":
        out.add_poly([(-spur, 0), (s + spur, 0), (s, spur), (s, h - bar - 1), (w - 2, h - bar - 1), (w, h - bar - 1 - spur),
                      (w, h), (0, h), (0, spur)])
    elif ch == "H":
        out.add_poly([(-spur, 0), (s + spur, 0), (s, spur), (s, h - spur), (s + spur, h), (-spur, h), (0, h - spur), (0, spur)])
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


SMALL = {"N": 9, "E": 7, "X": 9, "T": 8, "S": 8, "O": 8, "P": 8}  # widths




def lettering(shape: Shape, light: str, dark: str, h: int) -> Picture:
    """Small text: one flat tone and a darker foot."""
    return Picture({(x, y): dark if y >= h - 3 else light for x, y in shape})


def small_line(text: str, h: int, s: int, gap: int, space: int, stretch: float) -> Shape:
    out, x = Shape(), 0
    for ch in text:
        if ch == " ":
            x += space - gap
            continue
        w = round(SMALL[ch] * stretch)
        out |= letter(ch, w, h, s).moved(x, 0)
        x += w + gap
    return out


# --- wings

def feather(x: float, y: float, start: float, end: float, length: float, width: float, light: str, dark: str) -> Picture:
    """A blade that leaves (x, y) `start` degrees off the vertical, towards the left, and bends to `end`."""
    side: dict[tuple[int, int], float] = {}
    steps = round(length * 3)
    for i in range(steps + 1):
        t = i / steps
        way = math.radians(start + (end - start) * t)
        x, y = x - math.sin(way) * length / steps, y - math.cos(way) * length / steps
        tip = 1 if t < .8 else math.sqrt(max(0, 1 - ((t - .8) / .23) ** 2))
        r = width * (.62 + .38 * math.sin(math.pi * min(1, t * 1.15))) * tip
        for px in range(math.floor(x - r) - 1, math.ceil(x + r) + 2):
            for py in range(math.floor(y - r) - 1, math.ceil(y + r) + 2):
                dx, dy = px + .5 - x, py + .5 - y
                if dx * dx + dy * dy <= r * r:
                    side[px, py] = -(dx * math.cos(way) - dy * math.sin(way)) / max(r, .1)  # > 0: the lower edge
    out = Picture()
    out.paint(Shape(side).grown(), "K")
    out.update({p: dark if s > .25 else light for p, s in side.items()})
    return out


def wing(length: float, width: float, count: int, light: str, dark: str) -> Picture:
    """A left wing growing from (0, 0), as on a helmet: upwards and backwards, never flat."""
    out, bend = Picture(), 20
    for i in reversed(range(count)):
        angle = 24 + 17 * i
        out.stamp(feather(-i * width * .25, i * width * .95, angle + bend / 2, angle - bend / 2,
                          length * (1 - .19 * i), width, light, dark))
    return out


def mirrored(picture: Picture, axis: int) -> Picture:
    return Picture({(axis - x, y): k for (x, y), k in picture.items()})


# --- the logo

def _winged_v(w: int = 50, h: int = 62) -> Picture:
    """The wings grow from behind the two arms of the V."""
    v = solid(carved(letter("V", w, h, 14, 3), "y", "j", "i"), 5, "x")
    left, out = Picture(), Picture()
    left.stamp(wing(36, 5, 4, "6", "e"), 7, 6)
    out.stamp(left)
    out.stamp(mirrored(left, w - 1))
    out.paint(Shape(v).grown() - Shape(v), "K")
    out.stamp(v)
    return out


def title():
    """A giant carved V; the two lines hang from its side."""
    out, x = Picture(), 39
    for ch, w in zip("ALHALLA", (23, 15, 21, 23, 15, 15, 23)):
        out.stamp(solid(carved(letter(ch, w, 37, 8, 1), "y", "j", "i"), 5, "x"), x, 25)
        x += w + (1 if ch in "LA" else 2)
    out.stamp(lettering(small_line("NEXT STOP", 12, 3, 3, 8, 1.15), "6", "e", 12), 75, 7)
    out.stamp(_winged_v())
    return _single(out.canvas())


def mark():
    """The winged V alone."""
    return _single(_winged_v().canvas())


def icon(size: int = 128, ground: str = "c"):
    """The winged V on a full square: the stores round the corners by themselves."""
    v, c = _winged_v().canvas(), Canvas(size, size)
    c.px = [[ground] * size for _ in range(size)]
    c.blit(v, (size - v.w) // 2, (size - v.h) // 2)
    return _single(c)


def _single(c: Canvas):
    return [c], {"idle": {"from": 0, "count": 1, "fps": 0, "loop": False}}
