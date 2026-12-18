#!/usr/bin/env python3
"""
Generator aset branding Google Play Store untuk Kilara (id.nufat.kilara).
Menghasilkan aset 100% orisinal (ID & EN) dengan Porter-Duff alpha compositing penuh:
  - icon_512.png (512x512 RGB)
  - {id,en}/feature_graphic.png (1024x500 RGB)
  - {id,en}/phone_1.png .. phone_5.png (1080x1920 RGB)
"""

import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance, ImageOps

ROOT = "/data/data/com.termux/files/home/sugar-gem-rush"
ASSETS = os.path.join(ROOT, "assets")
OUT = os.path.join(ROOT, "playstore")

FONT_FLEX = "/system/fonts/RobotoFlex-Regular.ttf"
FONT_BOLD = "/system/fonts/SourceSansPro-Bold.ttf"
FONT_FALLBACK = "/system/fonts/DroidSans-Bold.ttf"


def get_font(size: int, weight: int = 850) -> ImageFont.FreeTypeFont:
    if os.path.exists(FONT_FLEX):
        try:
            f = ImageFont.truetype(FONT_FLEX, size)
            try:
                f.set_variation_by_name("Bold" if weight < 800 else "ExtraBold")
            except Exception:
                try:
                    axes = f.get_variation_axes()
                    vals = []
                    for a in axes:
                        name = a["name"].decode("utf-8", errors="ignore").lower()
                        if "weight" in name:
                            vals.append(min(max(weight, a["minimum"]), a["maximum"]))
                        elif "optical" in name:
                            vals.append(min(max(size, a["minimum"]), a["maximum"]))
                        else:
                            vals.append(a["default"])
                    f.set_variation_by_axes(vals)
                except Exception:
                    pass
            return f
        except Exception:
            pass
    for p in (FONT_BOLD, FONT_FALLBACK):
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


# ---------- TRUE ALPHA-COMPOSITED PRIMITIVES ----------

def alpha_rounded_rect(
    img: Image.Image,
    box,
    radius: int,
    fill=None,
    outline=None,
    width: int = 1,
):
    x0, y0, x1, y1 = [int(round(v)) for v in box]
    pad = max(4, width + 2)
    px0, py0 = x0 - pad, y0 - pad
    pw, ph = (x1 - x0) + pad * 2, (y1 - y0) + pad * 2
    if pw <= 0 or ph <= 0:
        return
    layer = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.rounded_rectangle(
        (pad, pad, pad + (x1 - x0), pad + (y1 - y0)),
        radius=radius,
        fill=fill,
        outline=outline,
        width=width,
    )
    # Handle negative offsets safely when box goes outside canvas
    cx0, cy0 = max(0, px0), max(0, py0)
    cx1, cy1 = min(img.width, px0 + pw), min(img.height, py0 + ph)
    if cx1 <= cx0 or cy1 <= cy0:
        return
    crop = layer.crop((cx0 - px0, cy0 - py0, cx1 - px0, cy1 - py0))
    img.alpha_composite(crop, (cx0, cy0))


def alpha_ellipse(
    img: Image.Image,
    box,
    fill=None,
    outline=None,
    width: int = 1,
):
    x0, y0, x1, y1 = [int(round(v)) for v in box]
    pad = max(4, width + 2)
    px0, py0 = x0 - pad, y0 - pad
    pw, ph = (x1 - x0) + pad * 2, (y1 - y0) + pad * 2
    if pw <= 0 or ph <= 0:
        return
    layer = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.ellipse(
        (pad, pad, pad + (x1 - x0), pad + (y1 - y0)),
        fill=fill,
        outline=outline,
        width=width,
    )
    cx0, cy0 = max(0, px0), max(0, py0)
    cx1, cy1 = min(img.width, px0 + pw), min(img.height, py0 + ph)
    if cx1 <= cx0 or cy1 <= cy0:
        return
    crop = layer.crop((cx0 - px0, cy0 - py0, cx1 - px0, cy1 - py0))
    img.alpha_composite(crop, (cx0, cy0))


