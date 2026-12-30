"""Sprite sources: TOML files describing parts as text grids and frames as compositions of parts."""
import importlib
import tomllib
from dataclasses import dataclass, field
from pathlib import Path

from . import SPRITES
from .canvas import Canvas
from .palette import CLEAR, SHADOW
from .shapes import draw

NEXT = "next"
MOUNT = "mount"  # a layer that draws nothing: `["mount", x, y]` is where the pivot of what comes on board goes
KNOWN = {"size", "pivot", "outline", "parts", "base", "over", "animations", "generator", "params", "margins", "lint",
         "size_class", "body", "squares", "carries", "waterline"}


@dataclass
class Sprite:
    id: str
    category: str
    size: tuple[int, int]
    pivot: tuple[int, int]
    frames: list[Canvas]
    animations: dict[str, dict]
    margins: list[int] | None = None
    lint: dict = field(default_factory=dict)
    parts: dict[str, Canvas] = field(default_factory=dict)  # as drawn, before the outline
    size_class: str = ""
    waiting: bool = False  # in sprites/next: it takes the place of the sprite with the same name when it is approved
    squares: list[int] = field(default_factory=list)  # sides of the PNG files, for icons outside the game
    extent: dict[str, tuple[int, int]] = field(default_factory=dict)  # animation -> size of the body
    mounts: list[tuple[int, int] | None] | None = None  # for each frame, where the pivot of the tower on board goes, or smoke comes out
    derived: list["Sprite"] = field(default_factory=list)  # exported together with this one
    only_halves: bool = False  # the whole one stays here, for the scenes

    @property
    def exports(self) -> list["Sprite"]:
        """What reaches the game. A Guardian goes only in halves: its tower depends on the hand of the player."""
        return self.derived if self.only_halves else [self, *self.derived]

    def frame(self, animation: str | None = None, index: int = 0) -> Canvas:
        if animation is None:
            return self.frames[index]
        a = self.animations[animation]
        return self.frames[a["from"] + index % a["count"]]


def _borrowed(spec: dict) -> tuple["Sprite", Canvas]:
    """The sprite a part comes from, and the frame it takes without its shadow."""
    source = load(find(spec["sprite"]))
    return source, source.frame(spec.get("animation"), spec.get("frame", 0)).swapped({SHADOW: CLEAR})


def _part(spec: dict, parts: dict, size: tuple[int, int]) -> Canvas:
    """Build a part without outline. `like` derives it from another part, e.g. with other colours."""
    if "like" in spec:
        return _part({**parts[spec["like"]], **{k: v for k, v in spec.items() if k != "like"}}, parts, size)
    if "sprite" in spec:  # a frame of another sprite, for what an enemy carries; its shadow stays behind
        c = _borrowed(spec)[1].trimmed()
    elif "shapes" in spec:
        c = draw(size, spec["shapes"])
    else:
        c = Canvas.from_text(spec["grid"], spec.get("mirror", ""))
    if spec.get("flip"):
        c = c.flipped()
    if "swap" in spec:
        c = c.swapped(spec["swap"])
    return c


def _turned(part: Canvas, flags: list[str]) -> Canvas:
    part = part.flipped() if "flip" in flags else part
    return part.upended() if "upend" in flags else part


def _extent(layers, built, body) -> tuple[int, int]:
    """Size covered by the parts listed in `body`, shadows excluded."""
    points = [(x - built[n][1] + i, y - built[n][1] + j) for n, x, y, *flags in layers if n != MOUNT and (not body or n in body)
              for j, row in enumerate(_turned(built[n][0], flags).px) for i, key in enumerate(row) if key not in ".~"]
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    return (max(xs) - min(xs) + 1, max(ys) - min(ys) + 1) if points else (0, 0)


def _compose(size, layers, built, waterline: int = 0) -> Canvas:
    """A layer with the flag "wet" is cut at the waterline: what sinks."""
    c = Canvas(*size)
    for name, x, y, *flags in layers:
        if name == MOUNT:
            continue
        if name not in built:
            raise ValueError(f"unknown part {name!r}")
        part, grown = built[name]
        part = _turned(part, flags)
        c.blit(part.above(waterline - y + grown) if "wet" in flags else part, x - grown, y - grown)
    return c


def _without_cargo(s: Sprite, stacks: list, built: dict, parts: dict, cargo: list[str]) -> list[Sprite]:
    """What is behind and in front of the tower on board, so that the game can put any tower in between."""
    back, front, mounts = [], [], []
    for stack in stacks:
        at = next(i for i, layer in enumerate(stack) if layer[0] in cargo)
        name, x, y = stack[at]
        if name != MOUNT:
            tower, drawn = _borrowed(parts[name])
            left, top, *_ = drawn.bounds()
            x, y = x - left + tower.pivot[0], y - top + tower.pivot[1]
        mounts.append((x, y))
        back.append(_compose(s.size, stack[:at], built))
        front.append(_compose(s.size, stack[at + 1:], built))
    return [Sprite(f"{s.id}_{side}", s.category, s.size, s.pivot, frames, s.animations, mounts=mounts)
            for side, frames in (("back", back), ("front", front))]


