#!/usr/bin/env python3
"""Don't Angry Me! - cuts art/ sheets into game-ready assets/ (needs Pillow)."""
import os
import sys
from collections import deque
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "art")
OUT = os.path.join(ROOT, "assets")
POSES = ["idle", "talk", "run", "jump", "slide", "attack", "block", "hit", "win"]
BOU = ["bou_outfit_01_pink", "bou_outfit_02_jamdani", "bou_outfit_03_home", "bou_outfit_04_eid", "bou_outfit_05_outing"]
JAMAI = ["jamai_outfit_01_lungi", "jamai_outfit_02_punjabi", "jamai_outfit_03_casual", "jamai_outfit_04_office", "jamai_outfit_05_eid"]
# name: (rows, names, max side, blob mode keeps limbs that cross cut lines)
SHEETS = {
    "sheet_bou_powers": ([2, 2], ["pw_juta", "pw_jharu", "pw_bshield", "pw_bat"], 360, False),
    "sheet_jamai_powers": ([2, 2], ["pw_flower", "pw_jshield", "pw_cha", "pw_sorry"], 360, False),
    "sheet_runner_obstacles": ([4, 4], ["ob_cng", "ob_rickshaw", "ob_bus", "ob_teacart", "ob_barrier", "ob_pothole", "ob_puddle", "ob_dog"], 420, True),
    "sheet_flappy_jamai": ([4, 3], ["fl_flap", "fl_glide", "fl_drop", "fl_arrive", "fl_ring1", "fl_ring2", "fl_ring3"], 460, True),
    "sheet_hit_jamai": ([6, 2], ["hit_j1", "hit_j2", "hit_j3", "hit_j4", "hit_j5", "hit_j6", "hit_b1", "hit_b2"], 300, True),
    "sheet_ui_icons": ([5, 6], ["ui_home", "ui_profile", "ui_wardrobe", "ui_chest", "ui_trophy", "ui_gear", "ui_sound", "ui_back", "ui_coin", "ui_star", "ui_heart"], 220, False),
    "sheet_bou_chase": ([4], ["chase_1", "chase_2", "chase_3", "chase_4"], 520, True),
    "sheet_jamai_runner": ([3, 2], ["jr_run", "jr_takeoff", "jr_air", "jr_land", "jr_slide"], 520, True),
    "sheet_jamai_back": ([5], ["jb_run1", "jb_run2", "jb_jump", "jb_slide", "jb_hit"], 520, True),
    "sheet_bou_back": ([3], ["bb_run1", "bb_run2", "bb_grab"], 560, True),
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


def _components(img, step):
    a = img.getchannel("A")
    sw, sh = max(1, a.width // step), max(1, a.height // step)
    small = a.resize((sw, sh), Image.BOX).point(lambda v: 255 if v > 18 else 0)
    px = small.load()
    label = [[-1] * sw for _ in range(sh)]
    comps = []
    for y in range(sh):
        for x in range(sw):
            if px[x, y] == 0 or label[y][x] >= 0:
                continue
            cid = len(comps)
            q = deque([(x, y)])
            label[y][x] = cid
            pts = []
            while q:
                cx, cy = q.popleft()
                pts.append((cx, cy))
                for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1), (cx + 1, cy + 1), (cx - 1, cy - 1), (cx + 1, cy - 1), (cx - 1, cy + 1)):
                    if 0 <= nx < sw and 0 <= ny < sh and label[ny][nx] < 0 and px[nx, ny]:
                        label[ny][nx] = cid
                        q.append((nx, ny))
            xs = [p[0] for p in pts]
            ys = [p[1] for p in pts]
            comps.append({"pts": pts, "cx": sum(xs) / len(xs) * step, "cy": sum(ys) / len(ys) * step,
                          "w": (max(xs) - min(xs) + 1) * step, "n": len(pts)})
    return comps, (sw, sh)


