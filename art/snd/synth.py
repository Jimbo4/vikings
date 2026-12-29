"""From a description to samples. Standard library only; the same text always gives the same bytes."""
import math
import random

from . import RATE

NOTES = {n: i for i, n in enumerate(("C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"))}
FADE = .002  # seconds: shortest rise and fall, so that nothing clicks
WAVES = ("sine", "triangle", "square", "noise")
KEYS = {"wave", "freq", "notes", "step", "at", "attack", "hold", "decay", "volume", "low", "high", "vibrato", "fm", "curve"}


def hertz(value) -> float:
    """A number, or a note such as "A4" or "F#3"."""
    if isinstance(value, str):
        return 440 * 2 ** ((NOTES[value[:-1]] - 9 + 12 * (int(value[-1]) - 4)) / 12)
    return float(value)


def _pair(value) -> tuple[float, float]:
    a, b = value if isinstance(value, list) else (value, value)
    return hertz(a), hertz(b)


def _wave(kind: str, turn: float) -> float:
    if kind == "sine":
        return math.sin(math.tau * turn)
    turn %= 1
    if kind == "triangle":
        return 4 * abs(turn - .5) - 1
    return .6 if turn < .5 else -.6


def tone(layer: dict, freq, rng: random.Random, pitch: float) -> list[float]:
    """One note: a wave whose pitch slides, shaped by an envelope and by two gentle filters."""
    attack, hold, decay = max(layer.get("attack", FADE), FADE), layer.get("hold", 0), layer["decay"]
    length = attack + hold + decay
    count = round(length * RATE)
    kind, curve = layer["wave"], layer.get("curve", 4)
    start, end = (f * pitch for f in _pair(freq)) if kind != "noise" else (1, 1)
    low, high = layer.get("low"), layer.get("high")
    low, high = (_pair(low) if low else None), (_pair(high) if high else None)
    shake, depth = layer.get("vibrato", (0, 0))
    ratio, index = layer.get("fm", (0, 0))
    turn = mod = soft = softer = rumble = 0.0
    out = []
    for i in range(count):
        t, along = i / RATE, i / count
        if kind == "noise":
            v = rng.uniform(-1, 1)
        else:
            f = start * (end / start) ** along * (1 + depth * math.sin(math.tau * shake * t))
            mod += f * ratio / RATE
            v = _wave(kind, turn + index * (1 - along) * math.sin(math.tau * mod) / math.tau)
            turn += f / RATE
        if low:  # two poles: a rounder sound than one
            k = 1 - math.exp(-math.tau * low[0] * (low[1] / low[0]) ** along * pitch / RATE)
            soft += k * (v - soft)
            softer += k * (soft - softer)
            v = softer
        if high:
            rumble += (1 - math.exp(-math.tau * high[0] * (high[1] / high[0]) ** along / RATE)) * (v - rumble)
            v -= rumble
        if t < attack:
            v *= t / attack
        elif t > attack + hold:
            gone = (t - attack - hold) / decay
            v *= math.exp(-curve * gone) * min(1, (1 - gone) * decay / min(FADE * 4, decay))
        out.append(v * layer.get("volume", 1))
    return out


def render(spec: dict, variant: int = 0) -> list[float]:
    """All the layers together, brought to the loudness of the sound (`level`, dB of the loudest 50 ms)."""
    rng = random.Random(f"{spec['id']}/{variant}")
    pitch = 2 ** (rng.uniform(-1, 1) * spec.get("jitter", 0) / 12) if variant else 1
    mix: list[float] = []
    for layer in spec["layer"]:
        notes = layer.get("notes") or [layer.get("freq", 440)]
        for i, note in enumerate(notes):
            if note == "-":
                continue
            first = round((layer.get("at", 0) + i * layer.get("step", 0)) * RATE)
            part = tone(layer, note, rng, pitch)
            mix += [0.0] * (first + len(part) - len(mix))
            for j, v in enumerate(part):
                mix[first + j] += v
    if echo := spec.get("echo"):
        mix = _echo(mix, *echo)
    drift, k = 0.0, 1 - math.exp(-math.tau * 25 / RATE)
    for i, v in enumerate(mix):  # under 25 Hz there is nothing to hear, only an offset that wastes room
        drift += k * (v - drift)
        mix[i] = v - drift
    gain = 10 ** (spec["level"] / 20) / max(loudest(mix), 1e-9)
    return _trimmed([math.tanh(v * gain * 1.1) / 1.1 for v in mix])  # rounds off the rare peak instead of cutting it


def _trimmed(mix: list[float], quiet: float = .001, fade: float = .03) -> list[float]:
    """Without the part of the tail that nobody hears: smaller files, and a voice is free sooner."""
    end = max((i for i, v in enumerate(mix) if abs(v) > quiet), default=0) + 1
    size = min(round(fade * RATE), end)
    if end == len(mix):
        return mix
    return mix[:end - size] + [v * (size - 1 - i) / size for i, v in enumerate(mix[end - size:end])]


def _echo(mix: list[float], delay: float, amount: float) -> list[float]:
    step, out = round(delay * RATE), list(mix)
    for turn in range(1, 4):
        shift, gain = step * turn, amount ** turn
        out += [0.0] * (len(mix) + shift - len(out))
        for i, v in enumerate(mix):
            out[i + shift] += v * gain
    return out


def loudest(samples: list[float], window: float = .05) -> float:
    """RMS of the loudest stretch: closer to what the ear hears than the peak."""
    size = min(round(window * RATE), len(samples))
    energy = best = sum(v * v for v in samples[:size])
    for i in range(size, len(samples)):
        energy += samples[i] ** 2 - samples[i - size] ** 2
        best = max(best, energy)
    return math.sqrt(best / max(size, 1))
