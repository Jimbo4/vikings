"""Small tools shared by the generators."""
import math


def _hash(*n: int) -> float:
    """Repeatable pseudo-random number in [0, 1)."""
    v = 2166136261
    for i in n:
        v = ((v ^ (i & 0xFFFF)) * 16777619) & 0xFFFFFFFF
    v ^= v >> 15
    return (v * 2246822519 & 0xFFFFFFFF) / 2**32


def _corner(dx: float, dy: float, r: float) -> float:
    """Signed distance to the quadrant dx<0, dy<0 with a rounded corner."""
    ax, ay = dx + r, dy + r
    return math.hypot(max(ax, 0), max(ay, 0)) + min(max(ax, ay), 0) - r


def _holds(points: list[list[int]], x: float, y: float) -> bool:
    """Whether a polygon contains a point."""
    inside = False
    for (x0, y0), (x1, y1) in zip(points, points[1:] + points[:1]):
        if (y0 > y) != (y1 > y) and x < x0 + (y - y0) * (x1 - x0) / (y1 - y0):
            inside = not inside
    return inside
