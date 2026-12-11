"""Generator aset gambar Replication Rescue (buatan sendiri, bebas lisensi).
Jalankan: python3 tools/generate_images.py  (butuh Pillow)
"""
import os, random
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(ROOT, "assets", "img")
ABOUT = os.path.join(ROOT, "assets", "about")
os.makedirs(IMG, exist_ok=True)
os.makedirs(ABOUT, exist_ok=True)

FONT_B = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def font(size):
    try:
        return ImageFont.truetype(FONT_B, size)
    except Exception:
        return ImageFont.load_default()


def new(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def R(d, x, y, w, h, c, s=2):
    d.rectangle([x * s, y * s, (x + w) * s - 1, (y + h) * s - 1], fill=c)


# ---------------------------------------------------------------- player
SKIN = (255, 214, 170, 255)
CAP = (0, 190, 200, 255)
CAPD = (0, 140, 150, 255)
JK = (37, 99, 235, 255)
JKD = (29, 70, 170, 255)
PACK = (251, 146, 60, 255)
PACKD = (194, 100, 30, 255)
PANTS = (40, 44, 70, 255)
SHOE = (235, 235, 245, 255)
EYE = (20, 20, 30, 255)
WHITE = (250, 250, 250, 255)
GLOVE = (250, 204, 21, 255)


def player(frame):
    im = new(32, 44)
    d = ImageDraw.Draw(im)
    # backpack
    R(d, 1, 9, 3, 7, PACK)
    R(d, 1, 9, 3, 1, PACKD)
    R(d, 1, 15, 3, 1, PACKD)
    legs = {
        "idle": ([(4, 16, 3, 5), (9, 16, 3, 5)], [(3, 21, 4, 1), (9, 21, 4, 1)]),
        "run1": ([(3, 16, 3, 5), (10, 16, 3, 4)], [(2, 21, 4, 1), (10, 20, 4, 1)]),
        "run2": ([(6, 16, 4, 5)], [(5, 21, 6, 1)]),
        "jump": ([(4, 16, 3, 3), (9, 15, 3, 3)], [(3, 19, 4, 1), (9, 18, 4, 1)]),
        "attack": ([(4, 16, 3, 5), (9, 16, 3, 5)], [(3, 21, 4, 1), (9, 21, 4, 1)]),
    }[frame]
    for (x, y, w, h) in legs[0]:
        R(d, x, y, w, h, PANTS)
    for (x, y, w, h) in legs[1]:
        R(d, x, y, w, h, SHOE)
    # body
    R(d, 3, 9, 10, 7, JK)
    R(d, 3, 9, 10, 1, JKD)
    R(d, 3, 15, 10, 1, PANTS)
    R(d, 7, 11, 3, 2, WHITE)
    # head
    R(d, 4, 3, 8, 6, SKIN)
    R(d, 4, 0, 8, 3, CAP)
    R(d, 4, 2, 8, 1, CAPD)
    R(d, 10, 2, 5, 1, CAPD)
    R(d, 9, 5, 2, 2, EYE)
    # arm
    if frame == "attack":
        R(d, 11, 10, 4, 2, JK)
        R(d, 14, 9, 2, 4, GLOVE)
    else:
        R(d, 11, 10, 2, 5, JK)
        R(d, 11, 15, 2, 1, SKIN)
    return im


for f in ["idle", "run1", "run2", "jump", "attack"]:
    player(f).save(os.path.join(IMG, f"player_{f}.png"))


# ---------------------------------------------------------------- enemy
def enemy(frame):
    im = new(32, 32)
    d = ImageDraw.Draw(im)
    d.ellipse([0, 0, 31, 31], fill=(160, 210, 255, 60))
    rx, ry = (13, 13) if frame == 1 else (14, 11)
    d.ellipse([16 - rx, 16 - ry, 16 + rx, 16 + ry], fill=(250, 250, 255, 255), outline=(150, 165, 190, 255), width=2)
    d.rectangle([10, 13, 13, 16], fill=(30, 30, 40, 255))
    d.rectangle([18, 13, 21, 16], fill=(30, 30, 40, 255))
    d.line([9, 10, 14, 12], fill=(220, 38, 38, 255), width=2)
    d.line([22, 10, 17, 12], fill=(220, 38, 38, 255), width=2)
    d.line([11, 22, 14, 20, 17, 22, 20, 20], fill=(30, 30, 40, 255), width=1)
    return im


enemy(1).save(os.path.join(IMG, "enemy_lag1.png"))
enemy(2).save(os.path.join(IMG, "enemy_lag2.png"))


# ---------------------------------------------------------------- items
def item_packet():
    im = new(32, 32)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([4, 4, 27, 27], radius=5, fill=(34, 197, 94, 255), outline=(240, 255, 245, 255), width=2)
    d.text((16, 16), "01", font=font(12), fill=(255, 255, 255, 255), anchor="mm")
    return im


def item_heart():
    im = new(32, 32)
    d = ImageDraw.Draw(im)
    red = (239, 68, 68, 255)
    d.ellipse([3, 5, 17, 19], fill=red)
    d.ellipse([15, 5, 29, 19], fill=red)
    d.polygon([(4, 14), (28, 14), (16, 29)], fill=red)
    d.line([4, 16, 11, 16, 14, 9, 18, 22, 21, 16, 28, 16], fill=(255, 255, 255, 255), width=2)
    return im


def item_ack():
    im = new(32, 32)
    d = ImageDraw.Draw(im)
    d.ellipse([3, 3, 28, 28], fill=(250, 204, 21, 255), outline=(161, 98, 7, 255), width=2)
    d.ellipse([8, 8, 23, 23], outline=(202, 138, 4, 255), width=1)
    d.text((16, 16), "A", font=font(14), fill=(120, 70, 5, 255), anchor="mm")
    return im


def item_turbo():
    im = new(32, 32)
    d = ImageDraw.Draw(im)
    d.ellipse([2, 2, 29, 29], fill=(30, 41, 59, 255), outline=(251, 146, 60, 255), width=2)
    d.polygon([(18, 4), (8, 18), (15, 18), (12, 28), (24, 13), (17, 13)], fill=(253, 224, 71, 255))
    return im


item_packet().save(os.path.join(IMG, "item_packet.png"))
item_heart().save(os.path.join(IMG, "item_heart.png"))
item_ack().save(os.path.join(IMG, "item_ack.png"))
item_turbo().save(os.path.join(IMG, "item_turbo.png"))

# ---------------------------------------------------------------- tiles
NAVY = (22, 30, 56, 255)
LINE = (44, 60, 105, 255)


def tile_top():
    im = Image.new("RGBA", (32, 32), NAVY)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 31, 3], fill=(45, 212, 191, 255))
    d.rectangle([0, 4, 31, 7], fill=(13, 148, 136, 255))
    for x in range(0, 32, 8):
        d.rectangle([x + 1, 1, x + 4, 2], fill=(153, 246, 228, 255))
    d.line([0, 18, 31, 18], fill=LINE)
    d.line([8, 18, 8, 28], fill=LINE)
    d.line([24, 12, 24, 18], fill=LINE)
    d.rectangle([6, 27, 10, 30], fill=LINE)
    d.rectangle([22, 10, 26, 13], fill=LINE)
    return im


