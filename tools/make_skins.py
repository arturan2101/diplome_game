"""Builds progression/skins.tres (stage 56): the skins of the camp's mirror.
The hero's own look first (free), then the recolours of
assets/art/characters/player_recolors.json (from the art session:
{"id": {"name": ..., "from": ["#rrggbb", ...], "to": [...], "price": n (optional)}}),
then the other characters listed in CHARACTERS (their SpriteFrames must exist).
Usage: python tools/make_skins.py
"""
import json
import os

OUT = "progression/skins.tres"
RECOLORS = "assets/art/characters/player_recolors.json"
RECOLOR_PRICE = 20
# The game's text is English: the names of the art session's recolours by id.
NAMES = {"ash": "Ash", "emerald": "Emerald", "royal": "Royal", "shadow": "Shadow", "frost": "Frost"}
# id, name, price, SpriteFrames path (added only when the file exists)
CHARACTERS = [
    ("templar", "Templar", 50, "res://assets/art/characters/templar_frames.tres"),
    ("ranger", "Ranger", 50, "res://assets/art/characters/ranger_frames.tres"),
]


def color(hex_text):
    h = hex_text.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    return f"Color({r:.4f}, {g:.4f}, {b:.4f}, 1)"


def colors(values):
    return "PackedColorArray(" + ", ".join(color(v)[6:-1] for v in values) + ")"


subs = []
ext = ['[ext_resource type="Script" path="res://progression/skin_catalog.gd" id="1"]',
       '[ext_resource type="Script" path="res://progression/skin_data.gd" id="2"]']
ids = []


def add_skin(skin_id, name, price, extra):
    lines = [f'[sub_resource type="Resource" id="{skin_id}"]', 'script = ExtResource("2")',
             f'id = &"{skin_id}"', f'display_name = "{name}"', f'price = {price}'] + extra
    subs.append("\n".join(lines) + "\n")
    ids.append(skin_id)


add_skin("hero", "Wanderer", 0, [])
if os.path.exists(RECOLORS):
    data = json.load(open(RECOLORS, encoding="utf-8"))
    for skin_id, skin in data.items():
        add_skin(skin_id, NAMES.get(skin_id, skin_id.capitalize()), int(skin.get("price", RECOLOR_PRICE)),
                 [f'recolor_from = {colors(skin["from"])}', f'recolor_to = {colors(skin["to"])}'])
for skin_id, name, price, frames in CHARACTERS:
    if not os.path.exists(frames.replace("res://", "")):
        continue
    ext.append(f'[ext_resource type="SpriteFrames" path="{frames}" id="{skin_id}_frames"]')
    add_skin(skin_id, name, price, [f'sprite_frames = ExtResource("{skin_id}_frames")'])

steps = len(ext) + len(subs) + 1
text = (f'[gd_resource type="Resource" script_class="SkinCatalog" load_steps={steps} format=3]\n\n' + "\n".join(ext)
        + "\n\n" + "\n".join(subs) + '\n[resource]\nscript = ExtResource("1")\nskins = Array[ExtResource("2")](['
        + ", ".join(f'SubResource("{i}")' for i in ids) + "])\n")
open(OUT, "w", encoding="utf-8", newline="\n").write(text)
print("wrote", OUT, len(ids), "skins")
