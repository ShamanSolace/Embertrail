#!/usr/bin/env python3
"""NPC composites from approved parts, and placeholder silhouettes for the three unapproved classes.

Rogue, Ferryman and Graveyard Keeper are not in the approved pack. These sheets match the
approved frame sizes (walk 32x48, battle 64x64) and use the shared palette. Rival sheets flip
cloth colours only. Skin, madder, flame, gilt and the ink outline stay put.
"""

from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
PARTS = ROOT / "assets" / "approved" / "sprites" / "npc_parts"
OUT_NPC = ROOT / "assets" / "npcs"
OUT_PH = ROOT / "assets" / "placeholders"
OUT_NPC.mkdir(parents=True, exist_ok=True)
OUT_PH.mkdir(parents=True, exist_ok=True)

INK = (11, 15, 26, 255)
SKIN = (168, 126, 88, 255)
SKIN_DK = (122, 86, 60, 255)
EARTH_DK = (53, 36, 24, 255)
EARTH = (85, 56, 32, 255)
TIMBER = (122, 82, 48, 255)
PARCH = (196, 154, 90, 255)
VELLUM = (226, 201, 146, 255)
SNOW = (214, 219, 227, 255)
SLATE = (59, 77, 107, 255)
SLATE_LT = (91, 104, 128, 255)
MADDER = (143, 68, 54, 255)
FLAME = (232, 162, 60, 255)
EMBER = (196, 111, 36, 255)
GILT = (192, 143, 50, 255)
BOOT = (53, 36, 24, 255)

HEAD_OFFSET = {
    "average": 0, "broad": 0, "sturdy": 1, "slight": 0,
    "lean": -1, "tall": -3, "stooped": 2, "small": 8,
}

CAST = {
    "bresk": ("sturdy", None, "wool_hood", "long_coat"),
    "nim": ("lean", "long_braid", None, "plain_robe"),
    "pell": ("broad", "tousled", None, "patched_cloak"),
    "ossa": ("average", "shoulder_loose", None, "patched_cloak"),
    "tavi": ("small", "cropped", None, "plain_robe"),
    "bram": ("tall", None, "fur_lined_hood", "long_coat"),
    "elder": ("stooped", None, "fur_lined_hood", "long_coat"),
    "healer": ("lean", "long_braid", None, "plain_robe"),
}


def composite(body, hair, hood, garment):
    base = Image.open(PARTS / f"body_{body}.png").convert("RGBA")
    out = base.copy()
    dy = HEAD_OFFSET[body]
    if hair and not hood:
        layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
        layer.paste(Image.open(PARTS / f"hair_{hair}.png").convert("RGBA"), (0, dy))
        out.alpha_composite(layer)
    if hood:
        layer = Image.new("RGBA", base.size, (0, 0, 0, 0))
        layer.paste(Image.open(PARTS / f"headwear_{hood}.png").convert("RGBA"), (0, dy))
        out.alpha_composite(layer)
    if garment:
        out.alpha_composite(Image.open(PARTS / f"outer_garment_{garment}.png").convert("RGBA"))
    return out


