"""Tiny Hero - map tilesets (TileMapLayer atlases) + landmark props.

Every map gets one 512x256 atlas (16 cols x 8 rows of 32px tiles):
  row 0      : 8 primary ground variants + 8 detailed variants
  row 1      : 8 dark rim variants (map edge) + 8 accent tiles
  row 2 / 3  : secondary terrain "blob" transitions, variants A / B
  row 4 / 5  : water "blob" transitions, variants A / B
  rows 6 / 7 : reserved (transparent)

Blob tiles implement classic 4-bit autotiling: bit 1=top 2=right 4=bottom
8=left is set when the SAME terrain continues on that side; open sides get a
baked rim (grass fringe for dirt paths, sandy shore for water) so transitions
between terrain types look hand-made. The GDScript side picks the blob by the
same neighbor-bits rule (scripts/map_gen.gd).
"""
import random
from PIL import Image, ImageDraw

from sprites_core import C, rgb, auto_outline, stable_hash

CELL = 32
COLS = 16
ROWS = 8

def hexc(h):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255)

def shade(col, f):
    return (max(0, min(255, int(col[0] * f))),
            max(0, min(255, int(col[1] * f))),
            max(0, min(255, int(col[2] * f))), 255)

def jitter(col, rng, amt=10):
    j = rng.randint(-amt, amt)
    return (max(0, min(255, col[0] + j)), max(0, min(255, col[1] + j)),
            max(0, min(255, col[2] + j)), 255)

# ----------------------------------------------------------------------------
# Map tile palettes
# ----------------------------------------------------------------------------
SPECS = {
    "forest": {
        "primary": {"base": "#559b3e", "alts": ["#4e8f37", "#5ea744", "#68b04b", "#61a53f", "#579339"],
                     "speck": "#8ec548", "dark": "#3a6e30", "pattern": "grass"},
        "secondary": {"base": "#b8895a", "alts": ["#c9a86b", "#a57548", "#bd9067"],
                      "speck": "#8f6a42", "dark": "#7a4e2f", "pattern": "dirt",
                      "rim": ["#559b3e", "#4e8f37", "#68b04b"], "rim_deep": "#3a6e30"},
        "water": {"base": "#2e5f8a", "alts": ["#3f7ab0", "#26517a"], "glint": "#7ec4e0",
                  "deep": "#1a3c5e", "foam": "#f7f3e8", "shore": "#d9c489", "shore2": "#c9a86b",
                  "pattern": "pond"},
        "accents": ["flower_r", "flower_b", "flower_y", "clover", "leaf", "leaf", "tuft", "tuft"],
    },
    "desert": {
        "primary": {"base": "#e0c894", "alts": ["#d9bd85", "#ead2a2", "#cfae74", "#e4cd9b", "#d5b97e"],
                     "speck": "#f0dcab", "dark": "#c1965f", "pattern": "sand"},
        "secondary": {"base": "#c9a86b", "alts": ["#b8965c", "#d4b678", "#c2a163"],
                      "speck": "#a57548", "dark": "#8f6a42", "pattern": "dirt",
                      "rim": ["#e0c894", "#d9bd85", "#ead2a2"], "rim_deep": "#cfae74"},
        "water": {"base": "#3fae9d", "alts": ["#2e8f80", "#4fc0af"], "glint": "#9fe0d5",
                  "deep": "#20726a", "foam": "#f7f3e8", "shore": "#ead2a2", "shore2": "#e0c894",
                  "pattern": "oasis"},
        "accents": ["stone", "stone", "bones", "sand_patch", "sand_patch", "pebble", "pebble", "ripple_mark"],
    },
    "ice": {
        "primary": {"base": "#e6f1f6", "alts": ["#dbe9f0", "#f2f9fc", "#cfe0ea", "#e2eef4", "#d8e8f0"],
                     "speck": "#ffffff", "dark": "#c3d8e6", "pattern": "snow"},
        "secondary": {"base": "#ccd9e2", "alts": ["#c0cfda", "#d6e2ea", "#c8d5df"],
                      "speck": "#b7c6d2", "dark": "#a4b6c4", "pattern": "dirt",
                      "rim": ["#e6f1f6", "#dbe9f0", "#f2f9fc"], "rim_deep": "#c3d8e6"},
        "water": {"base": "#b7dcea", "alts": ["#a3d0e0", "#cfe6f0"], "glint": "#ffffff",
                  "deep": "#9fd4e0", "foam": "#ffffff", "shore": "#dbe9f0", "shore2": "#c3d8e6",
                  "pattern": "frozen"},
        "accents": ["crack", "crack", "sparkle", "sparkle", "drift", "drift", "pebble", "pebble"],
    },
}

