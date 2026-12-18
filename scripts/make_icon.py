"""Render the GlobeLive app icon: a blue-sea green-land globe in a dark study with a
glowing amber city pin. App Store wants a 1024 × 1024 opaque PNG with no rounded corners.

    python3 scripts/make_icon.py
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
LAND = ROOT / "Resources" / "land.json"
OUT = ROOT / "Resources" / "AppIcon-1024.png"
ASSETS = ROOT / "Resources" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon-1024.png"
WEB = ROOT / "docs" / "icon.png"

S = 2  # supersample
SIZE = 1024 * S


def hex_rgb(value):
    value = value.lstrip("#")
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4))


def radial_gradient(size, cx, cy, start, end, stops):
    """RGBA radial gradient image; stops = [(pos, (r,g,b,a)), ...]."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    dist = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    t = np.clip((dist - start) / max(1e-6, end - start), 0, 1)
    out = np.zeros((size, size, 4), dtype=np.float32)
    for i in range(len(stops) - 1):
        p0, c0 = stops[i]
        p1, c1 = stops[i + 1]
        span = max(1e-6, p1 - p0)
        k = np.clip((t - p0) / span, 0, 1)
        mask = (t >= p0) & (t <= p1) if i < len(stops) - 2 else (t >= p0)
        for ch in range(4):
            out[..., ch] = np.where(mask, c0[ch] + (c1[ch] - c0[ch]) * k, out[..., ch])
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")


def project_ring(flat, pitch, yaw):
    cp, sp = math.cos(pitch), math.sin(pitch)
    cl, sl = math.cos(yaw), math.sin(yaw)
    fx, fy, fz = cp * cl, cp * sl, sp
    rx, ry = -sl, cl
    ux, uy, uz = -sp * cl, -sp * sl, cp
    n = len(flat) // 2
    pts = []
    for i in range(n):
        lng = math.radians(flat[i * 2])
        lat = math.radians(flat[i * 2 + 1])
        clat = math.cos(lat)
        x = clat * math.cos(lng)
        y = clat * math.sin(lng)
        z = math.sin(lat)
        sx = x * rx + y * ry
        sy = -(x * ux + y * uy + z * uz)
        sz = x * fx + y * fy + z * fz
        pts.append((sx, sy, sz))
    any_front = any(p[2] >= 0 for p in pts)
    if not any_front:
        return []
    clipped = []
    for i in range(n):
        a, b = pts[i], pts[(i + 1) % n]
        ain, bin_ = a[2] >= 0, b[2] >= 0
        if ain or bin_:
            if ain:
                clipped.append((a[0], a[1]))
            if ain != bin_:
                t = a[2] / (a[2] - b[2])
                clipped.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return clipped


