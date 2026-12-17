#!/usr/bin/env python3
"""Render ultra-plump, vivid 3D glossy crystal-candy gem sprites (256x256 supersampled from 512x512)
using 2.5D SDF heightfields, facet bevels, subsurface caustics, Fresnel rim & studio speculars."""
import math
import os
import numpy as np
from PIL import Image, ImageDraw

OUT_DIR = "assets/gems"
SS = 512
FINAL = 256


def _grid():
    lin = np.linspace(-1.0, 1.0, SS, dtype=np.float32)
    return np.meshgrid(lin, lin)


def sdf_heart(x, y):
    # Centered plump glossy heart
    px = np.abs(x) * 0.92
    py = (-y + 0.56) * 0.92
    a = np.where(
        px + py > 1.0,
        np.sqrt((px - 0.25) ** 2 + (py - 0.75) ** 2) - math.sqrt(2.0) / 4.0,
        np.minimum(
            np.sqrt(px ** 2 + (py - 1.0) ** 2),
            np.sqrt((px - 0.5 * np.maximum(px + py, 0.0)) ** 2 + (py - 0.5 * np.maximum(px + py, 0.0)) ** 2),
        ) * np.sign(px - py),
    )
    return a - 0.08


def sdf_hexagon(x, y, r=0.76):
    # Rounded 3D hexagon prism
    kx, ky, kz = -0.8660254, 0.5, 0.57735027
    px = np.abs(x)
    py = np.abs(y)
    dot = 2.0 * np.minimum(kx * px + ky * py, 0.0)
    px = px - dot * kx
    py = py - dot * ky
    px = px - np.clip(px, -kz * r, kz * r)
    py = py - r
    d = np.sqrt(px * px + py * py) * np.sign(py)
    return d - 0.06


def sdf_star5(x, y, r=0.80, rf=0.47):
    # Plump rounded 5-pointed star (point up)
    px = np.abs(x)
    py = -y + 0.04
    an = math.pi / 5.0
    en = math.pi / 3.0
    acs = np.array([math.cos(an), math.sin(an)], dtype=np.float32)
    ecs = np.array([math.cos(en), math.sin(en)], dtype=np.float32)
    bn = np.mod(np.arctan2(px, py), 2.0 * an) - an
    ln = np.sqrt(px * px + py * py)
    qx = ln * np.cos(bn)
    qy = np.abs(ln * np.sin(bn))
    qx = qx - r * acs[0]
    qy = qy - r * acs[1]
    proj = np.clip(-(qx * ecs[0] + qy * ecs[1]), 0.0, r * acs[1] / ecs[1])
    qx = qx + ecs[0] * proj
    qy = qy + ecs[1] * proj
    d = np.sqrt(qx * qx + qy * qy) * np.sign(qx)
    # Soften inner star radius for juicier plump look
    return d - 0.09


def sdf_diamond(x, y, r=0.78):
    # Plump rounded diamond / cushion emerald
    d = (np.abs(x) * 1.05 + np.abs(y) * 0.96) - r
    return d * 0.72 - 0.08


def sdf_berry_cluster(x, y):
    # Plump 6-lobe amethyst crystal flower/berry (distinct silhouette!)
    ang = np.arctan2(y, x)
    rad = np.sqrt(x * x + y * y)
    lobe = 0.67 + 0.13 * np.cos(6.0 * ang)
    return (rad - lobe) * 0.92


def sdf_orb_oval(x, y):
    # Plump glossy tangerine jewel oval
    rad = np.sqrt((x / 0.72) ** 2 + (y / 0.84) ** 2)
    return (rad - 1.0) * 0.76


def sdf_comet4(x, y):
    # Sleek 4-point starlight comet
    px = np.abs(x)
    py = np.abs(y)
    # Superellipse star
    d = (px ** 0.68 + py ** 0.68) ** (1.0 / 0.68) - 0.86
    return d * 0.72


def sdf_circle(x, y, r=0.82):
    return np.sqrt(x * x + y * y) - r


