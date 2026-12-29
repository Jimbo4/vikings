"""Enlarged images meant to be looked at, never shipped."""
from PIL import Image, ImageDraw, ImageOps

from . import palette
from .sprite import Sprite


def enlarge(img: Image.Image, scale: int) -> Image.Image:
    return img.resize((img.width * scale, img.height * scale), Image.NEAREST)


def sheet(sprites: list[Sprite], scale: int = 8, bg: str = "c", grey: bool = False, width: int = 1600) -> Image.Image:
    """Every frame of every sprite on a flat background, wrapped to `width`."""
    cells = [(f"{s.id} {i}", f.to_image()) for s in sprites for i, f in enumerate(s.frames)]
    gap, x, y, line, placed = 6, 6, 14, 0, []
    for label, img in cells:
        w, h = img.width * scale, img.height * scale
        if x + w > width and x > gap:
            x, y, line = gap, y + line + 18, 0
        placed.append((x, y, label, img))
        x, line = x + w + gap, max(line, h)
    out = Image.new("RGBA", (max(p[0] + p[3].width * scale for p in placed) + gap, y + line + gap), palette.rgba(bg))
    draw = ImageDraw.Draw(out)
    for px, py, label, img in placed:
        out.alpha_composite(enlarge(img, scale), (px, py))
        draw.text((px, py - 12), label, fill=(255, 255, 255, 255))
    return ImageOps.grayscale(out.convert("RGB")) if grey else out


def symbols(sprites: list[Sprite], scale: int = 6) -> Image.Image:
    """Every symbol upright, mirrored and rotated, to spot look-alikes of banned signs (D-006)."""
    turns = [("upright", None), ("mirrored", Image.FLIP_LEFT_RIGHT), ("rot 90", Image.ROTATE_270),
             ("rot 180", Image.ROTATE_180), ("rot 270", Image.ROTATE_90)]
    box, label = (max(max(s.size) for s in sprites) + 3) * scale, 130
    out = Image.new("RGBA", (label + box * len(turns), 20 + box * len(sprites)), palette.rgba("2"))
    draw = ImageDraw.Draw(out)
    for col, (name, _) in enumerate(turns):
        draw.text((label + col * box + 8, 4), name, fill="white")
    for row, s in enumerate(sprites):
        draw.text((6, 20 + row * box + box // 2 - 6), f"{s.category}/{s.id}", fill="white")
        for col, (_, turn) in enumerate(turns):
            img = enlarge(s.frames[0].to_image(), scale)
            img = img if turn is None else img.transpose(turn)
            out.alpha_composite(img, (label + col * box + (box - img.width) // 2, 20 + row * box + (box - img.height) // 2))
    return out


def swatches() -> Image.Image:
    groups = palette.groups()
    size, label = 44, 70
    out = Image.new("RGB", (label + size * max(map(len, groups.values())), size * len(groups)), palette.rgba("K")[:3])
    draw = ImageDraw.Draw(out)
    for row, (name, keys) in enumerate(groups.items()):
        draw.text((6, row * size + 16), name, fill=(255, 255, 255))
        for col, key in enumerate(keys):
            x, y = label + col * size, row * size
            draw.rectangle((x, y, x + size - 2, y + size - 2), fill=palette.rgba(key)[:3])
            draw.text((x + 4, y + 2), key, fill=(255, 255, 255) if sum(palette.rgba(key)[:3]) < 380 else (0, 0, 0))
    return out


def side_by_side(before: Image.Image, after: Image.Image, scale: int, gap: int = 12) -> Image.Image:
    """Two versions of a scene at the same scale, before on the left."""
    out = Image.new("RGBA", (before.width + after.width + gap, max(before.height, after.height)), palette.rgba("6"))
    out.paste(before, (0, 0))
    out.paste(after, (before.width + gap, 0))
    return enlarge(out, scale)
