"""Watermark-free Windows .ico & Microsoft Store visual asset generator for Tower to Galaxy.

Heals the bottom-right 4-pointed sparkle watermark in assets/icons_raw/app_icon_source.png
using smooth feathered multi-neighbor cloud patch cloning (matching the healed Android
launcher_legacy.png aesthetic at full 1024x1024 master resolution), then writes:
  - assets/icons/tower_to_galaxy.ico  (16, 24, 32, 48, 64, 128, 256 px PNG-in-ICO)
  - packaging/windows/icons/*         (MS Store required tiles + 200% scale variants)
"""

from __future__ import annotations

import io
import math
import os
import struct
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter

PROJECT_ROOT = Path(__file__).resolve().parents[2]
SRC_ICON = PROJECT_ROOT / "assets" / "icons_raw" / "app_icon_source.png"
SRC_SPLASH = PROJECT_ROOT / "assets" / "icons" / "boot_splash_emblem.png"
OUT_ICO = PROJECT_ROOT / "assets" / "icons" / "tower_to_galaxy.ico"
OUT_STORE_DIR = PROJECT_ROOT / "packaging" / "windows" / "icons"


def heal_bottom_right_watermark(img: Image.Image) -> Image.Image:
    """Cleanly heal the 4-pointed diamond watermark in the bottom-right cloud corner via smooth perimeter interpolation."""
    rgba = img.convert("RGBA").copy()
    w, h = rgba.size
    px = rgba.load()

    # Exact center & tight radius of the faint 4-pointed diamond sparkle in the lower-right peach cloud
    cx, cy = w * 0.883, h * 0.884
    rx, ry = w * 0.046, h * 0.046
    ring_rx, ring_ry = rx * 1.18, ry * 1.18

    # Sample clean cloud colors around 36 angles along the outer perimeter ring
    ring_samples: list[tuple[float, float, float, float]] = []
    n_ang = 36
    for k in range(n_ang):
        ang = (2.0 * math.pi * k) / n_ang
        sx = int(round(min(w - 1, max(0, cx + math.cos(ang) * ring_rx))))
        sy = int(round(min(h - 1, max(0, cy + math.sin(ang) * ring_ry))))
        r, g, b, _ = px[sx, sy]
        ring_samples.append((ang, float(r), float(g), float(b)))

    x0 = max(0, int(math.floor(cx - rx - 4)))
    x1 = min(w - 1, int(math.ceil(cx + rx + 4)))
    y0 = max(0, int(math.floor(cy - ry - 4)))
    y1 = min(h - 1, int(math.ceil(cy + ry + 4)))

    # Smooth inverse-distance weighted interpolation from the clean perimeter ring + feathered outer edge
    for y in range(y0, y1 + 1):
        dy = (y - cy) / ry
        for x in range(x0, x1 + 1):
            dx = (x - cx) / rx
            dist = math.hypot(dx, dy)
            if dist >= 1.0:
                continue
            w_sum = 0.0
            r_acc = 0.0
            g_acc = 0.0
            b_acc = 0.0
            for ang, sr, sg, sb in ring_samples:
                rx_p = math.cos(ang) * 1.18
                ry_p = math.sin(ang) * 1.18
                d2 = (dx - rx_p) ** 2 + (dy - ry_p) ** 2 + 0.06
                wt = 1.0 / (d2 * d2)
                w_sum += wt
                r_acc += sr * wt
                g_acc += sg * wt
                b_acc += sb * wt
            nr = r_acc / w_sum
            ng = g_acc / w_sum
            nb = b_acc / w_sum

            # Smoothstep blend alpha (1.0 inside r<=0.62, smoothly fading to 0.0 at r=1.0)
            if dist <= 0.62:
                alpha = 1.0
            else:
                t = (dist - 0.62) / 0.38
                alpha = 1.0 - (t * t * (3.0 - 2.0 * t))

            or_, og, ob, oa = px[x, y]
            px[x, y] = (
                int(round(or_ * (1.0 - alpha) + nr * alpha)),
                int(round(og * (1.0 - alpha) + ng * alpha)),
                int(round(ob * (1.0 - alpha) + nb * alpha)),
                oa,
            )

    return rgba


