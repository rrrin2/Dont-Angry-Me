#!/usr/bin/env python3
"""Turns the art/ images into game-ready files in assets/."""
import os, sys
from PIL import Image, ImageDraw, ImageChops, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, 'art')
OUT = os.path.join(ROOT, 'assets')
os.makedirs(OUT, exist_ok=True)

SPRITES = ['bou_idle', 'bou_attack', 'bou_hit', 'bou_run',
           'jamai_idle', 'jamai_attack', 'jamai_hit', 'jamai_run']
BGS = ['bg_apartment', 'bg_street', 'bg_rooftop']


def open_art(name):
    p = os.path.join(ART, name + '.png')
    if not os.path.exists(p):
        sys.exit('MISSING art/%s.png' % name)
    return Image.open(p)


def remove_flat_background(im):
    """If the sprite has an opaque dark/flat background, flood it away from the edges."""
    im = im.convert('RGBA')
    w, h = im.size
    corners = [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]
    if all(im.getpixel(c)[3] < 20 for c in corners):
        return im
    seeds = corners + [(w // 2, 0), (w // 2, h - 1), (0, h // 2), (w - 1, h // 2)]
    for s in seeds:
        if im.getpixel(s)[3] > 20:
            ImageDraw.floodfill(im, s, (0, 0, 0, 0), thresh=40)
    return im


def sprite(name):
    im = remove_flat_background(open_art(name))
    alpha = im.getchannel('A').point(lambda a: 255 if a > 24 else 0)
    box = alpha.getbbox()
    if box:
        im = im.crop(box)
    pad = 6
    canvas = Image.new('RGBA', (im.width + pad * 2, im.height + pad * 2), (0, 0, 0, 0))
    canvas.paste(im, (pad, pad))
    im = canvas
    max_h = 760
    if im.height > max_h:
        im = im.resize((round(im.width * max_h / im.height), max_h), Image.LANCZOS)
    im.save(os.path.join(OUT, name + '.png'), optimize=True)


def background(name):
    im = open_art(name).convert('RGB')
    if im.size != (1024, 1536):
        im = im.resize((1024, 1536), Image.LANCZOS)
    im.save(os.path.join(OUT, name + '.jpg'), quality=86)


PROPS = {
    'slipper': (170, 170), 'jharu': (520, 170), 'pillow': (930, 170), 'bat': (1330, 170),
    'flowers': (190, 510), 'cha': (560, 495), 'shield': (945, 510), 'sorry': (1330, 520),
    'coin': (330, 845), 'star': (775, 840), 'heart': (1240, 845),
}


def props():
    im = open_art('props').convert('RGB')
    sx, sy = im.width / 1536.0, im.height / 1024.0
    bg = im.getpixel((4, 4))
    half = 172
    for key, (cx, cy) in PROPS.items():
        cx, cy = cx * sx, cy * sy
        hb = half * sx
        box = (int(cx - hb), int(cy - hb), int(cx + hb), int(cy + hb))
        crop = im.crop(box).convert('RGBA')
        w, h = crop.size
        seeds = []
        for i in range(0, w, 6):
            seeds += [(i, 0), (i, h - 1)]
        for j in range(0, h, 6):
            seeds += [(0, j), (w - 1, j)]
        for sd in seeds:
            px = crop.getpixel(sd)
            if px[3] > 0 and sum(abs(px[k] - bg[k]) for k in range(3)) < 36:
                ImageDraw.floodfill(crop, sd, (bg[0], bg[1], bg[2], 0), thresh=36)
        alpha = crop.getchannel('A').filter(ImageFilter.GaussianBlur(1.2))
        mask = Image.new('L', crop.size, 0)
        d = ImageDraw.Draw(mask)
        m = crop.width * 0.05
        d.ellipse((m, m, crop.width - m, crop.height - m), fill=255)
        mask = mask.filter(ImageFilter.GaussianBlur(crop.width * 0.025))
        alpha = ImageChops.multiply(alpha, mask)
        out = crop
        out.putalpha(alpha)
        out = out.resize((256, 256), Image.LANCZOS)
        out.save(os.path.join(OUT, 'icon_' + key + '.png'), optimize=True)


FACES = [
    ('bou_angry', (12, 735, 152, 1024)), ('bou_laugh', (160, 735, 300, 1024)),
    ('bou_suspicious', (305, 735, 445, 1024)), ('bou_shocked', (450, 735, 590, 1024)),
    ('bou_love', (600, 735, 755, 1024)),
    ('jamai_worried', (778, 745, 915, 1024)), ('jamai_laugh', (930, 745, 1062, 1024)),
    ('jamai_pleading', (1075, 745, 1207, 1024)), ('jamai_shocked', (1220, 745, 1357, 1024)),
    ('jamai_love', (1372, 745, 1530, 1024)),
]


def faces():
    im = open_art('characters_sheet').convert('RGB')
    sx, sy = im.width / 1536.0, im.height / 1024.0
    for key, (a, b, c, d) in FACES:
        crop = im.crop((int(a * sx), int(b * sy), int(c * sx), int(d * sy)))
        side = max(crop.size)
        sq = Image.new('RGB', (side, side), im.getpixel((4, 4)))
        sq.paste(crop, ((side - crop.width) // 2, 0))
        sq = sq.resize((220, 220), Image.LANCZOS)
        sq.save(os.path.join(OUT, 'face_' + key + '.png'), optimize=True)


def app_icon():
    size = 512
    icon = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    grad = Image.new('RGBA', (size, size))
    gd = ImageDraw.Draw(grad)
    for y in range(size):
        t = y / size
        gd.line([(0, y), (size, y)], fill=(int(214 - 90 * t), int(58 - 20 * t), int(106 + 40 * t), 255))
    mask = Image.new('L', (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size - 1, size - 1), radius=110, fill=255)
    icon.paste(grad, (0, 0), mask)
    a = Image.open(os.path.join(OUT, 'face_bou_laugh.png')).convert('RGBA').resize((250, 250))
    b = Image.open(os.path.join(OUT, 'face_jamai_laugh.png')).convert('RGBA').resize((250, 250))
    for img, x in ((a, 20), (b, 242)):
        m = Image.new('L', img.size, 0)
        ImageDraw.Draw(m).ellipse((4, 4, 246, 246), fill=255)
        ring = Image.new('RGBA', (262, 262), (255, 214, 80, 255))
        rm = Image.new('L', (262, 262), 0)
        ImageDraw.Draw(rm).ellipse((0, 0, 261, 261), fill=255)
        icon.paste(ring, (x - 6, 124), rm)
        icon.paste(img, (x, 130), m)
    icon.save(os.path.join(ROOT, 'icon.png'))
    icon.resize((192, 192), Image.LANCZOS).save(os.path.join(ROOT, 'icon_192.png'))


if __name__ == '__main__':
    for s in SPRITES:
        sprite(s)
    for b in BGS:
        background(b)
    props()
    faces()
    app_icon()
    print('Assets ready:', len(os.listdir(OUT)), 'files')
