"""Hero attack animations of batch 19: the war hammer (overhead swing) and the chakram
(throw), 4 frames of 24x24 in four directions, same canvas, feet and shadow row as
player_idle_<dir>.png. Drawn in code: the hero's body of player_idle without the sword and
the arms (BODY), bent at the belt per frame, plus arms and the weapon (POSES).

Hammer: 0 over the shoulder, 1 overhead, 2 the hit, 3 held low.
Chakram: 0 drawn back, 1 wind-up, 2 released (the projectile flies on its own), 3 the arm
comes down empty.

The Templar and the Ranger take the same poses with their own bodies (skin_bodies.py).

Output: assets/art/characters/{player,templar,ranger}_{hammer,chakram}_{down,right,up,left}.png
With --frames the eight animations are also added to player_frames.tres, templar_frames.tres
and ranger_frames.tres (12 fps, once), without touching the others; safe to run twice.
Import the PNGs in Godot first.
Run from the project root: python tools/art/make_player_hammer_chakram.py [--frames]
"""
import math
import os
import re
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_world_props import Grid  # noqa: E402
from skin_bodies import RANGER, TEMPLAR  # noqa: E402

FOLDER = "assets/art/characters"
F = 24
WAIST = 17      # rows above it lean and stretch, the legs below stay on the ground
FPS = 12.0
DIRS = ["down", "right", "up", "left"]

# Rows 5-22; row 23 (the shadow) is copied from player_idle_<dir>.png.
BODY = {
    "down": """
........................
...........ooo..........
..........oqqqo.........
.........oqqqqqo........
.........oqqqqqo........
.........oRRRRqo........
.........qWbWgWRo.......
.........RWWWWuRo.......
........oRRbubRRo.......
........olRqqqRlo.......
........ojlRqRllo.......
........ojllRlljo.......
.........objYbbo........
.........olllljo........
.........ollljjo........
.........obboBbo........
.........oBBoBBo........
..........oo.oo.........
""",
    "right": """
.........oooo...........
........oqqqo...........
.......oqqqqRo..........
.......oqqqqqRo.........
......oqqqqRRRo.........
......oRRRRWko..........
.......oRqquUo..........
.......oRRqRo...........
.......oqqRRRo..........
.......oRlllRo..........
.......oRljllo..........
.......orljllo..........
........objYbo..........
........ollllo..........
........oljjjo..........
........obboBo..........
........oBBoBo..........
.........oo.o...........
""",
    "up": """
........................
...........ooo..........
..........oqqqo.........
.........oqqqqqo........
........oRqqqqqo........
........oRRqqqRo........
........oRRRRRRo........
........oRqqqqRo........
........olqqqqRo........
........olRqqqlo........
........olRqqRlo........
........ojjqRjlo........
.........objbbo.........
.........ollllo.........
.........ollljo.........
.........obboBo.........
.........oBboBo.........
..........oo.oo.........
""",
    "left": """
...........oooo.........
...........oqqqo........
..........oqqqqqo.......
.........oqqqqqqo.......
.........oqqqqqRRo......
..........oUqqRRRo......
..........oWuqRRo.......
...........oRqqRo.......
..........oRRRqqo.......
..........oRlllRo.......
..........oljjlRo.......
..........oljjlro.......
..........obYjbo........
..........ollllo........
..........ojjjlo........
..........oBobbo........
..........oBoBBo........
...........o.oo.........
""",
}

# actor: (bodies, sleeve key, forearm key, hand key, shift in x per direction: the skins
# stand a little to the left of the hero's anchor in the front view)
ACTORS = {
    "player": (BODY, "l", "c", "u", {}),
    "templar": (TEMPLAR, "T", "S", "m", {"down": -1}),
    "ranger": (RANGER, "N", "B", "u", {"down": -1}),
}

# Raised over the head: the arms go round the hood, the hammer is gripped near its head.
OVERHEAD = {"down": [(7, 9), (17, 9)], "up": [(7, 9), (17, 9)]}

