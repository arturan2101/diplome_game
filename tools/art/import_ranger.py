"""Forest ranger hero skin (batch 22, 5c): the full player animation set for PixelLab
character 010f38a6-2a1e-41f4-a846-22d2ed33d0da ("ruins_hero_ranger", pro mode in the style
of the player 4459ec17, Ruins 32 palette; deep green hooded cloak, quiver on the back,
hunting knife).

Animations used (PixelLab display names in the character ZIP, per direction):
  idle      idle (breathing-idle template)
  walk      walk (walking template; down: its grey ground shadow removed);
            up: walk_north_v2 (the template lost the quiver)
  bow       left bow, down bow_south_v2 (the first take aimed sideways), up bow_north_v3
            (bow limbs show beside the body), right = left mirrored (east weapons point
            backwards in PixelLab)
  block     down/right block_v2 (forearm guard; the buckler take stabbed with the knife
            instead), up block, left = right mirrored
  dash      down/right/up dash, left = right mirrored (the west take turned around)
  daggers   daggers
  spear     down/up/left spear, right = left mirrored
  crossbow  down/left/up crossbow, right = left mirrored
  cast      down/right/up cast, left = right mirrored
  parry     PixelLab frames 1-3 like the player's
attack, hurt and death are built from the idle like the player's
(tools/art/make_action_frames.py). idle_sample = the east rotation.

Placement, palette and shadow as in import_templar.py (same helpers). Frame counts equal
player_*.png, so ranger_frames.tres is player_frames.tres with the paths changed.
Output: assets/art/characters/ranger_*.png, ranger_frames.tres, docs/art-ranger.png (preview:
one row per animation, columns down/right/up/left, x3)
Usage (from the project root): python tools/art/import_ranger.py <character zip>
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(__file__))
import make_action_frames as actions  # noqa: E402
from import_templar import CHARS, DIRS, F, load_zip, place, strip  # noqa: E402

NAME = "ranger"
GROUND = (0x51, 0x4B, 0x4D)  # PixelLab's ground shadow under the walk template (down)

SOURCES = {}
for d, pd in DIRS.items():
    SOURCES[("idle", d)] = ("idle", pd, [0, 1, 2, 3], False)
    SOURCES[("walk", d)] = ("walk", pd, [0, 1, 2, 3, 4, 5], False)
    SOURCES[("daggers", d)] = ("daggers", pd, [0, 1, 2, 3], False)
    SOURCES[("parry", d)] = ("parry", pd, [1, 2, 3], False)
SOURCES.update({
    ("walk", "up"): ("walk_north_v2", "north", [0, 1, 2, 3, 4, 5], False),
    ("bow", "down"): ("bow_south_v2", "south", [0, 1, 2, 3, 4, 5], False),
    ("bow", "up"): ("bow_north_v3", "north", [0, 1, 2, 3, 4, 5], False),
    ("bow", "left"): ("bow", "west", [0, 1, 2, 3, 4, 5], False),
    ("bow", "right"): ("bow", "west", [0, 1, 2, 3, 4, 5], True),
    ("block", "down"): ("block_v2", "south", [0, 1, 2, 3], False),
    ("block", "up"): ("block", "north", [0, 1, 2, 3], False),
    ("block", "right"): ("block_v2", "east", [0, 1, 2, 3], False),
    ("block", "left"): ("block_v2", "east", [0, 1, 2, 3], True),
    ("dash", "down"): ("dash", "south", [0, 1, 2, 3], False),
    ("dash", "up"): ("dash", "north", [0, 1, 2, 3], False),
    ("dash", "right"): ("dash", "east", [0, 1, 2, 3], False),
    ("dash", "left"): ("dash", "east", [0, 1, 2, 3], True),
    ("spear", "down"): ("spear", "south", [0, 1, 2, 3], False),
    ("spear", "up"): ("spear", "north", [0, 1, 2, 3], False),
    ("spear", "left"): ("spear", "west", [0, 1, 2, 3], False),
    ("spear", "right"): ("spear", "west", [0, 1, 2, 3], True),
    ("crossbow", "down"): ("crossbow", "south", [0, 1, 2, 3], False),
    ("crossbow", "up"): ("crossbow", "north", [0, 1, 2, 3], False),
    ("crossbow", "left"): ("crossbow", "west", [0, 1, 2, 3], False),
    ("crossbow", "right"): ("crossbow", "west", [0, 1, 2, 3], True),
    ("cast", "down"): ("cast", "south", [0, 1, 2, 3], False),
    ("cast", "up"): ("cast", "north", [0, 1, 2, 3], False),
    ("cast", "right"): ("cast", "east", [0, 1, 2, 3], False),
    ("cast", "left"): ("cast", "east", [0, 1, 2, 3], True),
})


def drop_ground(cell):
    """Removes the template's flat grey ground shadow below the knees."""
    cell = cell.copy()
    for y in range(20, cell.height):
        for x in range(cell.width):
            p = cell.getpixel((x, y))
            if p[3] and p[:3] == GROUND:
                cell.putpixel((x, y), (0, 0, 0, 0))
    return cell


