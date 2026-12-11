"""Element effects v3 (2026-12-12): reworked element looks made in the PixelLab VFX
editor (vfx_workbench, free: no generations), picked by the author from several variants.

Each effect was exported from the editor ("My effects" on pixellab.ai keeps the editable
version). The export is a grid PNG + JSON; this script downloads it, puts every frame on
a fixed canvas so the anchor is where the game expects it, and writes a horizontal strip.

Output, assets/art/fx/:
  water_splash_l1.png   water, level 1: three splashes in a line, one after another
  water_splash_l2.png   water, level 2: four splashes in a diamond, the last one bigger
  ice_spikes_l3.png     water, level 3 (ice): ice spikes break out at the level 2 points
                        all three: 10 frames of 56x32, 14 fps, play once; the caster is at
                        the left edge, middle row (0, 16); the effect points right
  element3_frames.tres  SpriteFrames with all of the above (names = file names)

Sources (pixel tools image id, export name, caster position in the export canvas):
  water_splash_l1  d9428889-74f5-4879-ba5d-af0eadde3887  water-splash-l1      (1, 9)
                   My effects e6b5ef6c-813c-47a0-a003-28c0add27cd6
  water_splash_l2  7c283781-5afe-40c9-bd22-d9bf20e1d666  water-splash-l2      (1, 15)
                   My effects 78f9c071-ee61-4b60-ad9c-5247e08456c5
  ice_spikes_l3    e25da118-b5c4-4254-869a-8e1e6e890922  water-ice-spikes-l3  (0, 16)
                   My effects 6431a53d-cd09-4ae2-8fe3-e6dce40f803f
Water parts: water_splash x0.28-0.38 and ice_spikes x0.3-0.36, staggered in time.

Run from the project root: python tools/art/import_vfx.py
"""
import json
import os
import tempfile
import urllib.request

from PIL import Image

OUT = "assets/art/fx"
URL = "https://api.pixellab.ai/mcp/pixel-tools/{id}/{name}.{ext}"

# name: (image id, export name, caster x, caster y, canvas w, canvas h, fps, loop)
EFFECTS = {
    "water_splash_l1": ("d9428889-74f5-4879-ba5d-af0eadde3887", "water-splash-l1", 1, 9, 56, 32, 14.0, False),
    "water_splash_l2": ("7c283781-5afe-40c9-bd22-d9bf20e1d666", "water-splash-l2", 1, 15, 56, 32, 14.0, False),
    "ice_spikes_l3": ("e25da118-b5c4-4254-869a-8e1e6e890922", "water-ice-spikes-l3", 0, 16, 56, 32, 14.0, False),
}


def download(image_id, name, folder):
    paths = {}
    for ext in ("png", "json"):
        path = os.path.join(folder, f"{name}.{ext}")
        urllib.request.urlretrieve(URL.format(id=image_id, name=name, ext=ext), path)
        paths[ext] = path
    return paths


def place(png, js, cx, cy, w, h):
    """Frames of the export on a w x h canvas with the anchor (cx, cy) moved to (0, h/2)."""
    sheet = Image.open(png).convert("RGBA")
    frames = json.load(open(js, encoding="utf-8"))["frames"]
    frames = frames if isinstance(frames, list) else list(frames.values())
    strip = Image.new("RGBA", (w * len(frames), h))
    for i, f in enumerate(frames):
        r, o = f["frame"], f["spriteSourceSize"]
        piece = sheet.crop((r["x"], r["y"], r["x"] + r["w"], r["y"] + r["h"]))
        cell = Image.new("RGBA", (w, h))
        cell.paste(piece, (o["x"] - cx, o["y"] - (cy - h // 2)), piece)
        strip.alpha_composite(cell, (i * w, 0))
    return strip, len(frames)


def frames_tres(entries, path):
    """Same layout as make_elements2.frames_tres."""
    lines = [f'[gd_resource type="SpriteFrames" load_steps={1 + len(entries) + sum(e[3] for e in entries)} format=3]', ""]
    for name, _, _, _, _ in entries:
        lines.append(f'[ext_resource type="Texture2D" path="res://{OUT}/{name}.png" id="{name}"]')
    lines.append("")
    for name, w, h, count, _ in entries:
        for i in range(count):
            lines += [f'[sub_resource type="AtlasTexture" id="{name}_{i}"]', f'atlas = ExtResource("{name}")',
                      f"region = Rect2({i * w}, 0, {w}, {h})", ""]
    blocks = []
    for name, _, _, count, (speed, loop) in entries:
        fr = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("%s_%d")\n}' % (name, i) for i in range(count))
        blocks.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}'
                      % (fr, "true" if loop else "false", name, speed))
    lines += ["[resource]", "animations = [" + ", ".join(blocks) + "]", ""]
    with open(path, "w", encoding="utf-8", newline="\n") as file:
        file.write("\n".join(lines))


def main():
    entries = []
    with tempfile.TemporaryDirectory() as tmp:
        for name, (image_id, export, cx, cy, w, h, fps, loop) in EFFECTS.items():
            paths = download(image_id, export, tmp)
            strip, count = place(paths["png"], paths["json"], cx, cy, w, h)
            strip.save(f"{OUT}/{name}.png")
            entries.append((name, w, h, count, (fps, loop)))
            print(f"{name}: {count} x {w}x{h}")
    frames_tres(entries, f"{OUT}/element3_frames.tres")
    print("element3_frames.tres written")


if __name__ == "__main__":
    main()
