#!/usr/bin/env python3
"""Don't Angry Me! - cuts the art/ sheets into game-ready files in assets/ (needs Pillow)."""
import os
import sys
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "art")
OUT = os.path.join(ROOT, "assets")
POSES = ["idle", "talk", "run", "jump", "slide", "attack", "block", "hit", "win"]
BOU = ["bou_outfit_01_pink", "bou_outfit_02_jamdani", "bou_outfit_03_home", "bou_outfit_04_eid", "bou_outfit_05_outing"]
JAMAI = ["jamai_outfit_01_lungi", "jamai_outfit_02_punjabi", "jamai_outfit_03_casual", "jamai_outfit_04_office", "jamai_outfit_05_eid"]
SHEETS = {
    "sheet_bou_powers": ([2, 2], ["pw_juta", "pw_jharu", "pw_bshield", "pw_bat"], 360),
    "sheet_jamai_powers": ([2, 2], ["pw_flower", "pw_jshield", "pw_cha", "pw_sorry"], 360),
    "sheet_runner_obstacles": ([4, 4], ["ob_cng", "ob_rickshaw", "ob_bus", "ob_teacart", "ob_barrier", "ob_pothole", "ob_puddle", "ob_dog"], 420),
    "sheet_flappy_jamai": ([4, 3], ["fl_flap", "fl_glide", "fl_drop", "fl_arrive", "fl_ring1", "fl_ring2", "fl_ring3"], 420),
    "sheet_hit_jamai": ([6, 2], ["hit_j1", "hit_j2", "hit_j3", "hit_j4", "hit_j5", "hit_j6", "hit_b1", "hit_b2"], 300),
    "sheet_ui_icons": ([5, 6], ["ui_home", "ui_profile", "ui_wardrobe", "ui_chest", "ui_trophy", "ui_gear", "ui_sound", "ui_back", "ui_coin", "ui_star", "ui_heart"], 220),
    "sheet_bou_chase": ([4], ["chase_1", "chase_2", "chase_3", "chase_4"], 520),
    "sheet_jamai_runner": ([3, 2], ["jr_run", "jr_takeoff", "jr_air", "jr_land", "jr_slide"], 520),
}
BGS = ["landscape_apartment", "landscape_street", "landscape_rooftop", "landscape_flappy", "landscape_runner_side"]


def find_art(name):
    for ext in (".png", ".PNG", ".jpg", ".jpeg"):
        p = os.path.join(ART, name + ext)
        if os.path.exists(p):
            return p
    return None


def _profile(mask, box, axis):
    region = mask.crop(box)
    w, h = region.size
    if axis == 0:
        return list(region.resize((w, 1), Image.BOX).tobytes())
    return list(region.resize((1, h), Image.BOX).tobytes())


def _cut_lines(prof, k):
    """k-1 cut positions at the emptiest places near the even split points."""
    n = len(prof)
    if k <= 1 or n == 0:
        return []
    top = max(prof) or 1
    cuts = []
    for i in range(1, k):
        target = n * i / k
        lo = max(0, int(n * (i - 0.45) / k))
        hi = min(n - 1, int(n * (i + 0.45) / k))
        mn = min(prof[lo:hi + 1])
        tol = mn + top * 0.015
        best, bd = lo, 1e9
        for j in range(lo, hi + 1):
            if prof[j] <= tol and abs(j - target) < bd:
                bd, best = abs(j - target), j
        cuts.append(best)
    return cuts


