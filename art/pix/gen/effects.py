"""Short effects: bursts, fire, splashes, crackles, sinking wrecks, light. All repeatable, no transparency.

Shapes are large and flat: two tones each, nothing smaller than 2x2 px.
"""
import math

from ..canvas import Canvas
from ..palette import CLEAR
from .shapes import _hash


def _strip(frames: list[Canvas], fps: int, loop: bool = False):
    return frames, {"loop" if loop else "play": {"from": 0, "count": len(frames), "fps": fps, "loop": loop}}


def _disc(c: Canvas, cx: float, cy: float, r: float, key: str) -> None:
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            if (x + .5 - cx) ** 2 + (y + .5 - cy) ** 2 <= r * r:
                c.set(x, y, key)


def _puffs(c: Canvas, puffs, ramp: str) -> None:
    """Cloud of discs. ramp = body, shade below; one letter for a flat cloud."""
    for x, y, r in puffs:
        _disc(c, x, y, r, ramp[-1])
    for x, y, r in puffs:
        if len(ramp) > 1 and r > 2:
            _disc(c, x, y - r * .35, r * .8, ramp[0])


def burst(radius: float, ramps: list[str], puffs: int = 6, puff: float = 5, seed: int = 1, fps: int = 14,
          rise: float = 0):
    """Explosion or cloud: a flash, then discs that fly apart and shrink. One ramp per frame."""
    side = int(radius * 2 + puff * 2 + 4)
    frames, steps = [], len(ramps)
    for step, ramp in enumerate(ramps):
        t = step / steps
        c, mid = Canvas(side, side), side / 2
        reach, size = radius * (1 - (1 - t) ** 2), puff * (1 - t) ** .6 if step else puff * 1.5
        cloud = [] if step else [(mid, mid, size)]
        for i in range(puffs if step else 0):
            way = (i + _hash(i, seed) * .7) / puffs * math.tau
            far = reach * (.65 + .45 * _hash(i, seed, 2))
            r = max(1.5, size * (.75 + .5 * _hash(i, seed, 3)))
            cloud.append((mid + math.cos(way) * far, mid + math.sin(way) * far * .8 - rise * t, r))
        _puffs(c, cloud, ramp)
        frames.append(c.cleaned())
    return _strip(frames, fps)


def fire(size: list[int], patch: list[float], tongues: list[list[float]], steps: int = 4, fps: int = 6):
    """One joined patch of flames. patch = centre x, y and radii; each tongue is x, top, half width."""
    frames, (px, py, rx, ry) = [], patch
    for step in range(steps):
        c, turn = Canvas(*size), step / steps * math.tau
        for y in range(size[1]):
            for x in range(size[0]):
                def inside(shrink: float, drop: float) -> bool:
                    dx, dy = x + .5 - px, y + .5 - py - drop * .2
                    if (dx / (rx - shrink)) ** 2 + (dy / (ry - shrink * .7)) ** 2 < 1:
                        return True
                    for i, (tx, top, half) in enumerate(tongues):
                        peak = top + drop + 1.5 * math.sin(turn + i * 2.2)
                        t = (y + .5 - peak) / (py - peak)
                        lean = 1.5 * math.cos(turn + i * 2.2) * (1 - t)
                        if 0 < t <= 1 and abs(x + .5 - tx - lean) < max(1, (half - shrink * .6) * min(1, t * 1.3)):
                            return True
                    return False
                if inside(3.5, 8):
                    c.set(x, y, "y")
                elif inside(0, 0):
                    c.set(x, y, "i")
        frames.append(_outlined_inside(c.cleaned(), "r"))
    return _strip(frames, fps, loop=True)


def splash(radius: int = 14, height: int = 16, steps: int = 6, fps: int = 14):
    """Water thrown up by a heavy hit, four big drops and the ring it leaves."""
    w, h = radius * 2 + 6, height + radius + 8
    base, mid, frames = h - radius // 2 - 4, w / 2, []
    for step in range(steps):
        t = (step + 1) / steps
        c = Canvas(w, h)
        rx, ry = radius * (.45 + .55 * t), radius * .5 * (.45 + .55 * t)
        for y in range(h):
            for x in range(w):
                dx, dy = x + .5 - mid, y + .5 - base
                if (dx / rx) ** 2 + (dy / ry) ** 2 < 1 <= (dx / (rx - 2.5)) ** 2 + (dy / (ry - 2)) ** 2:
                    c.set(x, y, "f" if t < .8 else "e")
        column = height * math.sin(min(1, t * 1.15) * math.pi)
        for y in range(int(base - column), base + 1 if column > 2 else 0):
            up = (base - y) / column
            half = (1 - up) * 4 + 1.5
            for x in range(int(mid - half), int(mid + half)):
                c.set(x, y, "6" if x < mid + 1 else "f")
        for side in (-1, -.55, .55, 1) if t < 1 else ():
            x, y = int(mid + side * radius * t), int(base - math.sin(t * math.pi) * height * (1.1 - abs(side) * .4))
            _disc(c, x + 1, y + 1, 1.5, "6")
        frames.append(c.cleaned())
    return _strip(frames, fps)


