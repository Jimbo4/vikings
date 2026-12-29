"""Short effects: bursts, splashes, crackles, sinking wrecks, light. All repeatable, no transparency."""
import math

from ..canvas import Canvas
from ..palette import CLEAR
from .terrain import _hash


BAYER = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))


def _strip(frames: list[Canvas], fps: int, loop: bool = False):
    return frames, {"loop" if loop else "play": {"from": 0, "count": len(frames), "fps": fps, "loop": loop}}


def _disc(c: Canvas, cx: float, cy: float, r: float, key: str) -> None:
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            if (x + .5 - cx) ** 2 + (y + .5 - cy) ** 2 <= r * r:
                c.set(x, y, key)


def _puffs(c: Canvas, puffs, ramp: str) -> None:
    """Cloud of discs. ramp = edge, body, light."""
    edge, body, light = ramp
    for x, y, r in puffs:
        _disc(c, x, y, r + 1, edge)
    for x, y, r in puffs:
        _disc(c, x, y, r, body)
    for x, y, r in puffs:
        if r > 1.6:
            _disc(c, x - r * .25, y - r * .3, r * .6, light)


def burst(radius: float, ramps: list[str], puffs: int = 7, puff: float = 5, seed: int = 1, fps: int = 14,
          rise: float = 0, sparks: str = ""):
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
            r = size * (.65 + .6 * _hash(i, seed, 3))
            if r > .8:
                cloud.append((mid + math.cos(way) * far, mid + math.sin(way) * far * .8 - rise * t, r))
        _puffs(c, cloud, ramp)
        for i in range(8 if sparks and step else 0):
            way = (i + _hash(i, seed, 5)) / 8 * math.tau
            far = min(radius + puff, (radius + puff) * (.35 + t) * (.7 + .4 * _hash(i, seed, 6)))
            x, y = int(mid + math.cos(way) * far), int(mid + math.sin(way) * far * .8 - rise * t)
            key = sparks[min(len(sparks) - 1, int(t * len(sparks)))]
            c.set(x, y, key)
            if t < .6:
                c.set(x + 1, y, key)
        frames.append(c)
    return _strip(frames, fps)


