"""What can be measured without ears: length, loudness, clicks, silence, harshness."""
import cmath
import math

from . import RATE
from .synth import loudest

PEAK = .9       # room left for the other sounds
JUMP = .35      # largest step between two samples: more is a click
EDGE = .01      # first and last sample
SHARP = .35     # share of the energy above 4 kHz: more is tiring
SILENT = .001
PHONE = .2     # share of the energy above 300 Hz: less and a phone speaker plays almost nothing


def decibel(value: float) -> float:
    return 20 * math.log10(max(value, 1e-9))


def _fft(v: list[complex]) -> list[complex]:
    if len(v) == 1:
        return v
    even, odd, half = _fft(v[::2]), _fft(v[1::2]), len(v) // 2
    turned = [cmath.exp(-2j * math.pi * i / len(v)) * odd[i] for i in range(half)]
    return [a + b for a, b in zip(even, turned)] + [a - b for a, b in zip(even, turned)]


def shares(samples: list[float], *cuts: float) -> list[float]:
    """Share of the energy over each frequency."""
    size = 2 ** math.ceil(math.log2(len(samples)))
    power = [abs(v) ** 2 for v in _fft([complex(v) for v in samples] + [0j] * (size - len(samples)))[:size // 2]]
    return [sum(power[round(cut * size / RATE):]) / max(sum(power), 1e-12) for cut in cuts]


def check(spec: dict, samples: list[float]) -> list[str]:
    out, length = [], len(samples) / RATE
    peak = max(map(abs, samples))
    if length > spec["longest"]:
        out.append(f"lasts {length:.2f} s, {spec['kind']} allows {spec['longest']}")
    if peak > PEAK:
        out.append(f"peak {peak:.2f} over {PEAK}: lower the level or soften the attack")
    if abs(decibel(loudest(samples)) - spec["level"]) > 1.5:
        out.append(f"loudness {decibel(loudest(samples)):.1f} dB, expected {spec['level']}")
    if max(abs(samples[0]), abs(samples[-1])) > EDGE:
        out.append("starts or ends abruptly: it would click")
    jump = max(abs(b - a) for a, b in zip(samples, samples[1:]))
    if jump > JUMP:
        out.append(f"step of {jump:.2f} between two samples: it clicks")
    if abs(sum(samples) / len(samples)) > .01:
        out.append("not centred on zero")
    tail = next((i for i, v in enumerate(reversed(samples)) if abs(v) > SILENT), len(samples)) / RATE
    if tail > .12:
        out.append(f"{tail:.2f} s of silence at the end")
    heard, sharp = shares(samples, 300, 4000)
    if sharp > spec.get("sharpest", SHARP):
        out.append(f"{sharp:.0%} of the energy is above 4 kHz: tiring when repeated")
    if heard < PHONE:
        out.append(f"only {heard:.0%} of the energy is above 300 Hz: lost on a phone speaker")
    return out
