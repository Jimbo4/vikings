"""Mock scenes: a level map plus sprites and interface, assembled only from real sources.

It draws the way the game is expected to, so an approved scene is a scene the game can reproduce.
"""
import json
import math
import tomllib
from functools import cache
from pathlib import Path

from PIL import Image, ImageDraw

from . import ART, font, palette, sprite
from .canvas import Canvas

CELL = 24
LISTS = {"object", "ground", "effect", "ui", "rafts"}
# Shot layers from back to front; Berkano fans out three complete shots instead of adding a layer.
SHOT_ORDER = ["ansuz", "laguz", "raidho", "kenaz", "isa", "thurisaz", "body", "hagalaz", "uruz"]
FAN = 22  # degrees
DIM = .35  # opacity of a tower that costs too much
LINES = {"skald_large": 16}  # rows from one line of text to the next, 10 for the other fonts


@cache
def _sprite(sprite_id: str) -> sprite.Sprite:
    return sprite.load(sprite.find(sprite_id))


def read(path: Path) -> dict:
    """A scene file. `extends` names other files whose lists come first; `level` takes the map from the game,
    `fjord` gives one with the same letters."""
    spec = tomllib.loads(path.read_text())
    merged: dict = {}
    for part in [read(path.parent / f"{name}.toml") for name in spec.pop("extends", [])] + [spec]:
        for key, value in part.items():
            both = isinstance(value, list) and key in LISTS
            merged[key] = merged.get(key, []) + value if both else value
    level, rows = merged.pop("level", None), merged.pop("fjord", None)
    if level or rows:
        rows = rows or json.loads((ART.parent / f"game/data/levels/{level}.json").read_text())["map"]
        table = str.maketrans({"X": "C", "E": ".", "S": "."})
        merged["map"] = "\n".join([row.translate(table) for row in rows] + ["V" * len(rows[0])] * 2)
    return merged