def main():
    rings = json.loads(LAND.read_text(encoding="utf-8"))
    size = SIZE

    # 1. Deep ink study with a warm lamp glow in the upper left.
    base = np.zeros((size, size, 3), dtype=np.float32)
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    diag = np.clip((xx + yy) / (2 * size), 0, 1)[..., None]
    top = np.array(hex_rgb("#0E1A2B"), dtype=np.float32)
    bottom = np.array(hex_rgb("#05070D"), dtype=np.float32)
    base = top * (1 - diag) + bottom * diag
    lamp = np.exp(-(((xx - size * 0.50) ** 2 + (yy - size * 0.34) ** 2) / (2 * (size * 0.36) ** 2)))[..., None]
    base = base + lamp * np.array([40, 92, 150], dtype=np.float32) * 0.22
    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB").convert("RGBA")

    cx, cy = size * 0.5, size * 0.47
    R = size * 0.355

    # 2. Cool halo around the globe.
    halo = radial_gradient(size, cx, cy, R * 0.88, R * 1.42,
                           [(0.0, (65, 165, 245, 70)), (1.0, (65, 165, 245, 0))])
    img.alpha_composite(halo)

    # 3. Sea disc.
    sea = radial_gradient(size, cx - R * 0.34, cy - R * 0.40, R * 0.08, R * 1.02,
                          [(0.0, (*hex_rgb("#1A5288"), 255)),
                           (0.62, (*hex_rgb("#0E3258"), 255)),
                           (1.0, (*hex_rgb("#06182C"), 255))])
    disc_mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(disc_mask).ellipse((cx - R, cy - R, cx + R, cy + R), fill=255)
    img.paste(sea, (0, 0), Image.composite(disc_mask, Image.new("L", (size, size), 0), sea.split()[3]))

    # 4. Land, centred on East Asia so China, Japan and Australia read at a glance.
    pitch = math.radians(20)
    yaw = math.radians(102)
    land_layer = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(land_layer)
    for flat in rings:
        pts = project_ring(flat, pitch, yaw)
        if len(pts) < 3:
            continue
        screen = [(cx + x * R, cy + y * R) for x, y in pts]
        draw.polygon(screen, fill=255)
    land_layer = Image.composite(land_layer, Image.new("L", (size, size), 0), disc_mask)
    land_color = Image.new("RGBA", (size, size), (*hex_rgb("#3FA46C"), 255))
    img.paste(land_color, (0, 0), land_layer)

    # 5. Shade the lower right and add a soft highlight top left.
    shade = radial_gradient(size, cx - R * 0.36, cy - R * 0.42, R * 0.15, R * 1.20,
                            [(0.0, (255, 255, 255, 26)),
                             (0.5, (0, 0, 0, 0)),
                             (1.0, (0, 0, 0, 120))])
    clipped_shade = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    clipped_shade.paste(shade, (0, 0), disc_mask)
    img.alpha_composite(clipped_shade)

    # 6. Rim.
    rim = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rim)
    rw = max(2, int(4.5 * S))
    rd.ellipse((cx - R + rw, cy - R + rw, cx + R - rw, cy + R - rw), outline=(125, 210, 255, 150), width=rw)
    img.alpha_composite(rim)

    # 7. Amber city pin with a breathing ring (on Hong Kong).
    cp, sp = math.cos(pitch), math.sin(pitch)
    cl, sl = math.cos(yaw), math.sin(yaw)
    lat, lng = math.radians(22.32), math.radians(114.17)
    x = math.cos(lat) * math.cos(lng)
    y = math.cos(lat) * math.sin(lng)
    z = math.sin(lat)
    px = cx + (x * -sl + y * cl) * R
    py = cy - (x * (-sp * cl) + y * (-sp * sl) + z * cp) * R

    glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gr = R * 0.24
    gd.ellipse((px - gr, py - gr, px + gr, py + gr), fill=(242, 180, 95, 90))
    glow = glow.filter(ImageFilter.GaussianBlur(radius=R * 0.12))
    img.alpha_composite(glow)

    pin = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    pd = ImageDraw.Draw(pin)
    for k, (rad, alpha, width) in enumerate([(0.165, 60, 3.0), (0.105, 110, 3.5)]):
        rr = R * rad
        pd.ellipse((px - rr, py - rr, px + rr, py + rr),
                   outline=(255, 214, 142, alpha), width=max(1, int(width * S)))
    pr = R * 0.055
    pd.ellipse((px - pr, py - pr, px + pr, py + pr), fill=(255, 220, 160, 255))
    pin = pin.filter(ImageFilter.GaussianBlur(radius=0.6 * S))
    img.alpha_composite(pin)

    # Downsample and save (RGB, no alpha).
    final = img.convert("RGB").resize((1024, 1024), Image.LANCZOS)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    ASSETS.parent.mkdir(parents=True, exist_ok=True)
    WEB.parent.mkdir(parents=True, exist_ok=True)
    final.save(OUT, optimize=True)
    final.save(ASSETS, optimize=True)
    final.resize((512, 512), Image.LANCZOS).save(WEB)
    print("wrote", OUT, "and", ASSETS)


if __name__ == "__main__":
    main()