def splash(radius: int = 14, height: int = 16, steps: int = 6, drops: int = 9, seed: int = 3, fps: int = 14):
    """Water thrown up by a heavy hit, and the ring it leaves."""
    w, h = radius * 2 + 6, height + radius + 8
    base, mid, frames = h - radius // 2 - 4, w / 2, []
    for step in range(steps):
        t = (step + 1) / steps
        c = Canvas(w, h)
        rx, ry = radius * (.35 + .65 * t), radius * .5 * (.35 + .65 * t)
        for y in range(h):
            for x in range(w):
                d = math.hypot((x + .5 - mid) / rx, (y + .5 - base) / ry)
                broken = _hash(x // 3, y // 2, step, seed) < (t - .5) * 1.4
                if 1 - 1.6 / ry < d < 1 and not broken:
                    c.set(x, y, "f")
                elif t < .5 and d < .8:
                    c.set(x, y, "e")
        column = height * math.sin(min(1, t * 1.15) * math.pi)
        for y in range(int(base - column), base + 1):
            up = (base - y) / max(1, column)
            half = (1 - up) * 4 + 1
            for x in range(int(mid - half), int(mid + half)):
                c.set(x, y, "6" if x < mid - half * .2 else "f" if x < mid + half * .5 else "e")
        for i in range(drops):
            side = (i / (drops - 1) * 2 - 1) * radius
            x = mid + side * t
            y = base - math.sin(t * math.pi) * height * (.6 + .5 * _hash(i, seed)) * (1 - abs(side) / radius * .35)
            if t < 1:
                for dx, dy in ((0, 0), (0, 1)) + (((1, 0), (1, 1)) if t < .6 else ()):
                    c.set(int(x) + dx, int(y) + dy, "6" if dy == 0 else "f")
        frames.append(c)
    return _strip(frames, fps)


def _crackle(c: Canvas, points, seed: int) -> None:
    """Irregular filament with short side branches; never a regular zigzag (D-006)."""
    for i, (x, y) in enumerate(points):
        c.set(x, y, "Y")
        if _hash(i, seed, 8) < .5:
            c.set(x, y + 1, "y")
        if i % 5 == 2:
            sx, sy = (1 if _hash(i, seed, 9) < .5 else -1), (1 if _hash(i, seed, 10) < .5 else -1)
            for k in range(1, 2 + int(_hash(i, seed, 11) * 3)):
                c.set(x + sx * k, y + sy * ((k + 1) // 2 + 1), "y")


def _outlined_inside(c: Canvas, key: str) -> Canvas:
    out = c.outlined(key)
    trimmed = Canvas(c.w, c.h)
    trimmed.px = [row[1:-1] for row in out.px[1:-1]]
    return trimmed


def discharge(radius: int = 30, arms: int = 9, steps: int = 5, fps: int = 14):
    """Lightning running over the water around a hit.

    Many nearly straight arms, evenly spread: few bent ones would look like a triskele (D-006).
    """
    side, frames = radius * 2 + 6, []
    for step in range(steps):
        c, mid = Canvas(side, side), side // 2
        reach = radius * (.5, .85, 1, 1, 1)[step % 5]
        start = radius * (.08, .15, .3, .5, .72)[step % 5]
        for arm in range(arms):
            way = (arm + .3 * _hash(arm, step) + step * .4) / arms * math.tau
            points, bend = [], 0.0
            for i in range(int(start), int(reach * (.8 + .2 * _hash(arm, step, 1)))):
                bend += (_hash(i // 2, arm, step) - .5) * .16
                points.append((round(mid + math.cos(way + bend) * i), round(mid + math.sin(way + bend) * i * .75)))
            _crackle(c, points, arm * 7 + step)
        frames.append(_outlined_inside(c, "V"))
    return _strip(frames, fps)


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
        _crackle(c, points, step + 40)
        frames.append(_outlined_inside(c, "V"))
    return _strip(frames, fps, loop=True)


def cloud(ramp: str, puffs: list[list[float]], size: int = 30, steps: int = 6, fps: int = 6, sparks: str = ""):
    """Looping steam. Each puff is x, y, radius; it swells and drifts, leaving gaps to see through."""
    frames = []
    for step in range(steps):
        c, turn = Canvas(size, size), step / steps * math.tau
        _puffs(c, [(x + math.sin(turn + i * 2.1) * 1.5, y + math.cos(turn + i * 1.7) * 1.5,
                    r * (.85 + .2 * math.sin(turn + i * 1.3))) for i, (x, y, r) in enumerate(puffs)], ramp)
        for i in range(4 if sparks else 0):
            up = (step / steps + i / 4) % 1
            c.set(int(6 + i * 6 + math.sin(up * 6)), int(size - 6 - up * (size - 10)), sparks[int(up * len(sparks))])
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
        rx, ry = (w / 2 - 1) * (1 - t * .45), 4.5 * (1 - t * .3)
        ring = [(x, y) for y in range(h) for x in range(w)
                if .62 < math.hypot((x + .5 - w / 2) / rx, (y + .5 - water) / ry) < 1]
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
        frames.append(c)
    return _strip(frames, fps)


def beam(width: int = 26, height: int = 72, steps: int = 8, fps: int = 12):
    """The ride to Valhalla: a shaft of light that opens, holds and closes upwards."""
    frames, mid = [], width / 2
    for step in range(steps):
        t = step / (steps - 1)
        half = (width / 2 - 3) * math.sin(math.pi * min(1, .15 + t * .85)) ** .7
        lift = max(0, t - .7) / .3 * height
        c = Canvas(width, height)
        for y in range(height):
            for x in range(width):
                d = abs(x + .5 - mid) / max(.6, half)
                foot = math.hypot((x + .5 - mid) / max(1, half * 1.25), (y - height + 5) / 4)
                if y > height - 1 - lift or (y > height - 5 and foot > 1) or (y <= height - 5 and d >= 1.25):
                    continue
                if (BAYER[y % 4][x % 4] + .5) / 16 > (y + 2) / 20:
                    continue
                if d < .4:
                    c.set(x, y, "6")
                elif d < .7:
                    c.set(x, y, "Y")
                elif d < 1:
                    c.set(x, y, "y")
                elif (x + y + step) % 2 == 0 or y > height - 5:
                    c.set(x, y, "j")
        for i in range(7):
            x = int(mid + (_hash(i, 31) - .5) * (width - 3))
            y = int((_hash(i, 32) - t * 1.3) % 1 * (height - 4)) + 1
            for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                c.set(x + dx, y + dy, "Y" if dx or dy else "6")
        frames.append(c)
    return _strip(frames, fps)


def stars(width: int = 30, height: int = 40, steps: int = 7, count: int = 6, colours: str = "Yyj", fps: int = 12):
    """Rising sparkles for an upgrade."""
    frames = []
    for step in range(steps):
        c = Canvas(width, height)
        for i in range(count):
            t = step / (steps - 1) * 1.5 - (3, 0, 4, 1, 5, 2)[i % 6] / 6 * .7
            if not 0 <= t < 1:
                continue
            x, y = int(4 + (i + .5) / count * (width - 8)), int(height - 6 - t * (height - 12) * (.6 + .4 * _hash(i, 42)))
            arm = 2 if .2 < t < .6 else 1 if t < .85 else 0
            c.set(x, y, "6")
            for k in range(1, arm + 1):
                for dx, dy in ((k, 0), (-k, 0), (0, k), (0, -k)):
                    c.set(x + dx, y + dy, colours[min(k - 1, len(colours) - 1)])
        frames.append(_outlined_inside(c, "i"))
    return _strip(frames, fps)