def tile_fill():
    im = Image.new("RGBA", (32, 32), NAVY)
    d = ImageDraw.Draw(im)
    d.line([0, 8, 31, 8], fill=LINE)
    d.line([0, 24, 31, 24], fill=LINE)
    d.line([8, 8, 8, 24], fill=LINE)
    d.line([24, 0, 24, 8], fill=LINE)
    d.line([24, 24, 24, 31], fill=LINE)
    d.rectangle([6, 14, 10, 18], fill=LINE)
    d.rectangle([22, 4, 26, 7], fill=(60, 80, 140, 255))
    return im


def firewall():
    im = Image.new("RGBA", (28, 32), (0, 0, 0, 0))
    px = im.load()
    for y in range(32):
        for x in range(28):
            if (x + y) % 16 < 8:
                px[x, y] = (249, 115, 22, 235)
            else:
                px[x, y] = (127, 29, 29, 235)
    d = ImageDraw.Draw(im)
    d.line([0, 0, 0, 31], fill=(254, 215, 170, 255))
    d.line([27, 0, 27, 31], fill=(254, 215, 170, 255))
    return im


tile_top().save(os.path.join(IMG, "tile_top.png"))
tile_fill().save(os.path.join(IMG, "tile_fill.png"))
firewall().save(os.path.join(IMG, "firewall.png"))


# ---------------------------------------------------------------- terminals
def rack(led, accent, state="normal"):
    im = new(64, 96)
    d = ImageDraw.Draw(im)
    body = (30, 41, 59, 255) if state != "down" else (45, 45, 52, 255)
    d.rounded_rectangle([4, 2, 59, 95], radius=4, fill=body, outline=(100, 116, 139, 255), width=2)
    d.rectangle([6, 4, 57, 9], fill=accent)
    for i in range(4):
        y = 14 + i * 20
        d.rectangle([10, y, 53, y + 15], fill=(51, 65, 85, 255), outline=(71, 85, 105, 255))
        for k in range(3):
            c = led if (state != "down" or k == 0) else (60, 60, 66, 255)
            d.rectangle([14 + k * 8, y + 5, 18 + k * 8, y + 9], fill=c)
        for k in range(4):
            d.line([36 + k * 4, y + 3, 36 + k * 4, y + 12], fill=(30, 41, 59, 255))
    if state == "down":
        d.line([10, 14, 53, 92], fill=(239, 68, 68, 255), width=4)
        d.line([53, 14, 10, 92], fill=(239, 68, 68, 255), width=4)
        for (cx, cy, r) in [(20, 2, 5), (30, 0, 4), (40, 3, 5)]:
            d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(120, 120, 130, 150))
    if state == "done":
        d.line([20, 52, 29, 62, 46, 38], fill=(255, 255, 255, 255), width=5)
    return im


