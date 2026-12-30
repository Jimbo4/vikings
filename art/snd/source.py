"""Reads the descriptions in art/sounds/*.toml."""
import tomllib

from . import SOURCES
from .synth import KEYS, WAVES

FIELDS = {"about", "kind", "layer", "variants", "jitter", "level", "echo", "like", "gap", "voices", "longest", "sharpest"}


def load(names: list[str] = ()) -> list[dict]:
    """Sounds by id or by group (file name). In the order of the names; no names means everything."""
    kinds = tomllib.loads((SOURCES / "_kinds.toml").read_text())
    out = []
    for path in sorted(SOURCES.glob("[!_]*.toml")):
        group = tomllib.loads(path.read_text())
        for key, own in group.items():
            spec = {**group[own["like"]], **own} if "like" in own else own
            spec = {"id": key, "group": path.stem, **kinds[spec["kind"]], **spec}
            _validate(spec, own)
            if not names or key in names or path.stem in names:
                out.append(spec)
    known = {s["id"] for s in out} | {s["group"] for s in out}
    if missing := set(names) - known:
        raise ValueError(f"unknown sounds: {', '.join(sorted(missing))}")
    order = {name: i for i, name in enumerate(names)}
    return sorted(out, key=lambda s: order.get(s["id"], order.get(s["group"], 0)))


def _validate(spec: dict, own: dict) -> None:
    if extra := set(own) - FIELDS:
        raise ValueError(f"{spec['id']}: unknown fields {sorted(extra)}")
    for layer in spec["layer"]:
        if extra := set(layer) - KEYS:
            raise ValueError(f"{spec['id']}: unknown layer fields {sorted(extra)}")
        if layer.get("wave") not in WAVES or "decay" not in layer:
            raise ValueError(f"{spec['id']}: every layer needs a wave ({', '.join(WAVES)}) and a decay")


def files(spec: dict) -> list[str]:
    """`<id>.wav`, or `<id>_1.wav`, `<id>_2.wav`... when there are variants."""
    count = spec.get("variants", 1)
    return [f"{spec['id']}.wav"] if count == 1 else [f"{spec['id']}_{i + 1}.wav" for i in range(count)]
