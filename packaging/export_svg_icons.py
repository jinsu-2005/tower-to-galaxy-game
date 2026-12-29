"""Master SVG Icon Kit Exporter for Tower to Galaxy (Android + Windows + MS Store + OLED Splash).

Rasterizes hand-authored SVGs from packaging/icons_src/ using Godot 4.8's built-in SVG engine
(ThorVG via Image.load_svg_from_buffer at 2x supersampling -> 1024x1024 RGBA) with zero external
Cairo/GTK DLLs and zero npm/npx, then uses Pillow LANCZOS to generate all platform targets
with exact framing (zero double-padding) and a comprehensive visual QA matrix:
  - assets/icons/launcher_foreground.png      (432x432 RGBA, ~60% emblem inside 66dp safe circle)
  - assets/icons/launcher_background.png      (432x432 RGB, full-bleed cosmic sky)
  - assets/icons/launcher_monochrome.png      (432x432 RGBA, pure #FFFFFF ~58% silhouette)
  - assets/icons/launcher_legacy.png          (192x192 RGBA, tile_full ~84% fill)
  - assets/icons/boot_splash_emblem.png       (384x384 RGBA, unified emblem for #000000 OLED splash)
  - assets/icons/tower_to_galaxy.ico          (16, 24 from emblem_small; 32..256 from tile_full)
  - packaging/windows/icons/*.png             (all 14 MS Store tiles incl. @200% & unplated)
  - sculta_src/previews/v10_icon_matrix.png   (visual QA contact sheet on light + dark surfaces)
"""

from __future__ import annotations

import io
import math
import os
import struct
import subprocess
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

PROJECT_ROOT = Path(__file__).resolve().parents[1]
SVG_DIR = PROJECT_ROOT / "packaging" / "icons_src"
ASSETS_ICONS_DIR = PROJECT_ROOT / "assets" / "icons"
STORE_ICONS_DIR = PROJECT_ROOT / "packaging" / "windows" / "icons"
PREVIEW_OUT = PROJECT_ROOT / "sculta_src" / "previews" / "v10_icon_matrix.png"

CACHE_TMP = Path(r"D:\Game Development\.cache\tmp")
RASTER_DIR = CACHE_TMP / "svg_raster_v10"
GODOT_EXE = Path(os.environ.get("GODOT_EXE", r"D:\Program Files\Godot\Godot_v4.8-stable_win64_console.exe"))

MASTER_SVGS = [
    "emblem_only",
    "sky_bg",
    "emblem_mono",
    "tile_full",
    "emblem_small",
]


