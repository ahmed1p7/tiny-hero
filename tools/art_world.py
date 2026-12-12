"""Chaos Stone - 3 biome tile atlases (32px tiles, 16x8 = 512x256).

Atlas map (row: content):
  0-1 floor variants (8) | 2-3 walls | 4 doors | 5-6 decor props | 7 accents
Dark dungeon floors so the saturated characters pop (GDD art bible).
"""
import os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_core import *

TILE = 32
COLS, ROWS = 16, 8

BIOMES = {
    "forest": dict(
        floor=(58, 78, 52), floor_dark=(44, 60, 40), floor_detail=(74, 96, 62),
        wall=(96, 104, 92), wall_dark=(64, 70, 62), wall_top=(126, 134, 116),
        accent=GREEN, water=CYAN, decor=["mushroom", "grass", "rock", "stump", "vines", "flowers"]),
    "castle": dict(
        floor=(66, 66, 78), floor_dark=(50, 50, 62), floor_detail=(84, 84, 98),
        wall=(88, 80, 96), wall_dark=(56, 50, 68), wall_top=(118, 108, 132),
        accent=BLUE, water=BLUE_D, decor=["skull", "barrel", "crack", "candle", "banner", "bones"]),
    "tech": dict(
        floor=(52, 58, 66), floor_dark=(40, 45, 52), floor_detail=(66, 74, 84),
        wall=(70, 78, 90), wall_dark=(46, 52, 62), wall_top=(96, 106, 120),
        accent=CYAN, water=(60, 180, 200), decor=["pipe", "vent", "crate", "screen", "wire", "cog"]),
}


