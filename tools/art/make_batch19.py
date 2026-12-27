"""Batch 19: the spring of the elements on the merchant's glade, the stun mark and the
marks of elite enemies. Drawn in code with the palette and helpers of make_world_props.py.

- assets/art/level/essence_spring.png (32x32 x4, loop), essence_spring_dry.png (32x32):
  a mossy stone basin with a small spout; four glints (fire, water, air, earth) flare up
  in turn. Feet on the bottom row.
- assets/art/fx/stun_stars.png (16x8 x4, loop): three stars circle over a head.
- assets/art/ui/elite_traits.png (16x16 x4): swift, armoured, vampiric, explosive.
Run from the project root: python tools/art/make_batch19.py
"""
import math
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_world_props import P, Grid, strip  # noqa: E402

# The glade's stone and greens (docs/art-style.md, "Nature theme").
P.update({"1": "#4a4a3c", "2": "#6a6656", "3": "#8a8468", "4": "#b0a888", "5": "#5a8a4a", "6": "#8ac060"})


def paste_strip(frames):
    w, h = frames[0].size
    img = Image.new("RGBA", (w * len(frames), h))
    for i, frame in enumerate(frames):
        img.paste(frame, (w * i, 0))
    return img


# Glints: (x, y, light key, mid key), in the order in which they flare up.
GLINTS = [(16, 4, "Z", "q"), (26, 12, "L", "l"), (16, 21, "u", "c"), (5, 12, "A", "a")]
MOSS = [(3, 21, 3), (4, 25, 2), (9, 28, 3), (22, 28, 4), (27, 22, 2), (12, 24, 2), (24, 24, 2)]


def spring(k, dry=False):
    g = Grid(32, 32)
    cx = 15.5
    # The wall of the basin: an ellipse pulled down by 5 rows.
    for y in range(32):
        for x in range(32):
            top = ((x - cx) / 14.0) ** 2 + ((y - 19.5) / 6.6) ** 2
            low = ((x - cx) / 13.0) ** 2 + ((y - 23.4) / 6.6) ** 2
            if top <= 1.0:
                g.set(x, y, "4" if x + y < 30 else "3")
            elif low <= 1.0 and y > 19:
                g.set(x, y, "2" if x < 21 else "1")
    # Joints of the stones in the wall and on the rim.
    for x in (6, 12, 19, 25):
        for y in range(22, 31):
            if g.get(x, y) in ("1", "2"):
                g.set(x, y, "1" if x < 21 else "k")
    for x, y in ((3, 17), (9, 14), (22, 14), (28, 18), (8, 25), (23, 25)):
        if g.get(x, y) in ("3", "4"):
            g.set(x, y, "2")
    # The inside.
    for y in range(32):
        for x in range(32):
            d = ((x - cx) / 10.8) ** 2 + ((y - 19.6) / 4.4) ** 2
            if d <= 1.0:
                back = y < 17 + abs(x - cx) * 0.12
                if dry:
                    g.set(x, y, "k" if back else "1" if d > 0.55 else "s")
                else:
                    wave = (math.hypot((x - cx), (y - 19.6) * 2.4) - k * 1.0) % 4.0
                    g.set(x, y, "j" if back else "L" if wave < 0.8 and d > 0.12 else "l")
    if dry:     # cracks and a few dead leaves at the bottom
        for x, y in ((11, 20), (12, 21), (13, 21), (19, 20), (20, 21), (21, 21), (18, 22)):
            g.set(x, y, "k")
        for x, y, key in ((10, 21, "c"), (22, 19, "y"), (17, 23, "c"), (18, 23, "B")):
            g.set(x, y, key)
    # The spout in the middle: a short pillar with a bowl.
    for y in range(12, 21):
        for x in range(14, 18):
            g.set(x, y, "4" if x == 14 else "3" if x < 17 else "2")
    for x in range(12, 20):
        g.set(x, 11, "4" if x < 17 else "3")
        g.set(x, 12, "3" if x < 17 else "2")
    for x in range(13, 19):
        g.set(x, 13, "2")
    if dry:
        g.set(15, 11, "k")
        g.set(16, 11, "k")
        g.set(15, 15, "1")
        g.set(16, 16, "1")
        g.set(15, 17, "1")
    else:
        for x in range(13, 19):
            g.set(x, 11, "L")
        for y in range(8 + k % 2, 11):
            g.set(15, y, "U")
            g.set(16, y, "L")
        for x, side in ((12, -1), (19, 1)):     # two threads fall into the basin
            for y in range(12, 19):
                g.set(x, y, "U" if (y + k) % 4 == 0 else "L")
            g.set(x + side, 19, "U" if k % 2 else "L")
    for x, y, n in MOSS:
        for i in range(n):
            if g.get(x + i, y) != ".":
                g.set(x + i, y, "6" if i == 0 else "5")
                if i % 2 == 0 and g.get(x + i, y + 1) in ("1", "2"):
                    g.set(x + i, y + 1, "N")
    # Everything stands on row 30; row 31 is the shadow.
    for x in range(32):
        g.set(x, 31, ".")
    g.outline()
    for x in range(7, 25):
        g.set(x, 31, "d")
    if not dry:
        for i, (x, y, light, mid) in enumerate(GLINTS):
            age = (k - i) % 4
            if age == 0:        # the flare
                for d in (-2, -1, 1, 2):
                    g.set(x + d, y, light if abs(d) == 1 else mid)
                    g.set(x, y + d, light if abs(d) == 1 else mid)
                g.set(x, y, "U")
            elif age in (1, 3):
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    g.set(x + dx, y + dy, mid)
                g.set(x, y, light)
            else:
                g.set(x, y, light)
    return g.image()


