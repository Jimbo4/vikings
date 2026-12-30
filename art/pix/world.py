"""Scenes set in one of the worlds of the levels: `world = "spring"` in the scene file, and `unit = 32` for the field alone."""
from PIL import Image

from .gen.shapes import _hash
from .scene import CELL, Scene

# Sizes in cells of what stands on the cliffs, largest first.
BLOCKS = [(3, 2), (2, 2), (2, 1), (1, 2), (1, 1)]
KINDS = 3  # kinds of bank in each world
TILE = 32
DROP = 6  # the land is drawn lower than its cells: the front hangs over the water and the cell stays free


class World(Scene):
    def mine(self, name: str):
        return self.named(f"{self.spec['world']}/{name}")

    def block(self, w: int, h: int) -> str:
        return f"{self.spec['world']}/block_{w}x{h}"

    def state(self, piece: int) -> str:
        """Of a slab: `states = { 1 = "crack" }`, by place in the list of rafts."""
        return self.spec.get("states", {}).get(str(piece), "")

    def wild(self, c: int, r: int) -> bool:
        """Nobody can ever build here: a cliff, or outside the map. On water a raft may come."""
        return self.cell(c, r) == "C"

    def mountains(self) -> list[dict]:
        """Nothing rises over a cell where one can build: there the block is a low one, without smoke."""
        out = self.covered()
        for block in out:
            w, h = (int(n) for n in block["sprite"].rsplit("_", 1)[1].split("x"))
            left, top = (round(at - (n - 1) / 2) for at, n in zip(block["cell"], (w, h)))
            free = [all(self.wild(c, top - k) for c in range(left, left + w)) for k in (1, 2)]
            block |= {"size": (w, h), "animation": "tall" if free[0] else "low", "smokes": all(free)}
        return out

    def covered(self) -> list[dict]:
        """Few large mountains instead of one per cell.

        From the bottom row up and from the middle columns outwards, each free cliff cell takes the largest
        block that fits, growing upwards and away from the middle. A block may leave the map by one column
        only, so that its peak stays on the screen. The shape depends on the row and column where the block starts. The result does not depend on the screen size.
        """
        bottom, middle = self.first + len(self.rows) - 1, (len(self.rows[0]) - 1) / 2
        side, taken, out = 3, set(), []  # cells drawn beyond each side of the map
        columns = sorted(range(-side, len(self.rows[0]) + side), key=lambda c: (abs(c - middle), c))
        for r in range(bottom, self.first - 3, -1):
            for c in columns:
                for w, h in self.blocks(c, r):
                    away = -1 if c < middle else 1
                    fits = None
                    for step in (away, -away):
                        cells = {(c + step * i, r - k) for i in range(w) for k in range(h)}
                        inside = sum(0 <= cell[0] < len(self.rows[0]) for cell in cells) // h
                        if inside in (0, w, w - 1) and not cells & taken and all(self.cell(*cell) == "C" for cell in cells):
                            fits = cells
                            break
                    if fits:
                        taken |= fits
                        x = sum(cell[0] for cell in fits) / len(fits)
                        out.append({"sprite": self.block(w, h), "cell": [x, r - (h - 1) / 2], "z": (h - 1) * self.unit // 2,
                                    "frame": (x > middle) + 2 * ((r + 3 * c + 2 * (x > middle)) % 60) - self.step})
                        break
        return out

    def smoke(self) -> None:
        """A puff over every crater, each at its own moment."""
        for k, block in enumerate(self.mountains()):
            s = self.mine(block["sprite"].rsplit("/", 1)[1])
            tall = s.animations["tall"]
            at = s.mounts and s.mounts[tall["from"] + (block["frame"] + self.step) % tall["count"]]
            if block["smokes"] and at:
                x, y = (c - p for c, p in zip(self.centre(*block["cell"]), s.pivot))
                for age in (0, 2, 4):
                    self.put({"sprite": "volcano/smoke", "at": [x + at[0] + age, y + at[1] - 6 - 4 * age], "frame": (age + k) % 5 - self.step})

    def objects(self) -> None:
        super().objects()
        self.smoke()

    def blocks(self, c: int, r: int) -> list:
        """The largest does not always come first, or a wall of cliffs becomes a pattern."""
        first = int(_hash(c, r, 31) * 3)
        return [*BLOCKS[first:first + 1], *BLOCKS]

    def kind(self, c: int, r: int) -> int:
        """Kind of bank at a corner between four cells: stretches of a few cells, always the same for a map.

        Where there is a cliff it is always the first kind: sand and reeds belong to the sea.
        """
        around = [self.cell(c + dc, r + dr) for dr in (0, 1) for dc in (0, 1)]
        if "C" in around:
            return 1
        return 1 + ((c + 1) // 4 + (r + 1 + 2 * ((c + 1) // 4)) // 3 + self.spec.get("phase", 0)) % KINDS

    def terrain(self) -> None:
        sea = self.mine("sea").frame("idle", self.step)
        for y in range(self.oy % sea.h - sea.h, self.img.height, sea.h):
            for x in range(self.ox % sea.w - sea.w, self.img.width, sea.w):
                self.draw(sea, x, y)
        gone = {i for i in self.rafts.values() if self.state(i) == "trace"}
        solid = lambda c, r: self.cell(c, r) not in ".ABP" or self.rafts.get((c, r), -1) not in gone | {-1}
        self.tiles(lambda c, r: "deep", "mask", lambda c, r: self.cell(c, r) == "P")
        self.tiles(lambda c, r: "coast", f"step_{self.step % 4}", solid)
        self.tiles(lambda c, r: "cliff", "mask", lambda c, r: self.cell(c, r) in "CR")
        ground = lambda c, r: self.cell(c, r) == "R"
        self.tiles(lambda c, r: f"bank_{self.kind(c, r)}", "mask", ground)
        self.seams(ground)
        self.adrift(solid)
        for (c, r), piece in self.rafts.items():
            around = ((c, r - 1), (c + 1, r), (c, r + 1), (c - 1, r))
            mask = sum(1 << i for i, n in enumerate(around) if self.rafts.get(n) == piece)
            s = self.mine(self.spec.get("float", "raft"))
            self.draw(s.frame(self.state(piece) or next(iter(s.animations)), mask), self.ox + c * self.unit, self.oy + r * self.unit)

    def corners(self):
        for r in range(self.first - 1, self.first + len(self.rows) + 1):
            for c in range(-1, self.img.width // self.unit + 1):
                yield c, r

    def tiles(self, name, animation: str, belongs) -> None:
        """The dual grid, in two variants that alternate."""
        for c, r in self.corners():
            mask = sum(1 << i for i, (dc, dr) in enumerate(((0, 0), (1, 0), (0, 1), (1, 1))) if belongs(c + dc, r + dr))
            if mask:
                x, y = self.centre(c, r)
                self.draw(self.mine(name(c, r)).frame(animation, mask + 16 * ((c * 3 + r) % 2)), x, y + (name(c, r) != "deep") * DROP)

    def seams(self, ground) -> None:
        """A boulder where the coast passes from one kind of bank to another."""
        for c, r in self.corners():
            for dc, dr, a, b in ((1, 0, (c + 1, r), (c + 1, r + 1)), (0, 1, (c, r + 1), (c + 1, r + 1))):
                if ground(*a) != ground(*b) and self.kind(c, r) != self.kind(c + dc, r + dr) and "C" not in (self.cell(*a), self.cell(*b)):
                    x, y = self.ox + (c + 1) * self.unit, self.oy + (r + 1) * self.unit + DROP
                    s = self.mine("boulder")
                    at = (x + dc * self.unit // 2, y + dr * self.unit // 2)
                    self.draw(s.frame("variant", (c * 5 + r * 3) % 3), at[0] - s.pivot[0], at[1] - s.pivot[1])

    def adrift(self, solid) -> None:
        """Petals, snow or bubbles on some cells of water next to the land."""
        s = self.mine("drift")
        for c, r in self.corners():
            near = any(solid(c + dc, r + dr) for dc, dr in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            if near and not solid(c, r) and _hash(c, r, 21) < .4:
                x, y = self.centre(c, r)
                self.draw(s.frame(f"idle_{1 + (c + r) % 4}", self.step), x - s.pivot[0], y - s.pivot[1])


class Framed(Scene):
    """A screen of the game: the field of a world at 3/4, then the shore, the crew and the interface at their own size.

    The game draws the field at whole pixels of the phone; here it is made smaller, so it looks softer than it is.
    What has a `cell` belongs to the field, but for the runes of a tower; what has an `at` belongs to the interface.
    """
    def terrain(self) -> None:
        w, h = self.img.size
        far, near = {}, {}
        for key in ("ground", "object", "effect"):
            for o in self.spec.get(key, []):
                inside = "cell" in o and not o.get("sprite", "").startswith("runes_small/")
                (far if inside else near).setdefault(key, []).append(o)
        rows = [row for row in self.rows if set(row) != {"V"}]
        spec = {key: value for key, value in self.spec.items() if key not in ("ground", "object", "effect")}
        field = World({**spec, **far, "map": " ".join(rows), "unit": TILE, "size": [w * TILE // CELL, h * TILE // CELL],
                       "origin": [self.ox * TILE // CELL, self.oy * TILE // CELL]}, self.step)
        field.play()
        self.img.paste(field.img.resize((w, h), Image.BOX))
        self.spec = {**spec, **near}
        self.put({"sprite": f"{spec['world']}/shore", "at": [w // 2, self.oy + len(rows) * CELL]})
