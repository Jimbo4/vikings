"""Short game sounds from text: see art/README.md."""
from pathlib import Path

ART = Path(__file__).resolve().parent.parent
SOURCES = ART / "sounds"
AUDIO = ART.parent / "game/assets/audio"
BUILD = ART / "build"
RATE = 22050  # Hz, mono, 16 bit
