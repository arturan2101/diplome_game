"""Flooded floor style, version 2 (experiment): sunken ruins.

Like tools/art/make_fire_v2.py for the fire floor: floors, walls and backdrops drawn for the
theme instead of the ruins tiles recoloured (version 1: tools/art/make_depth_styles.py).
Same slot layout as every style atlas: 0-2 floor, 3 wall front, 4 wall top, 5 cover,
6 cracked front, 7 cracked top, 8 wall front variant (water running down), 9 wall side.

Round 1 sets (SETS): 1 seabed sand + barnacle stone + abyss with light shafts, 2 algae
stone + kelp curtain + sunken city, 3 drowned mosaic + bleached coral + abyss, 4 coral
rock + barnacle stone + sunken city.

Rounds 2-4 tried more floors, walls and backdrops; the author chose set M (calm slate
floor, temple marble walls with a teal wave frieze and the old water line) with the
glowing abyss backdrop (jellyfish and plankton far below).

Usage:
  python tools/art/make_flooded_v2.py --apply    write the chosen set to
      assets/art/tiles/flooded_tiles_atlas.png, flooded_backdrop.png (128x128 now) and the
      flooded floor plate (row 1 of assets/art/ui/floor_plates.png)
  python tools/art/make_flooded_v2.py --apply-shallow    write the shallow water over the
      slate (drop rings, 8 frames) to assets/art/tiles/flooded_shallow.png and its still
      frame to slot 2 of flooded_hazards.png
  python tools/art/make_flooded_v2.py <out dir>  every experiment there
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
from make_batch15 import Canvas  # noqa: E402
from make_fire_v2 import basalt_cells, voronoi, _wrap_d, cover as basalt_cover  # noqa: E402,F401

T = 16
N = 128
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def _w(x, y, fx, fy, ph=0.0):
    return math.sin((x / T) * math.tau * fx + (y / T) * math.tau * fy + ph)


# ------------------------------------------------------------------ floors

def floor_seabed(variant):
    """Dark wet sand of the sea floor: cool grey with ripple marks (wavy darker and lighter
    lines), a shell or two; variant 1 a puddle glint, variant 2 a starfish."""
    c = Canvas(T, T)
    for y in range(T):
        for x in range(T):
            w = _w(x, y, 1, 3, 0.4 * _w(y, x, 1, 0))
            c.set(x, y, "F" if w > 0.75 else "5" if w < -0.8 else "f")
    for x, y, k in ((3, 4, "w"), (4, 4, "m"), (11, 11, "u")):
        c.set(x, y, k)
    if variant == 1:
        for x, y in ((8, 7), (9, 7), (10, 8), (9, 8), (8, 8)):
            c.set(x, y, "j")
        c.set(9, 7, "l")
    if variant == 2:
        for dx, dy in ((0, 0), (0, -1), (0, -2), (-1, 0), (-2, 0), (1, 0), (2, 0), (-1, 1), (1, 1)):
            c.set(7 + dx, 9 + dy, "c" if (dx, dy) != (0, 0) else "u")
    return c.img


def floor_algae(variant):
    """Wet stone (shared plate layout) with slick algae patches in moss greens and puddle
    glints; variant 1 a bigger algae patch, variant 2 a puddle."""
    c = Canvas(T, T)
    basalt_cells(c, 30, 3, ["f", "F", "f"], seam="5")
    for y in range(T):
        for x in range(T):
            if _w(x, y, 1, 1, 1.0) + _w(x, y, 2, -1) > (1.0 if variant != 1 else 0.6):
                c.set(x, y, "N" if (x + y) % 3 else "n")
    if variant == 2:
        for y in range(9, 13):
            for x in range(4, 10):
                if (x - 7) ** 2 / 9 + (y - 11) ** 2 / 3 <= 1:
                    c.set(x, y, "j")
        c.set(5, 10, "L")
    c.set(12, 3, "l")
    return c.img


def floor_mosaic(variant):
    """A drowned temple mosaic: tiny 4 px tesserae in muted deep blue, dark grey and moss,
    1 px grout, a wave motif in a lighter blue on variant 1, missing tesserae on 2."""
    c = Canvas(T, T)
    rnd = random.Random(5)
    tones = [rnd.choice(("j", "f", "f", "n", "5")) for _ in range(16)]
    for y in range(T):
        for x in range(T):
            u, v = x % 4, y % 4
            if u == 3 or v == 3:
                c.set(x, y, "g")
            else:
                c.set(x, y, tones[(y // 4) * 4 + x // 4])
    if variant == 1:
        for x in range(T):
            y = int(7 + 2 * math.sin(x / T * math.tau))
            if c.get(x, y) != "g":
                c.set(x, y, "l")
    if variant == 2:
        for x0, y0 in ((4, 4), (8, 8)):
            for y in range(y0, y0 + 3):
                for x in range(x0, x0 + 3):
                    c.set(x, y, "5" if (x + y) % 2 else "k")
    return c.img


def floor_coral(variant):
    """Dark sea rock with little coral growths (red and pale orange), barnacles and tufts of
    sea grass; variant 1 a teal anemone, variant 2 bare rock with a crack."""
    c = Canvas(T, T)
    for y in range(T):
        for x in range(T):
            w = _w(x, y, 1, 1) + 0.6 * _w(x, y, 2, -3, 1.0)
            c.set(x, y, "F" if w > 1.0 else "5" if w < -1.0 else "f")
    if variant != 2:
        for x, y in ((3, 5), (4, 4), (4, 5), (5, 4)):
            c.set(x, y, "R")
        c.set(4, 3, "u")
        for x, y in ((12, 12), (12, 11), (13, 12)):
            c.set(x, y, "N")
        c.set(13, 11, "G")
        for x, y in ((9, 3), (10, 9)):
            c.set(x, y, "m")
    if variant == 1:
        for x, y in ((8, 11), (7, 10), (9, 10), (8, 9)):
            c.set(x, y, "a")
        c.set(8, 10, "A")
    if variant == 2:
        for x, y in ((5, 9), (6, 10), (7, 10), (8, 11)):
            c.set(x, y, "5")
    return c.img


# ------------------------------------------------------------------ walls

def barnacle_top(cracked=False):
    """Grey stone plates (lighter than the floor) crusted with barnacles and moss."""
    c = Canvas(T, T)
    basalt_cells(c, 31, 3, ["s", "T", "s"], seam="e")
    for x, y in ((3, 3), (4, 3), (11, 9), (12, 10), (6, 12)):
        c.set(x, y, "m")
    for x, y in ((13, 2), (14, 2), (13, 3), (2, 10)):
        c.set(x, y, "N")
    if cracked:
        for x, y in ((5, 5), (6, 6), (7, 6), (8, 7), (9, 8)):
            c.set(x, y, "e")
    return c.img


def barnacle_front(variant=0, top=barnacle_top):
    """The top on rows 0-4, a mossy lip, a dark stone face with seaweed hanging from the lip;
    variant 1 water running down, variant 2 cracked."""
    c = Canvas(T, T)
    c.img.paste(top().crop((0, 0, T, 5)), (0, 0))
    for x in range(T):
        c.set(x, 5, "N" if x % 3 else "n")
    for y in range(6, 15):
        for x in range(T):
            c.set(x, y, "g" if (x * 7 + y * 3) % 11 else "5")
    for x0, length in ((2, 4), (7, 6), (12, 3)):
        for y in range(6, 6 + length):
            c.set(x0 + (y % 3 == 0), y, "N" if y < 6 + length - 1 else "G")
    if variant == 1:
        for y in range(6, 15):
            c.set(10, y, "j" if y % 3 else "l")
    if variant == 2:
        for x, y in ((4, 8), (5, 9), (5, 10), (6, 11)):
            c.set(x, y, "o")
    for x in range(T):
        c.set(x, 15, "o")
    return c.img


def kelp_top(cracked=False):
    """Grey stone with kelp fronds lying across it."""
    c = Canvas(T, T)
    basalt_cells(c, 32, 3, ["s", "T", "s"], seam="e")
    for x in range(T):
        y = int(5 + 2 * math.sin(x / T * math.tau))
        c.set(x, y, "G")
        c.set(x, y + 1, "N")
    if cracked:
        for x, y in ((9, 9), (10, 10), (11, 10), (12, 11)):
            c.set(x, y, "e")
    return c.img


def kelp_front(variant=0):
    """The kelp top, then a thick curtain of kelp fronds hanging over a dark face (greens
    lit on the left); variant 1 water between the fronds, variant 2 a torn gap."""
    c = Canvas(T, T)
    c.img.paste(kelp_top().crop((0, 0, T, 5)), (0, 0))
    for y in range(5, 15):
        for x in range(T):
            frond = (x + int(1.2 * math.sin(y * 0.7 + x))) % 4
            k = "G" if frond == 0 else "N" if frond in (1, 2) else "n"
            if y > 12 and x % 2:
                k = "g"
            c.set(x, y, k)
    if variant == 1:
        for y in range(6, 15):
            c.set(7, y, "l" if y % 2 else "j")
    if variant == 2:
        for y in range(8, 14):
            for x in range(9, 12):
                c.set(x, y, "g")
    for x in range(T):
        c.set(x, 15, "o")
    return c.img


def coral_top(cracked=False):
    """Bleached coral: pale grey-white porous plates (clearly lighter than the floor) with a
    few living coral tips."""
    c = Canvas(T, T)
    basalt_cells(c, 33, 3, ["T", "m", "T"], seam="s")
    for y in range(T):
        for x in range(T):
            if (x * 5 + y * 7) % 9 == 0 and c.get(x, y) in ("T", "m"):
                c.set(x, y, "s")  # pores
    for x, y in ((4, 4), (12, 11)):
        c.set(x, y, "q")
        c.set(x + 1, y, "R")
    if cracked:
        for x, y in ((6, 6), (7, 7), (8, 7), (9, 8)):
            c.set(x, y, "e")
    return c.img


def coral_front(variant=0):
    c = Canvas(T, T)
    c.img.paste(barnacle_front(variant, top=coral_top), (0, 0))
    for x in range(T):
        c.set(x, 5, "m" if x % 3 else "T")
    for x, y in ((3, 8), (3, 9), (4, 9), (13, 11), (13, 12)):
        c.set(x, y, "R")
    return c.img


def coral_cover():
    """A broken column drum overgrown with barnacles (the cover slot)."""
    c = Canvas(T, T)
    c.img.paste(basalt_cover(), (0, 0))
    for x, y in ((5, 4), (9, 3), (6, 10), (10, 9)):
        c.set(x, y, "m")
    for x, y in ((8, 10), (8, 11)):
        c.set(x, y, "N")
    return c.img


# ------------------------------------------------------------------ backdrops

def _noise(x, y, seed):
    v = 0.0
    for i, f in enumerate((1, 2, 4)):
        a, b = x / N * math.tau * f, y / N * math.tau * f
        v += (math.sin(a + seed + i) * math.cos(b - seed * 0.7 + i) + math.sin(a + b + seed * 1.3)) / (i + 1)
    return v


def backdrop_abyss():
    """Looking down into the deep beside the ruins: near-black blue water, murk, faint light
    shafts slanting down from the top-left (ordered dither of deep blue), drifting bubbles."""
    c = Canvas(N, N)
    for y in range(N):
        for x in range(N):
            n = _noise(x, y, 2)
            c.set(x, y, "j" if n > 1.3 else "g" if n > 0 else "d")
            shaft = math.sin((x + y * 0.5) / N * math.tau * 3)
            if shaft > 0.85 and BAYER[y % 4][x % 4] < 5:
                c.set(x, y, "j")
    rnd = random.Random(9)
    for _ in range(14):
        x, y = rnd.randrange(N), rnd.randrange(N)
        c.set(x, y, "l")
        if rnd.random() < 0.5:
            c.set(x + 1, (y - 2) % N, "L")
    return c.img


def backdrop_city():
    """A sunken city far below: murky deep water with the dark silhouettes of drowned
    columns and broken arches, a few bubbles rising."""
    c = Canvas(N, N)
    for y in range(N):
        for x in range(N):
            n = _noise(x, y, 5)
            c.set(x, y, "g" if n > 0.4 else "d")
    rnd = random.Random(4)
    for i in range(5):  # columns
        x0 = i * 26 + rnd.randint(0, 6)
        top = rnd.randint(10, 60)
        h = rnd.randint(30, 60)
        for y in range(top, top + h):
            for x in range(x0, x0 + 6):
                c.set(x % N, y % N, "k" if x - x0 not in (0, 5) else "5" if x == x0 else "o")
        for x in range(x0 - 2, x0 + 8):  # capital
            c.set(x % N, top, "5")
            c.set(x % N, top + 1, "k")
        if i % 2 == 0:  # an arch to the next column
            for t in range(26):
                c.set((x0 + 3 + t) % N, (top - int(8 * math.sin(t / 26 * math.pi))) % N, "k")
    for _ in range(12):
        c.set(rnd.randrange(N), rnd.randrange(N), "j")
    for _ in range(8):
        c.set(rnd.randrange(N), rnd.randrange(N), "l")
    return c.img


# ------------------------------------------------------------------ round 2

def floor_sheet(variant):
    """A thin sheet of water over the stone floor: dark plates seen through deep blue water
    (stone shapes in the blue range), light ripple strokes on the surface; variant 1 a
    brighter reflection, variant 2 a leaf floating."""
    c = Canvas(T, T)
    basalt_cells(c, 34, 3, ["j", "5", "j"], seam="g")
    for x0, y, ln in ((2, 3, 3), (9, 6, 4), (5, 11, 3), (12, 13, 3)):
        for k in range(ln):
            c.set((x0 + k) % T, y, "l" if k != 1 else "L")
    if variant == 1:
        for x in range(6, 11):
            c.set(x, 9, "L" if x % 2 else "l")
    if variant == 2:
        for x, y in ((10, 2), (11, 2), (11, 3), (12, 3)):
            c.set(x, y, "G")
        c.set(12, 2, "V")
    return c.img


def floor_slate(variant):
    """Black wet slate: very dark plates (in the floor range) with long glossy glint
    streaks; variant 1 a puddle mirroring a pale light, variant 2 a crack."""
    c = Canvas(T, T)
    basalt_cells(c, 35, 2, ["5", "f"], seam="g")
    for x, y in ((3, 4), (4, 4), (5, 3), (11, 12), (12, 11), (13, 11)):
        c.set(x, y, "e")
    if variant == 1:
        for y in range(8, 11):
            for x in range(4, 11):
                if (x - 7) ** 2 / 10 + (y - 9.5) ** 2 / 2.5 <= 1:
                    c.set(x, y, "j")
        c.set(6, 9, "L")
        c.set(7, 9, "l")
    if variant == 2:
        for x, y in ((8, 2), (9, 3), (9, 4), (10, 5)):
            c.set(x, y, "g")
    return c.img


def floor_silt(variant):
    """Silt and slime: dark greenish-grey mud (moss and stone greys) with soft drift lines;
    variant 1 a drowned root, variant 2 a small puddle."""
    c = Canvas(T, T)
    for y in range(T):
        for x in range(T):
            w = _w(x, y, 1, 2) + 0.5 * _w(x, y, 3, -1, 0.7)
            c.set(x, y, "N" if w > 1.15 else "n" if w > 0.2 else "f" if w > -0.9 else "5")
    if variant == 1:
        for x in range(2, 13):
            c.set(x, int(9 + 1.5 * math.sin(x * 0.8)), "b")
        c.set(12, 8, "B")
    if variant == 2:
        for x, y in ((7, 5), (8, 5), (9, 5), (8, 4), (8, 6)):
            c.set(x, y, "j")
        c.set(8, 5, "l")
    return c.img


def floor_tidepool(variant):
    """Dark rock with small tide pools: teal-blue water with a pale rim, a pebble; variant 1
    a second pool, variant 2 a crab-sized shell."""
    c = Canvas(T, T)
    for y in range(T):
        for x in range(T):
            w = _w(x, y, 1, 1, 0.3) + 0.6 * _w(x, y, 2, -2)
            c.set(x, y, "F" if w > 1.0 else "5" if w < -1.0 else "f")

    def pool(cx, cy, rx, ry):
        for y in range(T):
            for x in range(T):
                d = ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2
                if d <= 1:
                    c.set(x, y, "a" if d < 0.35 else "j")
                elif d <= 1.5 and y < cy:
                    c.set(x, y, "e")
    pool(5, 5, 3.5, 2.2)
    if variant == 1:
        pool(11, 12, 3, 2)
    if variant == 2:
        for x, y in ((11, 11), (12, 11), (11, 12)):
            c.set(x, y, "u")
    c.set(12, 4, "e")
    return c.img


def slick_top(cracked=False):
    """Black-grey stone plates (as the fire walls, lighter than the floor) with slime and
    moss in the seams and wet glints."""
    c = Canvas(T, T)
    pts = voronoi(44, 3)
    for y in range(T):
        for x in range(T):
            ds = sorted((_wrap_d(x + 0.5, y + 0.5, px, py), i) for i, (px, py) in enumerate(pts))
            (d0, i0), (d1, _) = ds[0], ds[1]
            k = "N" if d1 - d0 < 0.8 else ("s" if i0 != 1 else "T")
            if k != "N" and (x * 5 + y * 3 + i0) % 13 == 0:
                k = "e"
            c.set(x, y, k)
    for x, y in ((4, 3), (11, 10)):
        c.set(x, y, "L")
    if cracked:
        for x, y in ((6, 6), (7, 7), (8, 7), (9, 8)):
            c.set(x, y, "e")
    return c.img


def slick_front(variant=0):
    """The slick top, a mossy lip, a black wet stone face with water trickling down from the
    lip (deep blue streaks with light-blue glints, a drop at the end); variant 1 a full
    stream, variant 2 cracked."""
    c = Canvas(T, T)
    c.img.paste(slick_top().crop((0, 0, T, 5)), (0, 0))
    for x in range(T):
        c.set(x, 5, "N" if x % 4 else "n")
    for y in range(6, 15):
        for x in range(T):
            c.set(x, y, "g" if (x * 7 + y * 3) % 11 else "5")
    for x0, length in ((2, 5), (7, 8), (12, 4)):
        for y in range(6, 6 + length):
            c.set(x0, y, "j")
        c.set(x0, 7, "l")
        c.set(x0, 6 + length, "L")
    if variant == 1:
        for y in range(6, 15):
            c.set(9, y, "l" if y % 3 else "L")
            c.set(10, y, "j")
    if variant == 2:
        for x, y in ((4, 8), (5, 9), (5, 10), (6, 11)):
            c.set(x, y, "o")
    for x in range(T):
        c.set(x, 15, "o")
    return c.img


# ------------------------------------------------------------------ round 3

def floor_calm_slate(variant):
    """Quiet dark slate: two close dark tones, seams barely darker, one small glint per tile;
    variant 1 a little puddle, variant 2 a hairline crack."""
    c = Canvas(T, T)
    pts = voronoi(36, 2)
    for y in range(T):
        for x in range(T):
            ds = sorted((_wrap_d(x + 0.5, y + 0.5, px, py), i) for i, (px, py) in enumerate(pts))
            (d0, i0), (d1, _) = ds[0], ds[1]
            c.set(x, y, "5" if d1 - d0 < 0.7 else ("f" if i0 == 0 else "5" if (x + y) % 7 == 0 else "f"))
    c.set(4, 4, "F")
    c.set(5, 4, "F")
    if variant == 1:
        for x in range(9, 13):
            c.set(x, 11, "j")
        c.set(10, 10, "j")
        c.set(11, 10, "j")
        c.set(10, 11, "l")
    if variant == 2:
        for x, y in ((2, 9), (3, 10), (4, 10), (5, 11)):
            c.set(x, y, "5")
    return c.img


def marble_top(cracked=False):
    """Weathered temple marble: a smooth pale grey surface (#767a8c) with soft wandering
    veins (#5d6072, a lighter #9aa2ad edge), seamless; no plates."""
    c = Canvas(T, T)
    for y in range(T):
        for x in range(T):
            v = math.sin(x / T * math.tau + 2 * math.sin(y / T * math.tau)) + 0.5 * math.sin(
                (x + 2 * y) / T * math.tau)
            k = "s" if abs(v) < 0.12 else "m" if 0.12 <= v < 0.3 else "T"
            c.set(x, y, k)
    if cracked:
        for x, y in ((4, 3), (5, 4), (6, 4), (7, 5), (8, 6)):
            c.set(x, y, "e")
    return c.img


def marble_front(variant=0):
    """Marble top, a pale lip, a dark stone face with a carved wave frieze (rows 7-9, teal)
    and below it the dark band of the old water line; variant 1 water seeping from the
    frieze, variant 2 cracked."""
    c = Canvas(T, T)
    c.img.paste(marble_top().crop((0, 0, T, 5)), (0, 0))
    for x in range(T):
        c.set(x, 5, "m" if x % 4 else "T")
    for y in range(6, 15):
        for x in range(T):
            c.set(x, y, "5" if y < 11 else "g")
    for x in range(T):  # wave frieze: a running spiral wave, period 8
        u = x % 8
        c.set(x, 7, "a" if u in (2, 3, 4) else "5")
        c.set(x, 8, "a" if u in (1, 5) else "n" if u in (2, 3, 4) else "5")
        c.set(x, 9, "a" if u in (0, 6, 7) else "5")
    for x in range(T):  # the water line
        c.set(x, 11, "n" if x % 3 else "N")
    if variant == 1:
        for y in range(10, 15):
            c.set(6, y, "j" if y % 2 else "l")
    if variant == 2:
        for x, y in ((11, 6), (12, 7), (12, 8), (13, 9), (13, 10)):
            c.set(x, y, "o")
    for x in range(T):
        c.set(x, 15, "o")
    return c.img


def brick_top(cracked=False):
    """Plain wet stone top, grey, a little moss (an honest, quiet wall top)."""
    c = Canvas(T, T)
    for y in range(T):
        for x in range(T):
            c.set(x, y, "T" if (x * 3 + y * 5) % 17 else "s")
    for x, y in ((12, 3), (13, 3), (12, 4)):
        c.set(x, y, "N")
    if cracked:
        for x, y in ((4, 6), (5, 7), (6, 7), (7, 8)):
            c.set(x, y, "s")
    return c.img


def brick_front(variant=0):
    """Old wet bricks: dark bricks with darker mortar, the old water line (a moss-dark band
    with a lighter tide mark above it), a tuft of moss; variant 1 water running down,
    variant 2 a missing brick."""
    c = Canvas(T, T)
    c.img.paste(brick_top().crop((0, 0, T, 5)), (0, 0))
    for x in range(T):
        c.set(x, 5, "s")
    for y in range(6, 15):
        for x in range(T):
            row = (y - 6) // 3
            mortar = (y - 6) % 3 == 2 or (x + (4 if row % 2 else 0)) % 8 == 7
            c.set(x, y, "k" if mortar else "5" if y < 10 else "g")
    for x in range(T):
        c.set(x, 10, "e" if x % 5 else "F")  # tide mark
        if c.get(x, 11) != "k":
            c.set(x, 11, "n")
    for x, y in ((3, 6), (4, 6), (3, 7)):
        c.set(x, y, "N")
    if variant == 1:
        for y in range(6, 15):
            c.set(11, y, "j" if y % 3 else "l")
    if variant == 2:
        for y in range(12, 14):
            for x in range(4, 7):
                c.set(x, y, "o")
    for x in range(T):
        c.set(x, 15, "o")
    return c.img


def backdrop_night_water():
    """A still black-blue water surface beside the ruins at night: deep dark blue and near
    black, soft moonlit ripple strokes (pale blue, short), a few lily pads with a pale
    flower. Seamless 128x128."""
    c = Canvas(N, N)
    for y in range(N):
        for x in range(N):
            n = _noise(x, y, 7)
            c.set(x, y, "j" if n > 1.2 else "g" if n > -0.2 else "d")
    rnd = random.Random(12)
    for _ in range(26):  # ripple strokes
        x, y, ln = rnd.randrange(N), rnd.randrange(N), rnd.randint(3, 6)
        for k in range(ln):
            c.set((x + k) % N, y, "l" if 0 < k < ln - 1 else "j")
        if rnd.random() < 0.3:
            c.set((x + ln // 2) % N, y, "L")
    for _ in range(5):  # lily pads
        cx, cy = rnd.randrange(N), rnd.randrange(N)
        for yy in range(-2, 3):
            for xx in range(-3, 4):
                if xx * xx / 9 + yy * yy / 4 <= 1 and not (xx > 0 and yy == 0):
                    c.set((cx + xx) % N, (cy + yy) % N, "N" if yy < 0 else "n")
        if rnd.random() < 0.6:
            c.set(cx % N, cy % N, "W")
            c.set((cx + 1) % N, cy % N, "p")
    return c.img


def backdrop_sunken_ruins():
    """Sunken ruins seen through murky water: fallen columns lying at angles, broken blocks
    and a sunken arch, all dim (dark greys under a deep blue cast), soft murk patches.
    Seamless 128x128."""
    c = Canvas(N, N)
    for y in range(N):
        for x in range(N):
            n = _noise(x, y, 8)
            c.set(x, y, "j" if n > 1.4 else "g" if n > 0.3 else "d")
    rnd = random.Random(21)
    for _ in range(6):  # fallen columns: long dim bars with fluting lines
        cx, cy = rnd.randrange(N), rnd.randrange(N)
        ang = rnd.uniform(0, math.pi)
        ln, w = rnd.randint(22, 40), rnd.randint(4, 6)
        for t in range(ln):
            for s_ in range(w):
                x = cx + math.cos(ang) * t - math.sin(ang) * (s_ - w / 2)
                y = cy + math.sin(ang) * t + math.cos(ang) * (s_ - w / 2)
                k = "F" if s_ == 0 else "g" if s_ == w - 1 else ("5" if s_ % 2 else "f")
                c.set(x % N, y % N, k)
    for _ in range(8):  # blocks
        bx, by = rnd.randrange(N), rnd.randrange(N)
        for yy in range(5):
            for xx in range(7):
                c.set((bx + xx) % N, (by + yy) % N, "f" if yy == 0 else "5")
    for _ in range(12):
        c.set(rnd.randrange(N), rnd.randrange(N), "j")
    return c.img


def backdrop_glow_abyss():
    """Looking down into a lightless deep: near-black blue, faint murk, and far below the
    soft lights of the deep: small glowing jellyfish (teal bell with a mint core and a few
    trailing dots) and drifting plankton specks. Seamless 128x128."""
    c = Canvas(N, N)
    for y in range(N):
        for x in range(N):
            n = _noise(x, y, 11)
            c.set(x, y, "g" if n > 0.9 else "d" if n > -0.8 else "o")
    rnd = random.Random(31)
    for _ in range(7):  # jellyfish
        cx, cy = rnd.randrange(N), rnd.randrange(N)
        big = rnd.random() < 0.4
        for dx in range(-2 - big, 3 + big):
            c.set((cx + dx) % N, cy, "a")
        for dx in range(-1 - big, 2 + big):
            c.set((cx + dx) % N, (cy - 1) % N, "a" if abs(dx) > 0 else "x")
        c.set(cx % N, (cy - 2 - big) % N, "a")
        for k in range(2, 6):
            if k % 2 == 0:
                c.set((cx - 1) % N, (cy + k) % N, "a")
                c.set((cx + 1) % N, (cy + k + 1) % N, "a")
        for dx in (-3, 3):  # a dim halo
            c.set((cx + dx + (1 if dx > 0 else -1) * big) % N, (cy - 1) % N, "j")
    for _ in range(40):  # plankton
        c.set(rnd.randrange(N), rnd.randrange(N), rnd.choice("jjjaA"))
    return c.img


def backdrop_waterfall():
    """The flood pouring into a void beside the ruins: curtains of falling water (vertical
    streaks of deep blue, blue and pale foam, broken), mist dots, dark gaps between the
    falls. Seamless 128x128 (streaks wrap top to bottom)."""
    c = Canvas(N, N)
    rnd = random.Random(41)
    for y in range(N):
        for x in range(N):
            c.set(x, y, "d")
    for _ in range(46):
        x = rnd.randrange(N)
        y0 = rnd.randrange(N)
        ln = rnd.randint(20, 70)
        k1 = rnd.choice(("j", "j", "l"))
        for t in range(ln):
            y = (y0 + t) % N
            c.set(x, y, k1 if t % 9 else "L")
            if rnd.random() < 0.5:
                c.set((x + 1) % N, y, "j")
    for _ in range(30):
        c.set(rnd.randrange(N), rnd.randrange(N), rnd.choice("lLA"))
    return c.img


def backdrop_rain():
    """Rain on a black water surface: near-black blue water, rain rings at every stage
    (a dot, a small ring, a wide faint ring) in blue and pale blue. Seamless 128x128."""
    c = Canvas(N, N)
    for y in range(N):
        for x in range(N):
            n = _noise(x, y, 13)
            c.set(x, y, "g" if n > 0.5 else "d")
    rnd = random.Random(51)
    for _ in range(36):
        cx, cy, r = rnd.randrange(N), rnd.randrange(N), rnd.choice((0, 2, 3, 5))
        if r == 0:
            c.set(cx, cy, "L")
            continue
        for a in range(0, 360, 12):
            x = cx + math.cos(math.radians(a)) * r
            y = cy + math.sin(math.radians(a)) * r * 0.55
            if r < 5 or a % 24 == 0:
                c.set(x % N, y % N, "l" if r < 5 else "j")
    return c.img


# ------------------------------------------------------------ shallow water

SHALLOW_FRAMES = 8
# Two drops per tile, landing four frames apart: x, y, frame offset.
DROPS = [(5, 5, 0), (12, 11, 4)]


def _slate_seam(x, y, pts):
    ds = sorted(_wrap_d(x + 0.5, y + 0.5, px, py) for px, py in pts)
    return ds[1] - ds[0] < 0.7


def _drop_ring(c, cx, cy, rad, key, dotted=False):
    """An ellipse (top-down, squashed 1.4 vertically) around a drop, wrapping at the tile edge."""
    for y in range(T):
        for x in range(T):
            dx = min(abs(x - cx), T - abs(x - cx))
            dy = min(abs(y - cy), T - abs(y - cy)) * 1.4
            if abs(math.hypot(dx, dy) - rad) < 0.55 and (not dotted or (x + y) % 2 == 0):
                c.set(x, y, key)


def shallow_water(frame=None):
    """Shallow water over the calm slate floor: dark blue with the slate seams under it.
    frame None is the still water; frames 0-7 loop: a drop falls, splashes, its ring spreads
    and fades, the second drop does the same four frames later."""
    c = Canvas(T, T)
    pts = voronoi(36, 2)  # the same seams as floor_calm_slate
    for y in range(T):
        for x in range(T):
            c.set(x, y, "g" if _slate_seam(x, y, pts) else "j")
    if frame is None:
        return c.img
    for cx, cy, off in DROPS:
        t = (frame - off) % SHALLOW_FRAMES
        if t == 0:
            c.set(cx, (cy - 2) % T, "L")
        elif t == 1:
            c.set(cx, cy, "A")
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                c.set((cx + dx) % T, (cy + dy) % T, "L")
        elif t == 2:
            for dx, dy in ((-1, -1), (0, -1), (1, -1), (-2, 0), (2, 0), (-1, 1), (0, 1), (1, 1)):
                c.set((cx + dx) % T, (cy + dy) % T, "L")
        elif t == 3:
            _drop_ring(c, cx, cy, 2.5, "L")
        elif t == 4:
            _drop_ring(c, cx, cy, 3.5, "l")
        elif t == 5:
            _drop_ring(c, cx, cy, 4.5, "l", dotted=True)
    return c.img


def shallow_strip():
    out = Canvas(T * SHALLOW_FRAMES, T).img
    for f in range(SHALLOW_FRAMES):
        out.paste(shallow_water(f), (f * T, 0))
    return out


SETS = {
    "1": (floor_seabed, barnacle_top, barnacle_front),
    "2": (floor_algae, kelp_top, kelp_front),
    "3": (floor_mosaic, coral_top, coral_front),
    "4": (floor_coral, barnacle_top, barnacle_front),
    "R1": (floor_sheet, slick_top, slick_front),
    "R2": (floor_slate, slick_top, slick_front),
    "R3": (floor_silt, slick_top, slick_front),
    "R4": (floor_tidepool, slick_top, slick_front),
    "M": (floor_calm_slate, marble_top, marble_front),
    "K": (floor_calm_slate, brick_top, brick_front),
}
BACKDROPS = {"1": backdrop_abyss, "2": backdrop_city, "3": backdrop_abyss, "4": backdrop_city}


def atlas_set(name):
    fl, top, front = SETS[name]
    tiles = [fl(0), fl(1), fl(2), front(0), top(), coral_cover(), front(2), top(cracked=True), front(1), top()]
    out = Canvas(T * len(tiles), T).img
    for i, t in enumerate(tiles):
        out.paste(t, (i * T, 0))
    return out


def floor_plate():
    """The flooded floor plate (row 1 of ui/floor_plates.png, 64x16) in the v2 look: a pale
    temple marble rim, a dark face, the teal wave frieze along the bottom with the water
    line under it, blue diamonds as the end ornaments; the title area x 12-51, y 5-10
    stays plain."""
    c = Canvas(64, 16)
    for y in range(2, 14):
        for x in range(2, 62):
            if x in (2, 61) and y in (2, 13):
                continue
            k = "5"
            if y == 2 or x == 2:
                k = "m"
            elif y == 3:
                k = "T"
            elif x == 61:
                k = "g"
            c.set(x, y, k)
    for x in range(3, 61):
        c.set(x, 4, "s")
        u = x % 8
        c.set(x, 11, "a" if u in (2, 3, 4) else "5")
        c.set(x, 12, "a" if u in (1, 5) else "n" if u in (2, 3, 4) else "5")
        c.set(x, 13, "N" if x % 3 else "n")
    for cx in (7, 56):
        for dx, dy in ((0, -2), (-1, -1), (0, -1), (1, -1), (-2, 0), (-1, 0), (1, 0), (2, 0), (-1, 1), (0, 1),
                       (1, 1), (0, 2)):
            c.set(cx + dx, 7 + dy, "l")
        c.set(cx, 7, "A")
        c.set(cx - 1, 6, "L")
    c.outline()
    return c.img


# The author's choice (2026-12-08): calm slate floor, temple marble walls with the wave
# frieze, the glowing abyss backdrop.
CHOSEN = "M"


def main():
    if sys.argv[1:] == ["--apply"]:
        from PIL import Image
        atlas_set(CHOSEN).save("assets/art/tiles/flooded_tiles_atlas.png")
        backdrop_glow_abyss().save("assets/art/tiles/flooded_backdrop.png")
        plates = Image.open("assets/art/ui/floor_plates.png").convert("RGBA")
        plates.paste(Image.new("RGBA", (64, 16)), (0, 16))
        plates.paste(floor_plate(), (0, 16))
        plates.save("assets/art/ui/floor_plates.png")
        print("flooded style v2 applied: flooded_tiles_atlas.png, flooded_backdrop.png, floor_plates.png row 1")
        return
    if sys.argv[1:] == ["--apply-shallow"]:
        from PIL import Image
        shallow_strip().save("assets/art/tiles/flooded_shallow.png")
        hz = Image.open("assets/art/tiles/flooded_hazards.png").convert("RGBA")
        hz.paste(shallow_water(), (2 * T, 0))
        hz.save("assets/art/tiles/flooded_hazards.png")
        print("shallow water applied: flooded_shallow.png (8 frames), flooded_hazards.png slot 2")
        return
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    for name in SETS:
        atlas_set(name).save(os.path.join(out, f"flooded_tiles_atlas_{name}.png"))
    backdrop_abyss().save(os.path.join(out, "flooded_backdrop_abyss.png"))
    backdrop_city().save(os.path.join(out, "flooded_backdrop_city.png"))
    backdrop_night_water().save(os.path.join(out, "flooded_backdrop_night.png"))
    backdrop_sunken_ruins().save(os.path.join(out, "flooded_backdrop_sunken.png"))
    backdrop_glow_abyss().save(os.path.join(out, "flooded_backdrop_glow.png"))
    backdrop_waterfall().save(os.path.join(out, "flooded_backdrop_waterfall.png"))
    backdrop_rain().save(os.path.join(out, "flooded_backdrop_rain.png"))
    print("flooded v2 written to", out)


if __name__ == "__main__":
    main()
