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


def make_siren():
    strip([water_beam(i) for i in range(4)]).save(f"{FX}/water_beam.png")
    strip([water_beam_warn(i) for i in range(2)]).save(f"{FX}/water_beam_warn.png")
    strip([water_beam_hit(i) for i in range(4)]).save(f"{FX}/water_beam_hit.png")
    strip([whirlpool_warn(i) for i in range(4)]).save(f"{FX}/whirlpool_warn.png")
    strip([whirlpool(i) for i in range(4)]).save(f"{FX}/whirlpool.png")
    print("siren fx done")


PARTS = {"siren": make_siren}


def main():
    for name in sys.argv[1:] or list(PARTS):
        PARTS[name]()


if __name__ == "__main__":
    main()
