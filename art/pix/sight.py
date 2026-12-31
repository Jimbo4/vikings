"""Pictures as colour-blind players see them (U-04): nothing may be told by colour alone."""
from PIL import Image, ImageDraw

from . import palette

# Machado, Oliveira and Fernandes 2009, full severity, on linear RGB.
KINDS = {
    "protanopia": ((0.152286, 1.052583, -0.204868), (0.114503, 0.786281, 0.099216), (-0.003882, -0.048116, 1.051998)),
    "deuteranopia": ((0.367322, 0.860646, -0.227968), (0.280085, 0.672501, 0.047413), (-0.011820, 0.042940, 0.968881)),
    "tritanopia": ((1.255528, -0.076749, -0.178779), (-0.078411, 0.930809, 0.147602), (0.004733, 0.691367, 0.303900)),
}


def _linear(value: int) -> float:
    v = value / 255
    return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4


def _encoded(value: float) -> int:
    v = min(max(value, 0.0), 1.0)
    return round(255 * (v * 12.92 if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055))


def seen(colour: tuple[int, int, int], kind: str) -> tuple[int, int, int]:
    light = [_linear(v) for v in colour]
    return tuple(_encoded(sum(k * v for k, v in zip(row, light))) for row in KINDS[kind])


def simulate(img: Image.Image, kind: str) -> Image.Image:
    """Pixel art has few colours: each one is worked out once."""
    img = img.convert("RGB")
    known = {colour: seen(colour, kind) for _, colour in img.getcolors(img.width * img.height)}
    out = Image.new("RGB", img.size)
    out.putdata([known[colour] for colour in img.getdata()])
    return out


def sheet(images: list[Image.Image], scale: int = 1) -> Image.Image:
    """One row for each picture: as it is, then the three kinds."""
    gap, top = 6, 16
    wide = max(i.width for i in images) * scale + gap
    out = Image.new("RGB", (wide * (len(KINDS) + 1), top + sum(i.height * scale + gap for i in images)), palette.rgba("K")[:3])
    draw = ImageDraw.Draw(out)
    for col, name in enumerate(["normal", *KINDS]):
        draw.text((col * wide + 4, 2), name, fill="white")
    y = top
    for img in images:
        for col, one in enumerate([img.convert("RGB"), *(simulate(img, kind) for kind in KINDS)]):
            out.paste(one.resize((img.width * scale, img.height * scale), Image.NEAREST), (col * wide, y))
        y += img.height * scale + gap
    return out
