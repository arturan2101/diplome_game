"""Rings on the floor under elite enemies, one per trait (ui/elite_traits.png order).
assets/art/fx/elite_ring_{swift,armoured,vampiric,explosive}.png: 32x16 x4, loop; no black
outline, they lie on the floor under the feet. Palette of make_world_props.py.
Run from the project root: python tools/art/make_elite_rings.py
"""
import math
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_world_props import Grid  # noqa: E402

W, H, FRAMES = 32, 16, 4
CX, CY, RX, RY = 15.5, 7.5, 15.0, 7.0


def pixels():
    """(x, y, r, turn): r = 1 on the outer edge, turn = 0..1 around the ring."""
    for y in range(H):
        for x in range(W):
            dx, dy = (x - CX) / RX, (y - CY) / RY
            yield x, y, math.hypot(dx, dy), (math.atan2(dy, dx) / math.tau) % 1.0


def swift(k):
    """Three comet arcs racing round."""
    g = Grid(W, H)
    for x, y, r, turn in pixels():
        tail = (turn * 3 - k / FRAMES) % 1.0        # 1 = the head of the arc
        if 0.86 < r <= 1.03 and tail > 0.35:
            g.set(x, y, "U" if tail > 0.9 else "A" if tail > 0.65 else "a")
    return g.image()


def armoured(k):
    """A steel band with gold studs; a glint runs along it."""
    g = Grid(W, H)
    for x, y, r, turn in pixels():
        if 0.8 < r <= 1.03:
            glint = (turn * 2 - k / FRAMES) % 1.0 < 0.14
            g.set(x, y, "U" if glint else "m" if r > 0.93 else "S")
    for n in range(8):
        a = (n + 0.5) * math.tau / 8
        x, y = int(round(CX + math.cos(a) * RX * 0.91)), int(round(CY + math.sin(a) * RY * 0.91))
        g.set(x, y, "Z")
        g.set(x + 1, y, "Y")
    return g.image()


def vampiric(k):
    """A dark red ring that beats and draws drops towards the middle."""
    g = Grid(W, H)
    beat = (0.0, 0.05, 0.1, 0.05)[k]
    for x, y, r, turn in pixels():
        edge = 1.0 - beat + 0.05 * math.sin(turn * math.tau * 6)
        if edge - 0.2 < r <= edge:
            g.set(x, y, "q" if r > edge - 0.07 and k in (1, 2) else "R" if r > edge - 0.12 else "r")
    for n in range(6):
        a = n * math.tau / 6 + 0.3
        far = 0.74 - 0.13 * ((k + n * 2) % FRAMES)
        x, y = int(round(CX + math.cos(a) * RX * far)), int(round(CY + math.sin(a) * RY * far))
        g.set(x, y, "q")
        g.set(x, y - 1, "R")
    return g.image()


def explosive(k):
    """A warning ring of dashes; embers flash between them."""
    g = Grid(W, H)
    hot = k in (1, 2)
    for x, y, r, turn in pixels():
        dash = (turn * 10) % 1.0 < 0.62
        if 0.84 < r <= 1.03 and dash:
            g.set(x, y, ("U" if k == 1 else "Z") if hot and r > 0.93 else "q" if hot or r > 0.93 else "R")
        elif 0.62 < r <= 0.72 and hot and (turn * 10) % 1.0 < 0.3:
            g.set(x, y, "Y")
    for n in range(5):
        a = (n + 0.8) * math.tau / 5
        if (n + k) % 2 == 0:
            g.set(int(round(CX + math.cos(a) * RX * 0.5)), int(round(CY + math.sin(a) * RY * 0.5)), "Z")
    return g.image()


def main():
    for draw_ring in (swift, armoured, vampiric, explosive):
        sheet = Image.new("RGBA", (W * FRAMES, H))
        for k in range(FRAMES):
            sheet.paste(draw_ring(k), (k * W, 0))
        sheet.save(f"assets/art/fx/elite_ring_{draw_ring.__name__}.png")


if __name__ == "__main__":
    main()
