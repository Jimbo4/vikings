"""Write strips and metadata in the format agreed in docs/m1.md."""
import json
from pathlib import Path

from PIL import Image

from .sprite import Sprite


def strip(s: Sprite) -> Image.Image:
    img = Image.new("RGBA", (s.size[0] * len(s.frames), s.size[1]))
    for i, f in enumerate(s.frames):
        img.paste(f.to_image(), (i * s.size[0], 0))
    return img


def write(s: Sprite, root: Path) -> Path:
    folder = root / s.category
    folder.mkdir(parents=True, exist_ok=True)
    png = folder / f"{s.id}.png"
    strip(s).save(png, optimize=True)
    meta = {"frame": list(s.size), "pivot": list(s.pivot), "animations": s.animations}
    if s.margins:
        meta["margins"] = s.margins
    (folder / f"{s.id}.json").write_text(json.dumps(meta, indent=2) + "\n")
    return png