def floor_tile(d, variant, rng):
    c = Canvas(TILE, TILE)
    c.rect(0, 0, TILE, TILE, d["floor"])
    # subtle 8x8 checker + noise speckle
    for yy in range(0, TILE, 8):
        for xx in range(0, TILE, 8):
            if (xx // 8 + yy // 8) % 2 == 0:
                c.rect(xx, yy, 8, 8, mix(d["floor"], d["floor_detail"], 0.35))
    for _ in range(14):
        x, y = rng.randrange(TILE), rng.randrange(TILE)
        c.px(x, y, d["floor_dark"] if rng.random() < 0.6 else d["floor_detail"])
    if variant >= 4:  # detailed variants: cracks / grid lines
        if rng.random() < 0.8:
            x0, y0 = rng.randrange(4, TILE - 6), rng.randrange(4, TILE - 6)
            c.line(x0, y0, x0 + rng.randrange(3, 6), y0 + rng.randrange(2, 5), d["floor_dark"])
        c.frame(0, 0, TILE, TILE, mix(d["floor"], d["floor_dark"], 0.4))
    return c


def wall_tile(d, kind, rng):
    c = Canvas(TILE, TILE)
    if kind == 0:      # front face: brick rows
        c.rect(0, 0, TILE, TILE, d["wall"])
        for row in range(4):
            y = row * 8
            off = 0 if row % 2 == 0 else 8
            for bx in range(-1, 3):
                x = bx * 16 + off
                c.rect(x, y, 15, 7, mix(d["wall"], d["wall_dark"], 0.35))
                c.rect(x, y + 6, 15, 1, d["wall_dark"])
                c.rect(x, y, 15, 1, mix(d["wall"], d["wall_top"], 0.4))
    elif kind == 1:    # top face (walkable-looking cap)
        c.rect(0, 0, TILE, TILE, d["wall_top"])
        c.rect(0, TILE - 3, TILE, 3, d["wall_dark"])
        for _ in range(6):
            c.px(rng.randrange(TILE), rng.randrange(TILE - 3), mix(d["wall_top"], d["wall"], 0.4))
    elif kind == 2:    # pillar base
        c.rect(0, 0, TILE, TILE, d["wall"])
        c.rect(4, 2, TILE - 8, TILE - 4, d["wall_top"])
        c.rect(4, 2, TILE - 8, 2, shade(d["wall_top"], 1.15))
        c.rect(4, TILE - 6, TILE - 8, 4, d["wall_dark"])
    else:              # pillar top
        c.rect(0, 0, TILE, TILE, T)
        c.rect(2, 0, TILE - 4, TILE, d["wall_top"])
        c.rect(2, 0, TILE - 4, 4, shade(d["wall_top"], 1.18))
        c.rect(2, TILE - 4, TILE - 4, 4, d["wall_dark"])
    c.outline()
    return c


def door_tile(d, kind):
    c = Canvas(TILE, TILE)
    if kind == 0:      # closed door
        c.rect(2, 0, TILE - 4, TILE, shade(d["wall"], 0.7))
        c.frame(2, 0, TILE - 4, TILE, d["wall_dark"])
        c.rect(6, 4, TILE - 12, TILE - 8, mix(d["floor"], (0, 0, 0, 0), 0.2))
        c.rect(6, 4, TILE - 12, 2, shade(d["wall"], 0.5))
        c.ellipse(TILE - 9, TILE // 2, 2, 2, GOLD)
    elif kind == 1:    # open door (dark passage)
        c.rect(2, 0, TILE - 4, TILE, (18, 12, 28))
        c.frame(2, 0, TILE - 4, TILE, d["wall_dark"])
    else:              # frame side
        c.rect(0, 0, 6, TILE, d["wall_top"])
        c.rect(0, 0, 6, 2, shade(d["wall_top"], 1.15))
        c.rect(0, 0, 2, TILE, d["wall_dark"])
    return c


def decor_tile(d, which, rng):
    c = Canvas(TILE, TILE)
    a = d["accent"]
    if which == 0:     # light source (torch / candle / lamp)
        c.rect(14, 12, 4, 14, BROWN_D)
        c.ellipse(16, 10, 5, 6, (255, 170, 40) if d == BIOMES["tech"] else ORANGE)
        c.ellipse(16, 8, 3, 3, YELLOW)
        c.ellipse(16, 6, 1, 1, WHITE)
    elif which == 1:   # prop (barrel / crate / rock)
        c.ellipse_shaded(16, 20, 9, 8, BROWN if d != BIOMES["tech"] else GREY_D)
        c.rect(8, 14, 16, 2, shade(BROWN, 0.7) if d != BIOMES["tech"] else GREY_D)
        c.rect(8, 22, 16, 2, shade(BROWN, 0.7) if d != BIOMES["tech"] else GREY_D)
    elif which == 2:   # small prop (grass / bones / wire)
        for i in range(4):
            x = 8 + i * 4
            c.line(x, 26, x + rng.randrange(-2, 3), 18 + rng.randrange(4), a if d != BIOMES["castle"] else BONE)
    elif which == 3:   # tall prop (pillar / pipe)
        c.rect(13, 4, 6, 24, d["wall_top"])
        c.rect(13, 4, 6, 2, shade(d["wall_top"], 1.2))
        c.rect(11, 26, 10, 4, d["wall_dark"])
        c.rect(11, 0, 10, 4, d["wall_dark"])
    elif which == 4:   # glow accent (mushroom / screen / crystal)
        if d == BIOMES["forest"]:
            c.ellipse_shaded(16, 22, 7, 5, RED)
            c.rect(14, 24, 4, 5, WHITE)
            c.px(13, 21, WHITE); c.px(17, 22, WHITE)
        elif d == BIOMES["tech"]:
            c.rect(6, 8, 20, 14, (16, 22, 26))
            c.rect(7, 9, 18, 12, CYAN)
            c.rect(9, 12, 8, 1, (12, 60, 66)); c.rect(9, 15, 12, 1, (12, 60, 66)); c.rect(9, 18, 6, 1, (12, 60, 66))
        else:
            c.ellipse_shaded(16, 20, 6, 8, BLUE)
            c.rect(14, 14, 2, 6, WHITE)
    else:              # rug / trap marker
        c.rect(2, 2, TILE - 4, TILE - 4, shade(d["floor"], 0.7))
        c.frame(2, 2, TILE - 4, TILE - 4, a)
        c.frame(6, 6, TILE - 12, TILE - 12, shade(a, 0.7))
    c.outline()
    return c


def build_tileset(bname, d):
    rng = random.Random(1234 + hash(bname) % 1000)
    c = sheet(COLS * TILE, ROWS * TILE)
    # floors: 8 variants (rows 0-1)
    for i in range(8):
        c.blit(floor_tile(d, i, rng), (i % 8) * TILE, 0)
    # walls row 2: kinds 0-3 repeated; row 3: more brick variants
    for i in range(4):
        c.blit(wall_tile(d, i, rng), i * TILE, TILE * 2)
    for i in range(4):
        rng2 = random.Random(777 + i)
        c.blit(wall_tile(d, 0, rng2), (4 + i) * TILE, TILE * 2)
    # row 3: top caps + pillar tops (walkable edge decoration)
    for i in range(8):
        c.blit(wall_tile(d, 1 if i < 4 else 3, rng), i * TILE, TILE * 3)
    # doors row 4
    for i in range(3):
        c.blit(door_tile(d, i), i * TILE, TILE * 4)
    # decor rows 5-6
    for i in range(8):
        c.blit(decor_tile(d, i % 6, rng), i * TILE, TILE * 5)
    for i in range(8):
        c.blit(decor_tile(d, (i + 3) % 6, rng), i * TILE, TILE * 6)
    # accents row 7: vignette edges / transitions
    for i in range(8):
        cc = Canvas(TILE, TILE)
        cc.rect(0, 0, TILE, TILE, d["floor"])
        cc.rect(0, 0, TILE, 4, d["floor_dark"])
        cc.rect(0, 0, 4, TILE, d["floor_dark"])
        c.blit(cc, i * TILE, TILE * 7)
    c.outline()
    save(c.image(), os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                                 "assets", "sprites", "tileset_%s.png" % bname))
    print("  + tileset_%s.png" % bname)


def build_all():
    for b, d in BIOMES.items():
        build_tileset(b, d)
