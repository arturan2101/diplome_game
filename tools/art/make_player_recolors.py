"""Hero recolours (batch 22, 5a): palette swaps applied by a shader in the game.

Writes assets/art/characters/player_recolors.json:
  {"id": {"name": "...", "from": ["#rrggbb", ...], "to": ["#rrggbb", ...]}}
"from" are the clothing colours of player_*.png: the hood and cloak (three reds) and the
tunic (two blues). Skin, outline, leather, weapons and effects are left alone. Every "to"
colour is from the 32-colour palette (docs/art-style.md).

And a preview, docs/art-player-recolors.png: each skin's idle in four directions and a few
action frames, on the camp grass and on the ruins floor.

Run from the project root: python tools/art/make_player_recolors.py
"""
import json

from PIL import Image

CHARS = "assets/art/characters"
FROM = ["#e85a3a", "#a82a30", "#5a1820", "#3a7ac0", "#1e3f6a"]

# id: (name, hood light, hood mid, hood dark, tunic light, tunic dark)
SKINS = {
    "ash": ("Пепельный", "#d8d4c4", "#9aa2ad", "#5d6072", "#767a8c", "#3f4050"),
    "emerald": ("Изумрудный", "#8ac060", "#5a8a4a", "#263a32", "#b07040", "#7a4a2c"),
    "royal": ("Королевский", "#9a5ae0", "#4a2a78", "#1f1e29", "#e09a20", "#8a4a10"),
    "shadow": ("Теневой", "#4c4e5f", "#2a2935", "#0f0e14", "#a82a30", "#5a1820"),
    "frost": ("Морозный", "#7ac0f0", "#3a7ac0", "#1e3f6a", "#f4f0e0", "#9aa2ad"),
}


def recolor(img, to):
    table = {tuple(int(f[i:i + 2], 16) for i in (1, 3, 5)): tuple(int(t[i:i + 2], 16) for i in (1, 3, 5))
             for f, t in zip(FROM, to)}
    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            p = px[x, y]
            if p[3] and p[:3] in table:
                px[x, y] = table[p[:3]] + (p[3],)
    return out


def preview(path):
    fw = 24
    views = [("idle", d, 0) for d in ("down", "left", "right", "up")] + \
        [("attack", "right", 3), ("bow", "down", 3), ("dash", "left", 1), ("cast", "down", 3)]
    frames = []
    for anim, d, i in views:
        im = Image.open(f"{CHARS}/player_{anim}_{d}.png").convert("RGBA")
        frames.append(im.crop((i * fw, 0, i * fw + fw, fw)))
    rows = [("original", FROM)] + [(k, v[1:]) for k, v in SKINS.items()]
    W, H = len(views) * fw * 2, len(rows) * fw
    out = Image.new("RGBA", (W, H))
    for r, (_, to) in enumerate(rows):
        for half, bg in enumerate(((0x5a, 0x8a, 0x4a, 255), (0x34, 0x34, 0x42, 255))):
            for i, f in enumerate(frames):
                cell = Image.new("RGBA", (fw, fw), bg)
                cell.alpha_composite(recolor(f, to))
                out.paste(cell, ((half * len(views) + i) * fw, r * fw))
    out.resize((W * 4, H * 4), Image.NEAREST).save(path)


def main():
    data = {k: {"name": v[0], "from": FROM, "to": list(v[1:])} for k, v in SKINS.items()}
    with open(f"{CHARS}/player_recolors.json", "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
        f.write("\n")
    preview("docs/art-player-recolors.png")
    print("player recolours written:", ", ".join(SKINS))


if __name__ == "__main__":
    main()