def rasterize_svgs_with_godot(scale: float = 2.0) -> dict[str, Image.Image]:
    """Use Godot 4.8 headless Image.load_svg_from_buffer() to rasterize all master SVGs cleanly on D:."""
    RASTER_DIR.mkdir(parents=True, exist_ok=True)
    gd_script = CACHE_TMP / "rasterize_v10_svgs.gd"

    svg_dir_str = str(SVG_DIR).replace("\\", "/")
    out_dir_str = str(RASTER_DIR).replace("\\", "/")
    names_lit = ", ".join(f'"{n}"' for n in MASTER_SVGS)

    gd_code = f"""extends SceneTree

func _init() -> void:
\tvar names: Array[String] = [{names_lit}]
\tvar svg_dir: String = "{svg_dir_str}"
\tvar out_dir: String = "{out_dir_str}"
\tvar scale_factor: float = {scale:.2f}
\tvar all_ok: bool = true
\tfor n: String in names:
\t\tvar src: String = svg_dir.path_join(n + ".svg")
\t\tvar dst: String = out_dir.path_join(n + ".png")
\t\tvar bytes: PackedByteArray = FileAccess.get_file_as_bytes(src)
\t\tif bytes.is_empty():
\t\t\tpush_error("SVG_RASTER: Empty or missing file: " + src)
\t\t\tall_ok = false
\t\t\tcontinue
\t\tvar img: Image = Image.new()
\t\tvar err: Error = img.load_svg_from_buffer(bytes, scale_factor)
\t\tif err != OK:
\t\t\tpush_error("SVG_RASTER: load_svg_from_buffer failed (" + str(err) + ") for " + src)
\t\t\tall_ok = false
\t\t\tcontinue
\t\tvar save_err: Error = img.save_png(dst)
\t\tif save_err != OK:
\t\t\tpush_error("SVG_RASTER: save_png failed (" + str(save_err) + ") for " + dst)
\t\t\tall_ok = false
\t\t\tcontinue
\t\tprint("SVG_RASTER_OK | " + n + " | " + str(img.get_width()) + "x" + str(img.get_height()))
\tquit(0 if all_ok else 1)
"""
    gd_script.write_text(gd_code, encoding="utf-8")

    env = os.environ.copy()
    env["TEMP"] = str(CACHE_TMP)
    env["TMP"] = str(CACHE_TMP)
    env["GODOT_SKILLS_CACHE"] = r"D:\Game Development\.cache\godot-skills"
    env["GODOT_EXE"] = str(GODOT_EXE)

    proc = subprocess.run(
        [str(GODOT_EXE), "--headless", "--script", str(gd_script)],
        capture_output=True,
        text=True,
        env=env,
        check=False,
    )
    combined = (proc.stdout or "") + "\n" + (proc.stderr or "")
    print(combined.strip())
    bad_lines = [ln for ln in combined.splitlines() if "ERROR:" in ln or "SCRIPT ERROR" in ln]
    if proc.returncode != 0 or bad_lines:
        raise RuntimeError(f"Godot SVG rasterization failed (exit={proc.returncode}, errors={len(bad_lines)})")

    images: dict[str, Image.Image] = {}
    for n in MASTER_SVGS:
        p = RASTER_DIR / f"{n}.png"
        if not p.exists():
            raise FileNotFoundError(f"Expected rasterized PNG missing: {p}")
        images[n] = Image.open(p).convert("RGBA")
    return images


def solid_alpha_bbox(img: Image.Image, alpha_threshold: int = 28) -> tuple[int, int, int, int]:
    """Measure tight bounding box of the visible solid silhouette (ignoring faint outer aura haze)."""
    alpha = img.getchannel("A")
    mask = alpha.point(lambda a: 255 if a >= alpha_threshold else 0)
    bbox = mask.getbbox()
    if bbox is None:
        return (0, 0, img.width, img.height)
    return bbox


def place_centered_by_solid_fill(
    src: Image.Image,
    canvas_size: int,
    target_fill_ratio: float,
    alpha_threshold: int = 28,
    bg_color: tuple[int, int, int, int] = (0, 0, 0, 0),
    y_bias_ratio: float = 0.0,
) -> Image.Image:
    """Scale src so its solid silhouette occupies target_fill_ratio of canvas_size, keeping soft aura intact."""
    bx0, by0, bx1, by1 = solid_alpha_bbox(src, alpha_threshold=alpha_threshold)
    solid_w = max(1, bx1 - bx0)
    solid_h = max(1, by1 - by0)
    solid_max = max(solid_w, solid_h)

    scale = (canvas_size * target_fill_ratio) / float(solid_max)
    new_w = max(1, int(round(src.width * scale)))
    new_h = max(1, int(round(src.height * scale)))
    resized = src.resize((new_w, new_h), Image.Resampling.LANCZOS)

    # Center the solid silhouette's midpoint dead-center on canvas_size
    solid_cx = ((bx0 + bx1) * 0.5) * scale
    solid_cy = ((by0 + by1) * 0.5) * scale
    paste_x = int(round(canvas_size * 0.5 - solid_cx))
    paste_y = int(round(canvas_size * (0.5 + y_bias_ratio) - solid_cy))

    canvas = Image.new("RGBA", (canvas_size, canvas_size), bg_color)
    canvas.alpha_composite(resized, (paste_x, paste_y))
    return canvas


def write_multi_res_ico(frames_by_size: dict[int, Image.Image], out_path: Path) -> None:
    """Write a standard Windows 32-bit RGBA PNG-in-ICO containing exact pre-rendered sizes."""
    ordered = sorted(frames_by_size.keys())
    blobs: list[tuple[int, bytes]] = []
    for s in ordered:
        buf = io.BytesIO()
        frames_by_size[s].convert("RGBA").save(buf, format="PNG", optimize=True)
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


