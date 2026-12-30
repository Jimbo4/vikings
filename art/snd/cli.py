"""Command line: uv run snd --help"""
import argparse
import array
import json
import random
import struct
import sys
import tempfile
import wave
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

from . import AUDIO, BUILD, RATE, lint, music, preview, source, synth


def _made(job: tuple[dict, int]) -> tuple[list[float], list[str]]:
    if job[0]["kind"] == "music":
        samples = music.render(job[0])
        return samples, lint.check_music(job[0], samples)
    samples = synth.render(*job)
    return samples, lint.check(job[0], samples)


def _render(names: list[str]) -> tuple[list[tuple[dict, str, list[float]]], int]:
    """Every file of the chosen sounds, rendered in parallel, and how many problems they have."""
    tracks = [n for n in music.names() if not names or n in names or "music" in names]
    others = [n for n in names if n not in tracks and n != "music"]
    jobs = [(s, i, f) for s in (source.load(others) if others or not names else []) for i, f in enumerate(source.files(s))]
    jobs += [(t, 0, f"{t['id']}.wav") for t in music.load(tracks)]
    with ProcessPoolExecutor(max_workers=4) as pool:
        made = list(pool.map(_made, [(s, i) for s, i, _ in jobs]))
    problems = [f"{f}: {p}" for (_, _, f), (_, found) in zip(jobs, made) for p in found]
    print("\n".join([*problems, f"{len(jobs)} files, {len(problems)} problems"]))
    return [(s, f, samples) for (s, _, f), (samples, _) in zip(jobs, made)], len(problems)