def _on_board(s: Sprite) -> Sprite:
    """A tower as a Guardian carries it: first grade, at rest, without the shadow on the ground."""
    idle = s.animations["idle_1"]
    frames = [f.swapped({SHADOW: CLEAR}) for f in s.frames[idle["from"]:idle["from"] + idle["count"]]]
    return Sprite(s.id, "carried", s.size, s.pivot, frames, {"idle": {**idle, "from": 0}})


def load(path: Path) -> Sprite:
    """Load one source. Errors always name the file."""
    try:
        return _load(path)
    except (ValueError, KeyError, TypeError) as e:
        raise ValueError(f"{path.relative_to(SPRITES) if path.is_relative_to(SPRITES) else path}: {e}") from e


def _read(path: Path) -> dict:
    """Read a source. `extends = "../_people"` starts from another file: tables are merged, the rest is replaced."""
    raw = tomllib.loads(path.read_text())
    if parent := raw.pop("extends", None):
        source = path.parent / f"{parent}.toml"
        if not source.exists():  # a new sprite may build on a base of the game: the path is that of its final place
            source = SPRITES / path.parent.name / f"{parent}.toml"
        base = _read(source)
        for key, value in raw.items():
            base[key] = {**base[key], **value} if isinstance(value, dict) and key in base else value
        return base
    return raw


def _load(path: Path) -> Sprite:
    raw = _read(path)
    if unknown := set(raw) - KNOWN:
        raise ValueError(f"unknown fields {sorted(unknown)}")
    common = dict(id=path.stem, category=path.parent.name, margins=raw.get("margins"), lint=raw.get("lint", {}),
                  squares=raw.get("squares", []), waiting=NEXT in path.parts)
    if "generator" in raw:
        module, func = raw["generator"].rsplit(".", 1)
        frames, animations, *mounts = getattr(importlib.import_module(f"pix.gen.{module}"), func)(**raw.get("params", {}))
        size = (frames[0].w, frames[0].h)
        return Sprite(size=size, pivot=tuple(raw["pivot"]), frames=frames, animations=animations,
                      mounts=mounts[0] if mounts else None, **common)

    size = tuple(raw["size"])
    outline = raw.get("outline", "K")
    parts = raw["parts"]
    if common["waiting"]:  # what it borrows comes from the same series, when it is already there
        parts = {n: {**p, "sprite": f"{NEXT}/{p['sprite']}"} if "sprite" in p else p for n, p in parts.items()}
    built, drawn = {}, {}
    for name, spec in parts.items():
        try:
            c = _part(spec, parts, size)
        except ValueError as e:
            raise ValueError(f"part {name!r}: {e}") from e
        drawn[name] = c
        edge = {**parts.get(spec.get("like"), {}), **spec}.get("outline", outline)
        built[name] = (c.outlined(edge), 1) if edge else (c, 0)
    frames, animations, extent, used, stacks = [], {}, {}, set(), []
    for name, anim in raw["animations"].items():
        animations[name] = {"from": len(frames), "count": len(anim["frames"]),
                            "fps": anim.get("fps", 6), "loop": anim.get("loop", True)}
        for layers in anim["frames"]:
            base, over = (anim.get(k, raw.get(k, [])) for k in ("base", "over"))
            stack = [*base, *layers, *over]
            frames.append(_compose(size, stack, built, raw.get("waterline", 0)))
            stacks.append(stack)
            used |= {layer[0] for layer in stack}
        extent[name] = _extent(stack, built, raw.get("body"))
    s = Sprite(size=size, pivot=tuple(raw["pivot"]), frames=frames, animations=animations, extent=extent,
               parts={n: c for n, c in drawn.items() if n in used}, size_class=raw.get("size_class", ""), **common)
    if "carries" in raw or MOUNT in used:
        s.derived = _without_cargo(s, stacks, built, parts, raw.get("carries", [MOUNT]))
        s.only_halves = "carries" in raw
    elif s.category == "towers":
        s.derived = [_on_board(s)]
    return s


def find(sprite_id: str) -> Path:
    """Accept "catapult" or "towers/catapult"; "next/catapult" prefers the new one in sprites/next, if any."""
    name = sprite_id.removeprefix(f"{NEXT}/")
    hits = [p for p in all_paths() if name in (p.stem, f"{p.parent.name}/{p.stem}")]
    wanted = [p for p in hits if (NEXT in p.parts) == (name != sprite_id)]
    hits = wanted or hits
    if len(hits) != 1:
        raise ValueError(f"{sprite_id}: {'not found' if not hits else 'ambiguous, use category/id'}")
    return hits[0]


def select(names: list[str]) -> list[Path]:
    """Sprites by id, "category/id" or whole category; "next" or "next/category" for the new ones. No names means everything."""
    if not names:
        return all_paths()
    out = []
    for name in names:
        folder = SPRITES / name
        group = [p for p in all_paths() if p.is_relative_to(folder)]
        out += group or [find(name)]
    return list(dict.fromkeys(out))


def settings() -> dict:
    """export.toml: what is held back from the game."""
    return tomllib.loads((SPRITES.parent / "export.toml").read_text())


def held() -> list[str]:
    """Ids and categories that must not reach the game yet."""
    return settings()["hold"]


def all_paths() -> list[Path]:
    """Every sprite source. Files starting with "_" are shared bases, not sprites."""
    return sorted(p for p in SPRITES.rglob("*.toml") if not p.name.startswith("_"))