# ----------------------------------------------------------------------------
# Base tile painters
# ----------------------------------------------------------------------------

def paint_primary(spec, rng, forced=None):
    """One 32x32 primary-ground tile."""
    img = Image.new("RGBA", (CELL, CELL))
    d = ImageDraw.Draw(img)
    base = hexc(spec["primary"]["base"]) if forced is None else forced
    d.rectangle((0, 0, 31, 31), fill=base)
    # large soft shade blocks (8px grid, 2 subtle tones)
    for by in range(4):
        for bx in range(4):
            if rng.random() < 0.28:
                c = jitter(hexc(rng.choice(spec["primary"]["alts"])), rng, 6)
                d.rectangle((bx * 8, by * 8, bx * 8 + 7, by * 8 + 7), fill=c)
    pat = spec["primary"]["pattern"]
    if pat == "grass":
        for _ in range(rng.randint(5, 9)):
            x, y = rng.randint(1, 30), rng.randint(4, 30)
            d.line([(x, y), (x - rng.randint(0, 1), y - rng.randint(2, 3))], fill=hexc(spec["primary"]["speck"]))
        for _ in range(3):
            x, y = rng.randint(2, 29), rng.randint(2, 29)
            d.point((x, y), fill=hexc(spec["primary"]["dark"]))
    elif pat == "sand":
        for _ in range(rng.randint(2, 3)):
            y = rng.randint(6, 26, )
            amp = rng.randint(1, 2)
            x0 = rng.randint(0, 6)
            for x in range(x0, 32 - rng.randint(0, 6)):
                yy = y + int(amp * ((x % 12) - 6) / 6.0)
                d.point((x, clamp(yy)), fill=hexc(spec["primary"]["dark"]))
        for _ in range(4):
            d.point((rng.randint(1, 30), rng.randint(1, 30)), fill=hexc(spec["primary"]["speck"]))
    elif pat == "snow":
        for _ in range(rng.randint(3, 5)):
            x, y = rng.randint(2, 29), rng.randint(2, 29)
            d.point((x, y), fill=hexc(spec["primary"]["speck"]))
            d.point((x + 1, y), fill=hexc(spec["primary"]["speck"]))
        if rng.random() < 0.5:
            d.point((rng.randint(3, 28), rng.randint(3, 28)), fill=hexc("#ffffff"))
    return img

def clamp(v):
    return max(0, min(31, v))

def paint_rim(spec, rng):
    """Darker edge variant used for the outermost map ring."""
    img = paint_primary(spec, rng, forced=shade(hexc(spec["primary"]["base"]), 0.78))
    d = ImageDraw.Draw(img)
    dark = shade(hexc(spec["primary"]["base"]), 0.62)
    for i in range(32):
        if rng.random() < 0.75:
            d.point((i, 0), fill=dark)
            d.point((i, 31), fill=dark)
            d.point((0, i), fill=dark)
            d.point((31, i), fill=dark)
    return img

