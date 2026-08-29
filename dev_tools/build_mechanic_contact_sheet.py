#!/usr/bin/env python3
"""Assembles the mechanic-rollout contact sheet from EXISTING safe Godot
viewport captures only (dev_tools/captures/...) — no OS screenshots, no
new renders, no gameplay/visual changes. Pure image compositing."""

from PIL import Image, ImageDraw, ImageFont
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MECH_DIR = os.path.join(ROOT, "dev_tools/captures/mechanic_rollout")
HERO_DIR = os.path.join(ROOT, "dev_tools/captures/final_baseline")
OUT_PATH = os.path.join(MECH_DIR, "MECHANIC_ROLLOUT_CONTACT_SHEET.png")

# (file, mechanic label, real level id)
PANELS = [
    (os.path.join(HERO_DIR, "hero_3d.png"), "HERO / CORE BASELINE", "l4_first_cooperation"),
    (os.path.join(MECH_DIR, "v2_l9_laser.png"), "TIMED LASER", "v2_l9"),
    (os.path.join(MECH_DIR, "v3_l5_movinglaser.png"), "MOVING LASER", "v3_l5"),
    (os.path.join(MECH_DIR, "v3_l14_rotating.png"), "ROTATING HAZARD", "v3_l14"),
    (os.path.join(MECH_DIR, "v3_l15_closingwall.png"), "CYCLING WALL", "v3_l15"),
    (os.path.join(MECH_DIR, "v3_l17_movingobstacle.png"), "MOVING OBSTACLE", "v3_l17"),
    (os.path.join(MECH_DIR, "v2_l7_window.png"), "TIMED WINDOW", "v2_l7"),
    (os.path.join(MECH_DIR, "v3_l1_sensor.png"), "SENSOR GATE", "v3_l1"),
    (os.path.join(MECH_DIR, "v3_l4_oneway.png"), "ONE-WAY GATE", "v3_l4"),
]

COLS, ROWS = 3, 3
GUTTER = 10
MARGIN = 24
BG = (14, 14, 16)

# Load and validate.
images = []
for path, label, level_id in PANELS:
    if not os.path.exists(path):
        raise SystemExit(f"Missing source capture: {path}")
    images.append((Image.open(path).convert("RGB"), label, level_id))

panel_w, panel_h = images[0][0].size
for im, label, _ in images:
    if im.size != (panel_w, panel_h):
        raise SystemExit(f"Size mismatch for {label}: {im.size} != {(panel_w, panel_h)}")

sheet_w = MARGIN * 2 + COLS * panel_w + (COLS - 1) * GUTTER
sheet_h = MARGIN * 2 + ROWS * panel_h + (ROWS - 1) * GUTTER
sheet = Image.new("RGB", (sheet_w, sheet_h), BG)

try:
    font = ImageFont.truetype("/System/Library/Fonts/Helvetica.ttc", 26)
    font_small = ImageFont.truetype("/System/Library/Fonts/Helvetica.ttc", 20)
except OSError:
    font = ImageFont.load_default()
    font_small = font

for i, (im, label, level_id) in enumerate(images):
    r, c = divmod(i, COLS)
    x = MARGIN + c * (panel_w + GUTTER)
    y = MARGIN + r * (panel_h + GUTTER)
    sheet.paste(im, (x, y))

    # Discreet label chip, bottom-left of each panel — small dark bar,
    # not an overlay that competes with the render itself.
    draw = ImageDraw.Draw(sheet, "RGBA")
    chip_h = 64
    chip_y0 = y + panel_h - chip_h
    draw.rectangle([x, chip_y0, x + panel_w, y + panel_h], fill=(10, 10, 12, 165))
    draw.text((x + 18, chip_y0 + 8), label, font=font, fill=(240, 238, 232, 255))
    draw.text((x + 18, chip_y0 + 36), f"level: {level_id}", font=font_small, fill=(190, 186, 176, 255))

sheet.save(OUT_PATH)
print(f"Saved {OUT_PATH} ({sheet_w}x{sheet_h})")
