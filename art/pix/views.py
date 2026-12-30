"""The same battle from two points of view, side by side, to choose the camera of the game."""
from PIL import Image

from . import SCENES, font, palette, preview, scene, sprite

VIEWS = [("A: tre quarti", "view45"), ("B: dall'alto", "view_top")]
# Title, the names used by the shared scene (`[instead]` turns them into each view) and the ground under it.
SUBJECTS = [("Lanciere", "spearman_45", "C"), ("Arciere", "archer_45", "C"), ("Catapulta", "catapult_45", "C"),
            ("Barca", "skiff_down", "c"), ("Corvo", "raven_45", "c"), ("Vichingo", "viking_09", "q")]
GAP, TITLE, ZOOM = 12, 22, 2


def _write(out: Image.Image, text: str, x: int, y: int, scale: int = 1) -> None:
    """Centred on x."""
    img = preview.enlarge(font.text(text, outline=None, name="skald").to_image(), scale)
    out.alpha_composite(img, (x - img.width // 2, y))


def _subject(name: str, instead: dict) -> Image.Image:
    s = sprite.load(sprite.find(instead.get(name, name)))
    return preview.enlarge(s.frame("idle").trimmed().to_image(), ZOOM)


def compare(scale: int) -> Image.Image:
    screens = [scene.render(SCENES / f"{name}.toml") for _, name in VIEWS]
    swaps = [scene.read(SCENES / f"{name}.toml").get("instead", {}) for _, name in VIEWS]
    rows = [[_subject(name, instead) for _, name, _ in SUBJECTS] for instead in swaps]
    w = sum(i.width for i in screens) + GAP * 3
    cell = (w - GAP * 2) // len(SUBJECTS)
    heights = [max(i.height for i in row) + 12 for row in rows]
    top = TITLE + screens[0].height + GAP
    out = Image.new("RGBA", (w, top + 16 + sum(h + 4 for h in heights) + GAP), palette.rgba("K"))
    x = GAP
    for (title, _), img in zip(VIEWS, screens):
        _write(out, title, x + img.width // 2, -1, 2)
        out.paste(img, (x, TITLE))
        x += img.width + GAP
    for i, (title, _, ground) in enumerate(SUBJECTS):
        left, y = GAP + i * cell, top + 16
        _write(out, title, left + cell // 2, top)
        for row, h in zip(rows, heights):
            out.paste(palette.rgba(ground), (left + 1, y, left + cell - 1, y + h))
            out.alpha_composite(row[i], (left + (cell - row[i].width) // 2, y + (h - row[i].height) // 2))
            _write(out, VIEWS[rows.index(row)][0][0], left + 8, y + 1)
            y += h + 4
    return preview.enlarge(out, scale)