def _crackle(c: Canvas, points, seed: int, branch: int = 9) -> None:
    """Irregular filament, 2 px thick, with a few short branches; never a regular zigzag (D-006)."""
    def dot(x, y):
        for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
            c.set(x + dx, y + dy, "y")
    for i, (x, y) in enumerate(points):
        dot(x, y)
        if i % branch == branch // 2:
            sx, sy = (1 if _hash(i, seed, 9) < .5 else -1), (1 if _hash(i, seed, 10) < .5 else -1)
            for k in range(1, 4):
                dot(x + sx * k, y + sy * k)


def _outlined_inside(c: Canvas, key: str) -> Canvas:
    out = c.outlined(key)
    trimmed = Canvas(c.w, c.h)
    trimmed.px = [row[1:-1] for row in out.px[1:-1]]
    return trimmed


def arc(length: int = 24, steps: int = 4, fps: int = 14):
    """Jump between two enemies: segments join end to end, then turn towards the target."""
    frames, h = [], 13
    for step in range(steps):
        c, y = Canvas(length, h), 0.0
        points = []
        for x in range(length):
            y += (_hash(x // 2, step, 21) - .5) * 2.2
            y = max(-3, min(3, y)) * min(1, x / 3, (length - 1 - x) / 3)
            points.append((x, round(6 + y)))
        _crackle(c, points, step + 40, branch=13)
        frames.append(_outlined_inside(c, "V"))
    return _strip(frames, fps, loop=True)


FLAME = """
...ii...
..iiii..
.iiyyii.
iiyyyyii
iiyyyyii
.iiiiii.
"""


def cloud(ramp: str, puffs: list[list[float]], size: int = 30, steps: int = 6, fps: int = 6, flames: tuple = ()):
    """Looping steam: a few large puffs that swell and drift. Each one is x, y, radius. `flames`
    are the corners of the small fires under it."""
    fire, frames = Canvas.from_text(FLAME).outlined("r"), []
    for step in range(steps):
        c, turn = Canvas(size, size), step / steps * math.tau
        _puffs(c, [(x + math.sin(turn + i * 2.1) * 1.5, y + math.cos(turn + i * 1.7) * 1.5,
                    r * (.9 + .15 * math.sin(turn + i * 1.3))) for i, (x, y, r) in enumerate(puffs)], ramp)
        c = c.cleaned()
        for i, (x, y) in enumerate(flames):
            c.blit(fire.flipped() if (step // 2 + i) % 2 else fire, x, y)
        frames.append(c)
    return _strip(frames, fps, loop=True)


def sink(grid: str, steps: int = 6, fps: int = 9):
    """A wreck going under: the drawing slides below its waterline inside a closing ring of foam."""
    ship = Canvas.from_text(grid).outlined()
    w, h, frames = ship.w + 10, ship.h + 8, []
    water = ship.h - 1
    for step in range(steps):
        t = step / (steps - 1)
        c, drop = Canvas(w, h), round(t * ship.h)
        rx, ry = (w / 2 - 1) * (1 - t * .45), 5.5 * (1 - t * .15)
        ring = [(x, y) for y in range(h) for x in range(w)
                if .55 < math.hypot((x + .5 - w / 2) / rx, (y + .5 - water) / ry) < 1]
        for x, y in ring:
            if y <= water:
                c.set(x, y, "e")
        for y, row in enumerate(ship.px):
            for x, key in enumerate(row):
                if key != CLEAR and y + drop <= water:
                    c.set(x + 5 + round(math.sin(step * 1.6)), y + drop, key)
        for x, y in ring:
            if y > water:
                c.set(x, y, "f")
        frames.append(c.cleaned())
    return _strip(frames, fps)


def beam(width: int = 26, height: int = 72, steps: int = 8, fps: int = 12):
    """The ride to Valhalla: a shaft of light that opens, holds and closes upwards."""
    frames, mid = [], width / 2
    for step in range(steps):
        t = step / (steps - 1)
        half = max(1.5, (width / 2 - 1) * math.sin(math.pi * min(1, .15 + t * .85)) ** .7)
        lift = max(0, t - .7) / .3 * (height - 12)
        c = Canvas(width, height)
        for y in range(int(height - lift)):
            for x in range(width):
                d = abs(x + .5 - mid) / half
                if d < 1:
                    c.set(x, y, "6" if d < .55 else "y")
        frames.append(c.cleaned())
    return _strip(frames, fps)


def stars(width: int = 30, height: int = 40, steps: int = 7, count: int = 5, fps: int = 12):
    """Rising sparkles for an upgrade: large plus signs that shrink to a dot."""
    frames = []
    for step in range(steps):
        c = Canvas(width, height)
        for i in range(count):
            t = step / (steps - 1) * 1.5 - (2, 0, 3, 1, 4)[i % 5] / count * .7
            if not 0 <= t < 1:
                continue
            x, y = int(4 + i / (count - 1) * (width - 10)), int(height - 8 - t * (height - 14) * (.6 + .4 * _hash(i, 42)))
            reach = 2 if .1 < t < .7 else 0
            for dx in range(-reach, 2 + reach):
                for dy in range(-reach, 2 + reach):
                    if dx in (0, 1) or dy in (0, 1):
                        c.set(x + dx, y + dy, "y")
        frames.append(_outlined_inside(c, "i"))
    return _strip(frames, fps)


def confetti(size: list[int], colours: str, pieces: int = 22, steps: int = 11, fps: int = 12, seed: int = 5):
    """A cheerful burst from the feet of a tower: paper flies up, opens like a fan and falls. No flash."""
    w, h = size
    frames = []
    for step in range(steps):
        t = (step + 1) / (steps + 1)
        c = Canvas(w, h)
        for i in range(pieces):
            side = (i + .5) / pieces * 2 - 1
            high = h * (.3 + .5 * _hash(i, seed)) * (1.05 - .3 * abs(side))
            x = w / 2 + side * (w / 2 - 4) * (1 - (1 - t) ** 2)
            y = h - 8 - high * 4 * t * (1 - t)
            if _hash(i, seed, 2) < (t - .65) * 2.6:
                continue  # they go out one at a time
            wide = (i + step) % 2 == 0  # each piece turns while it flies
            for dx in range(4 if wide else 2):
                for dy in range(2 if wide else 4):
                    c.set(round(x) + dx - 1, round(y) + dy - 1, colours[i % len(colours)])
        frames.append(c)
    return _strip(frames, fps)


def sound_wave(size: int = 160, first: int = 16, growth: int = 9, steps: int = 7, arcs: int = 5, fps: int = 14,
               key: str = "6", echo: str = "6", thick: int = 4):
    """A ring of sound opening from the middle: broad arcs with gaps, and a thinner echo inside."""
    frames, middle = [], size / 2
    for step in range(steps):
        r = first + growth * step
        c = Canvas(size, size)
        for y in range(size):
            for x in range(size):
                dx, dy = x + .5 - middle, y + .5 - middle
                d, part = math.hypot(dx, dy), (math.atan2(dy, dx) / math.tau * arcs + .15) % 1
                if r - thick < d <= r and part < .8:
                    c.set(x, y, key)
                elif step > 1 and r - thick - 8 < d <= r - thick - 5 and .2 < part < .6:
                    c.set(x, y, echo)
        frames.append(c.cleaned())
    return _strip(frames, fps, loop=False)


def stars(width: int = 28, height: int = 10, count: int = 3, steps: int = 8, big: bool = False, fps: int = 10):
    """Stars going round above a head, or above a tower that is switched off. The far ones are smaller and darker."""
    near = ["..y..", "yyyyy", ".yyy.", "yy.yy"] if not big else ["...yy...", "...yy...", "yyyyyyyy", ".yyyyyy.", "..yyyy..", ".yyyyyy.", ".yy..yy."]
    far = ["jj", "jj"] if not big else [".jj.", "jjjj", "jjjj", ".jj."]
    pictures = {True: Canvas.from_text("\n".join(near)).outlined(), False: Canvas.from_text("\n".join(far)).outlined()}
    margin = 6 if big else 4
    frames = []
    for step in range(steps):
        c = Canvas(width + 2 * margin, height + 2 * margin)
        turns = [math.tau * (k / count + step / steps / count) for k in range(count)]
        for turn in sorted(turns, key=math.sin):
            star = pictures[math.sin(turn) > -.2]
            c.blit(star, round(c.w / 2 + math.cos(turn) * width / 2 - star.w / 2), round(c.h / 2 + math.sin(turn) * height / 2 - star.h / 2))
        frames.append(c)
    return frames, {"loop": {"from": 0, "count": steps, "fps": fps, "loop": True}}
