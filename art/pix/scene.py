"""Mock scenes: a level map plus sprites and interface, assembled only from real sources.

It draws the way the game is expected to, so an approved scene is a scene the game can reproduce.
"""
import math
import tomllib
from functools import cache
from pathlib import Path

from PIL import Image

from . import font, palette, sprite
from .canvas import Canvas

CELL = 24
# Shot layers from back to front; Berkano fans out three complete shots instead of adding a layer.
SHOT_ORDER = ["kenaz", "isa", "thurisaz", "body", "hagalaz"]
FAN = 22  # degrees
LAND = {"C": "scree", "R": "skerry", "V": "shore"}


@cache
def _sprite(sprite_id: str) -> sprite.Sprite:
    return sprite.load(sprite.find(sprite_id))


class Scene:
    def __init__(self, spec: dict, step: int):
        self.spec, self.step = spec, step
        self.img = Image.new("RGBA", tuple(spec["size"]), palette.rgba("K"))
        self.ox, self.oy = spec["origin"]
        self.first = spec.get("first_row", 0)
        self.rows = spec.get("map", ".").split()
        self.rafts = {tuple(cell): i for i, cells in enumerate(spec.get("rafts", [])) for cell in cells}

    def cell(self, c: int, r: int) -> str:
        """Map character, repeating the border outside the map."""
        row = self.rows[min(max(r - self.first, 0), len(self.rows) - 1)]
        return row[min(max(c, 0), len(row) - 1)]

    def draw(self, c: Canvas, x: int, y: int) -> None:
        self.paste(c.to_image(), x, y)

    def paste(self, img: Image.Image, x: int, y: int) -> None:
        layer = Image.new("RGBA", self.img.size)
        layer.paste(img, (x, y))
        self.img.alpha_composite(layer)

    def centre(self, c: float, r: float) -> tuple[int, int]:
        return int(self.ox + c * CELL + CELL / 2), int(self.oy + r * CELL + CELL / 2)

    def frame(self, spec: dict) -> tuple[sprite.Sprite, Canvas]:
        s = _sprite(spec["sprite"])
        c = s.frame(spec.get("animation", next(iter(s.animations))), spec.get("frame", 0) + self.step)
        return s, c.flipped() if spec.get("flip") else c

    def put(self, spec: dict) -> None:
        """`layers` stacks sprites sharing one pivot; `angle` turns them clockwise, on the low-res grid."""
        for name in spec.get("layers", []):
            self.put({**{k: v for k, v in spec.items() if k != "layers"}, "sprite": name})
        if "layers" in spec:
            return
        s, c = self.frame(spec)
        x, y = self.centre(*spec["cell"]) if "cell" in spec else spec["at"]
        dx, dy = spec.get("offset", (0, 0))
        if angle := spec.get("angle"):
            side = 2 * max(c.w, c.h)
            img = Image.new("RGBA", (side + 1, side + 1))
            img.paste(c.to_image(), (side // 2 - s.pivot[0], side // 2 - s.pivot[1]))
            img = img.rotate(-angle, Image.NEAREST, center=(side / 2 + .5, side / 2 + .5))
            self.paste(img, x + dx - side // 2, y + dy - side // 2)
            return
        px = c.w - s.pivot[0] if spec.get("flip") else s.pivot[0]
        self.draw(c, x + dx - px, y + dy - s.pivot[1])

    def shot(self, spec: dict) -> None:
        """A shot from its body and runes: the reference for how the game must stack them."""
        runes, angle, seed = spec.get("runes", []), spec.get("angle", 0), spec.get("seed", 0)
        layers = [spec["shot"] if name == "body" else f"layer_{name}"
                  for name in SHOT_ORDER if name == "body" or name in runes]
        x, y = spec["at"]
        for i, turn in enumerate((-FAN, 0, FAN) if "berkano" in runes else (0,)):
            way = math.radians(angle + turn)
            reach = spec.get("reach", 0)
            self.put({"layers": layers, "angle": angle + turn, "frame": seed + i,
                      "at": [round(x + reach * math.cos(way)), round(y + reach * math.sin(way))]})

    def terrain(self) -> None:
        water = _sprite("water").frame("idle", self.step)
        for y in range(self.oy % water.h - water.h, self.img.height, water.h):
            for x in range(0, self.img.width, water.w):
                self.draw(water, x, y)
        rows = range(self.first - 1, self.first + len(self.rows) + 1)
        solid = lambda c, r: self.cell(c, r) != "." or (c, r) in self.rafts
        self.dual("coast", f"step_{self.step % 4}", rows, solid)
        for key, name in LAND.items():
            self.dual(name, "mask", rows, lambda c, r: self.cell(c, r) == key)
        for (c, r), piece in self.rafts.items():
            around = ((c, r - 1), (c + 1, r), (c, r + 1), (c - 1, r))
            mask = sum(1 << i for i, n in enumerate(around) if self.rafts.get(n) == piece)
            self.draw(_sprite("raft").frames[mask], self.ox + c * CELL, self.oy + r * CELL)

    def dual(self, name: str, animation: str, rows: range, belongs) -> None:
        for r in rows:
            for c in range(-1, self.img.width // CELL + 1):
                mask = sum(1 << i for i, (dc, dr) in enumerate(((0, 0), (1, 0), (0, 1), (1, 1)))
                           if belongs(c + dc, r + dr))
                if mask:
                    x, y = self.centre(c, r)
                    self.draw(_sprite(name).frame(animation, mask), x, y)

    def objects(self) -> None:
        items = list(self.spec.get("object", []))
        for i, row in enumerate(self.rows):
            for c, key in enumerate(row):
                if key == "C":
                    r = i + self.first
                    items.append({"sprite": "cliff", "cell": [c, r], "frame": (c * 5 + r * 3) % 4 - self.step})
        depth = lambda o: (self.centre(*o["cell"])[1] if "cell" in o else o["at"][1]) + o.get("z", 0)
        for o in sorted(items, key=depth):
            self.put(o)

    def panel(self, spec: dict) -> None:
        """Nine-patch: corners stay as drawn, borders and centre repeat."""
        s = _sprite(spec["panel"])
        src, (left, top, right, bottom) = s.frame(None, spec.get("frame", 0)), s.margins
        x, y, w, h = spec["rect"]

        def pick(i, size, full, a, b):
            if i < a:
                return i
            return full - (size - i) if i >= size - b else a + (i - a) % (full - a - b)

        c = Canvas(w, h)
        for j in range(h):
            for i in range(w):
                c.set(i, j, src.get(pick(i, w, src.w, left, right), pick(j, h, src.h, top, bottom)))
        self.draw(c, x, y)

    def interface(self) -> None:
        for u in self.spec.get("ui", []):
            if "shot" in u:
                self.shot(u)
            elif "panel" in u:
                self.panel(u)
            elif "text" in u:
                c = font.text(u["text"], u.get("colour", "6"), u.get("outline", "K") or None)
                x, y = u["at"]
                x -= {"left": 0, "centre": c.w // 2, "right": c.w}[u.get("align", "left")]
                self.draw(c, x, y)
            elif "bar" in u:
                x, y, w, h = u["rect"]
                c = Canvas(w, h)
                full = round((w - 2) * u["bar"])
                for j in range(h):
                    for i in range(w):
                        edge = i in (0, w - 1) or j in (0, h - 1)
                        c.set(i, j, "K" if edge else (u["colours"][min(j - 1, 1)] if i <= full else "k"))
                self.draw(c, x, y)
            else:
                self.put(u)


def render(path: Path, step: int = 0) -> Image.Image:
    s = Scene(tomllib.loads(path.read_text()), step)
    s.terrain()
    for o in s.spec.get("ground", []):
        s.put(o)
    s.objects()
    for o in s.spec.get("effect", []):
        s.shot(o) if "shot" in o else s.put(o)
    s.interface()
    return s.img
