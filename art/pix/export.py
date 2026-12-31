"""Write strips and metadata in the format agreed in docs/m1.md."""
import json
from pathlib import Path

from PIL import Image

from . import font, palette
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
    if s.mounts:
        meta["mounts"] = s.mounts
    (folder / f"{s.id}.json").write_text(json.dumps(meta, indent=2) + "\n")
    return png


def squares(s: Sprite, root: Path) -> list[Path]:
    """Icons for the stores and the browser: `<id>_<side>.png`, opaque, without metadata."""
    out, image = [], s.frames[0].to_image()
    if image.width != image.height or image.getextrema()[3][0] < 255:
        raise ValueError(f"{s.id}: an icon must be square and without transparency")
    for side in s.squares:
        times = side // image.width if side % image.width == 0 else 2 * side // image.width  # whole pixels, then halved
        if times * image.width not in (side, 2 * side):
            raise ValueError(f"{s.id}: {side} is not a multiple of half of {image.width}")
        big = image.convert("RGB").resize((image.width * times,) * 2, Image.NEAREST)
        path = root / s.category / f"{s.id}_{side}.png"
        path.parent.mkdir(parents=True, exist_ok=True)
        (big if big.width == side else big.resize((side, side), Image.BOX)).save(path, optimize=True)
        out.append(path)
    return out


def runes(root: Path) -> list[Path]:
    """The colours of the runes, for tints and auras."""
    path = root / "runes.json"
    runes = palette.runes()
    colours = {rune: spec["colour"] for rune, spec in runes.items()}
    colours |= {f"{rune}_aura": spec["aura"] for rune, spec in runes.items() if "aura" in spec}
    path.write_text(json.dumps({name: palette.code(key) for name, key in colours.items()}, indent=2) + "\n")
    return [path]


def fonts(root: Path) -> list[Path]:
    """BMFont files. `<name>` is plain and takes any colour; `<name>_outline` has the ink outline baked in."""
    folder, out = root / "fonts", []
    folder.mkdir(parents=True, exist_ok=True)
    for name in font.NAMES:
        for suffix, edge in (("", 0), ("_outline", 1)):
            out += _font(folder / f"{name}{suffix}", name, edge)
    return out


def _font(path: Path, name: str, edge: int, width: int = 128) -> list[Path]:
    x = y = 0
    drawn, rows = [], []
    for ch in sorted(font.glyphs(name)):
        img = font.text(ch, outline="K" if edge else None, name=name).to_image()
        if x + img.width > width:
            x, y = 0, y + img.height + 1
        drawn.append((img, x, y))
        advance = img.width - 2 * edge + 1
        rows.append(f"char id={ord(ch)} x={x} y={y} width={img.width} height={img.height} "
                    f"xoffset={-edge} yoffset={-edge} xadvance={advance} page=0 chnl=15")
        x += img.width + 1
    page = Image.new("RGBA", (width, y + drawn[-1][0].height))
    for img, left, top in drawn:
        page.paste(img, (left, top))
    page.save(path.with_suffix(".png"), optimize=True)
    head = [f'info face="{name}" size={font.height(name)} bold=0 italic=0 unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=0,0',
            f"common lineHeight={font.height(name)} base={font.ABOVE + font.CAPS[name]} scaleW={page.width} scaleH={page.height} pages=1 packed=0",
            f'page id=0 file="{path.name}.png"', f"chars count={len(rows)}"]
    path.with_suffix(".fnt").write_text("\n".join(head + rows) + "\n")
    return [path.with_suffix(".png"), path.with_suffix(".fnt")]
