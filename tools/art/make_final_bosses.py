"""Batch 19, the four final bosses: effects drawn in code (the bosses themselves come from
PixelLab, tools/art/finish_final_bosses.py). Colours: the 32-colour palette
(tools/art/make_batch15.py PAL keys). All strips are frames in a row.

Abyss Siren (flooded):
  fx/water_beam.png       16x8 x 4, loop, seamless left-right; tile along x, rotate for the
                          direction (like sun_beam)
  fx/water_beam_warn.png  16x8 x 2, loop, a thin blinking line (like sun_beam_warn)
  fx/water_beam_hit.png   16x16 x 4, loop, centre (8, 8): the beam bursting on a wall
  fx/whirlpool_warn.png   32x32 x 4, loop, centre (16, 16): ripples circling on the floor
  fx/whirlpool.png        32x32 x 4, loop, centre (16, 16): a spinning whirlpool, reach 14 x 11

Later parts (batches 19-21): the docstring of each make_* function and docs/art-assets.md
list their files.

Run from the project root: python tools/art/make_final_bosses.py [part ...] (parts: the keys
of PARTS at the end; no argument: all of them).
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
from make_batch15 import Canvas, strip  # noqa: E402

FX = "assets/art/fx"


# ------------------------------------------------------------------ Abyss Siren

def water_beam(frame):
    """A piece of the water jet, seamless left-right: a white-foam core, light blue and teal
    water, blue edges; foam knots run along it (4 px per frame, period 8)."""
    c = Canvas(16, 8)
    for x in range(16):
        t = (x + frame * 4) % 8
        wob = 1 if t in (0, 1) else 0
        for y, k in ((1 - wob, "l"), (1, "L"), (2, "A"), (3, "W"), (4, "W"), (5, "A"), (6, "L"), (6 + wob, "l")):
            c.set(x, y, k)
        if t == 4:
            c.set(x, 2, "W")
            c.set(x, 5, "W")
        if t == 6:
            c.set(x, 3, "A")
    return c.img


def water_beam_warn(frame):
    """A thin line of glinting water drops, blinking: solid on frame 0, dashed on 1."""
    c = Canvas(16, 8)
    for x in range(16):
        if frame == 0 or x % 4 < 2:
            c.set(x, 3, "L" if frame == 0 else "a")
            c.set(x, 4, "A" if frame == 0 else "L")
    return c.img


def water_beam_hit(frame):
    """The jet bursting on a wall, loop of 4: a white foam core, a splash crown whose rays
    flicker between straight and diagonal, drops thrown back. Centre (8, 8)."""
    c = Canvas(16, 16)
    core = (3.2, 4.2, 3.6, 4.6)[frame]
    rnd = random.Random(41 + frame)
    for y in range(16):
        for x in range(16):
            d = math.hypot(x + 0.5 - 8, y + 0.5 - 8)
            if d <= core:
                c.set(x, y, "W" if d < core - 2.2 else "A" if d < core - 1 else "L")
    rays = ((1, 0), (-1, 0), (0, 1), (0, -1)) if frame % 2 == 0 else ((1, 1), (-1, -1), (1, -1), (-1, 1))
    reach = 6 + frame % 2
    for dx, dy in rays:
        for t in range(int(core), reach + 1):
            c.set(8 + dx * t, 8 + dy * t, "A" if t < reach - 1 else "L")
    for _ in range(4):
        a = rnd.uniform(0, math.tau)
        rr = rnd.uniform(5, 7)
        c.set(8 + math.cos(a) * rr, 8 + math.sin(a) * rr, rnd.choice("LAl"))
    return c.img


RX, RY = 14.0, 11.0  # whirlpool reach, squashed for the top-down floor


def _polar(x, y):
    u, v = (x + 0.5 - 16) / RX, (y + 0.5 - 16) / RY
    return math.hypot(u, v), math.atan2(v, u)


def whirlpool(frame):
    """A spinning whirlpool, loop of 4: three foam arms spiral into a dark eye; the water
    between the arms is deep blue, lighter towards the rim; a foam rim at the edge. The
    arms turn 30 degrees per frame (three arms: a full period is 120 degrees = 4 frames)."""
    c = Canvas(32, 32)
    spin = frame * math.tau / 12
    for y in range(32):
        for x in range(32):
            r, a = _polar(x, y)
            if r > 1.0:
                continue
            s = math.cos(3 * (a - spin) + r * 7.0)
            if r < 0.16:
                k = "o"
            elif r < 0.3:
                k = "j" if s < 0.5 else "l"
            elif r > 0.88:
                k = "A" if s > -0.2 else "L"
            elif s > 0.72:
                k = "W" if r > 0.45 else "A"
            elif s > 0.25:
                k = "L"
            elif s > -0.4:
                k = "l"
            else:
                k = "j"
            c.set(x, y, k)
    # bubbles riding the arms
    for i in range(3):
        a = spin + i * math.tau / 3 + 0.9
        c.set(16 + math.cos(a) * RX * 0.62, 16 + math.sin(a) * RY * 0.62, "W")
    c.outline()
    return c.img


def whirlpool_warn(frame):
    """The floor starts to turn: two broken ripple rings (outer and inner) circling in
    opposite ways, a few bubbles; the dashes move 30 degrees per frame. No fill, so the
    floor shows through. Centre (16, 16)."""
    c = Canvas(32, 32)
    spin = frame * math.tau / 12
    for y in range(32):
        for x in range(32):
            r, a = _polar(x, y)
            outer = abs(r - 0.86) < 0.075
            inner = abs(r - 0.5) < 0.08
            if outer and math.cos(3 * (a - spin)) > -0.3:
                c.set(x, y, "A" if math.cos(3 * (a - spin)) > 0.6 else "L")
            elif inner and math.cos(3 * (a + spin) + 1.0) > 0.0:
                c.set(x, y, "L" if math.cos(3 * (a + spin) + 1.0) > 0.6 else "l")
    for i in range(3):
        a = -spin * 2 + i * math.tau / 3
        c.set(16 + math.cos(a) * RX * 0.25, 16 + math.sin(a) * RY * 0.25, "A")
    return c.img


def tide_wall(frame):
    """A segment of the rolling tide wall, 16x16, loop of 4, seamless top to bottom (the
    wall is a column of these across the room and rolls right). Thin trailing water on the
    left, deep blue body, lighter water, a foaming crest on the right edge that undulates;
    the foam pattern runs down 4 px per frame. No outline (segments join)."""
    c = Canvas(16, 16)
    for y in range(16):
        ph = (y + frame * 4) % 16
        edge = 13 + round(math.sin(ph / 16 * math.tau) * 1.2)
        tail = 1 + round(math.sin((ph + 5) / 16 * math.tau * 2) * 1)
        for x in range(tail, edge + 1):
            if x <= tail + 1:
                k = "j" if (x + ph) % 2 else "l"
            elif x < edge - 5:
                k = "l" if (x + ph) % 5 else "L"
            elif x < edge - 2:
                k = "L"
            elif x < edge:
                k = "A"
            else:
                k = "W"
            c.set(x, y, k)
        if ph in (2, 9):  # spray thrown ahead of the crest
            c.set(edge + 2, y, "A")
        if ph in (5, 12):
            c.set(edge - 3, y, "W")  # foam streak riding the face
    return c.img


def tide_wall_warn(frame):
    """Where the tide wall will rise, 16x16, 2 frames: a dark wet streak along the floor
    (ordered half-checker of deep blue), bubbles that pop and move; seamless top to bottom."""
    c = Canvas(16, 16)
    bayer = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
    for y in range(16):
        for x in range(3, 13):
            if bayer[y % 4][x % 4] < (9 if 5 <= x <= 10 else 5):
                c.set(x, y, "l" if 6 <= x <= 9 and bayer[y % 4][x % 4] < 3 else "j")
    bubbles = ((5, 2), (9, 6), (7, 11), (10, 14)) if frame == 0 else ((6, 4), (8, 9), (5, 13), (10, 1))
    for x, y in bubbles:
        c.set(x, y, "A")
        c.set(x + 1, y, "L")
    return c.img


def song_ring(frame):
    """The Siren's song, 32x32, loop of 4: a thin ring of sound-wave arcs (broken pale cyan
    strokes, a fainter teal ring inside) with three outlined music notes just outside it;
    arcs and notes turn 30 degrees per frame and the ring breathes. The code scales it
    from 240 px down to the centre. Centre (16, 16)."""
    c = Canvas(32, 32)
    spin = frame * math.tau / 12
    r0 = (10.0, 10.5, 11.0, 10.5)[frame]
    for y in range(32):
        for x in range(32):
            dx, dy = x + 0.5 - 16, y + 0.5 - 16
            d = math.hypot(dx, dy)
            a = math.atan2(dy, dx) - spin
            if abs(d - r0) < 0.7 and math.cos(6 * a) > -0.1:
                c.set(x, y, "A" if math.cos(6 * a) > 0.6 else "L")
            elif abs(d - (r0 - 3)) < 0.55 and math.cos(6 * a + 1.5) > 0.5:
                c.set(x, y, "a")
    notes = Canvas(32, 32)

    def note(cx, cy):
        cx, cy = int(round(cx)), int(round(cy))
        for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):  # head
            notes.set(cx + dx, cy + dy, "W")
        for t in range(1, 5):  # stem
            notes.set(cx + 1, cy - t, "W")
        notes.set(cx + 2, cy - 4, "A")  # flag
        notes.set(cx + 3, cy - 3, "A")
    for i in range(3):
        a = spin + i * math.tau / 3 + 0.5
        note(16 + math.cos(a) * r0 - 1, 16 + math.sin(a) * r0 + 1)
    notes.outline()
    c.img.alpha_composite(notes.img)
    return c.img


def make_siren_attacks():
    strip([tide_wall(i) for i in range(4)]).save(f"{FX}/tide_wall.png")
    strip([tide_wall_warn(i) for i in range(2)]).save(f"{FX}/tide_wall_warn.png")
    strip([song_ring(i) for i in range(4)]).save(f"{FX}/song_ring.png")
    print("siren attack fx done")


def make_siren():
    strip([water_beam(i) for i in range(4)]).save(f"{FX}/water_beam.png")
    strip([water_beam_warn(i) for i in range(2)]).save(f"{FX}/water_beam_warn.png")
    strip([water_beam_hit(i) for i in range(4)]).save(f"{FX}/water_beam_hit.png")
    strip([whirlpool_warn(i) for i in range(4)]).save(f"{FX}/whirlpool_warn.png")
    strip([whirlpool(i) for i in range(4)]).save(f"{FX}/whirlpool.png")
    print("siren fx done")


# ------------------------------------------------------------------ Flame Smith

def _rot_rect(c, cx, cy, hw, hh, ang, key_fn):
    """Fill a rectangle of half sizes hw x hh rotated by ang around (cx, cy); key_fn(u, v)
    gets the local coordinates (u along the length, v across) and returns a key."""
    ca, sa = math.cos(ang), math.sin(ang)
    r = int(math.ceil(math.hypot(hw, hh))) + 1
    for y in range(int(cy) - r, int(cy) + r + 1):
        for x in range(int(cx) - r, int(cx) + r + 1):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            u, v = dx * ca + dy * sa, -dx * sa + dy * ca
            if abs(u) <= hw and abs(v) <= hh:
                c.set(x, y, key_fn(u, v))


def ingot(frame):
    """A red-hot ingot thrown at the player, loop of 4: a short bar tumbling (45 degrees per
    frame), white-gold heart, orange and red edges, sparks and a smoke-dark trail behind it
    (it flies right). Centre (8, 8)."""
    c = Canvas(16, 16)
    rnd = random.Random(7 + frame)
    for i in range(3):  # sparks trailing behind (left)
        c.set(2 + i * 2 + rnd.randint(-1, 1), 8 + rnd.randint(-3, 3), rnd.choice("YZq"))

    def key(u, v):
        if abs(u) > 3.2 or abs(v) > 1.6:
            return "R" if v > 0 else "q"
        if abs(u) < 1.6 and abs(v) < 0.8:
            return "W"
        return "Z" if v < 0.3 else "Y"
    _rot_rect(c, 9, 8, 4.0, 2.4, frame * math.pi / 4, key)
    c.outline()
    return c.img


def ingot_hit(frame):
    """The ingot bursting on impact, 5 frames once: a white-gold flash, then molten drops and
    sparks flying out, then a few cooling embers on the floor. Centre (16, 16)."""
    c = Canvas(32, 32)
    rnd = random.Random(99)
    drops = [(rnd.uniform(0, math.tau), rnd.uniform(0.6, 1.0)) for _ in range(14)]
    if frame <= 1:
        r0 = (4.5, 7.0)[frame]
        for y in range(32):
            for x in range(32):
                d = math.hypot(x + 0.5 - 16, y + 0.5 - 16)
                if d <= r0:
                    c.set(x, y, "W" if d < r0 - 3 else "Z" if d < r0 - 1.5 else "Y")
    reach = (5, 9, 12, 14, 14)[frame]
    for a, s in drops:
        r = reach * s
        x, y = 16 + math.cos(a) * r, 16 + math.sin(a) * r * 0.8
        if frame < 4:
            k = ("Z", "Y", "q", "R")[frame]
            c.set(x, y, k)
            if frame in (1, 2):  # a streak back towards the centre
                c.set(16 + math.cos(a) * (r - 1.5), 16 + math.sin(a) * (r - 1.5) * 0.8, "Y" if frame == 1 else "q")
        elif s > 0.8:
            c.set(x, y, "R")
    if frame >= 2:  # the flattened lump in the middle
        for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (1, 1), (-1, 1)):
            c.set(16 + dx, 16 + dy, ("Y", "q", "R")[frame - 2] if (dx, dy) == (0, 0) else ("q", "R", "r")[frame - 2])
    if frame < 4:
        c.outline()
    return c.img


def anvil(hot=0):
    """The smith's anvil, an arena prop seen from above: steel top face with the horn to
    the left, dark waist, a wooden stump with iron bands. hot = 0: cold; 1-4: red-hot, the
    face glowing white-gold to red and pulsing, sparks and shimmer rising (loop of 4).
    Bottom row 30, shadow row 31."""
    c = Canvas(32, 32)
    pulse = (0, 1, 2, 1)[hot - 1] if hot else 0
    for x in range(8, 24):  # shadow
        c.set(x, 31, "d")
    for x in range(6, 26):
        c.set(x, 30, "d")
    # stump: top ellipse ring hidden by the anvil, front face with bark and an iron band
    for y in range(22, 30):
        for x in range(9, 23):
            k = "c" if x < 11 else "b" if x > 20 else "B"
            if y in (25, 26):
                k = "m" if x < 11 else "s" if x > 20 else "T"
            c.set(x, y, k)
    # waist
    for y in range(17, 22):
        for x in range(13, 19):
            c.set(x, y, "s" if x == 13 else "g")
    # body front face
    for y in range(14, 17):
        for x in range(7, 26):
            c.set(x, y, "T" if y == 14 else "s")
    # top face
    face = {0: ("w", "m", "T"), 1: ("W", "Z", "Y"), 2: ("W", "W", "Z"), 3: ("Z", "Y", "q")}
    hi, mid, lo = face[0 if not hot else 1 + pulse]
    for y in range(9, 14):
        for x in range(7, 27):
            c.set(x, y, hi if (y == 9 or x == 7) else lo if (y == 13 or x == 26) else mid)
    # horn to the left, tapering
    for i, (y0, y1) in enumerate(((10, 13), (10, 13), (11, 13), (11, 12), (11, 12), (12, 12))):
        x = 6 - i
        for y in range(y0, y1 + 1):
            c.set(x, y, hi if y == y0 else (lo if y == y1 else mid))
    if hot:  # front face heated too, sparks and shimmer
        for x in range(7, 26):
            c.set(x, 14, "q")
            c.set(x, 15, "R" if (x + pulse) % 3 else "q")
        rnd = random.Random(hot)
        for _ in range(4):
            c.set(rnd.randint(8, 24), rnd.randint(2, 7), rnd.choice("YZq"))
    c.outline(skip=("d",))
    return c.img


def make_smith():
    strip([ingot(i) for i in range(4)]).save(f"{FX}/ingot.png")
    strip([ingot_hit(i) for i in range(5)]).save(f"{FX}/ingot_hit.png")
    anvil(0).save("assets/art/level/anvil.png")
    strip([anvil(i) for i in range(1, 5)]).save("assets/art/level/anvil_hot.png")
    print("smith fx done")


# ------------------------------------------------------------------ Drowned King

def _seg_dist(px, py, ax, ay, bx, by):
    vx, vy = bx - ax, by - ay
    t = max(0.0, min(1.0, ((px - ax) * vx + (py - ay) * vy) / (vx * vx + vy * vy)))
    return math.hypot(px - ax - t * vx, py - ay - t * vy)


def _anchor_segments():
    """The anchor in local coordinates, ring up (-y): shank, stock, curved arms, flukes."""
    segs = [((0, -7), (0, 7)), ((-4, -5), (4, -5))]
    pts = [(-7 * math.cos(t), 3.5 + 4 * math.sin(t)) for t in [i * math.pi / 8 for i in range(9)]]
    segs += [(pts[i], pts[i + 1]) for i in range(8)]
    segs += [((-7, 3.5), (-8.5, 1.5)), ((-7, 3.5), (-5, 2.2)), ((7, 3.5), (8.5, 1.5)), ((7, 3.5), (5, 2.2))]
    return segs


def anchor(frame):
    """The king's anchor thrown on its chain, 24x24, loop of 4: rusted iron with a light
    steel edge, the ring on top, spinning 90 degrees per frame (it flies right; the code
    draws the chain from the king to the ring). Centre (12, 12)."""
    c = Canvas(24, 24)
    segs = _anchor_segments()
    ang = frame * math.pi / 2
    ca, sa = math.cos(ang), math.sin(ang)
    rnd = random.Random(5)
    rust = {(rnd.randint(-8, 8), rnd.randint(-8, 8)) for _ in range(30)}
    for y in range(24):
        for x in range(24):
            dx, dy = x + 0.5 - 12, y + 0.5 - 12
            u, v = dx * ca + dy * sa, -dx * sa + dy * ca  # back to local
            d = min(_seg_dist(u, v, *a, *b) for a, b in segs)
            ring = abs(math.hypot(u, v + 8.6) - 1.6)
            if d <= 1.25 or ring <= 0.7:
                if (round(u), round(v)) in rust and d > 0.5:
                    k = "c"
                elif d <= 0.45 or ring <= 0.3:
                    k = "m"
                elif dx + dy < 0:
                    k = "T"
                else:
                    k = "s"
                c.set(x, y, k)
    c.outline()
    return c.img


def chain(frame=0):
    """A piece of the anchor chain, 16x8, seamless left-right: a link seen face-on (an oval
    with a hole) then one seen edge-on (a bar); tile along x and rotate for the direction.
    Centre line rows 3-4."""
    c = Canvas(16, 8)
    for y in range(8):
        for x in range(16):
            u, v = (x + 0.5 - 4) / 4.4, (y + 0.5 - 4) / 2.9
            r = math.hypot(u, v)
            if 0.55 <= r <= 1.0:
                c.set(x, y, "m" if v < -0.2 else "T" if v < 0.4 else "s")
    for x in range(7, 16):
        c.set(x, 3, "m")
        c.set(x, 4, "s")
    c.set(16, 3, "m")
    c.outline()
    return c.img


def anchor_hit(frame):
    """The anchor striking the floor, 5 frames once: a white flash and a star of cracks,
    stone chips and a splash crown of sea water flying out, then the cracks stay and fade.
    Centre (16, 16)."""
    c = Canvas(32, 32)
    rnd = random.Random(31)
    cracks = []
    for i in range(6):
        a = i * math.tau / 6 + rnd.uniform(-0.3, 0.3)
        pts, r = [(16.0, 16.0)], 0.0
        while r < 12:
            r += rnd.uniform(2, 3.5)
            a += rnd.uniform(-0.4, 0.4)
            pts.append((16 + math.cos(a) * r, 16 + math.sin(a) * r * 0.75))
        cracks.append(pts)
    reach = (6, 9, 12, 12, 12)[frame]
    for pts in cracks:
        for (ax, ay), (bx, by) in zip(pts, pts[1:]):
            if math.hypot(ax - 16, ay - 16) > reach:
                break
            n = int(max(abs(bx - ax), abs(by - ay))) + 1
            for t in range(n + 1):
                x, y = ax + (bx - ax) * t / n, ay + (by - ay) * t / n
                c.set(x, y, "o" if frame < 4 else "g")
                if frame < 2:  # sea water seeping into the fresh cracks
                    c.set(x + 1, y, "A" if frame == 0 else "L")
    if frame <= 1:
        r0 = (4.0, 3.0)[frame]
        for y in range(32):
            for x in range(32):
                d = math.hypot(x + 0.5 - 16, y + 0.5 - 16)
                if d <= r0:
                    c.set(x, y, "W" if d < r0 - 1.5 else "A")
    if 1 <= frame <= 3:
        for i in range(12):
            a = i * math.tau / 12 + 0.2
            r = (0, 6, 10, 13)[frame] + (i % 3)
            x, y = 16 + math.cos(a) * r, 16 + math.sin(a) * r * 0.75 - (3 - frame)
            c.set(x, y, ("L", "A", "W")[i % 3] if i % 2 else ("T", "s", "m")[i % 3])
            if frame == 1 and i % 2:
                c.set(x, y - 1, "A")
    return c.img


def make_king():
    strip([anchor(i) for i in range(4)]).save(f"{FX}/anchor.png")
    chain().save(f"{FX}/anchor_chain.png")
    strip([anchor_hit(i) for i in range(5)]).save(f"{FX}/anchor_hit.png")
    print("king fx done")


# ------------------------------------------------------------------ Ifrit

def _flame_edge(x, frame, phase):
    """Height (0-2) of the flame tongues licking off a beam edge, period 16 px, moving
    4 px per frame."""
    t = (x + frame * 4) / 16 * math.tau
    return 1 + math.sin(2 * t + phase) * 0.6 + math.sin(3 * t + phase * 2) * 0.5


def fire_beam(frame):
    """A piece of the fire beam, seamless left-right: a gold-white core, orange and red
    flame with tongues licking off both edges, moving along it."""
    c = Canvas(16, 8)
    for x in range(16):
        top = 2 - int(round(_flame_edge(x, frame, 0.0)))
        bot = 5 + int(round(_flame_edge(x, frame, 2.1)))
        for y in range(max(0, top), min(7, bot) + 1):
            if y in (3, 4):
                k = "W" if (x + frame * 4) % 8 in (2, 3) else "Z"
            elif y in (2, 5):
                k = "Y"
            else:
                k = "q" if y in (1, 6) else "R"
            c.set(x, y, k)
    return c.img


def fire_beam_warn(frame):
    """A thin smouldering line, blinking: solid on frame 0, dashed on 1."""
    c = Canvas(16, 8)
    for x in range(16):
        if frame == 0 or x % 4 < 2:
            c.set(x, 3, "q" if frame == 0 else "R")
            c.set(x, 4, "Y" if frame == 0 else "q")
    return c.img


def fire_beam_hit(frame):
    """Where the fire beam meets a wall, loop of 4: a white-gold heart, a ragged ball of
    flame with tongues licking out and up, embers. Centre (8, 8)."""
    c = Canvas(16, 16)
    rnd = random.Random(61 + frame)
    for y in range(16):
        for x in range(16):
            dx, dy = x + 0.5 - 8, y + 0.5 - 8
            a = math.atan2(dy, dx)
            rim = 4.6 + math.sin(5 * a + frame * 1.7) * 1.3 + (1.2 if dy < 0 else 0) * max(0, -dy / 8) * 2
            d = math.hypot(dx, dy)
            if d <= rim:
                k = "W" if d < 1.6 else "Z" if d < rim - 2.4 else "Y" if d < rim - 1.2 else "q"
                c.set(x, y, k)
    for _ in range(3):
        a = rnd.uniform(-math.pi, 0)
        rr = rnd.uniform(6, 7.5)
        c.set(8 + math.cos(a) * rr, 8 + math.sin(a) * rr, rnd.choice("YqR"))
    return c.img


def make_ifrit():
    strip([fire_beam(i) for i in range(4)]).save(f"{FX}/fire_beam.png")
    strip([fire_beam_warn(i) for i in range(2)]).save(f"{FX}/fire_beam_warn.png")
    strip([fire_beam_hit(i) for i in range(4)]).save(f"{FX}/fire_beam_hit.png")
    print("ifrit fx done")


# ------------------------------------------------------------------ Ghost Knight (batch 20)

def ghost_blade(frame):
    """A spectral sword blade flying right, loop of 4: a white edge, pale cyan body, a dark
    blue fuller line, a short crossguard stub at the back, and a mist trail behind that
    flickers. Centre (8, 8)."""
    c = Canvas(16, 16)
    rnd = random.Random(70 + frame)
    for i in range(5):  # mist trail (left)
        x = 1 + i + rnd.randint(0, 1)
        c.set(x, 8 + rnd.randint(-1, 1), "a" if i < 3 else "A")
    for x in range(5, 15):
        tip = x >= 13
        c.set(x, 7, "W")
        if not tip or x == 13:
            c.set(x, 8, "A" if x % 3 else "L")
            c.set(x, 9, "a")
    c.set(15, 8, "W")
    c.set(14, 8, "W")
    for y in (5, 6, 10, 11):  # crossguard stub
        c.set(5, y, "L")
    c.set(4, 8, "L")
    if frame % 2:
        c.set(10, 6, "W")
    c.outline()
    return c.img


def ghost_blade_hit(frame):
    """The blade shattering into ghost light, 4 frames once: a white-cyan flash, shards
    flying out, then fading wisps. Centre (8, 8)."""
    c = Canvas(16, 16)
    rnd = random.Random(80)
    shards = [(rnd.uniform(0, math.tau), rnd.uniform(0.7, 1.0)) for _ in range(7)]
    if frame < 2:
        r0 = (3.0, 2.0)[frame]
        for y in range(16):
            for x in range(16):
                d = math.hypot(x + 0.5 - 8, y + 0.5 - 8)
                if d <= r0:
                    c.set(x, y, "W" if d < r0 - 1 else "A")
    reach = (3, 5, 6.5, 7.5)[frame]
    for a, s in shards:
        r = reach * s
        k = ("W", "A", "L", "a")[frame]
        c.set(8 + math.cos(a) * r, 8 + math.sin(a) * r, k)
        if frame in (1, 2):
            c.set(8 + math.cos(a) * (r - 1), 8 + math.sin(a) * (r - 1), "a" if frame == 2 else "L")
    return c.img


def ghost_charge_trail(frame):
    """What the knight leaves behind while charging, 32x16, 4 frames once: a streak of pale
    cyan mist with a bright core, fraying into wisps and fading. Drawn for a charge to the
    right (the streak's head on the right); rotate for the direction. Centre (16, 8)."""
    c = Canvas(32, 16)
    rnd = random.Random(90)
    width = (5, 4, 3, 2)[frame]
    for x in range(32):
        t = x / 31  # 0 tail .. 1 head
        if frame >= 2 and rnd.random() < 0.25 * frame:
            continue
        half = width * (0.35 + 0.65 * t) / 2
        wob = math.sin(x * 0.7 + frame) * 0.8
        for y in range(16):
            d = abs(y + 0.5 - 8 - wob)
            if d <= half:
                core = d < half * 0.4
                if frame == 0:
                    k = "W" if core else "A"
                elif frame == 1:
                    k = "A" if core else "L"
                elif frame == 2:
                    k = "L" if core else "a"
                else:
                    k = "a"
                c.set(x, y, k)
    for _ in range(6 - frame):  # wisps
        x = rnd.randint(0, 31)
        c.set(x, 8 + rnd.choice((-1, 1)) * (width / 2 + 1 + rnd.randint(0, 1)), "A" if frame < 2 else "a")
    return c.img


def make_knight():
    strip([ghost_blade(i) for i in range(4)]).save(f"{FX}/ghost_blade.png")
    strip([ghost_blade_hit(i) for i in range(4)]).save(f"{FX}/ghost_blade_hit.png")
    strip([ghost_charge_trail(i) for i in range(4)]).save(f"{FX}/ghost_charge_trail.png")
    print("knight fx done")


# ------------------------------------------------------------------ batch 21: own attacks

BAYER4 = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def flood_cell(frame):
    """Drowned King: water that has flooded the floor, 16x16, loop of 4, seamless in both
    directions (tiles into a field): deep blue water, diagonal ripple bands in blue that
    run one step per frame, a few pale glints."""
    c = Canvas(16, 16)
    for y in range(16):
        for x in range(16):
            w = math.sin((x + y) / 16 * math.tau * 2 - frame * math.tau / 4)
            w2 = math.sin((x - y) / 16 * math.tau + frame * math.tau / 4)
            k = "j"
            if w > 0.75:
                k = "l"
            if w > 0.95 and w2 > 0.3:
                k = "L"
            c.set(x, y, k)
    for gx, gy in ((3, 4), (11, 9), (6, 13)):
        if (gx + gy + frame) % 4 == 0:
            c.set(gx, gy, "A")
    return c.img


def flood_cell_warn(frame):
    """Where the floor will flood, 16x16, 2 frames: the floor darkens and gets wet, an ordered
    checker of deep blue (a quarter on frame 0, half on frame 1) with a few drops;
    seamless in both directions."""
    c = Canvas(16, 16)
    level = 4 if frame == 0 else 8
    for y in range(16):
        for x in range(16):
            if BAYER4[y % 4][x % 4] < level:
                c.set(x, y, "j")
    for x, y in (((4, 5), (12, 11)) if frame == 0 else ((9, 3), (3, 12), (13, 7))):
        c.set(x, y, "L")
    return c.img


def _crack_path():
    """A jagged crack across the cell, seamless left-right (enters and leaves at row 8)."""
    ys = [8, 8, 7, 7, 6, 7, 8, 9, 9, 10, 9, 8, 8, 7, 8, 8]
    return list(enumerate(ys))


def lava_crack_run(frame):
    """Flame Smith: a running lava crack, 16x16, 4 frames once: a dark split opens (0), red
    glows in it (1), it widens and turns orange (2), a yellow-white core runs along it with
    sparks (3; hold it). Seamless left-right, so a line of cells makes the crack run."""
    c = Canvas(16, 16)
    for x, y in _crack_path():
        if frame == 0:
            c.set(x, y, "o")
        elif frame == 1:
            c.set(x, y, "R")
            c.set(x, y + 1, "o")
            c.set(x, y - 1, "r")
        else:
            c.set(x, y - 1, "R" if frame == 2 else "q")
            c.set(x, y, "q" if frame == 2 else "Z")
            c.set(x, y + 1, "R" if frame == 2 else "Y")
            c.set(x, y + 2, "o")
            c.set(x, y - 2, "o")
    if frame == 3:
        for x, y in ((3, 4), (9, 3), (13, 4)):
            c.set(x, y, "Y")
    return c.img


def lava_crack_warn(frame):
    """Where a lava crack will run, 16x16, 2 frames: a thin glowing slit, blinking."""
    c = Canvas(16, 16)
    for x, y in _crack_path():
        if frame == 0 or x % 4 < 2:
            c.set(x, y, "q" if frame == 0 else "R")
    return c.img


def ingot_mine(frame):
    """Flame Smith: a red-hot ingot lying on the floor and flaring up before it bursts,
    16x16, 4 frames once: dull red, orange, yellow, white-hot with sparks (then ingot_hit).
    Bar 8x4 seen from above, bottom row 12, shadow row 13."""
    c = Canvas(16, 16)
    hot = [("r", "R", "R"), ("R", "q", "q"), ("q", "Y", "Z"), ("Y", "Z", "W")][frame]
    for x in range(4, 12):
        c.set(x, 13, "d")
    for y in range(9, 13):
        for x in range(4, 12):
            k = hot[2] if (y == 9 or x == 4) else hot[0] if (y == 12 or x == 11) else hot[1]
            c.set(x, y, k)
    if frame >= 2:
        rnd = random.Random(frame)
        for _ in range(2 + frame):
            c.set(rnd.randint(3, 12), rnd.randint(3, 7), rnd.choice("YZq"))
    c.outline()
    return c.img


def forge_spark(frame):
    """Flame Smith: a spark flying out of the anvil, 8x8, loop of 4, flies right: a white-gold
    head and a flickering orange tail. Centre (4, 4)."""
    c = Canvas(8, 8)
    for x, y in ((5, 3), (6, 3), (5, 4), (6, 4)):
        c.set(x, y, "W")
    c.set(7, 3 + frame % 2, "Z")
    tail = [(4, 3, "Z"), (3, 4, "Y"), (2, 3, "q"), (1, 4, "R")]
    for i, (x, y, k) in enumerate(tail):
        if (i + frame) % 4 != 3:
            c.set(x, y + (frame % 2 if i > 1 else 0), k)
    c.outline()
    return c.img


def _flames(c, x0, x1, base, height, frame, seed, keys=("Z", "Y", "q", "R"), seamless=False):
    """Tongues of fire standing on row `base`, x0..x1 inclusive, about `height` tall; the
    tongues flicker with the frame. keys: core to edge. seamless: the tongue heights repeat
    every 16 px and the end columns get no red edge, so cells join left-right."""
    for x in range(x0, x1 + 1):
        if seamless:
            ph = x / 16 * math.tau
            h = height * (0.35 + 0.65 * (0.5 + 0.5 * math.sin(3 * ph + seed + frame * math.pi / 2))
                          * (0.6 + 0.4 * math.sin(2 * ph - frame * math.pi / 2) ** 2))
        else:
            h = height * (0.55 + 0.45 * math.sin(x * 1.7 + seed + frame * 1.9) ** 2)
        for t in range(int(h) + 1):
            y = base - t
            f = t / max(h, 1)
            edge = x in (x0, x1) and not seamless
            k = keys[3] if (f > 0.85 or edge) else keys[2] if f > 0.6 else keys[1] if f > 0.3 else keys[0]
            c.set(x, y, k)


def fire_pillar(frame):
    """Ifrit: a pillar of fire that crawls after the hero, 16x32, loop of 6, base on row 30:
    a white-gold heart, orange and red tongues licking up and splitting at the top, embers
    rising. Centre x 8."""
    c = Canvas(16, 32)
    rnd = random.Random(300 + frame)
    for y in range(4, 31):
        t = (30 - y) / 26  # 0 base .. 1 top
        half = 5.5 - 2.5 * t + math.sin(y * 0.6 + frame * 1.05) * 1.0
        for x in range(16):
            d = abs(x + 0.5 - 8 - math.sin(y * 0.3 + frame) * 0.8)
            if d <= half:
                f = d / max(half, 0.1)
                k = "W" if (f < 0.25 and t < 0.6) else "Z" if f < 0.5 else "Y" if f < 0.75 else "q"
                if t > 0.8 and f > 0.6:
                    k = "R"
                c.set(x, y, k)
    for _ in range(3):
        c.set(rnd.randint(3, 12), rnd.randint(0, 6), rnd.choice("YqR"))
    for x in range(3, 13):  # glowing base on the floor
        c.set(x, 31, "R" if x in (3, 12) else "q")
    c.outline()
    return c.img


def fire_pillar_warn(frame):
    """Where a fire pillar will rise, 16x16, 2 frames: a glowing ring of fire on the floor,
    blinking (solid on 0, broken on 1). Centre (8, 8)."""
    c = Canvas(16, 16)
    for y in range(16):
        for x in range(16):
            dx, dy = (x + 0.5 - 8) / 6.5, (y + 0.5 - 8) / 5.0
            d = math.hypot(dx, dy)
            if abs(d - 1) < 0.18 and (frame == 0 or (x + y) % 3):
                c.set(x, y, "q" if frame == 0 else "R")
            elif abs(d - 1) < 0.3 and frame == 0:
                c.set(x, y, "R")
    c.set(8, 8, "Y")
    return c.img


def fire_trail(frame):
    """Ifrit: fire burning on the floor in a line (trail or wall of fire), 16x16, loop of 4,
    seamless left-right: low tongues standing on a glowing ember bed."""
    c = Canvas(16, 16)
    for x in range(16):
        c.set(x, 13, "q" if (x + frame) % 3 else "Y")
        c.set(x, 14, "R")
    _flames(c, 0, 15, 12, 8, frame, 0.0, seamless=True)
    return c.img


def fire_trail_warn(frame):
    """Where a fire trail will burn, 16x16, 2 frames: a smouldering line of embers on the
    floor, blinking; seamless left-right."""
    c = Canvas(16, 16)
    for x in range(16):
        if frame == 0 or x % 3:
            c.set(x, 13, "R" if (x % 4) else "q")
        if frame == 0 and x % 5 == 2:
            c.set(x, 12, "q")
    return c.img


def inferno_cell(frame):
    """Ifrit's inferno: burning floor, 16x16, loop of 4, seamless in both directions: a bed of
    embers (dark red and orange, an ordered pattern that shifts every frame) with two small
    tongues of fire."""
    c = Canvas(16, 16)
    for y in range(16):
        for x in range(16):
            b = BAYER4[(y + frame) % 4][(x + frame * 2) % 4]
            c.set(x, y, "r" if b < 10 else "R" if b < 14 else "q" if b < 15 else "Y")
    for cx, cy in ((4, 6), (11, 13)):
        h = 3 + (frame + cx) % 2
        for t in range(h):
            c.set(cx, cy - t, "Z" if t == 0 else "Y" if t < h - 1 else "q")
            if t < h - 2:
                c.set(cx + 1, cy - t, "Y")
    return c.img


def make_attacks():
    strip([flood_cell(i) for i in range(4)]).save(f"{FX}/flood_cell.png")
    strip([flood_cell_warn(i) for i in range(2)]).save(f"{FX}/flood_cell_warn.png")
    strip([lava_crack_run(i) for i in range(4)]).save(f"{FX}/lava_crack_run.png")
    strip([lava_crack_warn(i) for i in range(2)]).save(f"{FX}/lava_crack_warn.png")
    strip([ingot_mine(i) for i in range(4)]).save(f"{FX}/ingot_mine.png")
    strip([forge_spark(i) for i in range(4)]).save(f"{FX}/forge_spark.png")
    strip([fire_pillar(i) for i in range(6)]).save(f"{FX}/fire_pillar.png")
    strip([fire_pillar_warn(i) for i in range(2)]).save(f"{FX}/fire_pillar_warn.png")
    strip([fire_trail(i) for i in range(4)]).save(f"{FX}/fire_trail.png")
    strip([fire_trail_warn(i) for i in range(2)]).save(f"{FX}/fire_trail_warn.png")
    strip([inferno_cell(i) for i in range(4)]).save(f"{FX}/inferno_cell.png")
    print("king / smith / ifrit attack fx done")


# ------------------------------------------------------------------ Mold Slime (batch 20)

def _blob_mask(cx, cy, rx, ry, x, y, wob=0.0, phase=0.0):
    a = math.atan2(y + 0.5 - cy, x + 0.5 - cx)
    r = math.hypot((x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry)
    return r <= 1 + wob * math.sin(5 * a + phase)


def acid_puddle(frame):
    """Mold Slime acid puddle on the floor, 32x32, 9 frames: 0-1 it splashes down and spreads
    (once), 2-5 the acid bubbles (loop), 6-8 it dries up into a crust and vanishes (once).
    Toxic yellow-green rim, green body, bubbles that pop. Centre (16, 16), reach 13 x 9."""
    c = Canvas(32, 32)
    scale = {0: 0.55, 1: 0.85}.get(frame, 1.0)
    if frame >= 6:
        scale = (0.9, 0.7, 0.45)[frame - 6]
    rx, ry = 13 * scale, 9 * scale
    for y in range(32):
        for x in range(32):
            if not _blob_mask(16, 16, rx, ry, x, y, 0.08, frame * 0.8):
                continue
            inner = _blob_mask(16, 16, rx - 2, ry - 1.5, x, y, 0.08, frame * 0.8)
            if frame >= 6:
                k = "G" if inner else "N"
                if frame == 8 and (x + y) % 2:
                    continue
            else:
                k = "G" if inner else "v"
                if inner and (x * 3 + y * 5 + frame) % 11 == 0:
                    k = "V"
            c.set(x, y, k)
    if 2 <= frame <= 5:  # bubbles
        for i, (bx, by) in enumerate(((11, 14), (19, 17), (15, 19), (21, 13))):
            st = (frame + i) % 4
            if st == 1:
                c.set(bx, by, "v")
            elif st == 2:
                for dx, dy in ((0, 0), (1, 0), (0, -1), (1, -1)):
                    c.set(bx + dx, by + dy, "V")
                c.set(bx, by - 1, "W")
            elif st == 3:
                c.set(bx - 1, by, "v")
                c.set(bx + 2, by - 1, "v")
    if frame == 0:  # splash drops
        for dx, dy in ((-10, -3), (9, -4), (-6, 5), (8, 4)):
            c.set(16 + dx, 16 + dy, "v")
    c.outline(skip=("d", "N"))
    return c.img


def acid_glob(frame):
    """Mold Slime spit: a glob of acid flying right, 16x16, loop of 4: a wobbling toxic
    yellow-green blob with a white glint, drips trailing. Centre (8, 8)."""
    c = Canvas(16, 16)
    sq = (0.0, 0.15, 0.0, -0.15)[frame]
    for y in range(16):
        for x in range(16):
            if _blob_mask(9, 8, 4.2 * (1 + sq), 3.6 * (1 - sq), x, y):
                inner = _blob_mask(9.6, 7.4, 2.4, 2.0, x, y)
                c.set(x, y, "v" if inner else "V")
    c.set(10, 6, "W")
    c.set(11, 6, "W")
    for i, (x, y) in enumerate(((4, 9), (2, 8), (3, 10))):
        if (i + frame) % 3:
            c.set(x, y, "V" if i == 0 else "G")
    c.outline()
    return c.img


def slime_ring(frame):
    """Mold Slime landing wave, 64x64, 6 frames once (like spore_ring / tide_ring): a ring of
    slime splashing outward, toxic yellow-green crest, green body, gaps opening as it
    fades, blobs flung inside. Centre (32, 32), ring radius 6 ... 30."""
    radius = (6, 12, 18, 23, 27, 30)[frame]
    c = Canvas(64, 64)
    rnd = random.Random(400)
    blobs = [(rnd.uniform(0, math.tau), rnd.uniform(0.4, 0.85)) for _ in range(10)]
    thick = 3.5 if frame < 4 else 2.5
    for y in range(64):
        for x in range(64):
            dx, dy = x + 0.5 - 32, y + 0.5 - 32
            r = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            wave = math.sin(ang * 7 + frame) * 0.9
            if not (radius - thick + wave <= r <= radius + wave * 0.5):
                continue
            seg = int((ang + math.pi) / math.tau * 24)
            gaps = 0 if frame < 3 else 1 if frame < 5 else 2
            if gaps and seg % 4 < gaps:
                continue
            outer = radius + wave * 0.5 - r
            k = "v" if outer < 1 else "V" if outer < 2 else "G"
            if frame >= 4:
                k = "V" if outer < 1 else "G"
            c.set(x, y, k)
    for ang, f in blobs:
        if frame >= 5:
            break
        rr = radius * f
        bx, by = 32 + math.cos(ang) * rr, 32 + math.sin(ang) * rr
        c.set(bx, by, "V")
        c.set(bx + 1, by, "G")
    c.outline()
    return c.img


def make_slime_fx():
    strip([acid_puddle(i) for i in range(9)]).save(f"{FX}/acid_puddle.png")
    strip([acid_glob(i) for i in range(4)]).save(f"{FX}/acid_glob.png")
    strip([slime_ring(i) for i in range(6)]).save(f"{FX}/slime_ring.png")
    print("slime fx done")


# ------------------------------------------------------------------ Sand Scorpion (batch 20)

def burrow_mound(frame):
    """The scorpion moving under the sand, 32x32, loop of 4: a long low ridge of pushed-up
    sand (light on the top-left, darker on the lower right, an outline of dark sand, not
    black), its crest cracking, grains rolling off the sides, a shadow row under it and dark
    sand trailing
    behind it as clods. It moves up the frame (rotate for the direction). Centre (16, 15)."""
    c = Canvas(32, 32)
    rnd = random.Random(500 + frame)
    for y in range(32):
        for x in range(32):
            dx, dy = (x + 0.5 - 16) / 10, (y + 0.5 - 15) / 7
            d = math.hypot(dx, dy)
            if d <= 1:
                light = dx + dy * 0.4
                k = "D" if light < -0.35 else "S" if light < 0.35 else "9"
                if d > 0.88:
                    k = "8"
                c.set(x, y, k)
    for i, (x, y) in enumerate(((13, 24), (18, 25), (15, 27), (17, 29), (14, 30))):  # clods behind
        if (i + frame) % 4 != 0:
            c.set(x, y, "8")
            c.set(x + 1, y, "9")
    for x in range(8, 25):  # its shadow on the floor
        if 0 <= 22 < 32 and c.get(x, 22) == ".":
            c.set(x, 22, "6")
    for y in range(9, 21):  # crest crack, wandering a little
        if (y + frame) % 3:
            c.set(16 + (1 if (y // 3 + frame) % 2 else 0), y, "9")
    for _ in range(6):
        side = rnd.choice((-1, 1))
        c.set(16 + side * rnd.uniform(10, 12), rnd.uniform(10, 20), rnd.choice("DS9"))
    return c.img


def emerge_burst(frame):
    """The scorpion bursting out of the sand, 64x64, 6 frames once: a fountain of sand and
    stone chunks thrown up and out from the centre, then falling back into a ring of
    loose sand that settles. Centre (32, 40) (the floor point)."""
    c = Canvas(64, 64)
    rnd = random.Random(600)
    bits = [(rnd.uniform(-math.pi, 0), rnd.uniform(0.5, 1.0), rnd.choice("DS9")) for _ in range(26)]
    up = (0.4, 0.9, 1.0, 0.8, 0.5, 0.2)[frame]
    out = (6, 12, 18, 22, 25, 27)[frame]
    for ang, f, k in bits:
        x = 32 + math.cos(ang) * out * f * 1.2
        y = 40 + math.sin(ang) * out * f * up * 1.4 + (frame * frame * 0.6 if frame > 2 else 0)
        c.set(x, y, k)
        if frame < 4 and f > 0.8:
            c.set(x + 1, y, k)
    ry = (2, 3, 4, 4, 4, 4)[frame]
    rx = (8, 14, 18, 21, 23, 24)[frame]
    for y in range(64):
        for x in range(64):
            d = math.hypot((x + 0.5 - 32) / rx, (y + 0.5 - 40) / ry)
            if 0.7 <= d <= 1.0 and (frame < 4 or (x + y) % 2):
                c.set(x, y, "S" if y < 40 else "9")
    c.outline(skip=("d",))
    return c.img


def venom_hit(frame):
    """The scorpion's venom splashing on a hit, 32x32, 5 frames once: a bright toxic-green
    splash crown with droplets, then a sizzling puddle that fades. Centre (16, 18)."""
    c = Canvas(32, 32)
    rnd = random.Random(700)
    drops = [(rnd.uniform(-math.pi, 0.3), rnd.uniform(0.6, 1.0)) for _ in range(10)]
    if frame <= 1:
        r0 = (5.0, 7.5)[frame]
        for y in range(32):
            for x in range(32):
                d = math.hypot(x + 0.5 - 16, (y + 0.5 - 18) * 1.2)
                if d <= r0:
                    c.set(x, y, "W" if d < r0 - 2.5 else "v" if d < r0 - 1.2 else "V")
    reach = (6, 11, 14, 14, 14)[frame]
    for a, f in drops:
        if frame >= 3:
            break
        x, y = 16 + math.cos(a) * reach * f, 18 + math.sin(a) * reach * f * 0.8 + frame * 1.5
        for dx, dy in ((0, 0), (1, 0), (0, 1)):
            c.set(x + dx, y + dy, "v" if frame < 2 else "V")
        c.set(x, y + 2, "G")
    if frame >= 2:  # puddle
        rx, ry = (9, 10, 9)[frame - 2], (4, 4.5, 4)[frame - 2]
        for y in range(32):
            for x in range(32):
                if math.hypot((x + 0.5 - 16) / rx, (y + 0.5 - 21) / ry) <= 1:
                    if frame == 4 and (x + y) % 2:
                        continue
                    c.set(x, y, "V" if frame < 4 else "G")
        if frame < 4:
            for bx, by in ((13, 20), (18, 21)):
                c.set(bx, by - (frame - 2), "v")
    c.outline()
    return c.img


def make_scorpion_fx():
    strip([burrow_mound(i) for i in range(4)]).save(f"{FX}/burrow_mound.png")
    strip([emerge_burst(i) for i in range(6)]).save(f"{FX}/emerge_burst.png")
    strip([venom_hit(i) for i in range(5)]).save(f"{FX}/venom_hit.png")
    print("scorpion fx done")


# ------------------------------------------------------------------ Colossus scorpion

SPRAY_O = (2, 16)            # where the sand leaves the claws
SPRAY_HALF = math.radians(30)


def _hash(x, y, seed):
    """A repeatable 0-1 value per pixel."""
    return random.Random(x * 7349 + y * 131 + seed * 1000003).random()


def _outline_with(c, key):
    """Like Canvas.outline but in a dark colour of the theme, so it reads on dark sand."""
    edge = [(x, y) for y in range(c.h) for x in range(c.w) if c.get(x, y) == "." and any(
        c.get(x + dx, y + dy) not in (".", key) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
    for x, y in edge:
        c.set(x, y, key)


def sand_spray(frame):
    """The colossus scorpion's sand fan, 32x32, 5 frames once: sand and clods thrown to the
    right from (2, 16) in a cone of +-30 degrees. 0-1 a dense burst at the base, 2-3 the jet
    reaches the right edge and breaks into clods, 4 settling dust. Sand colours, outline in
    dark sand (#2e251c), not black. The code rotates and stretches it to a ~96 px sector."""
    c = Canvas(32, 32)
    ox, oy = SPRAY_O
    rnd = random.Random(800)
    # the dense jet: a wedge from the base out to `reach`, brightest along the axis
    reach = (9, 18, 29, 0, 0)[frame]
    start = (0, 0, 6, 0, 0)[frame]
    for y in range(32):
        for x in range(32):
            dx, dy = x + 0.5 - ox, y + 0.5 - oy
            r = math.hypot(dx, dy)
            if r < start or r > reach or dx <= 0:
                continue
            a = abs(math.atan2(dy, dx)) / SPRAY_HALF
            ragged = 0.75 + 0.25 * math.sin(r * 1.3 + y * 0.9 + frame)
            if a > ragged:
                continue
            tip = r > reach - 4
            if tip and _hash(x, y, frame) < (r - reach + 4) / 5:
                continue
            ray = math.sin(math.atan2(dy, dx) * 11 + frame)  # streaks along the rays
            k = "D" if a < 0.35 and ray > -0.3 else "S" if ray > -0.2 else "9"
            if a > 0.7 or (ray < -0.75 and r > 6):
                k = "9" if k != "9" else "8"
            c.set(x, y, k)
    # grains and clods flying along the cone
    bits = [(rnd.uniform(-1, 1) * SPRAY_HALF, rnd.uniform(0.35, 1.0), rnd.random() < 0.3,
             rnd.choice("DS9")) for _ in range(34)]
    fly = (8, 16, 27, 30, 30)[frame]
    for ang, f, clod, k in bits:
        d = fly * f
        if frame <= 1 and d > reach + 2:
            d = reach + rnd.uniform(0, 2)
        if frame == 2 and f < 0.6:   # the base has emptied
            continue
        if frame >= 3 and f < 0.45:
            continue
        drop = (0, 0, 0, 1.5, 3.5)[frame] * f
        x, y = ox + math.cos(ang) * d, oy + math.sin(ang) * d + drop
        if x > 31:
            continue
        if frame == 4:               # settling: pale dust puffs, a few clods on the ground
            if clod:
                c.set(x, y, "8")
                c.set(x + 1, y, "9")
            elif (int(x) + int(y)) % 2 == 0:
                c.set(x, y, "9")
            continue
        c.set(x, y, k)
        if clod:
            c.set(x + 1, y, k)
            c.set(x, y + 1, "9")
            c.set(x + 1, y + 1, "8")
        elif frame >= 2:             # a short speed streak behind each grain
            c.set(x - 1, y - math.sin(ang), "9")
    if frame == 4:                   # a thin dust haze along the cone
        for y in range(32):
            for x in range(10, 31):
                dx, dy = x + 0.5 - ox, y + 0.5 - oy
                if abs(math.atan2(dy, dx)) < SPRAY_HALF * 0.75 and _hash(x, y, 9) < 0.12 \
                        and c.get(x, y) == ".":
                    c.set(x, y, "8")
    _outline_with(c, "6")
    return c.img


def make_colossus_fx():
    """fx/sand_spray.png: 32x32 x 5, once, origin (2, 16), fan to the right (+-30 degrees)."""
    strip([sand_spray(i) for i in range(5)]).save(f"{FX}/sand_spray.png")
    print("colossus fx done")


PARTS = {"siren": make_siren, "smith": make_smith, "king": make_king, "ifrit": make_ifrit,
         "knight": make_knight, "siren_attacks": make_siren_attacks, "attacks": make_attacks, "slime": make_slime_fx, "scorpion": make_scorpion_fx,
         "colossus": make_colossus_fx}


def main():
    for name in sys.argv[1:] or list(PARTS):
        PARTS[name]()


if __name__ == "__main__":
    main()