def paint_accent(spec, rng, kind):
    """Ground variant with a baked small detail."""
    img = paint_primary(spec, rng)
    d = ImageDraw.Draw(img)
    pat = spec["primary"]["pattern"]
    if kind.startswith("flower_"):
        col = {"flower_r": "#d94a4a", "flower_b": "#7ec4e8", "flower_y": "#f7e26b"}[kind]
        for (fx, fy) in [(10, 12), (19, 18), (14, 24)]:
            d.point((fx, fy), fill=hexc(col))
            d.point((fx + 1, fy), fill=hexc(col))
            d.point((fx, fy + 1), fill=shade(hexc(col), 0.7))
            d.point((fx + 2, fy + 1), fill=hexc("#3a6e30"))
    elif kind == "clover":
        for (fx, fy) in [(9, 14), (21, 10)]:
            d.point((fx, fy), fill=hexc("#68b04b"))
            d.point((fx + 1, fy + 1), fill=hexc("#68b04b"))
            d.point((fx, fy + 1), fill=hexc("#4e8f37"))
    elif kind == "leaf":
        for _ in range(5):
            d.point((rng.randint(3, 28), rng.randint(3, 28)), fill=hexc("#3a6e30"))
        d.point((14, 16), fill=hexc("#7a4e2f"))
    elif kind == "tuft":
        for bx in (10, 15, 20):
            d.line([(bx, 20), (bx - 1, 15)], fill=hexc("#8ec548"))
            d.line([(bx + 1, 20), (bx + 2, 16)], fill=hexc("#68b04b"))
    elif kind == "stone":
        d.ellipse((12, 18, 18, 23), fill=hexc(spec["secondary"]["base"]))
        d.ellipse((19, 21, 23, 24), fill=hexc(spec["secondary"]["dark"]))
        d.point((13, 19), fill=hexc(spec["secondary"]["alts"][0]))
    elif kind == "pebble":
        d.point((11, 17), fill=hexc(spec["secondary"]["dark"]))
        d.point((20, 12), fill=hexc(spec["secondary"]["dark"]))
    elif kind == "bones":
        d.rectangle((12, 16, 18, 17), fill=hexc("#e6e0cf"))
        d.ellipse((10, 15, 12, 17), fill=hexc("#e6e0cf"))
        d.ellipse((18, 16, 20, 18), fill=hexc("#e6e0cf"))
        d.point((14, 15), fill=hexc("#b8b3a3"))
    elif kind == "sand_patch":
        d.ellipse((8, 14, 24, 22), fill=hexc(spec["primary"]["dark"]))
    elif kind == "ripple_mark":
        for x in range(6, 26):
            d.point((x, 18 + (x % 7) // 3), fill=hexc(spec["primary"]["dark"]))
    elif kind == "crack":
        pts = [(8, 6), (12, 12), (9, 18), (14, 23), (20, 27)]
        for i in range(len(pts) - 1):
            d.line([pts[i], pts[i + 1]], fill=hexc(spec["secondary"]["dark"]))
        d.line([(12, 12), (18, 9)], fill=hexc(spec["secondary"]["dark"]))
    elif kind == "sparkle":
        for (sx, sy) in [(10, 10), (21, 20)]:
            d.point((sx, sy), fill=hexc("#ffffff"))
            d.point((sx + 1, sy), fill=hexc("#ffffff"))
            d.point((sx, sy + 1), fill=hexc("#dfe9f2"))
    elif kind == "drift":
        d.arc((6, 12, 26, 24), 200, 340, fill=hexc(spec["primary"]["dark"]))
        d.arc((14, 18, 28, 28), 200, 340, fill=hexc(spec["primary"]["dark"]))
    return img

# ----------------------------------------------------------------------------
# Blob (autotile transition) painters
# ----------------------------------------------------------------------------

def paint_body(spec, mat, rng):
    """Material body fill for blob tiles."""
    img = Image.new("RGBA", (CELL, CELL))
    d = ImageDraw.Draw(img)
    m = spec[mat]
    d.rectangle((0, 0, 31, 31), fill=hexc(m["base"]))
    for by in range(4):
        for bx in range(4):
            if rng.random() < 0.3:
                d.rectangle((bx * 8, by * 8, bx * 8 + 7, by * 8 + 7), fill=jitter(hexc(rng.choice(m["alts"])), rng, 6))
    if m["pattern"] == "dirt":
        for _ in range(rng.randint(4, 7)):
            x, y = rng.randint(2, 29), rng.randint(2, 29)
            d.point((x, y), fill=hexc(m["speck"]))
        for _ in range(2):
            x, y = rng.randint(3, 28), rng.randint(3, 28)
            d.point((x, y), fill=hexc(m["dark"]))
    elif m["pattern"] == "pond" or m["pattern"] == "oasis":
        for _ in range(rng.randint(3, 5)):
            x, y = rng.randint(2, 26), rng.randint(3, 28)
            d.line([(x, y), (x + rng.randint(2, 4), y)], fill=hexc(m["glint"]))
        for _ in range(2):
            x, y = rng.randint(3, 26), rng.randint(4, 27)
            d.point((x, y), fill=hexc(m["deep"]))
    elif m["pattern"] == "frozen":
        for _ in range(rng.randint(2, 4)):
            x, y = rng.randint(4, 24), rng.randint(4, 24)
            d.line([(x, y), (x + rng.randint(3, 6), y + rng.randint(-2, 2))], fill=hexc(m["deep"]))
        d.point((rng.randint(4, 27), rng.randint(4, 27)), fill=hexc(m["glint"]))
    return img

def _edge_len(rng, base_depth):
    return base_depth + rng.randint(0, 2)

def paint_blob(spec, mat, combo, rng, variant_seed):
    """Autotile blob: combo bits 1=top 2=right 4=bottom 8=left SAME-material."""
    img = paint_body(spec, mat, rng)
    d = ImageDraw.Draw(img)
    m = spec[mat]
    top, right, bottom, left = bool(combo & 1), bool(combo & 2), bool(combo & 4), bool(combo & 8)
    if mat == "secondary":
        # rim = the primary ground creeping onto the path edges
        rim_cols = [hexc(c) for c in m["rim"]]
        deep = hexc(m["rim_deep"])
        depth = 4
    else:
        rim_cols = [hexc(m["shore"]), hexc(m["shore2"])]
        deep = hexc(m["deep"])
        depth = 3
    def rim_col():
        return rng.choice(rim_cols)
    # paint the rim bands on the OPEN sides (neighbor is another material)
    if not top:
        for x in range(CELL):
            n = _edge_len(rng, depth)
            for y in range(n):
                d.point((x, y), fill=rim_col())
            d.point((x, n), fill=deep)
    if not bottom:
        for x in range(CELL):
            n = _edge_len(rng, depth)
            for y in range(n):
                d.point((x, 31 - y), fill=rim_col())
            d.point((x, 31 - n), fill=deep)
    if not left:
        for y in range(CELL):
            n = _edge_len(rng, depth)
            for x in range(n):
                d.point((x, y), fill=rim_col())
            d.point((n, y), fill=deep)
    if not right:
        for y in range(CELL):
            n = _edge_len(rng, depth)
            for x in range(n):
                d.point((31 - x, y), fill=rim_col())
            d.point((31 - n, y), fill=deep)
    if mat == "water":
        # foam dots along open edges
        foam = hexc(m["foam"])
        if not top:
            for x in range(0, 32, 3):
                if rng.random() < 0.5:
                    d.point((x + rng.randint(0, 1), rng.randint(1, 2)), fill=foam)
        if not bottom:
            for x in range(0, 32, 3):
                if rng.random() < 0.5:
                    d.point((x + rng.randint(0, 1), 31 - rng.randint(1, 2)), fill=foam)
        if not left:
            for y in range(0, 32, 3):
                if rng.random() < 0.5:
                    d.point((rng.randint(1, 2), y + rng.randint(0, 1)), fill=foam)
        if not right:
            for y in range(0, 32, 3):
                if rng.random() < 0.5:
                    d.point((31 - rng.randint(1, 2), y + rng.randint(0, 1)), fill=foam)
    return img

# ----------------------------------------------------------------------------
# Tileset assembly
# ----------------------------------------------------------------------------

def build_tileset(map_id):
    spec = SPECS[map_id]
    rng = random.Random(stable_hash(("tileset", map_id)) & 0xFFFFFF)
    atlas = Image.new("RGBA", (COLS * CELL, ROWS * CELL), (0, 0, 0, 0))
    # rows 0-1: 8 primary + 8 detail | 8 rim + 8 primary variants
    for c in range(8):
        atlas.paste(paint_primary(spec, rng), (c * CELL, 0))
        atlas.paste(paint_accent(spec, rng, spec["accents"][c]), ((c + 8) * CELL, 0))
        atlas.paste(paint_rim(spec, rng), (c * CELL, CELL))
        atlas.paste(paint_primary(spec, rng), ((c + 8) * CELL, CELL))
    # rows 2-3: secondary blobs A/B, rows 4-5: water blobs A/B
    for combo in range(16):
        atlas.paste(paint_blob(spec, "secondary", combo, random.Random(stable_hash(("blobA", map_id, combo)) & 0xFFFFFF), 0), (combo * CELL, 2 * CELL))
        atlas.paste(paint_blob(spec, "secondary", combo, random.Random(stable_hash(("blobB", map_id, combo)) & 0xFFFFFF), 1), (combo * CELL, 3 * CELL))
        atlas.paste(paint_blob(spec, "water", combo, random.Random(stable_hash(("wblobA", map_id, combo)) & 0xFFFFFF), 0), (combo * CELL, 4 * CELL))
        atlas.paste(paint_blob(spec, "water", combo, random.Random(stable_hash(("wblobB", map_id, combo)) & 0xFFFFFF), 1), (combo * CELL, 5 * CELL))
    # rows 6-7: accent tiles as spares (crack/flower variants reuse)
    for c in range(16):
        kind = spec["accents"][c % len(spec["accents"])]
        atlas.paste(paint_accent(spec, random.Random(stable_hash(("acc", map_id, c)) & 0xFFFFFF), kind), (c * CELL, 6 * CELL))
    return atlas

# ----------------------------------------------------------------------------
# Landmark props (big pixel props with baked shadows + outlines)
# ----------------------------------------------------------------------------

def _col(h):
    return hexc(h)

def _shadow(d, w, y_base, alpha=110):
    d.ellipse((4, y_base - 4, w - 5, y_base + 3), fill=rgb("#55436e", alpha))

def lm_giant_tree():
    """Huge forest tree: 96x128."""
    img = Image.new("RGBA", (96, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    _shadow(d, 96, 124)
    # trunk
    d.rectangle((40, 70, 55, 122), fill=_col("#7a4e2f"))
    d.rectangle((40, 70, 46, 122), fill=_col("#a06a42"))
    d.rectangle((52, 70, 55, 122), fill=_col("#5a3a22"))
    for y in range(76, 120, 8):
        d.line([(40, y), (55, y + 2)], fill=_col("#5a3a22"))
    # roots
    d.polygon([(30, 122), (40, 112), (42, 122)], fill=_col("#7a4e2f"))
    d.polygon([(56, 112), (66, 122), (55, 122)], fill=_col("#7a4e2f"))
    # canopy: layered blobs
    d.ellipse((4, 6, 92, 62), fill=_col("#37663a"))
    d.ellipse((10, 10, 84, 56), fill=_col("#5a9e3c"))
    d.ellipse((20, 4, 76, 40), fill=_col("#8ec548"))
    d.ellipse((28, 8, 60, 34), fill=_col("#a8d45c"))
    # canopy bottom fringe
    for x in range(8, 88, 7):
        d.line([(x, 58), (x + 2, 64)], fill=_col("#37663a"))
    # highlights
    d.point((30, 14), fill=_col("#ffffff"))
    d.point((34, 18), fill=_col("#d6f0a0"))
    return auto_outline(img)

def lm_ruins(pal):
    """Broken columns + rubble: 72x64. pal = {"light":, "mid":, "dark":}"""
    img = Image.new("RGBA", (72, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    _shadow(d, 72, 60)
    for (x, w, h) in [(10, 18, 34), (42, 16, 42)]:
        d.rectangle((x, 64 - h, x + w, 58), fill=_col(pal["mid"]))
        d.rectangle((x, 64 - h, x + 4, 58), fill=_col(pal["light"]))
        d.rectangle((x + w - 3, 64 - h, x + w, 58), fill=_col(pal["dark"]))
        # column cap
        d.rectangle((x - 2, 64 - h - 5, x + w + 2, 64 - h), fill=_col(pal["light"]))
        d.rectangle((x - 2, 64 - h - 5, x + w + 2, 64 - h - 3), fill=_col(pal["dark"]))
        # cracks
        d.line([(x + 6, 64 - h + 8), (x + 9, 64 - h + 18)], fill=_col(pal["dark"]))
        d.line([(x + 9, 64 - h + 18), (x + 5, 64 - h + 26)], fill=_col(pal["dark"]))
    # rubble
    for (rx, ry, s) in [(26, 54, 8), (36, 57, 6), (8, 57, 7), (60, 55, 9)]:
        d.ellipse((rx, ry - s // 2, rx + s, ry + s // 2), fill=_col(pal["mid"]))
        d.point((rx + 2, ry - 2), fill=_col(pal["light"]))
    return auto_outline(img)

def lm_obelisk(pal, rune="#f7d154"):
    """Tall monolith with glowing rune: 36x88."""
    img = Image.new("RGBA", (36, 88), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    _shadow(d, 36, 84)
    d.polygon([(18, 2), (30, 16), (28, 78), (8, 78), (6, 16)], fill=_col(pal["mid"]))
    d.polygon([(18, 2), (30, 16), (24, 78), (14, 78)], fill=_col(pal["dark"]))
    d.polygon([(18, 2), (10, 18), (11, 74), (16, 74)], fill=_col(pal["light"]))
    # runes
    d.line([(17, 26), (17, 58)], fill=_col(rune))
    d.line([(13, 30), (21, 30)], fill=_col(rune))
    d.line([(13, 44), (21, 44)], fill=_col(rune))
    d.line([(13, 56), (21, 56)], fill=_col(rune))
    d.point((17, 38), fill=_col("#ffffff"))
    # base stones
    d.ellipse((2, 76, 16, 86), fill=_col(pal["dark"]))
    d.ellipse((20, 76, 34, 86), fill=_col(pal["mid"]))
    return auto_outline(img)

def lm_gate(pal):
    """Stone archway: 72x84 with a dark opening."""
    img = Image.new("RGBA", (72, 84), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rng = random.Random(stable_hash("gate", pal["mid"]))
    _shadow(d, 72, 80)
    # pillars
    for x in (8, 48):
        d.rectangle((x, 26, x + 16, 78), fill=_col(pal["mid"]))
        d.rectangle((x, 26, x + 5, 78), fill=_col(pal["light"]))
        d.rectangle((x + 13, 26, x + 16, 78), fill=_col(pal["dark"]))
    # arch
    d.arc((8, 4, 64, 50), 180, 360, fill=_col(pal["mid"]), width=8)
    d.arc((12, 8, 60, 46), 180, 360, fill=_col(pal["light"]), width=2)
    d.rectangle((8, 4, 16, 10), fill=_col(pal["mid"]))
    d.rectangle((56, 4, 64, 10), fill=_col(pal["mid"]))
    # opening
    d.polygon([(16, 78), (16, 34), (36, 16), (56, 34), (56, 78)], fill=rgb("#1d1730", 235))
    # moss/ice flecks
    for _ in range(6):
        d.point((rng.randint(10, 62), rng.randint(8, 76)), fill=_col(pal["dark"]))
    # caps
    d.rectangle((6, 22, 26, 26), fill=_col(pal["light"]))
    d.rectangle((46, 22, 66, 26), fill=_col(pal["light"]))
    return auto_outline(img)

def lm_cave(pal, mouth="#1d1730"):
    """Rocky cave entrance: 72x56."""
    img = Image.new("RGBA", (72, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    _shadow(d, 72, 52)
    d.ellipse((2, 8, 70, 52), fill=_col(pal["mid"]))
    d.ellipse((6, 12, 60, 46), fill=_col(pal["light"]))
    d.ellipse((10, 26, 30, 46), fill=_col(pal["dark"]))
    d.ellipse((40, 26, 62, 46), fill=_col(pal["dark"]))
    # mouth
    d.polygon([(22, 50), (22, 28), (36, 18), (50, 28), (50, 50)], fill=_col(mouth))
    d.polygon([(26, 50), (26, 30), (36, 22), (46, 30), (46, 50)], fill=rgb("#0e0a18", 255))
    # stalactites
    d.polygon([(24, 24), (27, 24), (25, 30)], fill=_col(pal["dark"]))
    d.polygon([(44, 24), (47, 24), (46, 31)], fill=_col(pal["dark"]))
    # rocks at mouth
    d.ellipse((4, 44, 14, 52), fill=_col(pal["dark"]))
    d.ellipse((58, 44, 68, 52), fill=_col(pal["dark"]))
    return auto_outline(img)

def lm_monolith_ice():
    """Frozen crystal spires: 48x84."""
    img = Image.new("RGBA", (48, 84), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    _shadow(d, 48, 80)
    for (x0, w, h) in [(18, 12, 74), (6, 10, 48), (32, 8, 38)]:
        d.polygon([(x0 + w // 2, 80 - h), (x0 + w, 74), (x0 + w // 2 + 2, 80), (x0 - 1, 76)], fill=_col("#9fd4e0"))
        d.polygon([(x0 + w // 2, 80 - h), (x0 + w // 2 + 1, 80), (x0 + w // 3, 76)], fill=_col("#cfeef7"))
        d.polygon([(x0 + w // 2, 80 - h), (x0 + w, 74), (x0 + w - 2, 77)], fill=_col("#7ec4e8"))
    d.point((24, 12), fill=_col("#ffffff"))
    d.point((26, 16), fill=_col("#ffffff"))
    d.ellipse((4, 76, 16, 84), fill=_col("#c3d8e6"))
    d.ellipse((30, 76, 44, 84), fill=_col("#c3d8e6"))
    return auto_outline(img)

def lm_mushroom():
    """Giant red mushroom: 56x64."""
    img = Image.new("RGBA", (56, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    _shadow(d, 56, 60)
    d.rectangle((24, 28, 32, 58), fill=_col("#f2c9a0"))
    d.rectangle((24, 28, 27, 58), fill=_col("#e8d1b5"))
    d.rectangle((30, 28, 32, 58), fill=_col("#d19a6b"))
    d.ellipse((4, 4, 52, 34), fill=_col("#d94a4a"))
    d.ellipse((10, 8, 44, 30), fill=_col("#e05a5a"))
    for (sx, sy, s) in [(14, 12, 6), (30, 16, 5), (22, 22, 4), (38, 10, 4)]:
        d.ellipse((sx, sy, sx + s, sy + s), fill=_col("#f7f3e8"))
    d.ellipse((20, 2, 36, 14), fill=_col("#f08d8d"))
    d.point((26, 6), fill=_col("#ffffff"))
    return auto_outline(img)

# stone palettes per map
PAL_FOREST = {"light": "#8f8aa0", "mid": "#635f75", "dark": "#4a4660"}
PAL_DESERT = {"light": "#e8d19a", "mid": "#b8895a", "dark": "#8a6238"}
PAL_ICE = {"light": "#cfeef7", "mid": "#9fd4e0", "dark": "#7ec4e8"}

def landmark_images():
    out = {}
    out["lm_forest_tree"] = lm_giant_tree()
    out["lm_forest_shroom"] = lm_mushroom()
    out["lm_forest_ruins"] = lm_ruins(PAL_FOREST)
    out["lm_forest_obelisk"] = lm_obelisk(PAL_FOREST)
    out["lm_forest_gate"] = lm_gate(PAL_FOREST)
    out["lm_desert_ruins"] = lm_ruins(PAL_DESERT)
    out["lm_desert_obelisk"] = lm_obelisk(PAL_DESERT)
    out["lm_desert_gate"] = lm_gate(PAL_DESERT)
    out["lm_desert_cave"] = lm_cave(PAL_DESERT)
    out["lm_ice_cave"] = lm_cave(PAL_ICE)
    out["lm_ice_monolith"] = lm_monolith_ice()
    out["lm_ice_gate"] = lm_gate(PAL_ICE)
    return out
