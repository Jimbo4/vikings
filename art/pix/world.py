"""A scene set in one of the worlds of the levels: `world = "spring"` and `unit = 32` in the scene file."""
from .gen.terrain import _hash
from .scene import BLOCKS, Scene

KINDS = 3  # kinds of bank in each world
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
        out = super().mountains()
        for block in out:
            w, h = (int(n) for n in block["sprite"].rsplit("_", 1)[1].split("x"))
            left, top = (round(at - (n - 1) / 2) for at, n in zip(block["cell"], (w, h)))
            free = [all(self.wild(c, top - k) for c in range(left, left + w)) for k in (1, 2)]
            block |= {"size": (w, h), "animation": "tall" if free[0] else "low", "smokes": all(free)}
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