def px(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height and c[3]:
        im.putpixel((x, y), c)


def rect(im, x, y, w, h, c):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            px(im, xx, yy, c)


def figure(im, x, y, kind, pose, step, rival):
    """A 32x48 figure drawn in place. Cloth colours flip for the rival. Tools do not."""
    cloth = EARTH
    cloth_dk = EARTH_DK
    cloth_lt = TIMBER
    if kind == "ferryman":
        cloth, cloth_dk, cloth_lt = SLATE, (39, 65, 93, 255), SLATE_LT
    if rival:
        cloth, cloth_dk, cloth_lt = VELLUM, PARCH, SNOW
    skin = SKIN
    boot = BOOT
    leg = 1 if step in (1, 3) else 0
    if pose == "down":
        rect(im, x + 12, y + 34 + (0 if leg == 0 else 2), 4, 10, boot)
        rect(im, x + 18, y + 34 + (2 if leg == 0 else 0), 4, 10, boot)
        rect(im, x + 10, y + 16, 14, 22, cloth)
        rect(im, x + 10, y + 16, 2, 22, cloth_dk)
        rect(im, x + 22, y + 16, 2, 22, cloth_dk)
        rect(im, x + 12, y + 6, 10, 12, skin)
        rect(im, x + 12, y + 4, 10, 4, cloth_dk)
        px(im, x + 14, y + 10, INK)
        px(im, x + 18, y + 10, INK)
        px(im, x + 16, y + 13, SKIN_DK)
    elif pose == "up":
        rect(im, x + 12, y + 34 + leg, 4, 10, boot)
        rect(im, x + 18, y + 36 - leg, 4, 10, boot)
        rect(im, x + 10, y + 16, 14, 22, cloth)
        rect(im, x + 11, y + 4, 12, 14, cloth_dk)
    else:
        face_r = pose == "right"
        rect(im, x + 14, y + 34 + leg, 4, 10, boot)
        rect(im, x + 12, y + 36 - leg, 4, 8, boot)
        rect(im, x + 10, y + 16, 12, 22, cloth)
        rect(im, x + 10, y + 16, 2, 22, cloth_dk)
        rect(im, x + 14, y + 6, 8, 12, skin)
        rect(im, x + 14, y + 4, 8, 4, cloth_dk)
        eye = x + 18 if face_r else x + 15
        px(im, eye, y + 10, INK)
    # class tool, never flipped
    wood = TIMBER
    if kind == "rogue":
        rect(im, x + 24, y + 18, 2, 8, GILT)
        px(im, x + 23, y + 18, GILT)
        rect(im, x + 12, y + 4, 10, 3, cloth_dk)  # hood line
    elif kind == "ferryman":
        rect(im, x + 26, y + 8, 2, 32, wood)
        px(im, x + 25, y + 10, wood)
    elif kind == "graveyard":
        rect(im, x + 4, y + 22, 6, 8, VELLUM)
        rect(im, x + 5, y + 23, 4, 6, INK)
        px(im, x + 8, y + 14, EMBER)
        px(im, x + 8, y + 13, FLAME)
    # madder sash stays madder for both
    rect(im, x + 12, y + 24, 8, 2, MADDER)
    # ink outline
    src = im.copy()
    for yy in range(y, y + 48):
        for xx in range(x, x + 32):
            if src.getpixel((xx, yy))[3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = xx + dx, yy + dy
                    if x <= nx < x + 32 and y <= ny < y + 48 and src.getpixel((nx, ny))[3]:
                        im.putpixel((xx, yy), INK)
                        break


def walk_sheet(kind, rival):
    sheet = Image.new("RGBA", (128, 192), (0, 0, 0, 0))
    poses = ["down", "left", "right", "up"]
    for row, pose in enumerate(poses):
        for col in range(4):
            figure(sheet, col * 32, row * 48, kind, pose, col, rival)
    return sheet


def battle_sheet(kind, rival):
    """64x64 cells, 4 columns, 5 rows. Figure sits on the ground line of the cell."""
    sheet = Image.new("RGBA", (256, 320), (0, 0, 0, 0))
    # Reuse the walk figure, placed at the bottom of each cell (integer, no scale-up of approved art;
    # these frames are drawn here because this class has no approved sheet).
    poses_for_row = ["down", "down", "right", "down", "down"]
    for row in range(5):
        frames = 4 if row < 3 else 2
        for col in range(frames):
            cell = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
            # Draw the 32x48 figure in the lower-left of a temp, then blit at (16, 16) so feet sit at y=64.
            tmp = Image.new("RGBA", (32, 48), (0, 0, 0, 0))
            figure(tmp, 0, 0, kind, poses_for_row[row], col, rival)
            cell.paste(tmp, (16, 16), tmp)
            sheet.paste(cell, (col * 64, row * 64))
    return sheet


def main():
    for name, spec in CAST.items():
        composite(*spec).save(OUT_NPC / f"npc_{name}.png")
    for kind in ("rogue", "ferryman", "graveyard"):
        walk_sheet(kind, False).save(OUT_PH / f"walk_{kind}.png")
        walk_sheet(kind, True).save(OUT_PH / f"walk_rival_{kind}.png")
        battle_sheet(kind, False).save(OUT_PH / f"battle_{kind}.png")
        battle_sheet(kind, True).save(OUT_PH / f"battle_rival_{kind}.png")
    print("cast ok", len(CAST), "npcs + 3 placeholder classes")


if __name__ == "__main__":
    main()
