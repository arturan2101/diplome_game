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

Run from the project root: python tools/art/make_final_bosses.py [siren|smith|king|ifrit]
(no argument: all of them).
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


PARTS = {"siren": make_siren, "smith": make_smith, "king": make_king, "ifrit": make_ifrit,
         "knight": make_knight, "siren_attacks": make_siren_attacks}


def main():
    for name in sys.argv[1:] or list(PARTS):
        PARTS[name]()


if __name__ == "__main__":
    main()