def make_squircle_icon(master_1024: Image.Image) -> Image.Image:
    """Create a crisp Windows 11 rounded-square squircle master (1024x1024 transparent)."""
    side = 956
    fg = master_1024.resize((side, side), Image.Resampling.LANCZOS)

    # 4x supersampled rounded-square alpha mask for razor-clean edges
    ss = 2
    ms = side * ss
    mask_hi = Image.new("L", (ms, ms), 0)
    ImageDraw.Draw(mask_hi).rounded_rectangle(
        [0, 0, ms - 1, ms - 1],
        radius=int(ms * 0.215),
        fill=255,
    )
    mask = mask_hi.resize((side, side), Image.Resampling.LANCZOS)
    fg.putalpha(mask)

    canvas = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    off = (1024 - side) // 2
    canvas.alpha_composite(fg, (off, off))
    return canvas


def write_multi_res_ico(master_sq: Image.Image, out_path: Path, sizes: list[int]) -> None:
    """Write a standard Windows RGBA multi-resolution PNG-in-ICO file."""
    blobs: list[tuple[int, bytes]] = []
    for s in sizes:
        resized = master_sq.resize((s, s), Image.Resampling.LANCZOS)
        buf = io.BytesIO()
        resized.save(buf, format="PNG", optimize=True)
        blobs.append((s, buf.getvalue()))

    offset = 6 + 16 * len(blobs)
    header = struct.pack("<HHH", 0, 1, len(blobs))
    entries = bytearray()
    payload = bytearray()
    for s, data in blobs:
        dim = 0 if s >= 256 else s
        entries += struct.pack("<BBBBHHII", dim, dim, 0, 0, 1, 32, len(data), offset)
        payload += data
        offset += len(data)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    with open(out_path, "wb") as f:
        f.write(header + entries + payload)


