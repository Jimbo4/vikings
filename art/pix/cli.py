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

from . import ART, ASSETS, BUILD, SCENES, export, lint, preview, scene, sprite


def _load(ids: list[str]) -> list[sprite.Sprite]:
    return [sprite.load(p) for p in sprite.select(ids)]


def _save(img, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)
    print(path)


def cmd_check(a) -> int:
    bad = 0
    sprites = _load(a.ids)
    for s in sprites:
        for problem in lint.check(s):
            print(f"{s.category}/{s.id}: {problem}")
            bad += 1
    print(f"{len(sprites)} sprites, {bad} problems")
    return 1 if bad else 0


def cmd_build(a) -> int:
    if cmd_check(a):
        return 1
    root = Path(a.out) if a.out else ASSETS
    held = [s for s in _load(a.ids) if s.category in sprite.held()]
    ready = [s for s in _load(a.ids) if s.category not in sprite.held()]
    if held:
        print(f"held back, see export.toml: {', '.join(s.id for s in held)}")
    if a.verify:
        stale = []
        with tempfile.TemporaryDirectory() as tmp:
            for s in ready:
                png = export.write(s, Path(tmp))
                for made in (png, png.with_suffix(".json")):
                    ref = root / made.relative_to(tmp)
                    if not ref.exists() or ref.read_bytes() != made.read_bytes():
                        stale.append(str(ref))
        print("\n".join(stale) or "exported files match the sources")
        return 1 if stale else 0
    for s in ready:
        export.write(s, root)
    print(f"exported to {root}")
    return 0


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


def cmd_symbols(a) -> int:
    found = [sprite.load(p) for p in sprite.all_paths() if p.parent.name in ("runes", "bindrunes")]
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
    q = add("build", cmd_build, "check, then export PNG strips and JSON to game/assets")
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
    add("symbols", cmd_symbols, "runes and bindrunes upright, mirrored and rotated", ids=False)
    add("palette", cmd_palette, "palette swatches", ids=False)

    a = p.parse_args()
    try:
        sys.exit(a.func(a))
    except ValueError as e:
        sys.exit(f"pix: {e}")
