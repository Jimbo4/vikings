"""Palette loading. Canvases store palette keys, never raw colours."""
import tomllib
from functools import cache

from . import ART

CLEAR = "."
SHADOW = "~"
INK = "K"


@cache
def load() -> dict[str, tuple[str, tuple[int, int, int, int]]]:
    """Return {key: (name, rgba)}."""
    raw = tomllib.loads((ART / "palette.toml").read_text())
    out = {}
    for group in raw.values():
        for key, (name, code) in group.items():
            if len(key) != 1 or key in out or key == CLEAR:
                raise ValueError(f"palette: bad or duplicate key {key!r}")
            code = code.lstrip("#")
            rgba = tuple(int(code[i:i + 2], 16) for i in range(0, len(code), 2))
            out[key] = (name, rgba if len(rgba) == 4 else (*rgba, 255))
    return out


def rgba(key: str) -> tuple[int, int, int, int]:
    return (0, 0, 0, 0) if key == CLEAR else load()[key][1]


def groups() -> dict[str, list[str]]:
    raw = tomllib.loads((ART / "palette.toml").read_text())
    return {name: list(group) for name, group in raw.items()}


@cache
def runes() -> dict[str, dict[str, str]]:
    """The colour of each rune and of its sign, as palette keys: see runes.toml."""
    return tomllib.loads((ART / "runes.toml").read_text())


def code(key: str) -> str:
    return "#" + "".join(f"{v:02x}" for v in rgba(key)[:3])
