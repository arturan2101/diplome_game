"""Build the dragon companion flight strips and SpriteFrames from tools/art/dragon_src.

Sources (tools/art/dragon_src/<variant>/, ignored by Godot through .gdignore):
- base_<dir>.png: the approved 32x32 views (south, east, north, west), hand-edited.
- <dir>_<n>.png: one clean flight cycle per direction. PixelLab pixminimax frames
  (characters ruins_dragon_i_v2 / ruins_dragon_ga_v2), cut to one wing beat, with the
  head pasted back from base_<dir>.png at the measured bob offset so it does not
  flicker. Square canvases (32, 40 or 48 px) with the 32x32 base view centred.

Output (assets/art/characters/dragon/):
- dragon_<variant>_fly_<down|right|up|left>.png: horizontal strips of CANVAS x CANVAS frames,
  the centre of the 32x32 base view at the centre of every frame (pivot = frame centre).
- dragon_<variant>_frames.tres: SpriteFrames with fly_down / fly_right / fly_up / fly_left.

Run: python tools/art/import_dragons.py
"""
import glob
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, "tools", "art", "dragon_src")
OUT = os.path.join(ROOT, "assets", "art", "characters", "dragon")
RES = "res://assets/art/characters/dragon"
CANVAS = 40
DIRS = {"south": "down", "east": "right", "north": "up", "west": "left"}
# frames per second for each variant and direction (one wing beat per loop)
FPS = {
    "red": {"south": 8, "east": 8, "north": 8, "west": 8},
    "teal": {"south": 10, "east": 10, "north": 8, "west": 10},
}


def load_cycle(variant: str, direction: str) -> list:
    paths = glob.glob(os.path.join(SRC, variant, f"{direction}_*.png"))
    paths.sort(key=lambda p: int(os.path.basename(p).split("_")[1].split(".")[0]))
    frames = []
    for path in paths:
        img = Image.open(path).convert("RGBA")
        offset = (img.width - 32) // 2
        # put the centre of the 32x32 base view at the centre of the output frame
        shift = (CANVAS - 32) // 2 - offset
        canvas = Image.new("RGBA", (CANVAS, CANVAS))
        if shift >= 0:
            canvas.alpha_composite(img, (shift, shift))
        else:
            cut = img.crop((-shift, -shift, -shift + CANVAS, -shift + CANVAS))
            if cut.getbbox() != img.getbbox() and img.getbbox() is not None:
                # make sure the crop did not clip any pixels
                assert sum(1 for p in img.getdata() if p[3]) == sum(1 for p in cut.getdata() if p[3]), path
            canvas.alpha_composite(cut)
        frames.append(canvas)
    return frames


def write_strip(frames: list, path: str) -> None:
    strip = Image.new("RGBA", (CANVAS * len(frames), CANVAS))
    for i, frame in enumerate(frames):
        strip.alpha_composite(frame, (i * CANVAS, 0))
    strip.save(path)


def write_frames_tres(variant: str, counts: dict, path: str) -> None:
    anims = list(DIRS.items())
    lines = [f'[gd_resource type="SpriteFrames" load_steps={1 + len(anims) + sum(counts.values())} format=3]', ""]
    for k, (_, name) in enumerate(anims):
        lines.append(f'[ext_resource type="Texture2D" path="{RES}/dragon_{variant}_fly_{name}.png" id="s{k}"]')
    lines.append("")
    for k, (direction, name) in enumerate(anims):
        for i in range(counts[direction]):
            lines += [f'[sub_resource type="AtlasTexture" id="{name}{i}"]', f'atlas = ExtResource("s{k}")',
                      f"region = Rect2({i * CANVAS}, 0, {CANVAS}, {CANVAS})", ""]
    blocks = []
    for direction, name in anims:
        frames = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("%s%d")\n}' % (name, i)
                           for i in range(counts[direction]))
        blocks.append('{\n"frames": [%s],\n"loop": true,\n"name": &"fly_%s",\n"speed": %.1f\n}'
                      % (frames, name, FPS[variant][direction]))
    lines += ["[resource]", "animations = [%s]" % ", ".join(blocks), ""]
    with open(path, "w", encoding="utf-8", newline="\n") as file:
        file.write("\n".join(lines))


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    for variant in FPS:
        counts = {}
        for direction, name in DIRS.items():
            frames = load_cycle(variant, direction)
            counts[direction] = len(frames)
            write_strip(frames, os.path.join(OUT, f"dragon_{variant}_fly_{name}.png"))
        write_frames_tres(variant, counts, os.path.join(OUT, f"dragon_{variant}_frames.tres"))
        print(variant, counts)


if __name__ == "__main__":
    main()