def blob_pieces(img, rects, step=3):
    """Assign every connected blob to the cell holding its centre, so limbs crossing a cut line stay attached."""
    comps, (sw, sh) = _components(img, step)
    groups = [[] for _ in rects]
    for c in comps:
        best, bd = -1, 1e18
        for i, (x0, y0, x1, y1) in enumerate(rects):
            if x0 <= c["cx"] < x1 and y0 <= c["cy"] < y1:
                best = i
                break
            dx = max(x0 - c["cx"], 0, c["cx"] - x1)
            dy = max(y0 - c["cy"], 0, c["cy"] - y1)
            if dx * dx + dy * dy < bd:
                bd, best = dx * dx + dy * dy, i
        if best >= 0:
            groups[best].append(c)
    pieces = []
    for i, (x0, y0, x1, y1) in enumerate(rects):
        g = groups[i]
        cell_w = x1 - x0
        if not g or any(c["w"] > cell_w * 1.35 for c in g):
            pieces.append(cut_rect(img, rects[i]))
            continue
        m = Image.new("L", (sw, sh), 0)
        mp = m.load()
        for c in g:
            for x, y in c["pts"]:
                mp[x, y] = 255
        m = m.filter(ImageFilter.MaxFilter(3)).resize(img.size, Image.NEAREST)
        out = img.copy()
        out.putalpha(Image.composite(img.getchannel("A"), Image.new("L", img.size, 0), m))
        box = out.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox()
        if not box:
            pieces.append(None)
            continue
        out = out.crop(box)
        pad = Image.new("RGBA", (out.width + 8, out.height + 8), (0, 0, 0, 0))
        pad.paste(out, (4, 4))
        pieces.append(pad)
    return pieces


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


def slice_sheet(path, rows, names, max_side=0, cols_first=False, blob=False):
    img = Image.open(path).convert("RGBA")
    rects = cells_for(img, rows, cols_first)[: len(names)]
    pieces = blob_pieces(img, rects) if blob else [cut_rect(img, r) for r in rects]
    made = 0
    for name, piece in zip(names, pieces):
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
    return im


def runner_road(im):
    """Paint out the painted lane dashes so the game can draw moving ones."""
    w, h = im.size
    vx, vy = 0.515 * w, 0.392 * h
    poly = [(vx - 0.01 * w, vy), (vx + 0.01 * w, vy), (1.05 * w, h), (-0.05 * w, h)]
    road = Image.new("L", (w, h), 0)
    ImageDraw.Draw(road).polygon(poly, fill=255)
    gray = im.convert("L")
    hsv = im.convert("HSV")
    sat = hsv.getchannel("S")
    bright = Image.eval(gray, lambda v: 255 if v > 125 else 0)
    lowsat = Image.eval(sat, lambda v: 255 if v < 115 else 0)
    from PIL import ImageChops
    dash = ImageChops.multiply(ImageChops.multiply(bright, lowsat), road)
    dash = dash.filter(ImageFilter.MaxFilter(9))
    from PIL import ImageStat
    keep = ImageChops.subtract(road, dash)
    mean = ImageStat.Stat(im, keep).mean
    base = im.copy()
    fill = Image.new("RGB", (w, h), tuple(int(v) for v in mean))
    base.paste(fill, (0, 0), dash)
    soft = base.filter(ImageFilter.GaussianBlur(5))
    out = im.copy()
    out.paste(soft, (0, 0), dash.filter(ImageFilter.GaussianBlur(2)))
    out.save(os.path.join(OUT, "landscape_road.jpg"), quality=86)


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
    for n, (rows, names, side, blob) in SHEETS.items():
        got = slice_sheet(find_art(n), rows, names, side, False, blob)
        print("  %s: %d/%d" % (n, got, len(names)))
    for n in BGS:
        im = background(find_art(n), n)
        if n == "landscape_street":
            runner_road(im)
    app_icon()
    print("Assets ready:", len(os.listdir(OUT)), "files")


if __name__ == "__main__":
    main()
