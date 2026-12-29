"""Yggdrasil: one picture with the three realms, a trunk and one branch for every node."""
import math

from ..canvas import Canvas


def _curve(a, b, c, n=48):
    return [tuple((1 - t) ** 2 * p + 2 * t * (1 - t) * q + t * t * r for p, q, r in zip(a, b, c)) for t in (i / n for i in range(n + 1))]


def _limbs(limbs, w: int, h: int) -> list[list[bool]]:
    """Union of tapering curves: each is (points, first half width, last half width)."""
    on = [[False] * w for _ in range(h)]
    for points, r0, r1 in limbs:
        for i, (x, y) in enumerate(points):
            r = r0 + (r1 - r0) * i / (len(points) - 1)
            for j in range(max(0, int(y - r)), min(h, int(y + r) + 2)):
                for k in range(max(0, int(x - r)), min(w, int(x + r) + 2)):
                    if math.hypot(k + .5 - x, j + .5 - y) < r:
                        on[j][k] = True
    return on


def yggdrasil(nodes: dict[str, list[list[int]]], size: list[int], sky: int, ground: int):
    """`nodes`: centres of the nodes of each realm. `sky`: where Asgard ends; `ground`: where Midgard ends."""
    w, h = size
    middle = w // 2
    out = Canvas(w, h)
    clouds = [(x, sky + 5 * math.sin(x * .9), 15 + 4 * math.sin(x * 2.3)) for x in range(0, w + 18, 18)]
    for y in range(h):
        for x in range(w):
            cloud = max((r - math.hypot(x - cx, y - cy) for cx, cy, r in clouds), default=-1)
            key = "c" if y >= sky or cloud > 4 else "d" if cloud > 0 else "U"
            if y >= ground:
                tooth = 10 + round(5 * math.sin(x * .16) * math.sin(x * .07 + 1))
                key = "C" if y < ground + 6 else "B" if y < ground + 10 else "1" if y < ground + 10 + tooth else "L"
            out.set(x, y, key)
    out = out.cleaned()
    limbs = [([(middle, ground + 12 - i * (ground - 30) / 60) for i in range(61)], 19, 6)]
    for realm, places in nodes.items():
        for x, y in places:
            away = abs(x - middle)
            if realm == "niflheim":
                limbs.append((_curve((middle + (x - middle) * .06, ground - 4), (middle + (x - middle) * .75, ground + 14), (x, y)), 11, 4))
            elif away > 8:
                root = min(ground - 14, y + 26 + away * .22)
                limbs.append((_curve((middle, root), (middle + (x - middle) * .55, root - 6), (x, y)), 8, 4))
    on = _limbs(limbs, w, h)
    wood = Canvas(w, h)
    for y in range(h):
        for x in range(w):
            if on[y][x]:
                wood.set(x, y, "o" if x + 5 < w and on[y][x + 5] and on[min(h - 1, y + 2)][x] else "n")
    out.blit(wood.cleaned().outlined(), -1, -1, clip=True)
    return [out], {"idle": {"from": 0, "count": 1, "fps": 0, "loop": False}}


def foliage(size: list[int], puffs: list[list[float]], light: str, dark: str):
    """Leaves behind a node that has been bought; `grow` plays once at that moment."""
    w, h = size

    def leaves(k: float) -> Canvas:
        def on(x, y):
            return any(math.hypot(x - w / 2 - (a - w / 2) * k, y - h / 2 - (b - h / 2) * k) < r * k for a, b, r in puffs)
        c = Canvas(w, h)
        for y in range(h):
            for x in range(w):
                if on(x + .5, y + .5):
                    c.set(x, y, light if on(x + 3.5, y + 4.5) else dark)
        return c.cleaned().outlined()

    return [leaves(k) for k in (1, .55, .8, 1.08, 1)], {
        "idle": {"from": 0, "count": 1, "fps": 0, "loop": False}, "grow": {"from": 1, "count": 4, "fps": 12, "loop": False}}