def read_ico_frames(ico_path: Path) -> dict[int, Image.Image]:
    """Read back every embedded PNG frame from a .ico file to verify exact final taskbar pixels."""
    raw = ico_path.read_bytes()
    _, _, count = struct.unpack_from("<HHH", raw, 0)
    frames: dict[int, Image.Image] = {}
    for i in range(count):
        w, h, _, _, _, _, size, off = struct.unpack_from("<BBBBHHII", raw, 6 + i * 16)
        dim = 256 if w == 0 else w
        frames[dim] = Image.open(io.BytesIO(raw[off : off + size])).convert("RGBA")
    return frames


def compose_store_square_tile(sky: Image.Image, emblem: Image.Image, size: int, fill: float = 0.78) -> Image.Image:
    """Full-bleed cosmic sky square tile with centered bold emblem (zero double-rounded corners)."""
    bg = sky.resize((size, size), Image.Resampling.LANCZOS).convert("RGBA")
    fg = place_centered_by_solid_fill(emblem, size, target_fill_ratio=fill, alpha_threshold=32)
    bg.alpha_composite(fg)
    return bg


def compose_store_wide_banner(sky: Image.Image, emblem: Image.Image, width: int, height: int) -> Image.Image:
    """Panoramic cosmic nebula Wide310x150 tile with centered bold emblem (zero clipped edge stars)."""
    crop_h = int(round(sky.width * (height / float(width))))
    top = max(0, int(round((sky.height - crop_h) * 0.68)))
    bg = sky.crop((0, top, sky.width, top + crop_h)).resize((width, height), Image.Resampling.LANCZOS).convert("RGBA")
    fg_sq = place_centered_by_solid_fill(emblem, height, target_fill_ratio=0.80, alpha_threshold=32)
    bg.alpha_composite(fg_sq, ((width - height) // 2, 0))
    return bg


def compose_store_splash(emblem: Image.Image, width: int, height: int) -> Image.Image:
    """OLED-black MS Store SplashScreen with subtle cyan-gold aura and centered unified emblem."""
    bg = Image.new("RGBA", (width, height), (0, 0, 0, 255))
    glow = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    g_px = glow.load()
    cx, cy = width * 0.5, height * 0.5
    rad = height * 0.55
    for y in range(height):
        for x in range(width):
            d = math.hypot(x - cx, y - cy) / rad
            if d < 1.0:
                a = int(round(88.0 * ((1.0 - d) ** 2.4)))
                g_px[x, y] = (92, 225, 230, a)
    bg.alpha_composite(glow)
    fg_sq = place_centered_by_solid_fill(emblem, height, target_fill_ratio=0.68, alpha_threshold=32)
    bg.alpha_composite(fg_sq, ((width - height) // 2, 0))
    return bg


def apply_mask_shape(img: Image.Image, shape: str) -> Image.Image:
    """Apply Android adaptive launcher mask (circle, squircle, rounded) to a 108dp canvas."""
    s = img.width
    ss = 2
    ms = s * ss
    mask_hi = Image.new("L", (ms, ms), 0)
    draw = ImageDraw.Draw(mask_hi)
    # Adaptive launcher displays the inner 72dp (2/3 of 108dp canvas)
    pad = int(round(ms * (18.0 / 108.0)))
    box = [pad, pad, ms - pad - 1, ms - pad - 1]
    inner = ms - 2 * pad
    if shape == "circle":
        draw.ellipse(box, fill=255)
    elif shape == "squircle":
        draw.rounded_rectangle(box, radius=int(round(inner * 0.34)), fill=255)
    else:
        draw.rounded_rectangle(box, radius=int(round(inner * 0.22)), fill=255)
    mask = mask_hi.resize((s, s), Image.Resampling.LANCZOS)
    cropped_box = (int(round(s * 18.0 / 108.0)), int(round(s * 18.0 / 108.0)),
                   int(round(s * 90.0 / 108.0)), int(round(s * 90.0 / 108.0)))
    out = img.copy()
    out.putalpha(mask)
    return out.crop(cropped_box)


def tint_monochrome(mono_rgba: Image.Image, bg_rgb: tuple[int, int, int], fg_rgb: tuple[int, int, int]) -> Image.Image:
    """Simulate Android 13+ Material You themed icon tinting."""
    s = mono_rgba.width
    canvas = Image.new("RGBA", (s, s), (*bg_rgb, 255))
    solid = Image.new("RGBA", (s, s), (*fg_rgb, 255))
    solid.putalpha(mono_rgba.getchannel("A"))
    canvas.alpha_composite(solid)
    return apply_mask_shape(canvas, "circle")


def render_v10_icon_matrix(
    android_fg: Image.Image,
    android_bg: Image.Image,
    android_mono: Image.Image,
    android_legacy: Image.Image,
    ico_frames: dict[int, Image.Image],
    store_44_48: Image.Image,
    store_44_256: Image.Image,
    store_150: Image.Image,
    store_wide: Image.Image,
    boot_splash: Image.Image,
) -> None:
    """Render comprehensive sculta_src/previews/v10_icon_matrix.png for strict visual QA."""
    W, H = 1600, 1080
    sheet = Image.new("RGBA", (W, H), (14, 17, 30, 255))
    draw = ImageDraw.Draw(sheet)

    try:
        font_hdr = ImageFont.truetype("arialbd.ttf", 22)
        font_lbl = ImageFont.truetype("arial.ttf", 15)
        font_sm = ImageFont.truetype("arialbd.ttf", 13)
    except OSError:
        font_hdr = ImageFont.load_default()
        font_lbl = ImageFont.load_default()
        font_sm = ImageFont.load_default()

    # Title banner
    draw.rectangle([0, 0, W, 56], fill=(9, 12, 26, 255))
    draw.line([0, 56, W, 56], fill=(247, 201, 72, 180), width=2)
    draw.text((28, 16), "TOWER TO GALAXY — MASTER SVG ICON QA MATRIX (v1.0)", fill=(247, 201, 72, 255), font=font_hdr)

    # ================= ROW 1: ANDROID ADAPTIVE & MATERIAL YOU =================
    draw.text((28, 72), "1. ANDROID ADAPTIVE (66dp SAFE ZONE) + MATERIAL YOU + LEGACY", fill=(92, 225, 230, 255), font=font_hdr)
    adaptive_comp = android_bg.convert("RGBA").copy()
    adaptive_comp.alpha_composite(android_fg)

    r1_y = 112
    sz_a = 176
    items_r1: list[tuple[str, Image.Image, bool]] = [
        ("Circle + 66dp Guide", apply_mask_shape(adaptive_comp, "circle").resize((sz_a, sz_a), Image.Resampling.LANCZOS), True),
        ("Squircle", apply_mask_shape(adaptive_comp, "squircle").resize((sz_a, sz_a), Image.Resampling.LANCZOS), False),
        ("Rounded Square", apply_mask_shape(adaptive_comp, "rounded").resize((sz_a, sz_a), Image.Resampling.LANCZOS), False),
        ("Material You (Light)", tint_monochrome(android_mono, (234, 221, 255), (67, 41, 122)).resize((sz_a, sz_a), Image.Resampling.LANCZOS), False),
        ("Material You (Dark)", tint_monochrome(android_mono, (34, 28, 56), (218, 198, 255)).resize((sz_a, sz_a), Image.Resampling.LANCZOS), False),
        ("Legacy 192px", android_legacy.resize((sz_a, sz_a), Image.Resampling.LANCZOS), False),
    ]
    cx = 40
    for title, im, draw_safe in items_r1:
        # Neutral mid backdrop card
        draw.rounded_rectangle([cx - 12, r1_y - 10, cx + sz_a + 12, r1_y + sz_a + 34], radius=16, fill=(24, 29, 50, 255), outline=(62, 72, 110, 255))
        sheet.alpha_composite(im, (cx, r1_y))
        if draw_safe:
            # 66dp safe circle inside 72dp visible viewport -> radius = (66/72) * (sz_a/2)
            r_safe = (66.0 / 72.0) * (sz_a * 0.5)
            mx, my = cx + sz_a * 0.5, r1_y + sz_a * 0.5
            # Draw dashed cyan safe-circle guide
            for deg in range(0, 360, 12):
                a0 = math.radians(deg)
                a1 = math.radians(deg + 6)
                draw.line(
                    [mx + math.cos(a0) * r_safe, my + math.sin(a0) * r_safe,
                     mx + math.cos(a1) * r_safe, my + math.sin(a1) * r_safe],
                    fill=(92, 225, 230, 220),
                    width=2,
                )
        draw.text((cx + 4, r1_y + sz_a + 10), title, fill=(235, 240, 255, 255), font=font_lbl)
        cx += sz_a + 76

    # ================= ROW 2: WINDOWS .ICO ON LIGHT & DARK WALLPAPERS + TASKBAR MOCKUP =================
    r2_hdr_y = 356
    draw.text((28, r2_hdr_y), "2. WINDOWS .ICO (256 / 48 / 32 / 24 / 16px) + REAL-SCALE DARK-PURPLE TASKBAR POP CHECK", fill=(92, 225, 230, 255), font=font_hdr)

    strip_y = r2_hdr_y + 38
    strip_h = 310
    # Left half: Windows 11 Light wallpaper strip
    draw.rounded_rectangle([28, strip_y, 784, strip_y + strip_h], radius=18, fill=(241, 245, 251, 255), outline=(198, 210, 228, 255), width=2)
    draw.text((46, strip_y + 12), "WINDOWS 11 LIGHT WALLPAPER / TASKBAR", fill=(32, 42, 68, 255), font=font_sm)
    # Right half: Windows 11 Dark-Purple wallpaper & real-scale taskbar mockup
    draw.rounded_rectangle([808, strip_y, 1572, strip_y + strip_h], radius=18, fill=(26, 16, 46, 255), outline=(88, 66, 134, 255), width=2)
    draw.text((826, strip_y + 12), "WINDOWS 11 DARK-PURPLE TASKBAR POP MOCKUP (24px & 32px vs BRIGHT APPS)", fill=(235, 238, 255, 255), font=font_sm)

    # Left strip: 256px + native 48/32/24/16 + 4x zooms on light
    hero_l = ico_frames[256].resize((196, 196), Image.Resampling.LANCZOS)
    sheet.alpha_composite(hero_l, (48, strip_y + 46))
    draw.text((104, strip_y + 252), "256px (.ico)", fill=(32, 42, 68, 255), font=font_lbl)
    sx = 274
    sy_top = strip_y + 58
    for s in [48, 32, 24, 16]:
        sheet.alpha_composite(ico_frames[s], (sx, sy_top + (48 - s) // 2))
        draw.text((sx, sy_top + 56), f"{s}px", fill=(32, 42, 68, 255), font=font_sm)
        sx += max(s, 48) + 34
    zy = strip_y + 150
    sheet.alpha_composite(ico_frames[24].resize((96, 96), Image.Resampling.NEAREST), (274, zy))
    draw.text((274, zy + 104), "24px (4x zoom)", fill=(32, 42, 68, 255), font=font_sm)
    sheet.alpha_composite(ico_frames[16].resize((64, 64), Image.Resampling.NEAREST), (414, zy + 16))
    draw.text((414, zy + 104), "16px (4x zoom)", fill=(32, 42, 68, 255), font=font_sm)

    # Right strip: 256px hero + real-scale 24px & 32px Windows 11 dark-purple taskbar strips alongside bright reference icons!
    hero_d = ico_frames[256].resize((196, 196), Image.Resampling.LANCZOS)
    sheet.alpha_composite(hero_d, (828, strip_y + 46))
    draw.text((884, strip_y + 252), "256px (.ico)", fill=(235, 238, 255, 255), font=font_lbl)

    def draw_taskbar_strip(bx: int, by: int, ico_sz: int, label_str: str) -> None:
        bar_w = 504
        bar_h = ico_sz + 24
        draw.rounded_rectangle([bx, by, bx + bar_w, by + bar_h], radius=10, fill=(34, 19, 60, 255), outline=(74, 52, 118, 255), width=1)
        iy = by + (bar_h - ico_sz) // 2
        # Reference bright green tile (WhatsApp-like)
        ref1_x = bx + 26
        draw.rounded_rectangle([ref1_x, iy, ref1_x + ico_sz, iy + ico_sz], radius=max(4, ico_sz // 5), fill=(37, 211, 102, 255))
        draw.ellipse([ref1_x + ico_sz // 4, iy + ico_sz // 4, ref1_x + ico_sz * 3 // 4, iy + ico_sz * 3 // 4], fill=(255, 255, 255, 255))
        # Reference bright sky-blue tile (TaskMgr-like)
        ref2_x = ref1_x + ico_sz + 28
        draw.rounded_rectangle([ref2_x, iy, ref2_x + ico_sz, iy + ico_sz], radius=max(4, ico_sz // 5), fill=(26, 145, 240, 255))
        draw.rectangle([ref2_x + 3, iy + ico_sz // 2, ref2_x + ico_sz - 3, iy + ico_sz - 3], fill=(120, 212, 255, 255))
        # OUR TOWER TO GALAXY ICON (actual .ico frame!) with active Windows 11 pill indicator underneath
        our_x = ref2_x + ico_sz + 28
        draw.rounded_rectangle([our_x - 8, iy - 6, our_x + ico_sz + 8, iy + ico_sz + 6], radius=7, fill=(64, 46, 102, 180))
        sheet.alpha_composite(ico_frames[ico_sz], (our_x, iy))
        draw.rounded_rectangle([our_x + ico_sz // 2 - 6, by + bar_h - 5, our_x + ico_sz // 2 + 6, by + bar_h - 2], radius=2, fill=(180, 210, 255, 255))
        # Reference bright coral-amber tile
        ref3_x = our_x + ico_sz + 28
        draw.rounded_rectangle([ref3_x, iy, ref3_x + ico_sz, iy + ico_sz], radius=max(4, ico_sz // 5), fill=(255, 118, 64, 255))
        draw.text((ref3_x + ico_sz + 22, by + (bar_h - 14) // 2), label_str, fill=(225, 232, 252, 255), font=font_sm)

    draw_taskbar_strip(1046, strip_y + 46, 24, "24px Taskbar (1:1)")
    draw_taskbar_strip(1046, strip_y + 106, 32, "32px Taskbar (1:1)")
    # 4x zoom of 24px & 32px on dark purple to verify crisp edges!
    sheet.alpha_composite(ico_frames[24].resize((96, 96), Image.Resampling.NEAREST), (1052, strip_y + 178))
    draw.text((1052, strip_y + 280), "24px (4x zoom)", fill=(225, 232, 252, 255), font=font_sm)
    sheet.alpha_composite(ico_frames[32].resize((96, 96), Image.Resampling.NEAREST), (1192, strip_y + 178))
    draw.text((1192, strip_y + 280), "32px (3x zoom)", fill=(225, 232, 252, 255), font=font_sm)
    sheet.alpha_composite(ico_frames[48].resize((96, 96), Image.Resampling.LANCZOS), (1332, strip_y + 178))
    draw.text((1332, strip_y + 280), "48px Desktop", fill=(225, 232, 252, 255), font=font_sm)

    # ================= ROW 3: MS STORE TILES & OLED BOOT SPLASH =================
    r3_hdr_y = 724
    draw.text((28, r3_hdr_y), "3. MS STORE UNPLATED START/TASKBAR TILES + WIDE BANNER + UNIFIED OLED BOOT SPLASH", fill=(92, 225, 230, 255), font=font_hdr)
    r3_y = r3_hdr_y + 40

    # Unplated Square44x44Logo (48px & 140px preview on dark/light Windows Start plates)
    draw.rounded_rectangle([28, r3_y, 356, r3_y + 240], radius=16, fill=(24, 29, 50, 255), outline=(62, 72, 110, 255))
    # Light mini plate + Dark mini plate
    draw.rounded_rectangle([48, r3_y + 24, 174, r3_y + 190], radius=12, fill=(242, 246, 252, 255))
    sheet.alpha_composite(store_44_48, (87, r3_y + 42))
    sheet.alpha_composite(store_44_256.resize((88, 88), Image.Resampling.LANCZOS), (67, r3_y + 98))
    draw.rounded_rectangle([194, r3_y + 24, 336, r3_y + 190], radius=12, fill=(14, 18, 30, 255))
    sheet.alpha_composite(store_44_48, (241, r3_y + 42))
    sheet.alpha_composite(store_44_256.resize((88, 88), Image.Resampling.LANCZOS), (221, r3_y + 98))
    draw.text((48, r3_y + 204), "Square44x44 Unplated (48 & 256)", fill=(235, 240, 255, 255), font=font_lbl)

    # Square150x150Logo
    draw.rounded_rectangle([380, r3_y, 610, r3_y + 240], radius=16, fill=(24, 29, 50, 255), outline=(62, 72, 110, 255))
    sheet.alpha_composite(store_150.resize((176, 176), Image.Resampling.LANCZOS), (407, r3_y + 18))
    draw.text((420, r3_y + 204), "Square150x150 Tile", fill=(235, 240, 255, 255), font=font_lbl)

    # Wide310x150Logo
    draw.rounded_rectangle([634, r3_y, 1084, r3_y + 240], radius=16, fill=(24, 29, 50, 255), outline=(62, 72, 110, 255))
    sheet.alpha_composite(store_wide.resize((396, 192), Image.Resampling.LANCZOS), (661, r3_y + 10))
    draw.text((776, r3_y + 208), "Wide310x150 Store Tile", fill=(235, 240, 255, 255), font=font_lbl)

    # Unified OLED Boot Splash (#000000)
    draw.rounded_rectangle([1108, r3_y, 1572, r3_y + 240], radius=16, fill=(0, 0, 0, 255), outline=(247, 201, 72, 180), width=2)
    splash_preview = boot_splash.resize((190, 190), Image.Resampling.LANCZOS)
    sheet.alpha_composite(splash_preview, (1245, r3_y + 10))
    draw.text((1205, r3_y + 208), "Unified OLED Boot Splash (#000000)", fill=(247, 201, 72, 255), font=font_lbl)

    PREVIEW_OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(PREVIEW_OUT, "PNG", optimize=True)
    print(f"OK: Wrote QA matrix -> {PREVIEW_OUT} ({W}x{H})")


def main() -> None:
    ASSETS_ICONS_DIR.mkdir(parents=True, exist_ok=True)
    STORE_ICONS_DIR.mkdir(parents=True, exist_ok=True)

    print("[1/3] Rasterizing 5 master SVGs via Godot 4.8 headless SVG engine (2x -> 1024x1024)...")
    rasters = rasterize_svgs_with_godot(scale=2.0)

    emblem_only = rasters["emblem_only"]
    sky_bg = rasters["sky_bg"]
    emblem_mono = rasters["emblem_mono"]
    tile_full = rasters["tile_full"]
    emblem_small = rasters["emblem_small"]

    print("[2/3] Generating Android, Windows .ico, MS Store (14 tiles), and Unified OLED Splash...")

    # 1. Android Adaptive Foreground (432x432 RGBA, ~59% solid emblem cleanly inside 66dp safe circle!)
    android_fg = place_centered_by_solid_fill(emblem_only, 432, target_fill_ratio=0.585, alpha_threshold=32)
    android_fg.save(ASSETS_ICONS_DIR / "launcher_foreground.png", "PNG", optimize=True)

    # 2. Android Adaptive Background (432x432 RGB full-bleed cosmic sky)
    android_bg = sky_bg.resize((432, 432), Image.Resampling.LANCZOS).convert("RGB")
    android_bg.save(ASSETS_ICONS_DIR / "launcher_background.png", "PNG", optimize=True)

    # 3. Android 13+ Monochrome (432x432 RGBA pure #FFFFFF ~57% silhouette cleanly inside 66dp safe circle!)
    mono_placed = place_centered_by_solid_fill(emblem_mono, 432, target_fill_ratio=0.57, alpha_threshold=16)
    pure_white = Image.new("RGBA", (432, 432), (255, 255, 255, 255))
    pure_white.putalpha(mono_placed.getchannel("A"))
    pure_white.save(ASSETS_ICONS_DIR / "launcher_monochrome.png", "PNG", optimize=True)

    # 4. Android Legacy (192x192 RGBA from tile_full, ~86% fill)
    android_legacy = tile_full.resize((192, 192), Image.Resampling.LANCZOS)
    android_legacy.save(ASSETS_ICONS_DIR / "launcher_legacy.png", "PNG", optimize=True)

    # 5. Unified OLED Boot Splash (384x384 RGBA transparent background — boot_splash/bg_color supplies #000000 without halo clipping)
    boot_splash = place_centered_by_solid_fill(emblem_only, 384, target_fill_ratio=0.84, alpha_threshold=32, bg_color=(0, 0, 0, 0))
    boot_splash.save(ASSETS_ICONS_DIR / "boot_splash_emblem.png", "PNG", optimize=True)

    # 6. Windows Multi-Res .ico (16, 24 from emblem_small; 32, 48, 64, 128, 256 from tile_full)
    ico_sizes = [16, 24, 32, 48, 64, 128, 256]
    ico_inputs: dict[int, Image.Image] = {}
    for s in ico_sizes:
        src_img = emblem_small if s <= 24 else tile_full
        ico_inputs[s] = src_img.resize((s, s), Image.Resampling.LANCZOS)
    ico_path = ASSETS_ICONS_DIR / "tower_to_galaxy.ico"
    write_multi_res_ico(ico_inputs, ico_path)
    decoded_ico = read_ico_frames(ico_path)

    # 7. MS Store Tiles (all 14 PNG tiles, zero stale preview files)
    for stale in STORE_ICONS_DIR.glob("master_healed_*.png"):
        stale.unlink(missing_ok=True)

    store_44_48 = tile_full.resize((48, 48), Image.Resampling.LANCZOS)
    store_44_256 = tile_full.resize((256, 256), Image.Resampling.LANCZOS)
    store_150 = compose_store_square_tile(sky_bg, emblem_only, 150, fill=0.78)
    store_wide = compose_store_wide_banner(sky_bg, emblem_only, 310, 150)

    store_outputs: dict[str, Image.Image] = {
        "StoreLogo.png": tile_full.resize((50, 50), Image.Resampling.LANCZOS),
        "StoreLogo.scale-200.png": tile_full.resize((100, 100), Image.Resampling.LANCZOS),
        "Square44x44Logo.png": tile_full.resize((44, 44), Image.Resampling.LANCZOS),
        "Square44x44Logo.scale-200.png": tile_full.resize((88, 88), Image.Resampling.LANCZOS),
        "Square44x44Logo.targetsize-48_altform-unplated.png": store_44_48,
        "Square44x44Logo.targetsize-256_altform-unplated.png": store_44_256,
        "Square150x150Logo.png": store_150,
        "Square150x150Logo.scale-200.png": compose_store_square_tile(sky_bg, emblem_only, 300, fill=0.78),
        "Square310x310Logo.png": compose_store_square_tile(sky_bg, emblem_only, 310, fill=0.78),
        "Square310x310Logo.scale-200.png": compose_store_square_tile(sky_bg, emblem_only, 620, fill=0.78),
        "Wide310x150Logo.png": store_wide,
        "Wide310x150Logo.scale-200.png": compose_store_wide_banner(sky_bg, emblem_only, 620, 300),
        "SplashScreen.png": compose_store_splash(emblem_only, 620, 300),
        "SplashScreen.scale-200.png": compose_store_splash(emblem_only, 1240, 600),
    }
    for fname, im in store_outputs.items():
        im.save(STORE_ICONS_DIR / fname, "PNG", optimize=True)

    print(f"OK: Wrote {ico_path} ({ico_path.stat().st_size:,} bytes, sizes={sorted(decoded_ico.keys())})")
    print(f"OK: Generated {len(store_outputs)} MS Store tiles in {STORE_ICONS_DIR}")

    print("[3/3] Rendering visual QA contact sheet...")
    render_v10_icon_matrix(
        android_fg=android_fg,
        android_bg=android_bg,
        android_mono=pure_white,
        android_legacy=android_legacy,
        ico_frames=decoded_ico,
        store_44_48=store_44_48,
        store_44_256=store_44_256,
        store_150=store_150,
        store_wide=store_wide,
        boot_splash=boot_splash,
    )


if __name__ == "__main__":
    main()