GREEN = (74, 222, 128, 255)
BLUE = (96, 165, 250, 255)
GOLD = (253, 224, 71, 255)
rack(GREEN, (234, 179, 8, 255)).save(os.path.join(IMG, "master_node.png"))
rack((239, 68, 68, 255), (120, 30, 30, 255), "down").save(os.path.join(IMG, "master_down.png"))
rack(GOLD, (234, 179, 8, 255)).save(os.path.join(IMG, "master_new.png"))
rack(BLUE, (59, 130, 246, 255)).save(os.path.join(IMG, "slave_node.png"))
rack(GREEN, (34, 197, 94, 255), "done").save(os.path.join(IMG, "slave_done.png"))

# ---------------------------------------------------------------- backgrounds
PALETTES = {
    1: ((12, 20, 44), (30, 64, 120)),
    2: ((26, 16, 48), (88, 40, 150)),
    3: ((38, 12, 18), (130, 30, 40)),
}
W, H = 1152, 648
for lv, (top, bot) in PALETTES.items():
    random.seed(lv * 7)
    far = Image.new("RGBA", (W, H))
    px = far.load()
    for y in range(H):
        t = y / (H - 1)
        c = tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)) + (255,)
        for x in range(W):
            px[x, y] = c
    d = ImageDraw.Draw(far, "RGBA")
    for x in range(0, W, 48):
        d.line([x, 0, x, H], fill=(255, 255, 255, 10))
    for y in range(0, H, 48):
        d.line([0, y, W, y], fill=(255, 255, 255, 10))
    for _ in range(90):
        x, y = random.randrange(W), random.randrange(0, 420)
        a = random.randrange(40, 140)
        d.rectangle([x, y, x + 2, y + 2], fill=(200, 230, 255, a))
    # binary rain columns
    for _ in range(14):
        x = random.randrange(20, W - 40)
        y0 = random.randrange(0, 200)
        for k in range(random.randrange(4, 10)):
            d.text((x, y0 + k * 16), random.choice("01"), font=font(12), fill=(120, 220, 255, 40))
    far.save(os.path.join(IMG, f"bg_far_{lv}.png"))

    near = new(W, H)
    d = ImageDraw.Draw(near, "RGBA")
    x = 0
    while x < W - 60:
        w = random.randrange(60, 130)
        if x + w > W:
            w = W - x
        h = random.randrange(150, 330)
        top_y = 570 - h
        d.rectangle([x, top_y, x + w - 6, 570], fill=(bot[0] // 2, bot[1] // 2, bot[2] // 2, 150))
        for wy in range(top_y + 10, 560, 18):
            for wx in range(x + 8, x + w - 14, 14):
                if random.random() < 0.35:
                    d.rectangle([wx, wy, wx + 5, wy + 4], fill=(120, 230, 200, 120))
        x += w + random.randrange(0, 20)
    near.save(os.path.join(IMG, f"bg_near_{lv}.png"))

# ---------------------------------------------------------------- icon
icon = Image.new("RGBA", (128, 128), (15, 23, 42, 255))
d = ImageDraw.Draw(icon)
d.rounded_rectangle([4, 4, 123, 123], radius=22, fill=(30, 64, 175, 255), outline=(147, 197, 253, 255), width=4)
d.rounded_rectangle([18, 22, 58, 62], radius=6, fill=(250, 204, 21, 255))
d.rounded_rectangle([70, 66, 110, 106], radius=6, fill=(96, 165, 250, 255))
d.line([60, 42, 90, 42, 90, 62], fill=(255, 255, 255, 255), width=5)
d.polygon([(82, 60), (98, 60), (90, 72)], fill=(255, 255, 255, 255))
d.text((38, 42), "M", font=font(24), fill=(60, 40, 0, 255), anchor="mm")
d.text((90, 86), "S", font=font(24), fill=(10, 30, 80, 255), anchor="mm")
icon.save(os.path.join(ROOT, "assets", "icon.png"))


# ---------------------------------------------------------------- about placeholders
def placeholder(label, path, col):
    im = Image.new("RGBA", (256, 256), col)
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 255, 255], outline=(255, 255, 255, 255), width=4)
    d.ellipse([88, 50, 168, 130], fill=(255, 255, 255, 200))
    d.rounded_rectangle([58, 140, 198, 250], radius=40, fill=(255, 255, 255, 200))
    d.text((128, 232), label, font=font(14), fill=(30, 30, 50, 255), anchor="mm")
    im.save(path)


# foto_pengembang.png sudah diganti dengan foto asli, jadi placeholder tidak dibuat ulang agar tidak tertimpa.
print("OK images")