def stun_stars(k):
    """Three stars on a flat circle; the far half is small and dark."""
    g = Grid(16, 8)
    stars = []
    for i in range(3):
        a = i * math.tau / 3 + (k + 0.5) * math.tau / 12
        stars.append((math.sin(a), 7.5 + math.cos(a) * 5.4, 3.6 + math.sin(a) * 1.8))
    for depth, fx, fy in sorted(stars):
        x, y = int(round(fx)), int(round(fy))
        if depth < -0.35:
            g.set(x, y, "Y")
            g.set(x + 1, y, "y")
            continue
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            g.set(x + dx, y + dy, "Z" if dx + dy < 0 else "Y")
        g.set(x, y, "U")
    g.outline()
    return g.image()


SWIFT = """
................
................
.....ooooooo....
.oo.oAAAAAo.....
oLLooUAAAo......
.oo.oUAAo.......
...oUAAAoooo....
.oooUAAAAAAo....
oLLoooooAAo.....
.oo...oAAo......
.....oAAo.......
..oooaAo........
.oLoaao.........
..ooao..........
....o...........
................
"""
ARMOURED = """
................
..oooooooooooo..
..oUUUWWmmmmTo..
..oUmmmmTTTTSo..
..oUmTTTSSSTSo..
..oWmTYYYYSTSo..
..oWmTYZZYSTSo..
..oWmTYZZYSTSo..
..oWmTYYYYSTSo..
..oWmTTTSSSTSo..
...omTTTSSSSo...
...oomTTSSSoo...
....oomTSSoo....
.....oomSoo.....
.......oo.......
................
"""
VAMPIRIC = """
................
................
.oo..o....o..oo.
oRRooRo..oRooRRo
oRqRoRRooRRoRqRo
oRqRRRRRRRRRRqRo
oRqRRZoRRoZRRqRo
oRrRRRRRRRRRRrRo
oRrRRUooooURRrRo
oRoroUokkoUororo
oro.oRUooURo.oro
.o...oRRRRo...o.
......orro......
.......oo.......
................
................
"""
EXPLOSIVE = """
..........o.....
.........oZo.o..
......oo.oUZoZo.
.....oYYooUUZo..
....oYo.oZUZo...
....oYo..oZoZo..
...oooooo.o.o...
..oFFFFFFo......
.oFTTSFFFFo.....
.oFTSFFFqFo.....
.oFSFFFqZqo.....
.oFFFFqZUqo.....
.osFFFFqqso.....
..osFFFFso......
...oooooo.......
................
"""


def main():
    paste_strip([spring(k) for k in range(4)]).save("assets/art/level/essence_spring.png")
    spring(0, dry=True).save("assets/art/level/essence_spring_dry.png")
    paste_strip([stun_stars(k) for k in range(4)]).save("assets/art/fx/stun_stars.png")
    strip([SWIFT, ARMOURED, VAMPIRIC, EXPLOSIVE], 16, 16).save("assets/art/ui/elite_traits.png")


if __name__ == "__main__":
    main()
