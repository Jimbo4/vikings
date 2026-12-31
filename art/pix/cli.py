"""Command line: uv run pix --help"""
import argparse
import io
import os
import subprocess
import sys
import tarfile
import tempfile
from pathlib import Path

from PIL import Image

from . import ART, ASSETS, BUILD, SCENES, export, lint, preview, scene, sight, sprite


def _load(ids: list[str]) -> list[sprite.Sprite]:
    return [sprite.load(p) for p in sprite.select(ids)]


def _save(img, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)
    print(path)


def _report(sprites: list[sprite.Sprite]) -> int:
    problems = [f"{s.category}/{s.id}: {problem}" for s in sprites for problem in lint.check(s)]
    print("\n".join([*problems, f"{len(sprites)} sprites, {len(problems)} problems"]))
    return 1 if problems else 0


def cmd_check(a) -> int:
    return _report(_load(a.ids))


def cmd_build(a) -> int:
    root = Path(a.out) if a.out else ASSETS
    names = [i for i in a.ids if i != "fonts"]
    fonts = not a.ids or "fonts" in a.ids
    sprites = _load(names) if names or not a.ids else []
    if _report(sprites):
        return 1
    held = [s for s in sprites if {s.id, s.category, "next" if s.waiting else ""} & set(sprite.held())]
    if held:
        print(f"held back, see export.toml: {len(held)} sprites")

    def write(where: Path) -> list[Path]:
        made = []
        for s in (s for s in sprites if s not in held):
            if s.squares:
                made += export.squares(s, where)
            else:
                for one in s.exports:
                    png = export.write(one, where)
                    made += [png, png.with_suffix(".json")]
        return made + (export.fonts(where) if fonts else []) + ([] if a.ids else export.runes(where))

    if not a.verify:
        write(root)
        print(f"exported to {root}")
        return 0
    with tempfile.TemporaryDirectory() as tmp:
        pairs = [(root / made.relative_to(tmp), made) for made in write(Path(tmp))]
        stale = [str(ref) for ref, made in pairs if not ref.exists() or ref.read_bytes() != made.read_bytes()]
        if not a.ids:
            known = {ref for ref, _ in pairs}
            stale += [f"{f} has no source" for f in sorted(root.rglob("*.png")) if f not in known]
    print("\n".join(stale) or "exported files match the sources")
    return 1 if stale else 0


def cmd_preview(a) -> int:
    name = a.ids[0].replace("/", "_") if len(a.ids) == 1 else "sheet"
    _save(preview.sheet(_load(a.ids), a.scale, a.bg, a.grey), BUILD / f"preview_{name}.png")
    return 0


def cmd_scene(a) -> int:
    img = scene.render(SCENES / f"{a.name}.toml", a.frame)
    if a.out:
        _save(img, Path(a.out))
    big = img.crop(tuple(a.crop)) if a.crop else img
    if a.grey:
        big = big.convert("L")
    _save(preview.enlarge(big, a.scale), BUILD / f"scene_{a.name}@{a.scale}x.png")
    return 0


def cmd_compare(a) -> int:
    """The old scene is drawn by the tool and the sources of its own revision, in a temporary folder."""
    with tempfile.TemporaryDirectory() as tmp:
        packed = subprocess.run(["git", "archive", a.rev, "."], cwd=ART, capture_output=True, check=True).stdout
        with tarfile.open(fileobj=io.BytesIO(packed)) as tar:
            tar.extractall(tmp, filter="data")
        old = Path(tmp) / "before.png"
        subprocess.run([sys.executable, "-c", "from pix.cli import main; main()", "scene", a.name, "--out", str(old)],
                       cwd=tmp, env={**os.environ, "PYTHONPATH": tmp}, capture_output=True, check=True)
        before = Image.open(old).convert("RGBA")
    after = scene.render(SCENES / f"{a.name}.toml")
    _save(preview.side_by_side(before, after, a.scale), BUILD / f"compare_{a.name}.png")
    return 0


def cmd_sight(a) -> int:
    images = []
    for name in a.pictures:
        img = Image.open(name) if name.endswith(".png") else scene.render(SCENES / f"{name}.toml")
        images.append(img.resize((img.width // a.shrink, img.height // a.shrink), Image.NEAREST))
    if a.crop:
        images = [img.crop(tuple(a.crop)) for img in images]
    _save(sight.sheet(images, a.scale), Path(a.out) if a.out else BUILD / "sight.png")
    return 0


def cmd_symbols(a) -> int:
    found = [sprite.load(p) for p in sprite.all_paths() if p.parent.name.startswith("runes") or p.parent.name == "bindrunes"]
    _save(preview.symbols(found), BUILD / "symbols.png")
    return 0


def cmd_palette(a) -> int:
    _save(preview.swatches(), BUILD / "palette.png")
    return 0


def main() -> None:
    p = argparse.ArgumentParser(prog="pix", description=__doc__)
    sub = p.add_subparsers(required=True)

    def add(name, func, text, ids=True):
        q = sub.add_parser(name, help=text, description=text)
        q.set_defaults(func=func)
        if ids:
            q.add_argument("ids", nargs="*", help="sprite ids or categories (default: all)")
        return q

    add("check", cmd_check, "check palette, size, pivot and outlines")
    q = add("build", cmd_build, "check, then export PNG strips, JSON and fonts to game/assets (`fonts` is a category too)")
    q.add_argument("--out", help="another output folder")
    q.add_argument("--verify", action="store_true", help="write nothing; fail if exported files are out of date")
    q = add("preview", cmd_preview, "enlarged sheet of all frames, in art/build")
    q.add_argument("--scale", type=int, default=8)
    q.add_argument("--bg", default="c", help="palette key of the background")
    q.add_argument("--grey", action="store_true", help="greyscale, to judge readability")
    q = add("scene", cmd_scene, "render a mock scene from art/scenes, using real sprites", ids=False)
    q.add_argument("name")
    q.add_argument("--frame", type=int, default=0)
    q.add_argument("--scale", type=int, default=5)
    q.add_argument("--crop", type=int, nargs=4, metavar=("X0", "Y0", "X1", "Y1"))
    q.add_argument("--grey", action="store_true")
    q.add_argument("--out", help="also save at 1x to this path")
    q = add("compare", cmd_compare, "a scene as it was at a git revision, next to how it is now", ids=False)
    q.add_argument("name")
    q.add_argument("--rev", default="4259184", help="revision of the old version (default: first approved style)")
    q.add_argument("--scale", type=int, default=3)
    q = add("sight", cmd_sight, "scenes or PNG screenshots as the three kinds of colour blindness see them", ids=False)
    q.add_argument("pictures", nargs="+", help="names of scenes, or paths that end in .png")
    q.add_argument("--shrink", type=int, default=1, help="4 for a screenshot of the game 1080 pixels wide")
    q.add_argument("--scale", type=int, default=2)
    q.add_argument("--crop", type=int, nargs=4, metavar=("X0", "Y0", "X1", "Y1"), help="after shrinking")
    q.add_argument("--out", help="another output file")
    add("symbols", cmd_symbols, "runes and bindrunes upright, mirrored and rotated", ids=False)
    add("palette", cmd_palette, "palette swatches", ids=False)

    a = p.parse_args()
    try:
        sys.exit(a.func(a))
    except ValueError as e:
        sys.exit(f"pix: {e}")