def shade_gem(d, x, y, base_rgb, deep_rgb, core_rgb, facet_mix=0.28, rainbow=False):
    # Anti-aliased alpha mask
    aa = 0.012
    alpha = np.clip(-d / aa, 0.0, 1.0)
    inside = d < 0.0

    # Plump 3D dome height + subtle faceted bevel
    depth = np.clip(-d, 0.0, 1.0)
    max_d = max(0.35, float(depth.max()))
    nd = np.clip(depth / max_d, 0.0, 1.0)

    # Smooth plump dome + crisp inner crystal table facet
    dome = np.sqrt(np.clip(1.0 - (1.0 - nd) ** 2, 0.0, 1.0))
    bevel = np.minimum(1.0, nd * 2.4) * 0.72 + np.minimum(1.0, nd * 5.0) * 0.28
    h = dome * (1.0 - facet_mix) + bevel * facet_mix

    # Normals via finite differences of heightfield
    gy, gx = np.gradient(h)
    scale_n = 115.0
    nx = -gx * scale_n
    ny = -gy * scale_n
    nz = np.ones_like(h)
    nlen = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    nx /= nlen
    ny /= nlen
    nz /= nlen

    # Studio 3-point lighting: bright key top-left, cool fill top-right, warm caustic bounce bottom
    def norm3(v):
        v = np.array(v, dtype=np.float32)
        return v / np.linalg.norm(v)

    L1 = norm3([-0.48, -0.58, 0.66])
    L2 = norm3([0.55, -0.35, 0.75])
    L3 = norm3([0.15, 0.80, 0.58])
    V = norm3([0.0, 0.0, 1.0])
    H1 = norm3(L1 + V)
    H2 = norm3(L2 + V)

    diff1 = np.clip(nx * L1[0] + ny * L1[1] + nz * L1[2], 0.0, 1.0)
    diff2 = np.clip(nx * L2[0] + ny * L2[1] + nz * L2[2], 0.0, 1.0)
    bounce = np.clip(nx * L3[0] + ny * L3[1] + nz * L3[2], 0.0, 1.0)

    spec1 = np.clip(nx * H1[0] + ny * H1[1] + nz * H1[2], 0.0, 1.0) ** 48.0
    spec_broad = np.clip(nx * H1[0] + ny * H1[1] + nz * H1[2], 0.0, 1.0) ** 10.0
    spec2 = np.clip(nx * H2[0] + ny * H2[1] + nz * H2[2], 0.0, 1.0) ** 28.0

    # Fresnel rim glow
    fresnel = np.clip(1.0 - nz, 0.0, 1.0) ** 2.4

    # Base color (or iridescent rainbow for Prism)
    if rainbow:
        ang = np.arctan2(y, x)
        rad = np.sqrt(x * x + y * y)
        hue = (ang / (2.0 * math.pi) + rad * 0.65) % 1.0
        # Vibrant HSV->RGB approximation
        r_c = np.clip(np.abs(hue * 6.0 - 3.0) - 1.0, 0.0, 1.0)
        g_c = np.clip(2.0 - np.abs(hue * 6.0 - 2.0), 0.0, 1.0)
        b_c = np.clip(2.0 - np.abs(hue * 6.0 - 4.0), 0.0, 1.0)
        base = np.stack([r_c, g_c, b_c], axis=-1) * 0.92 + 0.08
        deep = base * 0.42
        core = np.clip(base * 1.25 + 0.25, 0.0, 1.0)
    else:
        base = np.array(base_rgb, dtype=np.float32)[None, None, :]
        deep = np.array(deep_rgb, dtype=np.float32)[None, None, :]
        core = np.array(core_rgb, dtype=np.float32)[None, None, :]

    # Subsurface scattering / internal caustic glow near bottom-center
    caustic = np.clip((nd ** 1.25) * (0.45 + 0.65 * bounce), 0.0, 1.0)
    lit = deep * (0.34 + 0.35 * (1.0 - diff1))[..., None] + base * (0.58 * diff1 + 0.30 * diff2 + 0.22)[..., None]
    lit = lit * (1.0 - 0.42 * caustic[..., None]) + core * (0.62 * caustic[..., None])

    # Crisp candy-glass glossy top-left oval reflection
    gx_h = (x + 0.26) / 0.34
    gy_h = (y + 0.30) / 0.22
    gloss_blob = np.exp(-2.4 * (gx_h * gx_h + gy_h * gy_h)) * np.clip(nd * 3.2, 0.0, 1.0)
    gx_h2 = (x + 0.42) / 0.14
    gy_h2 = (y + 0.08) / 0.10
    gloss_dot = np.exp(-3.0 * (gx_h2 * gx_h2 + gy_h2 * gy_h2)) * np.clip(nd * 3.5, 0.0, 1.0)

    # Combine highlights + bright Fresnel rim
    white = np.ones((1, 1, 3), dtype=np.float32)
    col = (
        lit
        + white * (spec1[..., None] * 0.95 + spec_broad[..., None] * 0.24 + spec2[..., None] * 0.32)
        + white * (gloss_blob[..., None] * 0.58 + gloss_dot[..., None] * 0.42)
        + (core * 0.55 + white * 0.45) * (fresnel[..., None] * 0.52)
    )

    # Subtle crisp outer dark rim for 3D pop against bright board
    edge_dark = np.exp(-((nd / 0.11) ** 2)) * 0.24
    col = col * (1.0 - edge_dark[..., None])

    col = np.clip(col, 0.0, 1.0)
    rgba = np.zeros((SS, SS, 4), dtype=np.uint8)
    rgba[..., :3] = (col * 255.0).astype(np.uint8)
    rgba[..., 3] = (alpha * 255.0).astype(np.uint8)

    raw = Image.fromarray(rgba, mode="RGBA")
    bbox = raw.getbbox()
    if bbox:
        crop = raw.crop(bbox)
        target = FINAL - 28
        cw, ch = crop.size
        sc = min(target / max(1, cw), target / max(1, ch))
        nw, nh = max(1, int(round(cw * sc))), max(1, int(round(ch * sc)))
        crop = crop.resize((nw, nh), Image.Resampling.LANCZOS)
        out = Image.new("RGBA", (FINAL, FINAL), (0, 0, 0, 0))
        out.alpha_composite(crop, ((FINAL - nw) // 2, (FINAL - nh) // 2))
        return out
    return raw.resize((FINAL, FINAL), Image.Resampling.LANCZOS)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    x, y = _grid()

    specs = [
        # (filename, sdf, base_rgb, deep_rgb, core_rgb, facet_mix, rainbow)
        ("gem_0.png", sdf_heart(x, y),        (1.00, 0.12, 0.42), (0.58, 0.02, 0.22), (1.00, 0.68, 0.84), 0.22, False),
        ("gem_1.png", sdf_hexagon(x, y),      (0.08, 0.52, 1.00), (0.02, 0.20, 0.64), (0.52, 0.92, 1.00), 0.38, False),
        ("gem_2.png", sdf_star5(x, y),        (1.00, 0.76, 0.04), (0.68, 0.36, 0.00), (1.00, 0.97, 0.60), 0.30, False),
        ("gem_3.png", sdf_diamond(x, y),      (0.04, 0.86, 0.36), (0.00, 0.42, 0.18), (0.64, 1.00, 0.72), 0.42, False),
        ("gem_4.png", sdf_berry_cluster(x,y), (0.72, 0.16, 1.00), (0.36, 0.04, 0.62), (0.94, 0.66, 1.00), 0.20, False),
        ("gem_5.png", sdf_orb_oval(x, y),     (1.00, 0.44, 0.04), (0.66, 0.18, 0.00), (1.00, 0.86, 0.42), 0.22, False),
        ("sp_comet.png", sdf_comet4(x, y),    (0.86, 0.96, 1.00), (0.28, 0.68, 0.96), (1.00, 1.00, 1.00), 0.35, False),
        ("sp_prism.png", sdf_circle(x, y),    (1.00, 1.00, 1.00), (0.40, 0.40, 0.60), (1.00, 1.00, 1.00), 0.20, True),
    ]

    sheet = Image.new("RGBA", (FINAL * 4, FINAL * 2), (24, 48, 82, 255))
    for idx, (fname, d, base_rgb, deep_rgb, core_rgb, fmix, rbw) in enumerate(specs):
        im = shade_gem(d, x, y, base_rgb, deep_rgb, core_rgb, fmix, rbw)
        out_p = os.path.join(OUT_DIR, fname)
        im.save(out_p, optimize=True)
        col_i = idx % 4
        row_i = idx // 4
        sheet.alpha_composite(im, (col_i * FINAL, row_i * FINAL))
        print(f"Rendered {out_p} ({os.path.getsize(out_p)} bytes)")

    os.makedirs(os.path.expanduser("~/.tmp"), exist_ok=True)
    sheet_p = os.path.expanduser("~/.tmp/gems_3d_preview.png")
    sheet.save(sheet_p)
    print("Preview sheet:", sheet_p)


if __name__ == "__main__":
    main()