def alpha_line(img: Image.Image, xy, fill, width: int = 3):
    x0, y0, x1, y1 = xy
    minx, maxx = int(min(x0, x1)) - width - 2, int(max(x0, x1)) + width + 2
    miny, maxy = int(min(y0, y1)) - width - 2, int(max(y0, y1)) + width + 2
    layer = Image.new("RGBA", (maxx - minx + 1, maxy - miny + 1), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ld.line((x0 - minx, y0 - miny, x1 - minx, y1 - miny), fill=fill, width=width)
    cx0, cy0 = max(0, minx), max(0, miny)
    cx1, cy1 = min(img.width, maxx + 1), min(img.height, maxy + 1)
    if cx1 <= cx0 or cy1 <= cy0:
        return
    img.alpha_composite(layer.crop((cx0 - minx, cy0 - miny, cx1 - minx, cy1 - miny)), (cx0, cy0))


def draw_glossy_pill(
    img: Image.Image,
    box,
    fill,
    border=(255, 255, 255, 238),
    border_w: int = 4,
    radius=None,
    gloss_alpha: int = 62,
    shadow: bool = False,
):
    x0, y0, x1, y1 = [int(round(v)) for v in box]
    h = y1 - y0
    r = radius if radius is not None else h // 2
    if shadow:
        alpha_rounded_rect(img, (x0, y0 + 6, x1, y1 + 6), radius=r, fill=(22, 20, 68, 75))
    alpha_rounded_rect(img, (x0, y0, x1, y1), radius=r, fill=fill, outline=border, width=border_w)
    # Soft glossy top specular highlight (properly alpha-composited!)
    if gloss_alpha > 0 and h >= 26:
        inset_x = max(8, min(r // 2, 18))
        gx0 = x0 + inset_x
        gx1 = x1 - inset_x
        gy0 = y0 + max(4, border_w + 1)
        gy1 = y0 + max(gy0 - y0 + 8, int(h * 0.42))
        if gx1 > gx0 + 6 and gy1 > gy0 + 4:
            alpha_rounded_rect(
                img,
                (gx0, gy0, gx1, gy1),
                radius=max(4, (gy1 - gy0) // 2),
                fill=(255, 255, 255, gloss_alpha),
            )


def draw_checkmark(img: Image.Image, cx: float, cy: float, size: float, color=(255, 255, 255, 255), width: int = 4):
    pad = int(size * 1.4) + width
    w = pad * 2
    layer = Image.new("RGBA", (w, w), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    pts = [
        (pad - size * 0.46, pad + size * 0.02),
        (pad - size * 0.12, pad + size * 0.36),
        (pad + size * 0.48, pad - size * 0.34),
    ]
    ld.line(pts, fill=color, width=width, joint="curve")
    # Rounded caps
    r = width / 2.0
    for px, py in pts:
        ld.ellipse((px - r, py - r, px + r, py + r), fill=color)
    img.alpha_composite(layer, (int(round(cx - pad)), int(round(cy - pad))))


def draw_play_triangle(
    img: Image.Image,
    cx: float,
    cy: float,
    size: float,
    fill=(255, 255, 255, 255),
    outline=None,
    outline_w: int = 3,
):
    pad = int(size * 1.5) + outline_w + 2
    w = pad * 2
    layer = Image.new("RGBA", (w, w), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    pts = [
        (pad - size * 0.42, pad - size * 0.56),
        (pad + size * 0.58, pad),
        (pad - size * 0.42, pad + size * 0.56),
    ]
    if outline:
        ld.line(pts + [pts[0]], fill=outline, width=outline_w * 2, joint="curve")
    ld.polygon(pts, fill=fill)
    img.alpha_composite(layer, (int(round(cx - pad)), int(round(cy - pad))))


def make_vertical_gradient(w: int, h: int, c_top, c_mid, c_bot) -> Image.Image:
    y = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    t1 = np.clip(y * 2.0, 0.0, 1.0)
    t2 = np.clip((y - 0.5) * 2.0, 0.0, 1.0)
    c1 = np.array(c_top, dtype=np.float32)
    c2 = np.array(c_mid, dtype=np.float32)
    c3 = np.array(c_bot, dtype=np.float32)
    top_half = c1 * (1.0 - t1) + c2 * t1
    bot_half = c2 * (1.0 - t2) + c3 * t2
    col = np.where(y < 0.5, top_half, bot_half)
    arr = np.broadcast_to(col[:, None, :], (h, w, 3)).astype(np.uint8)
    return Image.fromarray(arr, "RGB").convert("RGBA")


def add_radial_glow(base: Image.Image, cx: float, cy: float, radius: float, color_rgba):
    w, h = base.size
    x0 = max(0, int(cx - radius))
    y0 = max(0, int(cy - radius))
    x1 = min(w, int(cx + radius))
    y1 = min(h, int(cy + radius))
    if x1 <= x0 or y1 <= y0:
        return
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    dist = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / max(1.0, radius)
    falloff = np.clip(1.0 - dist, 0.0, 1.0) ** 2.2
    a = (falloff * color_rgba[3]).astype(np.uint8)
    patch = np.zeros((y1 - y0, x1 - x0, 4), dtype=np.uint8)
    patch[:, :, 0] = color_rgba[0]
    patch[:, :, 1] = color_rgba[1]
    patch[:, :, 2] = color_rgba[2]
    patch[:, :, 3] = a
    glow_img = Image.fromarray(patch, "RGBA")
    base.alpha_composite(glow_img, (x0, y0))


def draw_sparkle(img: Image.Image, cx: float, cy: float, r: float, color=(255, 255, 255, 235)):
    pad = int(r) + 4
    layer = Image.new("RGBA", (pad * 2, pad * 2), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    ir = r * 0.24
    pts = [
        (pad, pad - r),
        (pad + ir, pad - ir),
        (pad + r, pad),
        (pad + ir, pad + ir),
        (pad, pad + r),
        (pad - ir, pad + ir),
        (pad - r, pad),
        (pad - ir, pad - ir),
    ]
    ld.polygon(pts, fill=color)
    img.alpha_composite(layer, (int(round(cx - pad)), int(round(cy - pad))))


def draw_star5(draw: ImageDraw.ImageDraw, cx: float, cy: float, r_outer: float, r_inner: float, fill, outline=None, width=2):
    pts = []
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        r = r_outer if i % 2 == 0 else r_inner
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    draw.polygon(pts, fill=fill)
    if outline:
        draw.line(pts + [pts[0]], fill=outline, width=width, joint="curve")


def draw_text_3d(
    img: Image.Image,
    text: str,
    xy,
    font: ImageFont.FreeTypeFont,
    fill=(255, 255, 255, 255),
    stroke_fill=(38, 28, 96, 255),
    stroke_w: int = 8,
    shadow_offset=(0, 8),
    shadow_color=(16, 18, 56, 145),
    anchor="mm",
):
    x, y = xy
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    sd.text(
        (x + shadow_offset[0], y + shadow_offset[1]),
        text,
        font=font,
        fill=shadow_color,
        stroke_width=stroke_w,
        stroke_fill=shadow_color,
        anchor=anchor,
    )
    sh = sh.filter(ImageFilter.GaussianBlur(radius=5))
    img.alpha_composite(sh)
    fg = Image.new("RGBA", img.size, (0, 0, 0, 0))
    fd = ImageDraw.Draw(fg)
    fd.text(
        (x, y),
        text,
        font=font,
        fill=fill,
        stroke_width=stroke_w,
        stroke_fill=stroke_fill,
        anchor=anchor,
    )
    img.alpha_composite(fg)


def draw_text_clean(img: Image.Image, xy, text: str, font, fill, anchor="mm"):
    """Draw opaque text onto RGBA canvas without corrupting alpha."""
    d = ImageDraw.Draw(img)
    d.text(xy, text, font=font, fill=fill, anchor=anchor)


def paste_with_shadow(
    base: Image.Image,
    sprite: Image.Image,
    xy,
    shadow_offset=(0, 12),
    shadow_blur=14,
    shadow_alpha=95,
    shadow_color=(18, 24, 68),
):
    x, y = int(xy[0]), int(xy[1])
    w, h = sprite.size
    alpha = sprite.getchannel("A")
    sh = Image.new("RGBA", (w + shadow_blur * 4, h + shadow_blur * 4), (0, 0, 0, 0))
    sc = Image.new("RGBA", (w, h), (*shadow_color, 255))
    sh_a = alpha.point(lambda p: int(p * (shadow_alpha / 255.0)))
    sc.putalpha(sh_a)
    sh.paste(sc, (shadow_blur * 2, shadow_blur * 2))
    sh = sh.filter(ImageFilter.GaussianBlur(radius=shadow_blur))
    sx = x - shadow_blur * 2 + shadow_offset[0]
    sy = y - shadow_blur * 2 + shadow_offset[1]
    # Safe crop if shadow extends outside canvas
    cx0, cy0 = max(0, sx), max(0, sy)
    cx1, cy1 = min(base.width, sx + sh.width), min(base.height, sy + sh.height)
    if cx1 > cx0 and cy1 > cy0:
        base.alpha_composite(sh.crop((cx0 - sx, cy0 - sy, cx1 - sx, cy1 - sy)), (cx0, cy0))
    cx0, cy0 = max(0, x), max(0, y)
    cx1, cy1 = min(base.width, x + w), min(base.height, y + h)
    if cx1 > cx0 and cy1 > cy0:
        base.alpha_composite(sprite.crop((cx0 - x, cy0 - y, cx1 - x, cy1 - y)), (cx0, cy0))


def resize_fit(im: Image.Image, max_w: int, max_h: int) -> Image.Image:
    w, h = im.size
    sc = min(max_w / w, max_h / h)
    return im.resize((max(1, int(w * sc)), max(1, int(h * sc))), Image.Resampling.LANCZOS)


def load_assets():
    a = {}
    a["icon"] = Image.open(os.path.join(ASSETS, "icon_512.png")).convert("RGBA")
    a["logo"] = Image.open(os.path.join(ASSETS, "logo_kilara.png")).convert("RGBA")
    a["kila"] = Image.open(os.path.join(ASSETS, "kila_standee.png")).convert("RGBA")
    a["bg_sweet"] = Image.open(os.path.join(ASSETS, "bg_sweet_916.jpg")).convert("RGBA")
    a["gems"] = [Image.open(os.path.join(ASSETS, f"gems/gem_{i}.png")).convert("RGBA") for i in range(6)]
    a["sp_comet"] = Image.open(os.path.join(ASSETS, "gems/sp_comet.png")).convert("RGBA")
    a["sp_prism"] = Image.open(os.path.join(ASSETS, "gems/sp_prism.png")).convert("RGBA")
    a["blocker"] = Image.open(os.path.join(ASSETS, "gems/blocker_licorice.png")).convert("RGBA")
    a["castle"] = Image.open(os.path.join(ASSETS, "props/prop_castle.png")).convert("RGBA")
    a["house"] = Image.open(os.path.join(ASSETS, "props/prop_house.png")).convert("RGBA")
    a["tree"] = Image.open(os.path.join(ASSETS, "props/prop_tree.png")).convert("RGBA")
    a["windmill"] = Image.open(os.path.join(ASSETS, "props/prop_windmill.png")).convert("RGBA")
    bg_path = os.path.join(OUT, "src_feature_bg.png")
    a["feature_bg"] = Image.open(bg_path).convert("RGBA") if os.path.exists(bg_path) else None
    return a


def tint_sprite(sprite: Image.Image, tint_rgb) -> Image.Image:
    arr = np.array(sprite, dtype=np.float32)
    arr[:, :, 0] = np.clip(arr[:, :, 0] * tint_rgb[0], 0, 255)
    arr[:, :, 1] = np.clip(arr[:, :, 1] * tint_rgb[1], 0, 255)
    arr[:, :, 2] = np.clip(arr[:, :, 2] * tint_rgb[2], 0, 255)
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def build_icon(assets):
    im = assets["icon"].convert("RGB")
    if im.size != (512, 512):
        im = im.resize((512, 512), Image.Resampling.LANCZOS)
    out_p = os.path.join(OUT, "icon_512.png")
    im.save(out_p, format="PNG", optimize=True)
    print("Saved:", out_p, im.size)


def build_feature_graphic(assets, lang: str):
    # Supersample 2048x1000 -> Lanczos 1024x500
    W, H = 2048, 1000
    if assets["feature_bg"] is not None:
        bg = ImageOps.fit(assets["feature_bg"], (W, H), method=Image.Resampling.LANCZOS).convert("RGBA")
        bg = ImageEnhance.Color(bg).enhance(1.06)
    else:
        bg = make_vertical_gradient(W, H, (120, 224, 245), (190, 225, 255), (240, 206, 248))

    canvas = bg.copy()
    # Soft curved crystal planet horizon overlay at bottom
    horizon = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    hd = ImageDraw.Draw(horizon)
    hd.ellipse((-320, 720, W + 320, 1780), fill=(214, 244, 255, 195), outline=(255, 255, 255, 240), width=10)
    hd.ellipse((-220, 775, W + 220, 1820), fill=(238, 226, 255, 165))
    canvas.alpha_composite(horizon)

    # Ambient glows
    add_radial_glow(canvas, 560, 520, 460, (125, 232, 255, 130))
    add_radial_glow(canvas, 1340, 420, 520, (255, 204, 242, 135))
    add_radial_glow(canvas, 1340, 400, 360, (255, 250, 220, 115))

    # Background paper-craft props on curved horizon
    castle = resize_fit(assets["castle"], 340, 440)
    windmill = resize_fit(assets["windmill"], 290, 340)
    tree = resize_fit(assets["tree"], 290, 300)
    house = resize_fit(assets["house"], 250, 240)

    paste_with_shadow(canvas, castle, (88, 355), shadow_offset=(0, 14), shadow_blur=18, shadow_alpha=75)
    paste_with_shadow(canvas, tree, (1715, 445), shadow_offset=(0, 14), shadow_blur=18, shadow_alpha=75)
    paste_with_shadow(canvas, windmill, (1625, 210), shadow_offset=(0, 12), shadow_blur=16, shadow_alpha=65)
    paste_with_shadow(canvas, house, (22, 650), shadow_offset=(0, 12), shadow_blur=14, shadow_alpha=70)

    # Floating 3D crystal gems around composition
    gem_placements = [
        (assets["gems"][0], 170, (825, 110), -14),
        (assets["gems"][1], 165, (1795, 105), 16),
        (assets["gems"][2], 150, (920, 785), 12),
        (assets["gems"][3], 155, (1570, 790), -12),
        (assets["gems"][4], 145, (1860, 710), 20),
        (assets["sp_prism"], 175, (112, 115), -8),
        (assets["sp_comet"], 165, (1265, 780), 8),
    ]
    for g_im, g_sz, (gx, gy), rot in gem_placements:
        g = g_im.resize((g_sz, g_sz), Image.Resampling.LANCZOS).rotate(rot, resample=Image.Resampling.BICUBIC, expand=True)
        paste_with_shadow(canvas, g, (gx, gy), shadow_offset=(0, 10), shadow_blur=14, shadow_alpha=85)

    # Kila mascot large on left-center
    kila = resize_fit(assets["kila"], 540, 810)
    paste_with_shadow(canvas, kila, (335, 148), shadow_offset=(0, 18), shadow_blur=24, shadow_alpha=105)

    # Official KILARA crystal typography on right-center
    logo = resize_fit(assets["logo"], 870, 430)
    lx = 1325 - logo.width // 2
    ly = 152
    paste_with_shadow(canvas, logo, (lx, ly), shadow_offset=(0, 18), shadow_blur=22, shadow_alpha=110)

    # Tagline & feature pills below KILARA logo
    if lang == "id":
        tagline = "PUZZLE KRISTAL 3D  •  PLANET MELENGKUNG"
        pills = [
            ("100% OFFLINE", (14, 174, 122, 248)),
            ("TANPA IKLAN", (48, 126, 242, 248)),
            ("LEVEL TAK TERBATAS", (192, 54, 162, 248)),
        ]
    else:
        tagline = "3D CRYSTAL MATCH-3  •  CURVED PLANET"
        pills = [
            ("100% OFFLINE", (14, 174, 122, 248)),
            ("AD-FREE", (48, 126, 242, 248)),
            ("ENDLESS LEVELS", (192, 54, 162, 248)),
        ]

    f_tag = get_font(46, weight=900)
    draw_text_3d(
        canvas,
        tagline,
        (1325, 616),
        f_tag,
        fill=(255, 255, 255, 255),
        stroke_fill=(54, 34, 118, 255),
        stroke_w=8,
        shadow_offset=(0, 7),
    )

    # Glossy feature pills row (properly alpha-composited + vertically centered text)
    f_pill = get_font(32, weight=900)
    measure = ImageDraw.Draw(canvas)
    pill_boxes = []
    gap = 24
    total_w = 0
    for txt, col in pills:
        bb = measure.textbbox((0, 0), txt, font=f_pill)
        pw = (bb[2] - bb[0]) + 62
        pill_boxes.append((txt, col, pw))
        total_w += pw
    total_w += gap * (len(pills) - 1)
    px = 1325 - total_w // 2
    py = 676
    ph = 84
    for txt, col, pw in pill_boxes:
        draw_glossy_pill(
            canvas,
            (px, py, px + pw, py + ph),
            fill=col,
            border=(255, 255, 255, 248),
            border_w=5,
            gloss_alpha=56,
            shadow=True,
        )
        draw_text_clean(canvas, (px + pw // 2, py + ph // 2 + 1), txt, font=f_pill, fill=(255, 255, 255, 255), anchor="mm")
        px += pw + gap

    # Sparkles
    for sx, sy, sr in [
        (330, 170, 22), (805, 275, 26), (925, 195, 16),
        (1750, 295, 24), (1090, 545, 18), (1640, 585, 20), (490, 860, 18),
    ]:
        draw_sparkle(canvas, sx, sy, sr, (255, 255, 255, 235))

    final = canvas.convert("RGB").resize((1024, 500), Image.Resampling.LANCZOS)
    out_p = os.path.join(OUT, lang, "feature_graphic.png")
    final.save(out_p, format="PNG", optimize=True)
    print("Saved:", out_p, final.size)


# ---------- PHONE SCREENSHOT MOCKUP BUILDER (1080 x 1920) ----------

def make_phone_shell(bg_colors, headline: str, subline: str, screen_img: Image.Image, badge_text: str = "") -> Image.Image:
    W, H = 1080, 1920
    canvas = make_vertical_gradient(W, H, *bg_colors)
    add_radial_glow(canvas, 540, 260, 520, (255, 255, 255, 115))
    add_radial_glow(canvas, 180, 1650, 420, (125, 226, 255, 95))
    add_radial_glow(canvas, 920, 1520, 420, (255, 156, 222, 95))

    # Subtle sparkles in top banner
    for sx, sy, sr in [(95, 110, 16), (985, 130, 18), (150, 265, 11), (945, 285, 12), (82, 920, 14), (1005, 840, 14)]:
        draw_sparkle(canvas, sx, sy, sr, (255, 255, 255, 215))

    measure = ImageDraw.Draw(canvas)
    y_head = 158
    if badge_text:
        f_b = get_font(28, weight=850)
        bb = measure.textbbox((0, 0), badge_text, font=f_b)
        bw = (bb[2] - bb[0]) + 52
        bx0 = (W - bw) // 2
        draw_glossy_pill(
            canvas,
            (bx0, 54, bx0 + bw, 110),
            fill=(255, 255, 255, 232),
            border=(255, 255, 255, 255),
            border_w=3,
            gloss_alpha=45,
            shadow=True,
        )
        draw_text_clean(canvas, (W // 2, 82), badge_text, font=f_b, fill=(58, 36, 130, 255), anchor="mm")
        y_head = 178

    # Headline (auto-fit width)
    h_size = 66
    while h_size > 44:
        f_h = get_font(h_size, weight=900)
        bb = measure.textbbox((0, 0), headline, font=f_h)
        if (bb[2] - bb[0]) <= W - 84:
            break
        h_size -= 2
    draw_text_3d(
        canvas,
        headline,
        (W // 2, y_head),
        f_h,
        fill=(255, 255, 255, 255),
        stroke_fill=(54, 30, 118, 255),
        stroke_w=8,
        shadow_offset=(0, 7),
    )

    f_sub = get_font(34, weight=750)
    draw_text_3d(
        canvas,
        subline,
        (W // 2, y_head + 76),
        f_sub,
        fill=(255, 252, 232, 255),
        stroke_fill=(44, 36, 98, 230),
        stroke_w=5,
        shadow_offset=(0, 4),
    )

    # Phone bezel centered at bottom
    scr_w, scr_h = 816, 1448
    scr = screen_img.resize((scr_w, scr_h), Image.Resampling.LANCZOS).convert("RGBA")
    bezel = 22
    fw, fh = scr_w + bezel * 2, scr_h + bezel * 2
    fx = (W - fw) // 2
    fy = 358

    # Phone drop shadow
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    sd.rounded_rectangle((fx + 6, fy + 26, fx + fw + 6, fy + fh + 26), radius=64, fill=(18, 22, 62, 125))
    sh = sh.filter(ImageFilter.GaussianBlur(radius=28))
    canvas.alpha_composite(sh)

    # Metallic pearl phone body
    alpha_rounded_rect(
        canvas,
        (fx, fy, fx + fw, fy + fh),
        radius=62,
        fill=(248, 251, 255, 255),
        outline=(180, 198, 232, 255),
        width=6,
    )
    alpha_rounded_rect(
        canvas,
        (fx + 8, fy + 8, fx + fw - 8, fy + fh - 8),
        radius=54,
        fill=(26, 34, 58, 255),
    )

    # Rounded mask for screen
    mask = Image.new("L", (scr_w, scr_h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, scr_w, scr_h), radius=44, fill=255)
    scr_clipped = Image.new("RGBA", (scr_w, scr_h), (0, 0, 0, 0))
    scr_clipped.paste(scr, (0, 0), mask)
    canvas.alpha_composite(scr_clipped, (fx + bezel, fy + bezel))

    # Top speaker pill on phone bezel
    alpha_rounded_rect(canvas, (W // 2 - 58, fy + 16, W // 2 + 58, fy + 32), radius=8, fill=(24, 30, 52, 220))

    return canvas.convert("RGB")


def render_screen_1_planet(assets, lang: str) -> Image.Image:
    W, H = 816, 1448
    scr = make_vertical_gradient(W, H, (124, 210, 252), (190, 234, 255), (240, 228, 252))
    add_radial_glow(scr, W // 2, 160, 420, (255, 250, 228, 175))

    # Soft translucent clouds (properly alpha-composited!)
    for cx, cy, cw, ch in [(135, 240, 180, 68), (685, 275, 195, 72), (420, 195, 155, 56)]:
        alpha_ellipse(scr, (cx - cw // 2, cy - ch // 2, cx + cw // 2, cy + ch // 2), fill=(255, 255, 255, 195))
        alpha_ellipse(scr, (cx - cw // 3, cy - ch // 2 - 18, cx + cw // 4, cy + ch // 3), fill=(255, 255, 255, 210))

    # Curved Planet Horizon (Taman Kuarsa)
    alpha_ellipse(scr, (-260, 390, W + 260, 1950), fill=(196, 232, 255, 255), outline=(255, 255, 255, 245), width=10)
    alpha_ellipse(scr, (-220, 470, W + 220, 2000), fill=(224, 238, 255, 255))
    alpha_ellipse(scr, (-180, 640, W + 180, 2080), fill=(242, 228, 252, 255))

    # Curved S-road from horizon to bottom
    road_pts = []
    for i in range(60):
        t = i / 59.0
        ry = 435 + t * 880
        rx = W // 2 + math.sin(t * math.pi * 2.15 - 0.5) * (72 + t * 145)
        road_pts.append((rx, ry, 28 + t * 44))
    road_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    rd = ImageDraw.Draw(road_layer)
    for rx, ry, rw in road_pts:
        rd.ellipse((rx - rw - 10, ry - rw * 0.55 - 8, rx + rw + 10, ry + rw * 0.55 + 8), fill=(255, 255, 255, 245))
    for rx, ry, rw in road_pts:
        rd.ellipse((rx - rw, ry - rw * 0.55, rx + rw, ry + rw * 0.55), fill=(138, 206, 252, 255))
    scr.alpha_composite(road_layer)

    # Paper-craft props standing along curved horizon
    castle = resize_fit(assets["castle"], 250, 330)
    windmill = resize_fit(assets["windmill"], 215, 265)
    tree = resize_fit(assets["tree"], 260, 270)
    house = resize_fit(assets["house"], 255, 240)
    paste_with_shadow(scr, castle, (48, 260), shadow_offset=(0, 10), shadow_blur=12, shadow_alpha=70)
    paste_with_shadow(scr, windmill, (555, 315), shadow_offset=(0, 10), shadow_blur=12, shadow_alpha=70)
    paste_with_shadow(scr, tree, (545, 765), shadow_offset=(0, 12), shadow_blur=14, shadow_alpha=80)
    paste_with_shadow(scr, house, (28, 935), shadow_offset=(0, 12), shadow_blur=14, shadow_alpha=80)

    # 3D Level Nodes along the S-road
    nodes = [
        (14, 412, 488, 36, "locked", 0),
        (13, 478, 595, 42, "locked", 0),
        (12, 486, 765, 62, "active", 0),
        (11, 312, 965, 54, "done", 3),
        (10, 442, 1140, 56, "done", 3),
    ]
    for lv, nx, ny, nr, state, stars in nodes:
        if state == "active":
            add_radial_glow(scr, nx, ny, nr * 2.1, (255, 110, 185, 155))
            base_col = (242, 54, 138, 255)
            side_col = (168, 22, 92, 255)
            ring_col = (255, 240, 150, 255)
        elif state == "done":
            base_col = (255, 184, 34, 255)
            side_col = (196, 118, 12, 255)
            ring_col = (255, 248, 210, 255)
        else:
            base_col = (128, 166, 212, 255)
            side_col = (78, 110, 156, 255)
            ring_col = (224, 238, 255, 245)
        alpha_ellipse(scr, (nx - nr, ny - nr + 14, nx + nr, ny + nr + 14), fill=side_col)
        alpha_ellipse(scr, (nx - nr, ny - nr, nx + nr, ny + nr), fill=base_col, outline=ring_col, width=6)
        # True alpha-composited glass dome specular highlight
        alpha_ellipse(
            scr,
            (nx - int(nr * 0.64), ny - int(nr * 0.78), nx + int(nr * 0.64), ny - int(nr * 0.14)),
            fill=(255, 255, 255, 82),
        )
        f_num = get_font(int(nr * 0.92), weight=900)
        draw_text_3d(scr, str(lv), (nx, ny + 2), f_num, fill=(255, 255, 255, 255), stroke_fill=side_col, stroke_w=5, shadow_offset=(0, 3))
        if stars > 0:
            d = ImageDraw.Draw(scr)
            for si, ox in enumerate((-30, 0, 30)):
                oy = nr + 14 + (5 if si != 1 else 0)
                draw_star5(d, nx + ox, ny + oy, 16, 7.5, fill=(255, 214, 36, 255), outline=(168, 96, 0, 255), width=2)

    # Kila standing beside Active Level 12
    kila = resize_fit(assets["kila"], 275, 420)
    add_radial_glow(scr, 280, 745, 195, (110, 235, 255, 130))
    paste_with_shadow(scr, kila, (145, 515), shadow_offset=(0, 14), shadow_blur=18, shadow_alpha=95)

    # Top Header Bar (Coins & Stars — crisp frosted white pills, no tofu glyphs!)
    draw_glossy_pill(scr, (28, 34, 246, 96), fill=(255, 248, 254, 238), border=(255, 255, 255, 255), border_w=4, gloss_alpha=55, shadow=True)
    draw_glossy_pill(scr, (592, 34, 788, 96), fill=(255, 248, 254, 238), border=(255, 255, 255, 255), border_w=4, gloss_alpha=55, shadow=True)
    f_hud = get_font(31, weight=900)
    d = ImageDraw.Draw(scr)
    d.ellipse((46, 47, 82, 83), fill=(255, 198, 28, 255), outline=(188, 120, 0, 255), width=3)
    d.ellipse((55, 54, 68, 65), fill=(255, 244, 178, 255))
    draw_text_clean(scr, (154, 65), "1,250", font=f_hud, fill=(96, 44, 138, 255), anchor="mm")
    draw_star5(d, 632, 65, 19, 8.5, fill=(255, 200, 24, 255), outline=(186, 114, 0, 255), width=2)
    draw_text_clean(scr, (716, 65), "36", font=f_hud, fill=(96, 44, 138, 255), anchor="mm")

    # Small KILARA logo + Biome ribbon
    logo_sm = resize_fit(assets["logo"], 320, 150)
    paste_with_shadow(scr, logo_sm, ((W - logo_sm.width) // 2, 106), shadow_offset=(0, 8), shadow_blur=12, shadow_alpha=80)
    biome_lbl = "BIOMA 1  •  TAMAN KUARSA" if lang == "id" else "BIOME 1  •  QUARTZ GARDEN"
    draw_glossy_pill(scr, (186, 252, 630, 308), fill=(236, 72, 153, 245), border=(255, 255, 255, 250), border_w=4, gloss_alpha=55, shadow=True)
    draw_text_clean(scr, (W // 2, 280), biome_lbl, font=get_font(26, weight=900), fill=(255, 255, 255, 255), anchor="mm")

    # Bottom Play Dock (crisp frosted white + vibrant green CTA with vector play triangle)
    draw_glossy_pill(scr, (28, 1272, W - 28, 1412), fill=(255, 249, 255, 242), border=(255, 255, 255, 255), border_w=5, radius=38, gloss_alpha=45, shadow=True)
    draw_glossy_pill(scr, (164, 1296, W - 164, 1388), fill=(26, 196, 98, 255), border=(216, 255, 228, 255), border_w=5, gloss_alpha=68, shadow=True)
    play_txt = "MAIN LEVEL 12" if lang == "id" else "PLAY LEVEL 12"
    f_play = get_font(34, weight=900)
    draw_text_3d(scr, play_txt, (W // 2 - 20, 1342), f_play, fill=(255, 255, 255, 255), stroke_fill=(14, 110, 52, 255), stroke_w=5, shadow_offset=(0, 3))
    bb = ImageDraw.Draw(scr).textbbox((0, 0), play_txt, font=f_play)
    tri_x = W // 2 - 20 + (bb[2] - bb[0]) // 2 + 28
    draw_play_triangle(scr, tri_x, 1342, 22, fill=(255, 255, 255, 255), outline=(14, 110, 52, 255), outline_w=3)

    # Side buttons (Shop / Gift)
    draw_glossy_pill(scr, (48, 1296, 148, 1388), fill=(246, 152, 26, 255), border=(255, 242, 200, 255), border_w=4, radius=26, gloss_alpha=64)
    draw_text_clean(scr, (98, 1342), "TOKO" if lang == "id" else "SHOP", font=get_font(23, weight=900), fill=(255, 255, 255, 255), anchor="mm")
    draw_glossy_pill(scr, (W - 148, 1296, W - 48, 1388), fill=(138, 74, 242, 255), border=(238, 218, 255, 255), border_w=4, radius=26, gloss_alpha=64)
    draw_text_clean(scr, (W - 98, 1342), "PETI" if lang == "id" else "GIFT", font=get_font(23, weight=900), fill=(255, 255, 255, 255), anchor="mm")
    return scr


def render_screen_2_combos(assets, lang: str) -> Image.Image:
    W, H = 816, 1448
    scr = ImageOps.fit(assets["bg_sweet"], (W, H), method=Image.Resampling.LANCZOS).convert("RGBA")

    # Top Glass HUD Pill
    draw_glossy_pill(scr, (24, 34, W - 24, 224), fill=(255, 247, 253, 242), border=(255, 255, 255, 255), border_w=5, radius=36, gloss_alpha=45, shadow=True)
    # Moves box
    draw_glossy_pill(scr, (46, 56, 188, 202), fill=(238, 46, 108, 255), border=(255, 220, 235, 255), border_w=4, radius=28, gloss_alpha=58)
    draw_text_clean(scr, (117, 86), "LANGKAH" if lang == "id" else "MOVES", font=get_font(20, weight=850), fill=(255, 232, 242, 255), anchor="mm")
    draw_text_clean(scr, (117, 146), "18", font=get_font(66, weight=900), fill=(255, 255, 255, 255), anchor="mm")

    # Star progress bar
    draw_text_clean(scr, (216, 78), "LEVEL 12  •  9,450", font=get_font(25, weight=900), fill=(76, 44, 128, 255), anchor="lm")
    alpha_rounded_rect(scr, (214, 102, 620, 128), radius=13, fill=(224, 212, 240, 255))
    alpha_rounded_rect(scr, (214, 102, 540, 128), radius=13, fill=(52, 186, 252, 255))
    d = ImageDraw.Draw(scr)
    for sx, lit in [(345, True), (465, True), (585, False)]:
        col = (255, 206, 24, 255) if lit else (202, 194, 220, 255)
        out = (176, 108, 0, 255) if lit else (150, 142, 174, 255)
        draw_star5(d, sx, 115, 20, 9, fill=col, outline=out, width=2)

    # Target capsules
    targets = [(0, "4"), (1, "6"), (2, "3")]
    tx = 214
    for gi, cnt in targets:
        alpha_rounded_rect(scr, (tx, 144, tx + 124, 198), radius=24, fill=(238, 245, 255, 255), outline=(194, 216, 246, 255), width=3)
        g_ico = assets["gems"][gi].resize((42, 42), Image.Resampling.LANCZOS)
        scr.alpha_composite(g_ico, (tx + 12, 150))
        draw_text_clean(scr, (tx + 86, 171), cnt, font=get_font(30, weight=900), fill=(48, 36, 98, 255), anchor="mm")
        tx += 136

    # Mini Kila Portrait in top right
    alpha_ellipse(scr, (648, 56, 774, 182), fill=(182, 240, 255, 255), outline=(255, 255, 255, 255), width=5)
    kp = assets["kila"].crop((25, 0, 300, 275)).resize((112, 112), Image.Resampling.LANCZOS)
    kmask = Image.new("L", (112, 112), 0)
    ImageDraw.Draw(kmask).ellipse((0, 0, 112, 112), fill=255)
    scr.paste(kp, (655, 63), kmask)

    # Callout above board
    draw_text_3d(
        scr,
        "NOVA CROSS!  x4 COMBO",
        (W // 2, 286),
        get_font(44, weight=900),
        fill=(255, 244, 118, 255),
        stroke_fill=(186, 32, 118, 255),
        stroke_w=7,
        shadow_offset=(0, 5),
    )

    # Glass Board (7x7 Octagon mask — true alpha-blended frosted glass!)
    cols, rows = 7, 7
    cell = 104
    bw, bh = cols * cell, rows * cell
    bx = (W - bw) // 2
    by = 344

    alpha_rounded_rect(
        scr,
        (bx - 16, by - 16, bx + bw + 16, by + bh + 16),
        radius=34,
        fill=(26, 62, 114, 165),
        outline=(255, 255, 255, 225),
        width=5,
    )

    grid = [
        [-1, 1, 2, 0, 3, 4, -1],
        [4, 0, 3, 1, 5, 2, 1],
        [2, 5, 1, 4, 0, 3, 5],
        [0, 3, 2, 99, 1, 4, 0],
        [5, 1, 88, 2, 3, 77, 4],
        [3, 4, 0, 5, 2, 1, 3],
        [-1, 2, 5, 1, 4, 0, -1],
    ]

    for r in range(rows):
        for c in range(cols):
            if grid[r][c] == -1:
                continue
            cx0, cy0 = bx + c * cell, by + r * cell
            tile_col = (34, 78, 134, 188) if (r + c) % 2 == 0 else (48, 96, 156, 188)
            alpha_rounded_rect(scr, (cx0 + 3, cy0 + 3, cx0 + cell - 3, cy0 + cell - 3), radius=16, fill=tile_col, outline=(255, 255, 255, 105), width=2)

    # Full-Length Nova Laser Beams across Row 3 & Col 3
    lcx = bx + 3 * cell + cell // 2
    lcy = by + 3 * cell + cell // 2
    beam_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bd = ImageDraw.Draw(beam_layer)
    bd.rounded_rectangle((bx - 8, lcy - 34, bx + bw + 8, lcy + 34), radius=34, fill=(64, 226, 255, 170))
    bd.rounded_rectangle((bx - 4, lcy - 18, bx + bw + 4, lcy + 18), radius=18, fill=(255, 130, 224, 195))
    bd.rounded_rectangle((bx, lcy - 9, bx + bw, lcy + 9), radius=9, fill=(255, 255, 255, 245))
    bd.rounded_rectangle((lcx - 34, by - 8, lcx + 34, by + bh + 8), radius=34, fill=(64, 226, 255, 170))
    bd.rounded_rectangle((lcx - 18, by - 4, lcx + 18, by + bh + 4), radius=18, fill=(255, 130, 224, 195))
    bd.rounded_rectangle((lcx - 9, by, lcx + 9, by + bh), radius=9, fill=(255, 255, 255, 245))
    scr.alpha_composite(beam_layer.filter(ImageFilter.GaussianBlur(radius=8)))
    scr.alpha_composite(beam_layer)

    # Place 3D gems
    for r in range(rows):
        for c in range(cols):
            val = grid[r][c]
            if val == -1:
                continue
            cx0, cy0 = bx + c * cell, by + r * cell
            g_sz = int(cell * 0.88)
            pad = (cell - g_sz) // 2
            if val == 99:
                add_radial_glow(scr, lcx, lcy, 96, (255, 255, 255, 220))
                g = assets["gems"][1].resize((g_sz, g_sz), Image.Resampling.LANCZOS)
                scr.alpha_composite(g, (cx0 + pad, cy0 + pad))
            elif val == 88:
                add_radial_glow(scr, cx0 + cell // 2, cy0 + cell // 2, 68, (255, 220, 255, 160))
                g = assets["sp_prism"].resize((g_sz, g_sz), Image.Resampling.LANCZOS)
                scr.alpha_composite(g, (cx0 + pad, cy0 + pad))
            elif val == 77:
                add_radial_glow(scr, cx0 + cell // 2, cy0 + cell // 2, 68, (150, 245, 255, 160))
                g = assets["sp_comet"].resize((g_sz, g_sz), Image.Resampling.LANCZOS)
                scr.alpha_composite(g, (cx0 + pad, cy0 + pad))
            else:
                g = assets["gems"][val].resize((g_sz, g_sz), Image.Resampling.LANCZOS)
                scr.alpha_composite(g, (cx0 + pad, cy0 + pad))

    for sx, sy, sr in [(lcx, lcy, 46), (bx + 80, lcy, 22), (bx + bw - 80, lcy, 24), (lcx, by + 70, 22), (lcx, by + bh - 70, 22)]:
        draw_sparkle(scr, sx, sy, sr, (255, 255, 255, 245))

    draw_text_3d(scr, "+1,850", (lcx + 120, lcy - 78), get_font(40, weight=900), fill=(255, 255, 255, 255), stroke_fill=(38, 128, 212, 255), stroke_w=6, shadow_offset=(0, 4))

    # Bottom Booster Dock (6 glossy buttons with mini crystal icons!)
    draw_glossy_pill(scr, (24, 1188, W - 24, 1396), fill=(255, 247, 253, 242), border=(255, 255, 255, 255), border_w=5, radius=38, gloss_alpha=45, shadow=True)
    skills = [
        ("PALU" if lang == "id" else "HAMMER", (244, 62, 138, 255), "3", assets["gems"][0]),
        ("NOVA", (44, 184, 250, 255), "2", assets["sp_comet"]),
        ("BOM" if lang == "id" else "BOMB", (252, 118, 36, 255), "2", assets["gems"][5]),
        ("ACAK" if lang == "id" else "SHUFFLE", (46, 198, 118, 255), "4", assets["gems"][3]),
        ("PRISMA" if lang == "id" else "PRISM", (158, 72, 246, 255), "2", assets["sp_prism"]),
        ("+3", (245, 174, 30, 255), "1", assets["gems"][2]),
    ]
    bw_btn = 114
    gap = 12
    sx = (W - (bw_btn * 6 + gap * 5)) // 2
    for lbl, col, qty, ico_im in skills:
        draw_glossy_pill(scr, (sx, 1226, sx + bw_btn, 1362), fill=col, border=(255, 255, 255, 248), border_w=4, radius=26, gloss_alpha=68, shadow=True)
        ico = ico_im.resize((52, 52), Image.Resampling.LANCZOS)
        paste_with_shadow(scr, ico, (sx + (bw_btn - 52) // 2, 1244), shadow_offset=(0, 4), shadow_blur=5, shadow_alpha=75)
        draw_text_clean(scr, (sx + bw_btn // 2, 1330), lbl, font=get_font(19, weight=900), fill=(255, 255, 255, 255), anchor="mm")
        alpha_ellipse(scr, (sx + bw_btn - 34, 1210, sx + bw_btn + 4, 1248), fill=(255, 255, 255, 255), outline=col, width=4)
        draw_text_clean(scr, (sx + bw_btn - 15, 1229), qty, font=get_font(20, weight=900), fill=col, anchor="mm")
        sx += bw_btn + gap
    return scr


def render_screen_3_challenges(assets, lang: str) -> Image.Image:
    W, H = 816, 1448
    scr = make_vertical_gradient(W, H, (148, 212, 252), (196, 196, 252), (244, 198, 238))
    add_radial_glow(scr, W // 2, 280, 420, (255, 240, 255, 165))

    # Top HUD + Win Streak & Kila Overdrive Bar
    draw_glossy_pill(scr, (24, 34, W - 24, 232), fill=(255, 248, 255, 242), border=(255, 255, 255, 255), border_w=5, radius=36, gloss_alpha=45, shadow=True)
    draw_glossy_pill(scr, (46, 56, 178, 206), fill=(186, 36, 128, 255), border=(255, 216, 240, 255), border_w=4, radius=26, gloss_alpha=60)
    draw_text_clean(scr, (112, 86), "LANGKAH" if lang == "id" else "MOVES", font=get_font(19, weight=850), fill=(255, 230, 245, 255), anchor="mm")
    draw_text_clean(scr, (112, 148), "14", font=get_font(64, weight=900), fill=(255, 255, 255, 255), anchor="mm")

    draw_glossy_pill(scr, (202, 56, 466, 110), fill=(252, 134, 24, 255), border=(255, 242, 196, 255), border_w=3, gloss_alpha=64)
    draw_text_clean(scr, (334, 83), "WIN STREAK x5", font=get_font(24, weight=900), fill=(255, 255, 255, 255), anchor="mm")

    draw_glossy_pill(scr, (482, 56, 770, 110), fill=(144, 42, 186, 255), border=(244, 212, 255, 255), border_w=3, gloss_alpha=64)
    draw_text_clean(scr, (626, 83), "S.SULIT +65%" if lang == "id" else "VERY HARD +65%", font=get_font(22, weight=900), fill=(255, 255, 255, 255), anchor="mm")

    draw_text_clean(scr, (206, 138), "KILA OVERDRIVE  •  100% READY!", font=get_font(22, weight=900), fill=(76, 42, 138, 255), anchor="lm")
    alpha_rounded_rect(scr, (202, 158, 768, 196), radius=19, fill=(224, 212, 246, 255), outline=(255, 255, 255, 255), width=3)
    alpha_rounded_rect(scr, (206, 162, 764, 192), radius=15, fill=(46, 214, 246, 255))
    alpha_rounded_rect(scr, (460, 162, 764, 192), radius=15, fill=(246, 94, 192, 255))

    # Heart Arena Board (7x7)
    cols, rows = 7, 7
    cell = 100
    bw, bh = cols * cell, rows * cell
    bx = (W - bw) // 2
    by = 282

    mask_grid = [
        [-1, 1, 1, -1, 1, 1, -1],
        [1, 1, 1, 1, 1, 1, 1],
        [1, 1, 1, 1, 1, 1, 1],
        [1, 1, 1, 1, 1, 1, 1],
        [-1, 1, 1, 1, 1, 1, -1],
        [-1, -1, 1, 1, 1, -1, -1],
        [-1, -1, -1, 1, -1, -1, -1],
    ]
    gem_ids = [
        [-1, 0, 2, -1, 4, 1, -1],
        [3, 1, 4, 2, 0, 5, 2],
        [2, 5, 0, 3, 1, 4, 0],
        [4, 2, 1, 5, 3, 0, 1],
        [-1, 0, 3, 4, 2, 5, -1],
        [-1, -1, 1, 0, 4, -1, -1],
        [-1, -1, -1, 2, -1, -1, -1],
    ]

    ice_cells = {(1, 1), (1, 2), (2, 1), (2, 2)}
    lock_cells = {(1, 4), (1, 5), (2, 4)}
    slime_cells = {(3, 1), (4, 1), (4, 2)}
    bomb_cell = (3, 4)
    crown_cell = (1, 3)
    chameleon_cell = (3, 3)

    for r in range(rows):
        for c in range(cols):
            if mask_grid[r][c] == -1:
                continue
            cx0, cy0 = bx + c * cell, by + r * cell
            tile_col = (44, 82, 140, 212) if (r + c) % 2 == 0 else (58, 102, 164, 212)
            alpha_rounded_rect(scr, (cx0 + 3, cy0 + 3, cx0 + cell - 3, cy0 + cell - 3), radius=18, fill=tile_col, outline=(255, 255, 255, 145), width=3)

            if (r, c) in ice_cells:
                alpha_rounded_rect(scr, (cx0 + 5, cy0 + 5, cx0 + cell - 5, cy0 + cell - 5), radius=16, fill=(176, 240, 255, 200), outline=(255, 255, 255, 248), width=4)
            if (r, c) in slime_cells:
                alpha_rounded_rect(scr, (cx0 + 6, cy0 + 6, cx0 + cell - 6, cy0 + cell - 6), radius=24, fill=(192, 56, 224, 195), outline=(255, 184, 255, 240), width=4)

            g_sz = int(cell * 0.84)
            pad = (cell - g_sz) // 2
            if (r, c) == chameleon_cell:
                add_radial_glow(scr, cx0 + cell // 2, cy0 + cell // 2, 66, (255, 230, 120, 185))
                g = assets["sp_prism"].resize((g_sz, g_sz), Image.Resampling.LANCZOS)
                scr.alpha_composite(g, (cx0 + pad, cy0 + pad))
            else:
                g = assets["gems"][gem_ids[r][c]].resize((g_sz, g_sz), Image.Resampling.LANCZOS)
                scr.alpha_composite(g, (cx0 + pad, cy0 + pad))

            if (r, c) in lock_cells:
                alpha_rounded_rect(scr, (cx0 + 8, cy0 + 8, cx0 + cell - 8, cy0 + cell - 8), radius=15, outline=(228, 248, 255, 248), width=5)
                alpha_line(scr, (cx0 + 16, cy0 + 16, cx0 + cell - 16, cy0 + cell - 16), fill=(224, 244, 255, 225), width=5)
                alpha_line(scr, (cx0 + cell - 16, cy0 + 16, cx0 + 16, cy0 + cell - 16), fill=(224, 244, 255, 225), width=5)

            if (r, c) == bomb_cell:
                alpha_ellipse(scr, (cx0 + cell - 40, cy0 + 6, cx0 + cell - 4, cy0 + 42), fill=(235, 34, 54, 255), outline=(255, 240, 170, 255), width=3)
                draw_text_clean(scr, (cx0 + cell - 22, cy0 + 24), "3", font=get_font(24, weight=900), fill=(255, 255, 255, 255), anchor="mm")

            if (r, c) == crown_cell:
                add_radial_glow(scr, cx0 + cell // 2, cy0 + cell // 2, 62, (255, 216, 70, 180))
                d = ImageDraw.Draw(scr)
                mx, my = cx0 + cell // 2, cy0 + cell // 2
                crown_pts = [(mx - 28, my + 16), (mx - 32, my - 12), (mx - 14, my + 2), (mx, my - 22), (mx + 14, my + 2), (mx + 32, my - 12), (mx + 28, my + 16)]
                d.polygon(crown_pts, fill=(255, 212, 42, 255), outline=(176, 102, 0, 255))

    # Challenge legend cards at bottom
    draw_glossy_pill(scr, (24, 1026, W - 24, 1412), fill=(255, 248, 255, 242), border=(255, 255, 255, 255), border_w=5, radius=36, gloss_alpha=42, shadow=True)
    leg_title = "5 TANTANGAN UNIK  +  KRISTAL BUNGLON" if lang == "id" else "5 UNIQUE CHALLENGES  +  CHAMELEON GEMS"
    draw_text_clean(scr, (W // 2, 1068), leg_title, font=get_font(26, weight=900), fill=(84, 42, 142, 255), anchor="mm")

    items = (
        [
            ("Es Berlapis", (36, 174, 238, 255), assets["gems"][1]),
            ("Kunci Kristal", (84, 118, 234, 255), assets["sp_comet"]),
            ("Lendir Gula", (184, 52, 218, 255), assets["gems"][4]),
            ("Bom Waktu", (234, 48, 82, 255), assets["gems"][0]),
            ("Relik Mahkota", (236, 160, 18, 255), assets["gems"][2]),
            ("Kristal Bunglon", (22, 184, 138, 255), assets["sp_prism"]),
        ]
        if lang == "id"
        else [
            ("Double Ice", (36, 174, 238, 255), assets["gems"][1]),
            ("Crystal Lock", (84, 118, 234, 255), assets["sp_comet"]),
            ("Sugar Slime", (184, 52, 218, 255), assets["gems"][4]),
            ("Time Bomb", (234, 48, 82, 255), assets["gems"][0]),
            ("Relic Crown", (236, 160, 18, 255), assets["gems"][2]),
            ("Chameleon", (22, 184, 138, 255), assets["sp_prism"]),
        ]
    )
    cw, ch = 236, 116
    for idx, (label, col, ico_im) in enumerate(items):
        row = idx // 3
        col_i = idx % 3
        ix = 44 + col_i * (cw + 12)
        iy = 1110 + row * (ch + 16)
        draw_glossy_pill(scr, (ix, iy, ix + cw, iy + ch), fill=col, border=(255, 255, 255, 248), border_w=4, radius=24, gloss_alpha=64, shadow=True)
        ico = ico_im.resize((44, 44), Image.Resampling.LANCZOS)
        paste_with_shadow(scr, ico, (ix + (cw - 44) // 2, iy + 16), shadow_offset=(0, 4), shadow_blur=4, shadow_alpha=70)
        draw_text_clean(scr, (ix + cw // 2, iy + 86), label, font=get_font(23, weight=900), fill=(255, 255, 255, 255), anchor="mm")

    return scr


def render_screen_4_shop(assets, lang: str) -> Image.Image:
    W, H = 816, 1448
    scr = make_vertical_gradient(W, H, (250, 198, 234), (208, 224, 255), (176, 238, 246))
    add_radial_glow(scr, W // 2, 320, 440, (255, 255, 255, 165))

    # Top Title Pill
    draw_glossy_pill(scr, (84, 36, W - 84, 114), fill=(236, 62, 144, 255), border=(255, 255, 255, 255), border_w=5, gloss_alpha=64, shadow=True)
    t_top = "KOSTUM KILA & TOKO BOOSTER" if lang == "id" else "KILA SKINS & BOOSTER SHOP"
    draw_text_clean(scr, (W // 2, 75), t_top, font=get_font(30, weight=900), fill=(255, 255, 255, 255), anchor="mm")

    # Section 1: 4 Kila Aura Skins
    draw_glossy_pill(scr, (24, 136, W - 24, 650), fill=(255, 248, 254, 242), border=(255, 255, 255, 255), border_w=5, radius=36, gloss_alpha=38, shadow=True)
    s1 = "4 KOSTUM AURA WAYANG KILA" if lang == "id" else "4 KILA PAPER-CRAFT AURA SKINS"
    draw_text_clean(scr, (W // 2, 178), s1, font=get_font(27, weight=900), fill=(96, 44, 148, 255), anchor="mm")

    skins = [
        ("Klasik" if lang == "id" else "Classic", (1.0, 1.0, 1.0), (42, 184, 242), (226, 248, 255, 255), "FREE"),
        ("Sakura", (1.0, 0.89, 0.96), (240, 82, 162), (255, 234, 246, 255), "250"),
        ("Aurora", (0.86, 0.99, 1.0), (22, 194, 172), (222, 252, 248, 255), "400"),
        ("Ratu Emas" if lang == "id" else "Royal Gold", (1.0, 0.95, 0.82), (236, 168, 18), (255, 246, 214, 255), "650"),
    ]
    sw, sh = 174, 412
    sx = 40
    for sname, tint, aura_rgb, bg_rgba, price in skins:
        alpha_rounded_rect(scr, (sx, 212, sx + sw, 212 + sh), radius=26, fill=bg_rgba, outline=(*aura_rgb, 255), width=5)
        add_radial_glow(scr, sx + sw // 2, 362, 82, (*aura_rgb, 145))
        ks = resize_fit(tint_sprite(assets["kila"], tint), 150, 260)
        paste_with_shadow(scr, ks, (sx + (sw - ks.width) // 2, 232), shadow_offset=(0, 8), shadow_blur=10, shadow_alpha=75)
        draw_text_clean(scr, (sx + sw // 2, 526), sname, font=get_font(22, weight=900), fill=(58, 36, 108, 255), anchor="mm")
        draw_glossy_pill(scr, (sx + 16, 554, sx + sw - 16, 604), fill=(*aura_rgb, 255), border=(255, 255, 255, 248), border_w=3, gloss_alpha=62)
        p_txt = ("GRATIS" if lang == "id" else "FREE") if price == "FREE" else (f"{price} KOIN" if lang == "id" else f"{price} COINS")
        draw_text_clean(scr, (sx + sw // 2, 579), p_txt, font=get_font(19, weight=900), fill=(255, 255, 255, 255), anchor="mm")
        sx += sw + 13

    # Section 2: 7-Day Daily Treasure Chest (vector checkmarks for D1..D4!)
    draw_glossy_pill(scr, (24, 674, W - 24, 920), fill=(255, 248, 228, 245), border=(255, 210, 88, 255), border_w=5, radius=36, gloss_alpha=40, shadow=True)
    s2 = "PETI HARTA HARIAN  •  STREAK 7 HARI" if lang == "id" else "DAILY TREASURE CHEST  •  7-DAY STREAK"
    draw_text_clean(scr, (W // 2, 718), s2, font=get_font(27, weight=900), fill=(166, 86, 8, 255), anchor="mm")
    dx = 44
    dw = 96
    for day in range(1, 8):
        claimed = day <= 4
        today = day == 5
        fill = (252, 162, 22, 255) if today else ((42, 194, 118, 255) if claimed else (255, 255, 255, 240))
        tc = (255, 255, 255, 255) if (claimed or today) else (120, 82, 46, 255)
        alpha_rounded_rect(scr, (dx, 756, dx + dw, 892), radius=20, fill=fill, outline=(255, 255, 255, 255), width=4)
        draw_text_clean(scr, (dx + dw // 2, 784), f"D{day}", font=get_font(22, weight=900), fill=tc, anchor="mm")
        draw_text_clean(scr, (dx + dw // 2, 824), f"+{120 + day * 25}", font=get_font(24, weight=900), fill=tc, anchor="mm")
        if claimed:
            alpha_ellipse(scr, (dx + dw // 2 - 15, 848, dx + dw // 2 + 15, 878), fill=(255, 255, 255, 70))
            draw_checkmark(scr, dx + dw // 2, 863, 16, color=(255, 255, 255, 255), width=4)
        else:
            lbl = "KLAIM" if (today and lang == "id") else ("CLAIM" if today else ("KOIN" if lang == "id" else "COINS"))
            draw_text_clean(scr, (dx + dw // 2, 864), lbl, font=get_font(17, weight=900), fill=tc, anchor="mm")
        dx += dw + 10

    # Section 3: 6 Tactical Boosters
    draw_glossy_pill(scr, (24, 944, W - 24, 1412), fill=(255, 248, 254, 242), border=(255, 255, 255, 255), border_w=5, radius=36, gloss_alpha=38, shadow=True)
    s3 = "6 BOOSTER TAKTIS  •  100% KOIN GAMEPLAY" if lang == "id" else "6 TACTICAL BOOSTERS  •  EARN FREE IN-GAME"
    draw_text_clean(scr, (W // 2, 988), s3, font=get_font(25, weight=900), fill=(76, 46, 138, 255), anchor="mm")

    boosters = (
        [
            ("Palu Kristal", "Hancurkan 1 petak", "90 KOIN", (244, 62, 138, 255)),
            ("Laser Nova", "Sapu baris + kolom", "120 KOIN", (44, 184, 250, 255)),
            ("Bom 3×3", "Ledakan area 3×3", "120 KOIN", (252, 118, 36, 255)),
            ("Acak Papan", "Acak ulang kristal", "80 KOIN", (46, 198, 118, 255)),
            ("Bintang Prisma", "Hapus 1 warna", "160 KOIN", (158, 72, 246, 255)),
            ("+3 Langkah", "Ekstra 3 langkah", "150 KOIN", (242, 172, 24, 255)),
        ]
        if lang == "id"
        else [
            ("Crystal Hammer", "Smash any 1 tile", "90 COINS", (244, 62, 138, 255)),
            ("Nova Laser", "Clear row & col", "120 COINS", (44, 184, 250, 255)),
            ("3×3 Bomb", "Blast 3×3 area", "120 COINS", (252, 118, 36, 255)),
            ("Shuffle Board", "Remix all gems", "80 COINS", (46, 198, 118, 255)),
            ("Prism Star", "Clear 1 full color", "160 COINS", (158, 72, 246, 255)),
            ("+3 Moves", "Add 3 extra moves", "150 COINS", (242, 172, 24, 255)),
        ]
    )
    bw_c, bh_c = 236, 176
    for idx, (bn, bd_txt, bp, bcol) in enumerate(boosters):
        r = idx // 3
        c = idx % 3
        bx = 44 + c * (bw_c + 12)
        by = 1026 + r * (bh_c + 14)
        alpha_rounded_rect(scr, (bx, by, bx + bw_c, by + bh_c), radius=24, fill=(246, 248, 255, 255), outline=bcol, width=4)
        draw_text_clean(scr, (bx + bw_c // 2, by + 44), bn, font=get_font(23, weight=900), fill=(52, 34, 102, 255), anchor="mm")
        draw_text_clean(scr, (bx + bw_c // 2, by + 84), bd_txt, font=get_font(19, weight=700), fill=(96, 106, 134, 255), anchor="mm")
        draw_glossy_pill(scr, (bx + 24, by + 114, bx + bw_c - 24, by + 160), fill=bcol, border=(255, 255, 255, 245), border_w=3, gloss_alpha=62)
        draw_text_clean(scr, (bx + bw_c // 2, by + 137), bp, font=get_font(20, weight=900), fill=(255, 255, 255, 255), anchor="mm")

    return scr


def render_screen_5_biomes_offline(assets, lang: str) -> Image.Image:
    W, H = 816, 1448
    scr = make_vertical_gradient(W, H, (112, 208, 252), (178, 224, 255), (234, 206, 252))
    add_radial_glow(scr, W // 2, 1060, 420, (255, 248, 224, 165))

    # Top Title
    draw_glossy_pill(scr, (68, 36, W - 68, 114), fill=(56, 108, 236, 255), border=(255, 255, 255, 255), border_w=5, gloss_alpha=62, shadow=True)
    t5 = "6 BIOMA PLANET KILARA  •  INFINITY LOOP" if lang == "id" else "6 PLANET KILARA BIOMES  •  ENDLESS LOOP"
    draw_text_clean(scr, (W // 2, 75), t5, font=get_font(25, weight=900), fill=(255, 255, 255, 255), anchor="mm")

    biomes = [
        ("Taman Kuarsa" if lang == "id" else "Quartz Garden", (206, 236, 255), (238, 76, 158), assets["tree"], assets["gems"][0]),
        ("Kota Kristal" if lang == "id" else "Crystal City", (248, 212, 238), (146, 76, 216), assets["castle"], assets["gems"][4]),
        ("Teluk Safir" if lang == "id" else "Sapphire Bay", (186, 242, 244), (24, 158, 184), assets["windmill"], assets["gems"][1]),
        ("Lembah Topaz" if lang == "id" else "Topaz Valley", (252, 226, 134), (224, 122, 22), assets["house"], assets["gems"][2]),
        ("Ngarai Rubi" if lang == "id" else "Ruby Canyon", (152, 92, 78), (234, 108, 42), assets["windmill"], assets["gems"][5]),
        ("Puncak Aurora" if lang == "id" else "Aurora Peak", (58, 66, 134), (28, 192, 164), assets["castle"], assets["gems"][3]),
    ]

    cw, ch = 368, 244
    for idx, (bname, bg_rgb, acc_rgb, prop_im, gem_im) in enumerate(biomes):
        r = idx // 2
        c = idx % 2
        bx = 32 + c * (cw + 16)
        by = 142 + r * (ch + 16)

        # Build each biome card cleanly in its own rounded container so curved hill clips neatly!
        card = Image.new("RGBA", (cw, ch), (*bg_rgb, 255))
        hill = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
        ImageDraw.Draw(hill).ellipse((-35, 138, cw + 35, ch + 140), fill=(255, 255, 255, 92))
        card.alpha_composite(hill)

        cmask = Image.new("L", (cw, ch), 0)
        ImageDraw.Draw(cmask).rounded_rectangle((0, 0, cw, ch), radius=30, fill=255)
        card_clipped = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
        card_clipped.paste(card, (0, 0), cmask)
        scr.alpha_composite(card_clipped, (bx, by))
        alpha_rounded_rect(scr, (bx, by, bx + cw, by + ch), radius=30, outline=(255, 255, 255, 248), width=5)

        pr = resize_fit(prop_im, 155, 168)
        paste_with_shadow(scr, pr, (bx + 22, by + 18), shadow_offset=(0, 8), shadow_blur=10, shadow_alpha=65)
        gm = gem_im.resize((92, 92), Image.Resampling.LANCZOS)
        paste_with_shadow(scr, gm, (bx + cw - 122, by + 48), shadow_offset=(0, 8), shadow_blur=10, shadow_alpha=70)

        draw_glossy_pill(scr, (bx + 18, by + ch - 62, bx + cw - 18, by + ch - 14), fill=(*acc_rgb, 250), border=(255, 255, 255, 248), border_w=3, gloss_alpha=58)
        draw_text_clean(scr, (bx + cw // 2, by + ch - 38), bname.upper(), font=get_font(22, weight=900), fill=(255, 255, 255, 255), anchor="mm")

    # Bottom Showcase: Kila + Logo + 4 Trust Badges (with vector checkmarks!)
    draw_glossy_pill(scr, (28, 932, W - 28, 1412), fill=(255, 249, 255, 244), border=(255, 255, 255, 255), border_w=5, radius=38, gloss_alpha=36, shadow=True)

    kila_s = resize_fit(assets["kila"], 236, 368)
    paste_with_shadow(scr, kila_s, (52, 974), shadow_offset=(0, 12), shadow_blur=14, shadow_alpha=85)

    logo_s = resize_fit(assets["logo"], 420, 185)
    paste_with_shadow(scr, logo_s, (336, 956), shadow_offset=(0, 8), shadow_blur=12, shadow_alpha=80)

    trust = (
        [
            ("100% OFFLINE", (16, 178, 126, 255)),
            ("TANPA IKLAN", (48, 128, 242, 255)),
            ("RINGAN 60 FPS", (152, 68, 236, 255)),
            ("SEMUA UMUR", (240, 148, 22, 255)),
        ]
        if lang == "id"
        else [
            ("100% OFFLINE", (16, 178, 126, 255)),
            ("ZERO ADS", (48, 128, 242, 255)),
            ("SMOOTH 60 FPS", (152, 68, 236, 255)),
            ("ALL AGES SAFE", (240, 148, 22, 255)),
        ]
    )
    tw, th = 228, 72
    for idx, (txt, col) in enumerate(trust):
        r = idx // 2
        c = idx % 2
        tx = 312 + c * (tw + 14)
        ty = 1172 + r * (th + 16)
        draw_glossy_pill(scr, (tx, ty, tx + tw, ty + th), fill=col, border=(255, 255, 255, 248), border_w=4, radius=22, gloss_alpha=60, shadow=True)
        # White circular vector checkmark badge on left
        ck_x, ck_y = tx + 30, ty + th // 2
        alpha_ellipse(scr, (ck_x - 14, ck_y - 14, ck_x + 14, ck_y + 14), fill=(255, 255, 255, 65))
        draw_checkmark(scr, ck_x, ck_y, 14, color=(255, 255, 255, 255), width=4)
        draw_text_clean(scr, (tx + 54, ck_y), txt, font=get_font(20, weight=900), fill=(255, 255, 255, 255), anchor="lm")

    sub_foot = (
        "Tanpa login • Tanpa pelacak • Progres tersimpan aman di perangkat"
        if lang == "id"
        else "No sign-in • No trackers • Progress saved safely on your device"
    )
    draw_text_clean(scr, (W // 2, 1378), sub_foot, font=get_font(21, weight=750), fill=(88, 62, 138, 255), anchor="mm")

    return scr


def build_screenshots(assets, lang: str):
    specs = (
        [
            (
                "phone_1.png",
                ((86, 188, 248), (156, 168, 248), (232, 158, 224)),
                "PLANET KILARA  •  PAPER-CRAFT",
                "JELAJAHI PLANET KRISTAL",
                "Peta Melengkung & Maskot Wayang Kertas Kila",
                render_screen_1_planet,
            ),
            (
                "phone_2.png",
                ((54, 198, 232), (108, 162, 248), (214, 120, 234)),
                "MATCH-3 KRISTAL KACA 3D",
                "KOMBO LASER SPEKTAKULER",
                "Nova Cross • Pulse Wave • Comet • Prism Burst",
                render_screen_2_combos,
            ),
            (
                "phone_3.png",
                ((138, 102, 242), (192, 112, 236), (246, 146, 198)),
                "LEVEL TAK TERBATAS",
                "22 ARENA & 5 TANTANGAN",
                "Es Berlapis, Kunci Kristal, Bom & Kila Overdrive",
                render_screen_3_challenges,
            ),
            (
                "phone_4.png",
                ((242, 112, 178), (186, 132, 244), (96, 198, 244)),
                "100% KOIN GAMEPLAY",
                "KOSTUM KILA & 6 BOOSTER",
                "Peti Harta Harian 7 Hari & 4 Aura Kila",
                render_screen_4_shop,
            ),
            (
                "phone_5.png",
                ((42, 174, 212), (92, 128, 236), (178, 112, 236)),
                "AMAN & RINGAN 60 FPS",
                "100% OFFLINE & TANPA IKLAN",
                "6 Bioma Berulang • Ramah Semua Umur",
                render_screen_5_biomes_offline,
            ),
        ]
        if lang == "id"
        else [
            (
                "phone_1.png",
                ((86, 188, 248), (156, 168, 248), (232, 158, 224)),
                "PLANET KILARA  •  PAPER-CRAFT",
                "EXPLORE PLANET KILARA",
                "Curved Planet Horizon & Mascot Kila",
                render_screen_1_planet,
            ),
            (
                "phone_2.png",
                ((54, 198, 232), (108, 162, 248), (214, 120, 234)),
                "3D CRYSTAL GLASS MATCH-3",
                "DAZZLING LASER COMBOS",
                "Nova Cross • Pulse Wave • Comet • Prism Burst",
                render_screen_2_combos,
            ),
            (
                "phone_3.png",
                ((138, 102, 242), (192, 112, 236), (246, 146, 198)),
                "ENDLESS LEVELS",
                "22 SHAPES & 5 CHALLENGES",
                "Double Ice, Locks, Bombs & Kila Overdrive",
                render_screen_3_challenges,
            ),
            (
                "phone_4.png",
                ((242, 112, 178), (186, 132, 244), (96, 198, 244)),
                "EARN FREE IN-GAME",
                "KILA SKINS & 6 BOOSTERS",
                "7-Day Daily Chest & 4 Kila Aura Skins",
                render_screen_4_shop,
            ),
            (
                "phone_5.png",
                ((42, 174, 212), (92, 128, 236), (178, 112, 236)),
                "SMOOTH 60 FPS PUZZLE",
                "100% OFFLINE & AD-FREE",
                "6 Looping Biomes • Safe for All Ages",
                render_screen_5_biomes_offline,
            ),
        ]
    )

    for fname, bg_cols, badge, head, sub, fn in specs:
        scr = fn(assets, lang)
        out_img = make_phone_shell(bg_cols, head, sub, scr, badge_text=badge)
        out_p = os.path.join(OUT, lang, fname)
        out_img.save(out_p, format="PNG", optimize=True)
        print("Saved:", out_p, out_img.size)


def main():
    assets = load_assets()
    build_icon(assets)
    for lang in ("id", "en"):
        build_feature_graphic(assets, lang)
        build_screenshots(assets, lang)
    print("ALL PLAY STORE ASSETS GENERATED SUCCESSFULLY!")


if __name__ == "__main__":
    main()
