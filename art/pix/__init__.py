"""pix: text-based pixel art pipeline for Next Stop Valhalla."""
from pathlib import Path

ART = Path(__file__).resolve().parent.parent
SPRITES = ART / "sprites"
SCENES = ART / "scenes"
BUILD = ART / "build"
ASSETS = ART.parent / "game" / "assets"