def _write(path: Path, samples: list[float]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    data = array.array("h", (round(max(-1, min(1, v)) * 32767) for v in samples))
    if sys.byteorder == "big":
        data.byteswap()
    with wave.open(str(path), "wb") as out:
        out.setparams((1, 2, RATE, 0, "NONE", ""))
        out.writeframes(data.tobytes())
    if path.parent.name == "music":  # the `smpl` chunk tells the game to loop all of it, without import settings
        loop = struct.pack("<9I6I", 0, 0, 10 ** 9 // RATE, 60, 0, 0, 0, 1, 0, 0, 0, 0, len(samples), 0, 0)
        made = path.read_bytes() + b"smpl" + struct.pack("<I", len(loop)) + loop
        path.write_bytes(made[:4] + struct.pack("<I", len(made) - 8) + made[8:])


def _index() -> str:
    """How the game should play each sound."""
    table = {s["id"]: {"files": source.files(s), "gap": s["gap"], "voices": s["voices"]} for s in source.load()}
    return json.dumps(table, indent=2) + "\n"


def _written(root: Path) -> list[str]:
    return [str(f.relative_to(root)) for f in root.rglob("*") if f.suffix in (".wav", ".json")]


def cmd_check(a) -> int:
    return 1 if _render(a.ids)[1] else 0


def cmd_build(a) -> int:
    made, problems = _render(a.ids)
    if problems:
        return 1
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp) if a.verify else AUDIO
        for _, name, samples in made:
            _write(root / name, samples)
        (root / "sounds.json").write_text(_index())
        (root / "music").mkdir(exist_ok=True)
        (root / "music/music.json").write_text(json.dumps(music.times(music.score()), indent=2) + "\n")
        if not a.verify:
            print(f"exported to {root}")
            return 0
        names = _written(root)
        stale = [n for n in names if not (AUDIO / n).exists() or (AUDIO / n).read_bytes() != (root / n).read_bytes()]
        if not a.ids:
            stale += [f"{f} has no source" for f in _written(AUDIO) if f not in names]
    print("\n".join(sorted(stale)) or "exported files match the sources")
    return 1 if stale else 0


def cmd_preview(a) -> int:
    made, _ = _render(a.ids or [s["group"] for s in source.load()])
    if a.first:
        made = [m for m in made if m[1] == source.files(m[0])[0]]
    BUILD.mkdir(exist_ok=True)
    wide = {"columns": 1, "wide": 1400, "second": 40} if any(s["kind"] == "music" for s, _, _ in made) else {}
    preview.sheet([(name, samples) for _, name, samples in made], **wide).save(BUILD / f"{a.to}.png")
    print(BUILD / f"{a.to}.png")
    line = []  # one after the other, to listen to all of them at once
    for _, _, samples in made:
        line += samples + [0.0] * round(RATE * a.pause)
    _write(BUILD / f"{a.to}.wav", line)
    print(BUILD / f"{a.to}.wav")
    return 0


def cmd_battle(a) -> int:
    """Ten towers for some seconds: the worst case for the ears, and for the sum of the volumes."""
    made, _ = _render([*{s["group"] for s in source.load()}, *([a.music] if a.music else [])])
    tune = next((samples for s, _, samples in made if s["kind"] == "music"), [])
    made = [m for m in made if m[0]["kind"] != "music"]
    rng, mix, last = random.Random(1), [0.0] * (a.seconds * RATE), {}
    by_id: dict[str, list] = {}
    for spec, _, samples in made:
        by_id.setdefault(spec["id"], []).append(samples)
    specs = {s["id"]: s for s, _, _ in made}
    beats = [(key, every) for key, every in preview.BATTLE.items() if key in by_id]
    events = sorted((t, key) for key, every in beats for t in preview.moments(rng, every, a.seconds))
    for t, key in events:
        if t - last.get(key, -9) < specs[key]["gap"]:
            continue
        last[key], first = t, round(t * RATE)
        for i, v in enumerate(rng.choice(by_id[key])[:len(mix) - first]):
            mix[first + i] += v
    if tune:
        hits = sorted(lint.decibel(synth.loudest(samples)) - lint.decibel(synth.loudest(tune)) for s, _, samples in made if s["id"] in by_id)
        print(f"over the loudest moment of {a.music}: quietest sound {hits[0]:+.1f} dB, middle {hits[len(hits) // 2]:+.1f}, loudest {hits[-1]:+.1f}")
        mix = [v + tune[i % len(tune)] for i, v in enumerate(mix)]
    peak = max(map(abs, mix))
    print(f"{len(events)} sounds in {a.seconds} s, peak {peak:.2f}, loudness {lint.decibel(synth.loudest(mix, 1)):.1f} dB")
    _write(BUILD / "battle.wav", mix)
    print(BUILD / "battle.wav")
    return 1 if peak >= 1 else 0


def main() -> None:
    p = argparse.ArgumentParser(prog="snd", description=__doc__)
    sub = p.add_subparsers(required=True)
    for name, func, text in (("check", cmd_check, "measure length, loudness, clicks and harshness"),
                             ("build", cmd_build, "check, then export WAV files and sounds.json to game/assets/audio"),
                             ("preview", cmd_preview, "waves and spectra in build/sounds.png, all the sounds in build/sounds.wav")):
        q = sub.add_parser(name, help=text, description=text)
        q.set_defaults(func=func)
        q.add_argument("ids", nargs="*", help="sound ids or groups, music/<track>, or `music` (default: all)")
        if name == "preview":
            q.add_argument("--first", action="store_true", help="only the first variant of each sound")
            q.add_argument("--pause", type=float, default=.25, help="seconds between two sounds")
            q.add_argument("--to", default="sounds", metavar="NAME", help="name of the two files in build/")
        if name == "build":
            q.add_argument("--verify", action="store_true", help="write nothing; fail if exported files are out of date")
    q = sub.add_parser("battle", help="mix of a crowded battle in build/battle.wav", description=cmd_battle.__doc__)
    q.add_argument("--seconds", type=int, default=12)
    q.add_argument("--music", choices=music.names(), help="with this track under it")
    q.set_defaults(func=cmd_battle)
    a = p.parse_args()
    try:
        sys.exit(a.func(a))
    except ValueError as error:
        sys.exit(f"snd: {error}")
