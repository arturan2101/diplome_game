"""Templar hero skin (batch 22, 5b): the full player animation set for PixelLab character
e5dda490-245d-41af-8f33-3ae8086a7643 ("ruins_hero_templar", pro mode in the style of the
player 4459ec17, Ruins 32 palette; the author chose it from three concepts on 2026-12-11).

Animations used (PixelLab display names in the character ZIP, per direction):
  idle      idle (breathing-idle template); up: idle_north_v2 frames 2, 1, 2, 3 (the
            template showed a cross on the back instead of the cape and the shield)
  walk      walk (walking template); up: walk_north_v2 (cape and shield stay on the back)
  bow       down/left bow, up bow_north_v2, right = left mirrored (every east take drew
            the bow pointing backwards)
  block     block (up: the shield goes to the front, hidden by the body)
  dash      dash                                   daggers  daggers
  spear     down/up/left spear, right = left mirrored
  crossbow  down/left crossbow, up crossbow_north, right = left mirrored
  cast      down/right/up cast, left = right mirrored
  parry     PixelLab frames 1-3 like the player's; left 1, 2, 2 (its last frame turns to
            the viewer)
attack, hurt and death are built from the idle like the player's
(tools/art/make_action_frames.py: attack, hurt, player_death). idle_sample = the east
rotation.

Each strip: 24x24 frames, aligned on the feet of its first frame like the player's
(feet centre over the player's idle feet of that direction, lowest body row on row 22),
snapped to the 32-colour palette, PixelLab's #0f0e14 outline to #08070b, the player's
idle shadow on row 23. Frame counts equal player_*.png, so templar_frames.tres is
player_frames.tres with the paths changed.
Output: assets/art/characters/templar_*.png, templar_frames.tres
Usage (from the project root): python tools/art/import_templar.py <character zip>
"""
import io
import os
import sys
import zipfile

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from import_player_actions import SHADOW, clean, feet  # noqa: E402
import make_action_frames as actions  # noqa: E402

CHARS = "assets/art/characters"
F = 24
DIRS = {"down": "south", "up": "north", "right": "east", "left": "west"}
RECOLOR = {"#0f0e14": "#08070b"}

# (anim, dir) -> (PixelLab animation, PixelLab direction, frames, mirrored)
SOURCES = {}
for d, pd in DIRS.items():
    SOURCES[("idle", d)] = ("idle", pd, [0, 1, 2, 3], False)
    SOURCES[("walk", d)] = ("walk", pd, [0, 1, 2, 3, 4, 5], False)
    SOURCES[("block", d)] = ("block", pd, [0, 1, 2, 3], False)
    SOURCES[("dash", d)] = ("dash", pd, [0, 1, 2, 3], False)
    SOURCES[("daggers", d)] = ("daggers", pd, [0, 1, 2, 3], False)
    SOURCES[("parry", d)] = ("parry", pd, [1, 2, 3], False)
SOURCES.update({
    ("idle", "up"): ("idle_north_v2", "north", [2, 1, 2, 3], False),
    ("walk", "up"): ("walk_north_v2", "north", [0, 1, 2, 3, 4, 5], False),
    ("bow", "down"): ("bow", "south", [0, 1, 2, 3, 4, 5], False),
    ("bow", "up"): ("bow_north_v2", "north", [0, 1, 2, 3, 4, 5], False),
    ("bow", "left"): ("bow", "west", [0, 1, 2, 3, 4, 5], False),
    ("bow", "right"): ("bow", "west", [0, 1, 2, 3, 4, 5], True),
    ("spear", "down"): ("spear", "south", [0, 1, 2, 3], False),
    ("spear", "up"): ("spear", "north", [0, 1, 2, 3], False),
    ("spear", "left"): ("spear", "west", [0, 1, 2, 3], False),
    ("spear", "right"): ("spear", "west", [0, 1, 2, 3], True),
    ("crossbow", "down"): ("crossbow", "south", [0, 1, 2, 3], False),
    ("crossbow", "up"): ("crossbow_north", "north", [0, 1, 2, 3], False),
    ("crossbow", "left"): ("crossbow", "west", [0, 1, 2, 3], False),
    ("crossbow", "right"): ("crossbow", "west", [0, 1, 2, 3], True),
    ("cast", "down"): ("cast", "south", [0, 1, 2, 3], False),
    ("cast", "up"): ("cast", "north", [0, 1, 2, 3], False),
    ("cast", "right"): ("cast", "east", [0, 1, 2, 3], False),
    ("cast", "left"): ("cast", "east", [0, 1, 2, 3], True),
    ("parry", "left"): ("parry", "west", [1, 2, 2], False),
})