def write_frames():
    """ranger_frames.tres: player_frames.tres with every player_ path changed."""
    with open(f"{CHARS}/player_frames.tres", encoding="utf-8") as f:
        text = f.read()
    text = text.replace("res://assets/art/characters/player_", f"res://assets/art/characters/{NAME}_")
    with open(f"{CHARS}/{NAME}_frames.tres", "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


PREVIEW_ROWS = ["idle", "walk", "attack", "block", "bow", "crossbow", "daggers", "spear",
                "dash", "hurt", "parry", "cast"]


def preview():
    cell, scale = 75, 3
    rows = PREVIEW_ROWS + ["death"]
    img = Image.new("RGB", (cell * 24, cell * len(rows)), (52, 52, 66))
    draw = ImageDraw.Draw(img)
    for r, anim in enumerate(rows):
        names = [f"{NAME}_death.png", f"{NAME}_idle_sample.png"] if anim == "death" else \
            [f"{NAME}_{anim}_{d}.png" for d in ("down", "right", "up", "left")]
        for c, name in enumerate(names):
            s = Image.open(f"{CHARS}/{name}").convert("RGBA")
            s = s.resize((s.width * scale, s.height * scale), Image.NEAREST)
            for i in range(s.width // (F * scale)):
                fr = s.crop((i * F * scale, 0, (i + 1) * F * scale, F * scale))
                x = (c * 6 + i) * cell if anim != "death" else (c * 6 * cell + i * cell)
                img.paste(fr, (x, r * cell), fr)
        draw.line([(0, r * cell + cell - 2), (img.width, r * cell + cell - 2)], fill=(8, 7, 11), width=2)
    img.save(f"docs/art-{NAME}.png")


def main():
    frames, rotations = load_zip(sys.argv[1])
    idle0 = {}
    for (anim, d), (src, pdir, order, mirrored) in sorted(SOURCES.items()):
        got = frames[(src, pdir)]
        cells = [got[i] for i in order]
        if (anim, d) == ("walk", "down"):
            cells = [drop_ground(c) for c in cells]
        if mirrored:
            cells = [c.transpose(Image.FLIP_LEFT_RIGHT) for c in cells]
        placed = place(cells, d)
        if anim == "idle":
            idle0[d] = placed[0]
        strip(placed).save(f"{CHARS}/{NAME}_{anim}_{d}.png")
        print(anim, d, len(placed))
    for d in DIRS:
        strip(actions.attack(idle0[d], d)).save(f"{CHARS}/{NAME}_attack_{d}.png")
        strip(actions.hurt(idle0[d], d)).save(f"{CHARS}/{NAME}_hurt_{d}.png")
    strip(actions.player_death(idle0["down"])).save(f"{CHARS}/{NAME}_death.png")
    place([rotations["east"]], "right")[0].save(f"{CHARS}/{NAME}_idle_sample.png")
    write_frames()
    # every strip the .tres names must exist with the player's frame count
    with open(f"{CHARS}/{NAME}_frames.tres", encoding="utf-8") as f:
        text = f.read()
    for name in os.listdir(CHARS):
        if name.startswith("player_") and name.endswith(".png"):
            twin = f"{NAME}_{name[len('player_'):]}"
            if f"res://assets/art/characters/{twin}" in text:
                a = Image.open(f"{CHARS}/{name}").size
                b = Image.open(f"{CHARS}/{twin}").size
                assert a == b, (name, a, b)
    preview()
    print(NAME, "done")


if __name__ == "__main__":
    main()
