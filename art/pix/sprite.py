"""Sprite sources: TOML files describing parts as text grids and frames as compositions of parts."""
import importlib
import tomllib
from dataclasses import dataclass, field
from pathlib import Path

from . import SPRITES
from .canvas import Canvas
from .palette import CLEAR, SHADOW

KNOWN = {"size", "pivot", "outline", "parts", "base", "over", "animations", "generator", "params", "margins", "lint",
         "size_class", "body", "squares"}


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
    squares: list[int] = field(default_factory=list)  # sides of the PNG files, for icons outside the game
    extent: dict[str, tuple[int, int]] = field(default_factory=dict)  # animation -> size of the body

    def frame(self, animation: str | None = None, index: int = 0) -> Canvas:
        if animation is None:
            return self.frames[index]
        a = self.animations[animation]
        return self.frames[a["from"] + index % a["count"]]


def _part(spec: dict, parts: dict) -> Canvas:
    """Build a part without outline. `like` derives it from another part, e.g. with other colours."""
    if "like" in spec:
        return _part({**parts[spec["like"]], **{k: v for k, v in spec.items() if k != "like"}}, parts)
    if "sprite" in spec:  # a frame of another sprite, for what an enemy carries; its shadow stays behind
        c = load(find(spec["sprite"])).frame(spec.get("animation"), spec.get("frame", 0)).swapped({SHADOW: CLEAR}).trimmed()
    else:
        c = Canvas.from_text(spec["grid"], spec.get("mirror", ""))
    if spec.get("flip"):
        c = c.flipped()
    if "swap" in spec:
        c = c.swapped(spec["swap"])
    return c


def _extent(layers, built, body) -> tuple[int, int]:
    """Size covered by the parts listed in `body`, shadows excluded."""
    points = [(x - built[n][1] + i, y - built[n][1] + j) for n, x, y, *_ in layers if not body or n in body
              for j, row in enumerate(built[n][0].px) for i, key in enumerate(row) if key not in ".~"]
    xs, ys = [p[0] for p in points], [p[1] for p in points]
    return (max(xs) - min(xs) + 1, max(ys) - min(ys) + 1) if points else (0, 0)


def _compose(size, layers, built) -> Canvas:
    c = Canvas(*size)
    for name, x, y, *flags in layers:
        if name not in built:
            raise ValueError(f"unknown part {name!r}")
        part, grown = built[name]
        if "flip" in flags:
            part = part.flipped()
        c.blit(part, x - grown, y - grown)
    return c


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
        base = _read(path.parent / f"{parent}.toml")
        for key, value in raw.items():
            base[key] = {**base[key], **value} if isinstance(value, dict) and key in base else value
        return base
    return raw


def _load(path: Path) -> Sprite:
    raw = _read(path)
    if unknown := set(raw) - KNOWN:
        raise ValueError(f"unknown fields {sorted(unknown)}")
    common = dict(id=path.stem, category=path.parent.name, margins=raw.get("margins"), lint=raw.get("lint", {}),
                  squares=raw.get("squares", []))
    if "generator" in raw:
        module, func = raw["generator"].rsplit(".", 1)
        frames, animations = getattr(importlib.import_module(f"pix.gen.{module}"), func)(**raw.get("params", {}))
        size = (frames[0].w, frames[0].h)
        return Sprite(size=size, pivot=tuple(raw["pivot"]), frames=frames, animations=animations, **common)

    size = tuple(raw["size"])
    outline = raw.get("outline", "K")
    parts = raw["parts"]
    built, drawn = {}, {}
    for name, spec in parts.items():
        try:
            c = _part(spec, parts)
        except ValueError as e:
            raise ValueError(f"part {name!r}: {e}") from e
        drawn[name] = c
        edge = {**parts.get(spec.get("like"), {}), **spec}.get("outline", outline)
        built[name] = (c.outlined(edge), 1) if edge else (c, 0)
    frames, animations, extent, used = [], {}, {}, set()
    for name, anim in raw["animations"].items():
        animations[name] = {"from": len(frames), "count": len(anim["frames"]),
                            "fps": anim.get("fps", 6), "loop": anim.get("loop", True)}
        for layers in anim["frames"]:
            base, over = (anim.get(k, raw.get(k, [])) for k in ("base", "over"))
            stack = [*base, *layers, *over]
            frames.append(_compose(size, stack, built))
            used |= {layer[0] for layer in stack}
        extent[name] = _extent(stack, built, raw.get("body"))
    return Sprite(size=size, pivot=tuple(raw["pivot"]), frames=frames, animations=animations, extent=extent,
                  parts={n: c for n, c in drawn.items() if n in used}, size_class=raw.get("size_class", ""), **common)


def find(sprite_id: str) -> Path:
    """Accept "lookout" or "towers/lookout"."""
    hits = [p for p in all_paths() if sprite_id in (p.stem, f"{p.parent.name}/{p.stem}")]
    if len(hits) != 1:
        raise ValueError(f"{sprite_id}: {'not found' if not hits else 'ambiguous, use category/id'}")
    return hits[0]


def select(names: list[str]) -> list[Path]:
    """Sprites by id, "category/id" or whole category. No names means everything."""
    if not names:
        return all_paths()
    out = []
    for name in names:
        group = [p for p in all_paths() if p.parent.name == name]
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
