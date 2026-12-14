from PIL import Image, ImageDraw, ImageFilter
import math
S = 1024
def radial_bg(size):
    img = Image.new("RGB", (size, size))
    px = img.load()
    c = size / 2
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - c, y - c * 0.8) / (size * 0.75)
            d = min(d, 1)
            r = int(7 + (9 - 7) * d + (6 - 7) * (1 - d) * -1)
            # emerald center -> deep midnight edge
            r1, g1, b1 = (7, 91, 70)
            r2, g2, b2 = (9, 39, 32)
            px[x, y] = (int(r1 + (r2 - r1) * d), int(g1 + (g2 - g1) * d), int(b1 + (b2 - b1) * d))
    return img

def draw_motif(size, with_bg):
    img = radial_bg(size).convert("RGBA") if with_bg else Image.new("RGBA", (size, size), (0, 0, 0, 0))
    k = size / 1024
    gold = (216, 185, 120, 255)
    gold_l = (243, 223, 168, 255)
    # glow
    glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([size*0.25, size*0.2, size*0.75, size*0.7], fill=(216, 185, 120, 110))
    glow = glow.filter(ImageFilter.GaussianBlur(70 * k))
    img = Image.alpha_composite(img, glow)
    d = ImageDraw.Draw(img)
    # mihrab arch (pointed arch outline)
    cx = size / 2
    w = 330 * k
    top = 230 * k
    bottom = 830 * k
    pts = []
    for i in range(0, 61):
        t = i / 60
        # left side curve to apex
        x = cx - w + (w) * t
        y = top + (1 - math.sin(t * math.pi / 2)) * 260 * k
        pts.append((x, y))
    right = [(2 * cx - x, y) for (x, y) in reversed(pts)]
    arch = pts + right
    outline = [(cx - w, bottom)] + arch + [(cx + w, bottom)]
    d.line(outline, fill=gold, width=int(14 * k), joint="curve")
    inner_w = w - 60 * k
    pts2 = []
    for i in range(0, 61):
        t = i / 60
        x = cx - inner_w + inner_w * t
        y = top + 60 * k + (1 - math.sin(t * math.pi / 2)) * 220 * k
        pts2.append((x, y))
    right2 = [(2 * cx - x, y) for (x, y) in reversed(pts2)]
    d.line([(cx - inner_w, bottom - 40 * k)] + pts2 + right2 + [(cx + inner_w, bottom - 40 * k)],
           fill=(216, 185, 120, 150), width=int(6 * k), joint="curve")
    # crescent
    R = 150 * k
    ccx, ccy = cx, 470 * k
    d.ellipse([ccx - R, ccy - R, ccx + R, ccy + R], fill=gold_l)
    off = 62 * k
    # cut using transparent mask: draw bg-colored circle via mask composite
    cut = Image.new("L", (size, size), 0)
    ImageDraw.Draw(cut).ellipse([ccx - R + off + 20*k, ccy - R * 0.92 - 6*k, ccx + R + off + 20*k, ccy + R * 0.92 - 6*k], fill=255)
    base = img.copy()
    if with_bg:
        bg = radial_bg(size).convert("RGBA")
    else:
        bg = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    # restore background (and previous layers) inside the cut
    restore = Image.alpha_composite(bg, glow)
    # redraw arch on restore
    rd = ImageDraw.Draw(restore)
    rd.line(outline, fill=gold, width=int(14 * k), joint="curve")
    rd.line([(cx - inner_w, bottom - 40 * k)] + pts2 + right2 + [(cx + inner_w, bottom - 40 * k)],
            fill=(216, 185, 120, 150), width=int(6 * k), joint="curve")
    img = Image.composite(restore, base, cut)
    d = ImageDraw.Draw(img)
    # star point of light under crescent
    sx, sy = cx + 40 * k, 470 * k
    for ang in range(0, 360, 45):
        a = math.radians(ang)
        L = (46 if ang % 90 == 0 else 28) * k
        d.line([(sx, sy), (sx + math.cos(a) * L, sy + math.sin(a) * L)], fill=gold_l, width=int(6 * k))
    # light rays down into the mihrab
    for dx in (-90, -30, 30, 90):
        d.line([(cx + dx * k, 600 * k), (cx + dx * 1.6 * k, 800 * k)], fill=(216, 185, 120, 90), width=int(5 * k))
    return img

draw_motif(S, True).convert("RGB").save("assets/icon/icon.png")
# adaptive foreground: motif scaled into safe zone (66%) on transparent canvas
fg = draw_motif(S, False)
canvas = Image.new("RGBA", (S, S), (0, 0, 0, 0))
small = fg.resize((int(S * 0.66), int(S * 0.66)), Image.LANCZOS)
canvas.paste(small, (int(S * 0.17), int(S * 0.17)), small)
canvas.save("assets/icon/icon_fg.png")
print("icons ok")