def cells_for(img, rows, cols_first=False):
    mask = img.getchannel("A").point(lambda a: 255 if a > 40 else 0)
    w, h = img.size
    rects = []
    if cols_first:
        ncols = rows[0]
        xs = [0] + _cut_lines(_profile(mask, (0, 0, w, h), 0), ncols) + [w]
        cols = []
        for c in range(ncols):
            band = (xs[c], 0, xs[c + 1], h)
            ys = [0] + _cut_lines(_profile(mask, band, 1), len(rows)) + [h]
            cols.append([(xs[c], ys[r], xs[c + 1], ys[r + 1]) for r in range(len(rows))])
        for r in range(len(rows)):
            for c in range(ncols):
                rects.append(cols[c][r])
        return rects
    ys = [0] + _cut_lines(_profile(mask, (0, 0, w, h), 1), len(rows)) + [h]
    for r, count in enumerate(rows):
        band = (0, ys[r], w, ys[r + 1])
        prof = _profile(mask, band, 0)
        x_lo = next((i for i, v in enumerate(prof) if v > 0), 0)
        x_hi = len(prof) - next((i for i, v in enumerate(reversed(prof)) if v > 0), 0)
        xs = [x_lo] + [x_lo + c for c in _cut_lines(prof[x_lo:x_hi], count)] + [x_hi]
        for c in range(count):
            rects.append((xs[c], ys[r], xs[c + 1], ys[r + 1]))
    return rects


def cut_rect(img, rect, pad=4):
    piece = img.crop(rect)
    box = piece.getchannel("A").point(lambda a: 255 if a > 12 else 0).getbbox()
    if not box:
        return None
    piece = piece.crop(box)
    out = Image.new("RGBA", (piece.width + pad * 2, piece.height + pad * 2), (0, 0, 0, 0))
    out.paste(piece, (pad, pad))
    return out


def save_png(im, name, max_side=0):
    if max_side and max(im.size) > max_side:
        s = max_side / max(im.size)
        im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
    im.save(os.path.join(OUT, name + ".png"))


def slice_sheet(path, rows, names, max_side=0, cols_first=False):
    img = Image.open(path).convert("RGBA")
    rects = cells_for(img, rows, cols_first)
    made = 0
    for i, name in enumerate(names):
        if i >= len(rects):
            break
        piece = cut_rect(img, rects[i])
        if piece is not None and piece.width > 20 and piece.height > 20:
            save_png(piece, name, max_side)
            made += 1
    return made


def background(src, name):
    im = Image.open(src).convert("RGB")
    if im.width > 1600:
        s = 1600 / im.width
        im = im.resize((1600, round(im.height * s)), Image.LANCZOS)
    im.save(os.path.join(OUT, name + ".jpg"), quality=86)


def app_icon():
    size = 512
    icon = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    grad = Image.new("RGBA", (size, size))
    gd = ImageDraw.Draw(grad)
    for y in range(size):
        t = y / size
        gd.line([(0, y), (size, y)], fill=(int(226 - 100 * t), int(64 - 24 * t), int(110 + 30 * t), 255))
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, size - 1, size - 1), radius=112, fill=255)
    icon.paste(grad, (0, 0), m)
    for name, x in (("hit_b1", 10), ("hit_j2", 240)):
        p = os.path.join(OUT, name + ".png")
        if os.path.exists(p):
            im = Image.open(p).convert("RGBA")
            im.thumbnail((262, 262))
            icon.paste(im, (x, size - im.height - 40), im)
    icon.save(os.path.join(ROOT, "icon.png"))
    icon.resize((192, 192), Image.LANCZOS).save(os.path.join(ROOT, "icon_192.png"))


def main():
    os.makedirs(OUT, exist_ok=True)
    need = BOU + JAMAI + list(SHEETS.keys()) + BGS
    missing = [n for n in need if not find_art(n)]
    if missing:
        print("MISSING ART in art/:")
        for n in missing:
            print("   " + n + ".png")
        sys.exit(2)
    print("Cutting outfits into poses...")
    for who, lst in (("bou", BOU), ("jamai", JAMAI)):
        for i, n in enumerate(lst):
            names = ["%s_o%d_%s" % (who, i + 1, p) for p in POSES]
            got = slice_sheet(find_art(n), [3, 3, 3], names, 620, True)
            print("  %s: %d/9" % (n, got))
            if got < 9:
                sys.exit(3)
    print("Cutting gameplay sheets...")
    for n, (rows, names, side) in SHEETS.items():
        got = slice_sheet(find_art(n), rows, names, side)
        print("  %s: %d/%d" % (n, got, len(names)))
    for n in BGS:
        background(find_art(n), n)
    app_icon()
    print("Assets ready:", len(os.listdir(OUT)), "files")


if __name__ == "__main__":
    main()