# Per frame: lean (dx, dy of the upper body), shoulders the arms start from, hand, weapon
# angle in degrees (0 = right, 90 = down) or None for an empty hand, weapon behind the body.
POSES = {
    "hammer": {
        "down": [
            ((0, 0), [(9, 15), (15, 15)], (8, 13), -125, False),
            ((0, 0), [(9, 15), (15, 15)], (12, 5), -90, True),
            ((0, 1), [(9, 16), (15, 16)], (12, 14), 88, False),
            ((0, 0), [(9, 15), (15, 15)], (11, 16), 130, False)],
        "right": [
            ((-1, 0), [(9, 15)], (8, 12), -145, False),
            ((0, -1), [(11, 14)], (14, 7), -85, True),
            ((1, 1), [(12, 16)], (15, 15), 30, False),
            ((0, 0), [(11, 15)], (14, 17), 20, False)],
        "up": [
            ((0, 0), [(9, 15), (14, 15)], (15, 13), -55, False),
            ((0, 0), [(9, 15), (14, 15)], (12, 5), -90, True),
            ((0, 0), [(9, 14), (14, 14)], (15, 12), -35, True),
            ((0, 0), [(9, 15), (14, 15)], (15, 16), 10, True)],
        "left": [
            ((1, 0), [(14, 15)], (15, 12), -35, False),
            ((0, -1), [(12, 14)], (9, 7), -95, True),
            ((-1, 1), [(11, 16)], (8, 15), 150, False),
            ((0, 0), [(12, 15)], (9, 17), 160, False)],
    },
    "chakram": {
        "down": [
            ((0, 0), [(9, 15)], (6, 16), 100, False),
            ((0, -1), [(9, 14)], (6, 10), -120, False),
            ((0, 1), [(10, 16)], (11, 19), None, False),
            ((0, 0), [(9, 15)], (8, 18), None, False)],
        "right": [
            ((-1, 0), [(9, 15)], (6, 16), 170, False),
            ((-1, 0), [(9, 15)], (5, 12), -140, False),
            ((1, 0), [(12, 15)], (17, 14), None, False),
            ((0, 0), [(11, 15)], (13, 18), None, False)],
        "up": [
            ((0, 0), [(14, 15)], (17, 16), 80, False),
            ((0, 1), [(14, 16)], (17, 12), -60, False),
            ((0, -1), [(14, 14)], (16, 8), None, True),
            ((0, 0), [(14, 15)], (15, 18), None, False)],
        "left": [
            ((1, 0), [(14, 15)], (17, 16), 10, False),
            ((1, 0), [(14, 15)], (18, 12), -40, False),
            ((-1, 0), [(11, 15)], (6, 14), None, False),
            ((0, 0), [(12, 15)], (10, 18), None, False)],
    },
}


# The skins' cloaks are wider and their faces lower: other hands in three hammer frames.
SKIN_HANDS = {("hammer", "down", 2): (12, 16), ("hammer", "up", 2): (16, 12), ("hammer", "up", 3): (16, 16)}


def body_grid(body, direction, lean):
    """The body with everything above the belt moved by lean; the belt row stretches."""
    rows = ["." * F] * 5 + body[direction].strip("\n").splitlines()
    dx, dy = lean
    g = Grid(F, F)
    for y in range(WAIST, 23):
        for x, key in enumerate(rows[y]):
            if key != ".":
                g.set(x, y, key)
    for y in range(WAIST + (1 if dy < 0 else 0)):
        for x, key in enumerate(rows[y]):
            if key != ".":
                g.set(x + dx, y + dy, key)
    if dy < 0:      # the gap over the belt
        for x, key in enumerate(rows[WAIST]):
            if key != ".":
                g.set(x, WAIST, key)
    return g


def segment(g, a, b, keys):
    steps = max(abs(b[0] - a[0]), abs(b[1] - a[1]), 1)
    for i in range(steps + 1):
        x = int(round(a[0] + (b[0] - a[0]) * i / steps))
        y = int(round(a[1] + (b[1] - a[1]) * i / steps))
        g.set(x, y, keys(i / steps))


def hammer_part(g, hand, angle, reach=5.2):
    ux, uy = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    tail = (int(round(hand[0] - ux * 2)), int(round(hand[1] - uy * 2)))
    neck = (int(round(hand[0] + ux * (reach - 1))), int(round(hand[1] + uy * (reach - 1))))
    segment(g, tail, neck, lambda t: "B" if t < 0.6 else "c")
    cx, cy = hand[0] + ux * reach, hand[1] + uy * reach
    for y in range(F):
        for x in range(F):
            along = (x - cx) * ux + (y - cy) * uy
            across = -(x - cx) * uy + (y - cy) * ux
            if abs(along) <= 1.55 and abs(across) <= 2.6:
                lit = (x - cx) + (y - cy)
                g.set(x, y, "W" if lit < -1.6 else "m" if lit < 0.9 else "T")