class Scene:
    def __init__(self, spec: dict, step: int):
        self.spec, self.step = spec, step
        self.img = Image.new("RGBA", tuple(spec["size"]), palette.rgba("K"))
        self.ox, self.oy = spec["origin"]
        self.unit = spec.get("unit", CELL)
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
        return int(self.ox + c * self.unit + self.unit / 2), int(self.oy + r * self.unit + self.unit / 2)

    def named(self, name: str) -> sprite.Sprite:
        """`next = true` in a scene shows the new sprites of sprites/next in place of those of the game."""
        return _sprite(f"{sprite.NEXT}/{name}" if self.spec.get("next") else name)

    def frame(self, spec: dict) -> tuple[sprite.Sprite, Canvas]:
        s = self.named(spec["sprite"])
        c = s.frame(spec.get("animation", next(iter(s.animations))), spec.get("frame", 0) + self.step)
        return s, c.flipped() if spec.get("flip") else c

    def put(self, spec: dict) -> None:
        """`layers` stacks sprites sharing one pivot; `angle` turns them clockwise, on the low-res grid."""
        for name in spec.get("layers", []):
            self.put({**{k: v for k, v in spec.items() if k != "layers"}, "sprite": name})
        if "layers" in spec:
            return
        if "cargo" in spec:
            return self.laden(spec)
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
        img = c.to_image()
        if tint := spec.get("tint"):  # flat symbol, as on the gold button
            flat = Image.new("RGBA", img.size, palette.rgba(tint))
            flat.putalpha(img.getchannel("A"))
            img = flat
        if tint := spec.get("multiply"):  # a tower that is switched off, as the game draws it
            img = Image.merge("RGBA", [b.point(lambda v, k=k: round(v * k)) for b, k in zip(img.split(), (*tint, 1))])
        if veil := spec.get("veil"):  # a flat colour over the shape, as on elites and on towers under water
            flat = Image.new("RGBA", img.size, tuple(veil[:3]))
            flat.putalpha(img.getchannel("A").point(lambda a: veil[3] if a > 229 else 0))
            img = Image.alpha_composite(img, flat)
        if spec.get("dim"):
            img.putalpha(img.getchannel("A").point(lambda a: int(a * DIM)))
        self.paste(img, x + dx - px, y + dy - s.pivot[1])

    def laden(self, spec: dict) -> None:
        """A Guardian with something else on board, put together like in the game: `cargo = "carried/war_banner"`."""
        s, cargo = self.named(spec["sprite"]), self.named(spec["cargo"])
        a = s.animations[spec["animation"]]
        i = a["from"] + (spec.get("frame", 0) + self.step) % a["count"]
        x, y = (n - p for n, p in zip(self.centre(*spec["cell"]), s.pivot))
        for part, at in ((s.derived[0].frames[i], (0, 0)), (None, s.derived[0].mounts[i]), (s.derived[1].frames[i], (0, 0))):
            left, top = (0, 0) if part else cargo.pivot
            self.draw(part or cargo.frame("idle", self.step), x + at[0] - left, y + at[1] - top)

    def shot(self, spec: dict) -> None:
        """A shot from its body and runes: the reference for how the game must stack them."""
        runes, angle, seed = spec.get("runes", []), spec.get("angle", 0), spec.get("seed", 0)
        layers = ["projectiles/" + (spec["shot"] if name == "body" else f"layer_{name}")
                  for name in SHOT_ORDER if name == "body" or name in runes]
        x, y = spec["at"]
        for turn in (-FAN, 0, FAN) if "berkano" in runes else (0,):
            way = math.radians(angle + turn)
            reach = spec.get("reach", 0)
            self.put({"layers": layers, "angle": angle + turn, "frame": seed + (turn != 0),
                      "at": [round(x + reach * math.cos(way)), round(y + reach * math.sin(way))]})

    def play(self) -> None:
        """Everything but the interface."""
        self.terrain()
        for o in self.spec.get("ground", []):
            self.put(o)
        self.objects()
        for o in self.spec.get("effect", []):
            self.shot(o) if "shot" in o else self.put(o)

    def terrain(self) -> None:
        """Only the worlds have one."""

    def mountains(self) -> list[dict]:
        return []

    def objects(self) -> None:
        items = [*self.spec.get("object", []), *self.mountains()]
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
        self.draw(c.swapped({"6": spec["tint"]}) if "tint" in spec else c, x, y)

    def anchored(self, spec: dict) -> dict:
        """Positions of the interface can be relative to a named point of the scene."""
        if "anchor" not in spec:
            return spec
        dx, dy = self.spec["anchors"][spec["anchor"]]
        moved = {key: [spec[key][0] + dx, spec[key][1] + dy, *spec[key][2:]] for key in ("at", "rect") if key in spec}
        return {**spec, **moved}

    def plane(self, spec: dict) -> None:
        """The flat surface of the interface: `ui/plane` tinted with one colour."""
        self.panel({"panel": "plane", "rect": spec["rect"], "tint": spec["plane"]})

    def touch(self, spec: dict) -> None:
        """Where the finger is: only in the mock scenes, never in the game."""
        x, y = self.centre(*spec["cell"]) if "cell" in spec else spec["at"]
        big = Image.new("RGBA", (31, 31))
        ImageDraw.Draw(big).ellipse((0, 0, 30, 30), fill=(255, 255, 255, 110), outline=(255, 255, 255, 220), width=2)
        self.paste(big, x - 15, y - 15)

    def ring(self, spec: dict) -> None:
        """Dotted circle: range of the selected tower."""
        x, y = self.centre(*spec["cell"])
        count = round(spec["ring"] * self.unit * math.tau / 7)
        for i in range(count):
            way = i / count * math.tau
            dot = Canvas(2, 2)
            dot.px = [["6", "6"], ["6", "6"]]
            self.draw(dot, round(x + math.cos(way) * spec["ring"] * self.unit), round(y + math.sin(way) * spec["ring"] * self.unit))

    def line(self, spec: dict) -> None:
        """A line between two points, or a curve with one more in the middle that pulls it: `line = [x0, y0, (px, py,) x1, y1]`.
        `thick` is 2 px unless told otherwise; `step` leaves only one dot every so many pixels."""
        (x0, y0), *pull, (x1, y1) = zip(spec["line"][::2], spec["line"][1::2])
        px, py = pull[0] if pull else ((x0 + x1) / 2, (y0 + y1) / 2)
        thick, step = spec.get("thick", 2), spec.get("step", 1)
        dot = Canvas(thick, thick)
        dot.px = [[spec["colour"]] * thick for _ in range(thick)]
        count = max(1, round((math.hypot(px - x0, py - y0) + math.hypot(x1 - px, y1 - py)) / step))
        for i in range(count + 1):
            t = i / count
            x, y = ((1 - t) ** 2 * a + 2 * t * (1 - t) * p + t ** 2 * b for a, p, b in ((x0, px, x1), (y0, py, y1)))
            self.draw(dot, round(x) - thick // 2, round(y) - thick // 2)

    def interface(self) -> None:
        entries = [self.anchored(u) for u in self.spec.get("ui", [])]
        for u in entries:  # the range belongs to the field: under every panel
            if "ring" in u:
                self.ring(u)
        for u in entries:
            if "ring" in u:
                continue
            if "line" in u:
                self.line(u)
            elif "touch" in u:
                self.touch(u)
            elif "plane" in u:
                self.plane(u)
            elif "shot" in u:
                self.shot(u)
            elif "panel" in u:
                self.panel(u)
            elif "text" in u:
                name = u.get("font", "saga")
                lines = font.wrapped(u["text"], u["width"], name) if "width" in u else [u["text"]]
                for k, line in enumerate(lines):
                    c = font.text(line, u.get("colour", "6"), u.get("outline", "K") or None, name=name)
                    x, y = u["at"]
                    big = u.get("scale", 1)  # whole multiples, for titles only
                    x -= {"left": 0, "centre": c.w * big // 2, "right": c.w * big}[u.get("align", "left")]
                    img = c.to_image()
                    self.paste(img.resize((c.w * big, c.h * big), Image.NEAREST), x, y - font.ABOVE * big + k * LINES.get(name, 10) * big)
            elif "bar" in u:
                x, y, w, h = u["rect"]
                c = Canvas(w, h)
                full = round((w - 2) * u["bar"])
                for j in range(h):
                    for i in range(w):
                        edge = i in (0, w - 1) or j in (0, h - 1)
                        c.set(i, j, "K" if edge else (u.get("colour", "r") if i <= full else "k"))
                self.draw(c, x, y)
            else:
                self.put(u)


def render(path: Path, step: int = 0) -> Image.Image:
    from .world import Framed, World
    spec = read(path)
    s = (World if "unit" in spec else Framed if "world" in spec else Scene)(spec, step)
    s.play()
    s.interface()
    if turn := s.spec.get("turn"):  # a page being turned: past x `at` there is already the next scene
        s.img.paste(render(path.parent / f"{turn['to']}.toml", step).crop((turn["at"], 0, *s.img.size)), (turn["at"], 0))
        s.panel({"panel": "page_fold", "rect": turn["fold"]})
    return s.img