def load_zip(path):
    z = zipfile.ZipFile(path)
    frames, rotations = {}, {}
    for n in z.namelist():
        parts = n.split("/")
        if not n.endswith(".png"):
            continue
        img = Image.open(io.BytesIO(z.read(n))).convert("RGBA")
        if "animations" in parts:
            i = parts.index("animations")
            anim, direction = parts[i + 1], parts[i + 2]
            index = int(parts[-1].split("_")[-1].split(".")[0])
            frames.setdefault((anim, direction), {})[index] = img
        elif "rotations" in parts:
            rotations[parts[-1][:-4]] = img
    return frames, rotations


def player_idle(direction):
    return Image.open(f"{CHARS}/player_idle_{direction}.png").convert("RGBA").crop((0, 0, F, F))


def place(cells, direction):
    """Cells (32x32) to 24x24 frames: the strip moved so its first frame's feet sit over the
    player's idle feet of this direction, lowest body row on row 22, palette snapped, the
    player's idle shadow on row 23."""
    idle = player_idle(direction)
    idle_cx, _ = feet(idle, shadow_row=F - 1)
    shadow = [x for x in range(F) if idle.getpixel((x, F - 1)) == SHADOW]
    cx, bottom = feet(cells[0])
    dx, dy = int(round(idle_cx - cx)), (F - 2) - bottom
    out = []
    for cell in cells:
        frame = Image.new("RGBA", (F, F))
        frame.paste(cell, (dx, dy), cell)
        frame = clean(frame, RECOLOR)
        for x in range(F):
            frame.putpixel((x, F - 1), SHADOW if x in shadow else (0, 0, 0, 0))
        out.append(frame)
    return out


def strip(frames):
    img = Image.new("RGBA", (F * len(frames), F))
    for i, f in enumerate(frames):
        img.paste(f, (i * F, 0))
    return img


def write_frames():
    """templar_frames.tres: player_frames.tres with every player_ path changed (same
    animation names, frame counts, speeds and loops)."""
    with open(f"{CHARS}/player_frames.tres", encoding="utf-8") as f:
        text = f.read()
    text = text.replace("res://assets/art/characters/player_", "res://assets/art/characters/templar_")
    with open(f"{CHARS}/templar_frames.tres", "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def main():
    frames, rotations = load_zip(sys.argv[1])
    idle0 = {}
    for (anim, d), (src, pdir, order, mirrored) in sorted(SOURCES.items()):
        got = frames[(src, pdir)]
        cells = [got[i] for i in order]
        if mirrored:
            cells = [c.transpose(Image.FLIP_LEFT_RIGHT) for c in cells]
        placed = place(cells, d)
        if anim == "idle":
            idle0[d] = placed[0]
        strip(placed).save(f"{CHARS}/templar_{anim}_{d}.png")
        print(anim, d, len(placed))
    for d in DIRS:
        strip(actions.attack(idle0[d], d)).save(f"{CHARS}/templar_attack_{d}.png")
        strip(actions.hurt(idle0[d], d)).save(f"{CHARS}/templar_hurt_{d}.png")
    strip(actions.player_death(idle0["down"])).save(f"{CHARS}/templar_death.png")
    place([rotations["east"]], "right")[0].save(f"{CHARS}/templar_idle_sample.png")
    write_frames()
    # every strip the .tres names must exist with the player's frame count
    for name in os.listdir(CHARS):
        if name.startswith("player_") and name.endswith(".png") and name != "player.png":
            twin = f"{CHARS}/templar_{name[len('player_'):]}"
            if os.path.exists(twin):
                a, b = Image.open(f"{CHARS}/{name}").size, Image.open(twin).size
                assert a == b, (name, a, b)
    print("templar done")


if __name__ == "__main__":
    main()
