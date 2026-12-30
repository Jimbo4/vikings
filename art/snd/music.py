"""Music: scores in art/music/*.toml to loops without a seam. The tail of the last bar rings over the first."""
import math
import random
import tomllib

from . import RATE, SOURCES
from .synth import FADE, NOTES, hertz, loudest, tone

SCORES = SOURCES.parent / "music"
BAR = 6            # eighths
SECTION = 8        # bars
LILT = .1          # the second eighth of three comes late by this share: a jig, not a clock
STRONG = {0: 1.0, 3: .88}
WEAK, SOFT = .74, .5
CLASH = {1, 11, 13}  # semitones that grate
HOLE = 14          # dB: a second this much quieter than the loudest sounds like a stop


def score() -> dict:
    return tomllib.loads((SCORES / "_score.toml").read_text())


def names() -> list[str]:
    """As `music/battle`: there is a group of sounds called battle too."""
    return sorted(f"music/{p.stem}" for p in SCORES.glob("[!_]*.toml"))


def load(chosen: list[str]) -> list[dict]:
    shared = score()
    return [{"id": n, "group": "music", "kind": "music", "score": shared, **tomllib.loads((SCORES.parent / f"{n}.toml").read_text())}
            for n in names() if n in chosen]


def times(shared: dict) -> dict:
    """What the game needs to change track on a bar."""
    bar = shared["eighth"] * BAR / RATE
    return {"bar": bar, "bars": len(shared["form"]) * SECTION, "tracks": {n.split("/")[1]: f"{n}.wav" for n in names()}}


def _midi(note: str) -> int:
    return NOTES[note[:-1]] + 12 * int(note[-1])


def _name(midi: int) -> str:
    return list(NOTES)[midi % 12] + str(midi // 12)


def _degree(chord: str, degree: str, low: int) -> int:
    root = NOTES[chord.rstrip("m")]
    step = {"1": 0, "3": 3 if chord.endswith("m") else 4, "5": 7, "8": 0}[degree]
    return low + (root + step - low) % 12 + (12 if degree == "8" else 0)


def notes(part: dict, shared: dict) -> list[tuple[int, int, list[int], float]]:
    """(first eighth, length in eighths, pitches, strength) of a part. No pitches means a hit."""
    play = part["play"] if isinstance(part["play"], list) else [part["play"]] * len(shared["form"])
    out = []
    for n, (text, form) in enumerate(zip(play, shared["form"], strict=True)):
        bars = [b.split() for b in shared["tunes"].get(text, text).split("|")] if text else []
        chords = shared["chords"][form].split()
        if any(len(b) != BAR for b in bars):
            raise ValueError(f"{part['instrument']}: a bar without {BAR} tokens in section {n + 1}")
        for bar in range(SECTION if bars else 0):
            if part.get("bars") == ("even" if bar % 2 == 0 else "odd"):
                continue
            for i, token in enumerate(bars[bar % len(bars)]):
                at, force = (n * SECTION + bar) * BAR + i, STRONG.get(i, WEAK)
                if token == ".":
                    first, length, pitches, strength = out[-1]
                    out[-1] = (first, length + 1, pitches, strength)
                elif token in "xo":
                    out.append((at, 1, [], force * (SOFT if token == "o" else 1)))
                elif token[0].isdigit():
                    out.append((at, 1, [_degree(chords[bar], d, _midi(part["from"])) for d in token], force))
                elif token != "-":
                    out.append((at, 1, [_midi(token) + part.get("up", 0)], force))
    return out


def _voice(layers: list[dict], note: str | None, seconds: float, rng: random.Random) -> list[float]:
    mix: list[float] = []
    for layer in layers:
        spec = {k: v for k, v in layer.items() if k not in ("gate", "times", "slide")}
        if "gate" in layer:
            spec["hold"] = max(0, seconds * layer["gate"] - layer.get("attack", FADE))
        freq = layer.get("freq", 440)
        if note:
            freq = hertz(note) * layer.get("times", 1)
            freq = [freq * layer["slide"], freq] if "slide" in layer else freq
        part = tone(spec, freq, rng, 1)
        mix += [0.0] * (len(part) - len(mix))
        for i, v in enumerate(part):
            mix[i] += v
    return mix


def render(spec: dict) -> list[float]:
    shared, rng, made = spec["score"], random.Random(spec["id"]), {}
    eighth = shared["eighth"]
    size = eighth * BAR * SECTION * len(shared["form"])
    mix = [0.0] * size
    for part in spec["part"]:
        for at, length, pitches, strength in notes(part, shared):
            first = at * eighth + (round(LILT * eighth) if at % 3 == 1 else 0)
            for pitch in pitches or [None]:
                key = (part["instrument"], pitch, length)
                if key not in made:  # the same note always sounds the same, as on an old console
                    made[key] = _voice(shared[part["instrument"]], pitch and _name(pitch), length * eighth / RATE, rng)
                gain = strength * part.get("volume", 1)
                for i, v in enumerate(made[key], first):
                    mix[i % size] += v * gain
    drift, k = 0.0, 1 - math.exp(-math.tau * 25 / RATE)
    for turn in range(2):  # the first turn only finds where the loop starts from
        for i, v in enumerate(mix if turn else mix[-RATE:]):
            drift += k * (v - drift)
            if turn:
                mix[i] = v - drift
    gain = 10 ** (spec["level"] / 20) / max(loudest(mix, 1), 1e-9)
    return [math.tanh(v * gain * 1.1) / 1.1 for v in mix]


def clashes(spec: dict) -> list[str]:
    """Notes a semitone apart that start together on a beat, and tunes that leave the chord on a beat."""
    shared, out, sounding = spec["score"], [], {}
    chords = [c for form in shared["form"] for c in shared["chords"][form].split()]
    for part in spec["part"]:
        for at, length, pitches, _ in notes(part, shared):
            for t in range(at, at + length):
                sounding.setdefault(t, set()).update((p, part["instrument"]) for p in pitches)
            if at % 3 == 0:
                inside = {_degree(chords[at // BAR], d, 0) for d in "135"}
                out += [f"bar {at // BAR + 1}: {_name(p)} of {part['instrument']} is not in {chords[at // BAR]}"
                        for p in pitches if p % 12 not in inside]
    for t, together in sorted(sounding.items()):
        for a, one in sorted(together):
            out += [f"bar {t // BAR + 1}, eighth {t % BAR + 1}: {_name(a)} of {one} against {_name(b)} of {two}"
                    for b, two in sorted(together) if b - a in CLASH and t % 3 == 0]
    return out