def chakram_part(g, hand, angle):
    ux, uy = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    cx, cy = int(round(hand[0] + ux * 2.4)), int(round(hand[1] + uy * 2.4))
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            r = abs(dx) + abs(dy)
            if 0 < r < 4 and not (r == 1):
                g.set(cx + dx, cy + dy, "U" if dx + dy < 0 else "m" if dx + dy < 2 else "T")
            elif r == 1:
                g.set(cx + dx, cy + dy, "S")


def frame(actor, weapon, direction, index):
    bodies, sleeve, forearm, palm, shift = ACTORS[actor]
    lean, shoulders, hand, angle, behind = POSES[weapon][direction][index]
    if actor != "player":
        hand = SKIN_HANDS.get((weapon, direction, index), hand)
    body = body_grid(bodies, direction, lean)
    tool, arms = Grid(F, F), Grid(F, F)
    overhead = weapon == "hammer" and index == 1 and direction in OVERHEAD
    if weapon == "hammer":
        hammer_part(tool, hand, angle, 3.0 if overhead else 5.2)
    elif angle is not None:
        chakram_part(tool, hand, angle)
    tool.outline()
    for k, shoulder in enumerate(shoulders):
        if overhead:
            elbow = OVERHEAD[direction][k]
            segment(arms, shoulder, elbow, lambda t: sleeve)
            segment(arms, elbow, hand, lambda t: forearm)
        else:
            segment(arms, shoulder, hand, lambda t: sleeve if t < 0.45 else forearm)
    arms.set(hand[0], hand[1], palm)
    arms.outline()
    out = Image.new("RGBA", (F, F))
    if not behind:
        order = [body, tool, arms]
    elif direction in ("right", "left") or overhead:
        order = [tool, body, arms]
    else:
        order = [arms, tool, body]
    for layer in order:
        moved = Image.new("RGBA", (F, F))
        moved.paste(layer.image(), (shift.get(direction, 0), 0))
        out.alpha_composite(moved)
    idle = Image.open(f"{FOLDER}/{actor}_idle_{direction}.png").convert("RGBA")
    for x in range(F):
        out.putpixel((x, F - 1), idle.getpixel((x, F - 1)))
    return out


def add_to_frames(actor):
    path = f"{FOLDER}/{actor}_frames.tres"
    text = open(path, encoding="utf-8").read()
    names = [f"{weapon}_{d}" for weapon in POSES for d in sorted(DIRS)]
    names = [n for n in names if f'"name": &"{n}"' not in text]
    if not names:
        print(f"{actor}_frames.tres: already there")
        return
    ext = "".join(f'[ext_resource type="Texture2D" path="res://{FOLDER}/{actor}_{n}.png" id="{n}"]\n' for n in names)
    subs = "".join(f'[sub_resource type="AtlasTexture" id="{n}_{i}"]\natlas = ExtResource("{n}")\n'
                   f"region = Rect2({i * F}, 0, {F}, {F})\n\n" for n in names for i in range(4))
    anims = ""
    for n in names:
        cells = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("%s_%d")\n}' % (n, i) for i in range(4))
        anims += ', {\n"frames": [%s],\n"loop": false,\n"name": &"%s",\n"speed": %s\n}' % (cells, n, FPS)
    at = text.index("[sub_resource")
    text = text[:at] + ext + "\n" + text[at:]
    at = text.index("[resource]")
    text = text[:at] + subs + text[at:]
    assert text.rstrip().endswith("}]")
    text = text.rstrip()[:-1] + anims + "]\n"
    steps = int(re.search(r"load_steps=(\d+)", text).group(1))
    text = re.sub(r"load_steps=\d+", f"load_steps={steps + len(names) * 5}", text, count=1)
    with open(path, "w", encoding="utf-8", newline="\n") as file:
        file.write(text)
    print(f"{actor}_frames.tres: added", ", ".join(names))


def main():
    for actor in ACTORS:
        for weapon in POSES:
            for direction in DIRS:
                strip = Image.new("RGBA", (F * 4, F))
                for i in range(4):
                    strip.paste(frame(actor, weapon, direction, i), (i * F, 0))
                strip.save(f"{FOLDER}/{actor}_{weapon}_{direction}.png")
        if "--frames" in sys.argv:
            add_to_frames(actor)


if __name__ == "__main__":
    main()