def make_wide_tile(master_sq: Image.Image, width: int, height: int) -> Image.Image:
    """Build a rich sunset-to-galaxy MS Store Wide310x150 tile with centered icon."""
    bg = Image.new("RGBA", (width, height), (14, 17, 46, 255))
    px = bg.load()
    # Smooth twilight-to-dusk vertical gradient matching Tower to Galaxy art direction
    top_col = (14, 18, 52)
    mid_col = (52, 37, 106)
    bot_col = (138, 68, 104)
    for y in range(height):
        t = y / max(1, height - 1)
        if t < 0.55:
            k = t / 0.55
            r = int(top_col[0] + (mid_col[0] - top_col[0]) * k)
            g = int(top_col[1] + (mid_col[1] - top_col[1]) * k)
            b = int(top_col[2] + (mid_col[2] - top_col[2]) * k)
        else:
            k = (t - 0.55) / 0.45
            r = int(mid_col[0] + (bot_col[0] - mid_col[0]) * k)
            g = int(mid_col[1] + (bot_col[1] - mid_col[1]) * k)
            b = int(mid_col[2] + (bot_col[2] - mid_col[2]) * k)
        for x in range(width):
            px[x, y] = (r, g, b, 255)

    # Subtle golden radial glow behind the centered emblem
    glow = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    g_px = glow.load()
    cx, cy = width * 0.5, height * 0.5
    rad = height * 0.72
    for y in range(height):
        for x in range(width):
            d = math.hypot(x - cx, y - cy) / rad
            if d < 1.0:
                a = int(round(92.0 * ((1.0 - d) ** 2.2)))
                g_px[x, y] = (245, 193, 78, a)
    bg.alpha_composite(glow)

    icon_sz = int(round(height * 0.78))
    emblem = master_sq.resize((icon_sz, icon_sz), Image.Resampling.LANCZOS)
    bg.alpha_composite(emblem, ((width - icon_sz) // 2, (height - icon_sz) // 2))
    return bg


def make_splash_tile(splash_emblem: Image.Image, width: int, height: int) -> Image.Image:
    """Build OLED-black MS Store SplashScreen matching project.godot boot splash."""
    bg = Image.new("RGBA", (width, height), (0, 0, 0, 255))
    glow = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    g_px = glow.load()
    cx, cy = width * 0.5, height * 0.5
    rad = height * 0.52
    for y in range(height):
        for x in range(width):
            d = math.hypot(x - cx, y - cy) / rad
            if d < 1.0:
                a = int(round(110.0 * ((1.0 - d) ** 2.4)))
                g_px[x, y] = (245, 193, 78, a)
    bg.alpha_composite(glow)

    icon_sz = int(round(height * 0.64))
    emb = splash_emblem.convert("RGBA").resize((icon_sz, icon_sz), Image.Resampling.LANCZOS)
    bg.alpha_composite(emb, ((width - icon_sz) // 2, (height - icon_sz) // 2))
    return bg


def main() -> None:
    if not SRC_ICON.exists():
        raise FileNotFoundError(f"Master icon not found: {SRC_ICON}")
    OUT_STORE_DIR.mkdir(parents=True, exist_ok=True)

    raw = Image.open(SRC_ICON).convert("RGBA")
    healed = heal_bottom_right_watermark(raw)
    healed_1024 = healed.resize((1024, 1024), Image.Resampling.LANCZOS)
    squircle_1024 = make_squircle_icon(healed_1024)

    # Save healed master verification preview inside packaging/windows/icons
    healed_1024.resize((512, 512), Image.Resampling.LANCZOS).save(
        OUT_STORE_DIR / "master_healed_preview_512.png", "PNG", optimize=True
    )

    # 1. Multi-resolution Windows .ico for Godot executable & Inno Setup installer
    write_multi_res_ico(squircle_1024, OUT_ICO, [16, 24, 32, 48, 64, 128, 256])

    # 2. Microsoft Store MSIX Visual Assets (base 100% + 200% scale + unplated taskbar icons)
    square_targets = {
        "StoreLogo.png": 50,
        "StoreLogo.scale-200.png": 100,
        "Square44x44Logo.png": 44,
        "Square44x44Logo.scale-200.png": 88,
        "Square44x44Logo.targetsize-48_altform-unplated.png": 48,
        "Square44x44Logo.targetsize-256_altform-unplated.png": 256,
        "Square150x150Logo.png": 150,
        "Square150x150Logo.scale-200.png": 300,
        "Square310x310Logo.png": 310,
    }
    for fname, sz in square_targets.items():
        # Taskbar/Store logos look best as crisp rounded squircles; square tiles full-bleed healed art
        src_img = squircle_1024 if ("44x44" in fname or "StoreLogo" in fname) else healed_1024
        src_img.resize((sz, sz), Image.Resampling.LANCZOS).save(
            OUT_STORE_DIR / fname, "PNG", optimize=True
        )

    make_wide_tile(squircle_1024, 310, 150).save(
        OUT_STORE_DIR / "Wide310x150Logo.png", "PNG", optimize=True
    )
    make_wide_tile(squircle_1024, 620, 300).save(
        OUT_STORE_DIR / "Wide310x150Logo.scale-200.png", "PNG", optimize=True
    )

    splash_src = Image.open(SRC_SPLASH) if SRC_SPLASH.exists() else squircle_1024
    make_splash_tile(splash_src, 620, 300).save(
        OUT_STORE_DIR / "SplashScreen.png", "PNG", optimize=True
    )
    make_splash_tile(splash_src, 1240, 600).save(
        OUT_STORE_DIR / "SplashScreen.scale-200.png", "PNG", optimize=True
    )

    print(f"OK: Wrote {OUT_ICO} ({OUT_ICO.stat().st_size:,} bytes)")
    print(f"OK: Generated {len(list(OUT_STORE_DIR.glob('*.png')))} PNG assets in {OUT_STORE_DIR}")


if __name__ == "__main__":
    main()
