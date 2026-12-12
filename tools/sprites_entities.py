"""Tiny Hero - procedural pixel-entity painters (heroes, enemies, bosses).

Every painter draws a clean 32x32 (or 96-128 for bosses) pixel sprite:
base silhouette -> flat fills -> 3-4 shade shading bands -> highlights ->
dark outline -> accents (glowing eyes, trims). Poses are painted per-entity;
frames for the sheets are derived in generate_sprites.py (bob / stride /
squash / hurt tint).

Sheet layout (32px entities): 8 cols x 4 rows
  row 0: idle x4   row 1: walk x6   row 2: attack x2 + hurt x2
Boss sheets: 2 cols x 2 rows (idle x2, attack x2) at 96 / 128px.
"""
from PIL import Image, ImageDraw

from sprites_core import C, rgb, stable_hash, auto_outline, tint
import random

def canvas(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))

def px_set(img, x, y, col):
    if 0 <= x < img.size[0] and 0 <= y < img.size[1]:
        img.putpixel((int(x), int(y)), col)

def vgrad_fill(d, box, top_col, mid_col, bot_col):
    """Vertical 3-band shading fill for a rect/ellipse-ish shape."""
    x0, y0, x1, y1 = box
    h = y1 - y0
    for y in range(y0, y1 + 1):
        f = (y - y0) / max(1, h)
        col = top_col if f < 0.35 else (mid_col if f < 0.72 else bot_col)
        d.line([(x0, y), (x1, y)], fill=col)

def shade_bottom(img, y_from, col, alpha=110):
    """Multiply a translucent darker band over the lower part of the sprite."""
    w, h = img.size
    band = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    bd = ImageDraw.Draw(band)
    bd.rectangle((0, y_from, w - 1, h - 1), fill=(col[0], col[1], col[2], alpha))
    return Image.alpha_composite(img, band)

def gloss(img, cx, cy, w=2, h=1, col=None):
    if col is None:
        col = C("white", 235)
    d = ImageDraw.Draw(img)
    d.ellipse((cx, cy, cx + w, cy + h), fill=col)
    return img

# ============================================================================
# HEROES (32x32)
# ============================================================================

def _hero_base(d, W, palette):
    """Legs + torso shared by the three heroes."""
    leg = C(palette["leg"])
    leg_d = C(palette["leg_d"])
    # legs (16..17 center), feet at y=27
    d.rectangle((11, 21, 14, 26), fill=leg)
    d.rectangle((17, 21, 20, 26), fill=leg_d)
    d.rectangle((10, 26, 15, 27), fill=leg_d)   # boots
    d.rectangle((16, 26, 21, 27), fill=leg_d)
    # torso
    vgrad_fill(d, (9, 13, 22, 20), C(palette["torso_hi"]), C(palette["torso"]), C(palette["torso_d"]))
    return None

def paint_knight(pose="idle"):
    """Steel knight with navy tabard + gold trim. 32x32."""
    img = canvas(32, 32)
    d = ImageDraw.Draw(img)
    pal = {"leg": "steel", "leg_d": "steel_d", "torso": "navy", "torso_d": "navy_d",
           "torso_hi": "navy"}
    _hero_base(d, 32, pal)
    # navy tabard panel + gold belt
    d.rectangle((13, 13, 18, 20), fill=C("navy_d"))
    d.line([(9, 18), (22, 18)], fill=C("gold"))
    d.rectangle((14, 17, 17, 19), fill=C("gold_d"))
    # pauldrons (steel, 3 bands with strong contrast)
    vgrad_fill(d, (6, 12, 10, 16), C("white"), C("steel"), C("steel_d"))
    vgrad_fill(d, (21, 12, 25, 16), C("white"), C("steel"), C("steel_d"))
    # helmet
    vgrad_fill(d, (10, 2, 21, 11), C("white"), C("steel"), C("steel_d"))
    d.rectangle((11, 6, 20, 8), fill=C("ink"))          # visor slit (dark)
    px_set(img, 12, 7, C("white"))
    px_set(img, 14, 7, C("white"))
    px_set(img, 17, 7, C("white"))
    px_set(img, 19, 7, C("white"))
    d.rectangle((10, 2, 21, 2), fill=C("gold"))                # crest
    d.rectangle((15, 0, 16, 2), fill=C("gold"))
    # arm (steel) + face hint under visor
    if pose == "idle":
        d.rectangle((24, 15, 26, 19), fill=C("steel"))
        d.rectangle((24, 15, 24, 19), fill=C("steel_hi"))
        # sword resting angled at side
        for i in range(7):
            px_set(img, 26 + i, 22 - i, C("steel"))
            px_set(img, 27 + i, 22 - i, C("white"))
        d.rectangle((24, 21, 26, 22), fill=C("gold"))
    else:
        # raised arm + big diagonal slash sword
        d.rectangle((23, 9, 26, 13), fill=C("steel"))
        for i in range(9):
            px_set(img, 25 + i, 10 - i, C("steel"))
            px_set(img, 26 + i, 10 - i, C("white"))
        d.rectangle((23, 8, 25, 9), fill=C("gold"))
        px_set(img, 30, 1, C("white"))
    img = shade_bottom(img, 22, C("ink")[:3], 70)
    gloss(img, 12, 4)
    return auto_outline(img)

def paint_mage(pose="idle"):
    """Purple robe mage with gold-trimmed hat + glowing staff. 32x32."""
    img = canvas(32, 32)
    d = ImageDraw.Draw(img)
    # robe: big triangular 3-band body
    vgrad_fill(d, (10, 12, 21, 27), C("purple_hi"), C("purple"), C("purple_d"))
    d.polygon([(10, 12), (21, 12), (24, 27), (7, 27)], fill=C("purple"))
    d.polygon([(7, 27), (24, 27), (24, 28), (7, 28)], fill=C("purple_d"))
    # robe fold shadows
    d.line([(14, 14), (13, 26)], fill=C("purple_d"))
    d.line([(18, 14), (19, 26)], fill=C("purple_d"))
    # gold belt
    d.line([(11, 19), (21, 19)], fill=C("gold"))
    # head + hood shadow
    d.ellipse((12, 6, 19, 13), fill=C("cream"))
    d.rectangle((13, 8, 18, 10), fill=C("ink"))        # eyes in shadow
    px_set(img, 14, 8, C("white"))
    px_set(img, 17, 8, C("white"))
    # pointy hat with gold band + star
    d.polygon([(8, 7), (16, -0), (24, 7)], fill=C("purple"))
    d.polygon([(8, 7), (16, 0), (16, 7)], fill=C("purple_hi"))
    d.line([(8, 7), (24, 7)], fill=C("gold"))
    px_set(img, 16, 2, C("yellow"))
    px_set(img, 15, 3, C("yellow"))
    # staff
    sx = 25 if pose == "idle" else 26
    for y in range(6, 26):
        px_set(img, sx, y, C("wood"))
        px_set(img, sx + 1, y, C("wood_d"))
    orb_y = 5 if pose == "idle" else 3
    d.ellipse((sx - 2, orb_y - 2, sx + 3, orb_y + 3), fill=C("teal"))
    d.ellipse((sx - 1, orb_y - 1, sx + 2, orb_y + 2), fill=C("white", 230))
    img = shade_bottom(img, 23, C("ink")[:3], 60)
    gloss(img, 13, 6)
    return auto_outline(img)

def paint_hunter(pose="idle"):
    """Green-hood ranger with bow. 32x32."""
    img = canvas(32, 32)
    d = ImageDraw.Draw(img)
    pal = {"leg": "wood_d", "leg_d": "ink", "torso": "green_d", "torso_d": "green_dd",
           "torso_hi": "green"}
    _hero_base(d, 32, pal)
    # green tunic + strap
    vgrad_fill(d, (9, 13, 22, 20), C("green_hi"), C("green_d"), C("green_dd"))
    d.line([(10, 13), (20, 19)], fill=C("wood"))
    # hood over face
    d.ellipse((11, 4, 20, 12), fill=C("green_d"))
    d.ellipse((13, 6, 18, 11), fill=C("cream"))
    d.rectangle((14, 7, 17, 8), fill=C("ink"))
    px_set(img, 15, 7, C("white"))
    d.rectangle((11, 4, 20, 5), fill=C("green"))
    # quiver on the back
    d.rectangle((7, 12, 9, 19), fill=C("wood_d"))
    for i, x in enumerate((7, 8, 9)):
        px_set(img, x, 10 + i % 2, C("wood"))
    # bow
    bx = 25 if pose == "idle" else 27
    d.arc((bx - 3, 8, bx + 4, 24), 270 - 40, 270 + 40, fill=C("wood"), width=2)
    d.line([(bx, 9), (bx, 23)], fill=C("cream"))  # string
    if pose == "attack":
        # drawn arrow flying to the right
        d.line([(bx - 2, 16), (30, 16)], fill=C("wood"))
        d.polygon([(30, 14), (32, 16), (30, 18)], fill=C("steel_hi"))
    img = shade_bottom(img, 22, C("ink")[:3], 70)
    gloss(img, 12, 5)
    return auto_outline(img)

# ============================================================================
# ENEMIES (32x32) - each with a distinct silhouette + signature motion
# ============================================================================

def paint_slime(pose="idle"):
    """Bouncy jelly blob with inner core. 32x32."""
    img = canvas(32, 32)
    d = ImageDraw.Draw(img)
    if pose == "idle":
        top, bottom, l, r = 4, 27, 4, 27
    else:  # hop pose: squashed wide
        top, bottom, l, r = 12, 27, 1, 30
    vgrad_fill(d, (l, top, r, bottom), C("green_hi"), C("green"), C("green_d"))
    d.ellipse((l, top, r, bottom), outline=C("green_dd"))
    # inner darker core blob + seeds (clamped for the squashed hop pose)
    cy0 = min(top + 8, bottom - 4)
    cy1 = max(cy0 + 1, bottom - 4)
    d.ellipse((l + 5, cy0, r - 5, cy1), fill=C("green_dd"))
    d.ellipse((l + 7, cy0 + 2, max(l + 8, r - 9), max(cy0 + 3, cy1 - 2)), fill=C("green_d"))
    # face: eyes + smile
    d.ellipse((l + 6, top + 6, l + 10, top + 10), fill=C("ink"))
    d.ellipse((r - 11, top + 6, r - 7, top + 10), fill=C("ink"))
    px_set(img, l + 7, top + 7, C("white"))
    px_set(img, r - 10, top + 7, C("white"))
    d.arc((l + 9, top + 9, max(l + 10, r - 9), max(top + 10, bottom - 8)), 20, 160, fill=C("ink"))
    # top gloss highlights
    d.ellipse((l + 4, top + 2, l + 11, top + 5), fill=C("white", 210))
    px_set(img, l + 6, top + 3, C("white"))
    return auto_outline(img)

def paint_bat(pose="idle"):
    """Round bat with big flapping membranes. 32x32."""
    img = canvas(32, 32)
    d = ImageDraw.Draw(img)
    cy = 14 if pose == "idle" else 10   # flap: wings up
    wy = 22 if pose == "idle" else 6
    # body
    d.ellipse((12, cy - 4, 20, cy + 5), fill=C("purple"))
    d.ellipse((13, cy - 3, 19, cy + 3), fill=C("purple_hi"))
    # ears
    d.polygon([(12, cy - 4), (11, cy - 8), (14, cy - 4)], fill=C("purple_d"))
    d.polygon([(20, cy - 4), (21, cy - 8), (18, cy - 4)], fill=C("purple_d"))
    # face
    d.ellipse((13, cy - 2, 15, cy), fill=C("red"))
    d.ellipse((17, cy - 2, 19, cy), fill=C("red"))
    px_set(img, 14, cy - 2, C("yellow"))
    px_set(img, 18, cy - 2, C("yellow"))
    # feet
    px_set(img, 14, cy + 5, C("purple_d"))
    px_set(img, 17, cy + 5, C("purple_d"))
    # wings (scalloped membranes, 2 shades)
    for side, sgn in ((0, -1), (1, 1)):
        x0 = 11 if side == 0 else 20
        xw = sgn * 11
        pts = [(x0, cy), (x0 + xw * 0.5, wy - 3), (x0 + xw, wy - 6),
               (x0 + xw, wy + 2), (x0 + xw * 0.55, wy + 4),
               (x0 + xw * 0.75, wy + 8), (x0, cy + 3)]
        d.polygon(pts, fill=C("purple_d"))
        inner = [(x0, cy + 1), (x0 + xw * 0.45, wy + 1), (x0 + xw * 0.8, wy + 2),
                 (x0 + xw * 0.5, wy + 6), (x0, cy + 2)]
        d.polygon(inner, fill=C("purple"))
    px_set(img, 4, wy - 5, C("mauve"))
    px_set(img, 27, wy - 5, C("mauve"))
    return auto_outline(img)

def paint_skeleton(pose="idle"):
    """Boned warrior: skull + ribs, ragged. 32x32."""
    img = canvas(32, 32)
    d = ImageDraw.Draw(img)
    lean = 1 if pose == "idle" else 2
    # legs (bones)
    d.rectangle((12, 20, 14, 26), fill=C("steel"))
    d.rectangle((17, 20, 19, 26), fill=C("steel_d"))
    d.rectangle((11, 26, 15, 27), fill=C("steel"))
    d.rectangle((16, 26, 20, 27), fill=C("steel_d"))
    # pelvis
    d.rectangle((11, 18, 20, 20), fill=C("steel"))
    # spine + ribs
    d.rectangle((15, 8, 16, 18), fill=C("steel_hi"))
    for i, y in enumerate((10, 13, 16)):
        half = 4 + i
        d.line([(15 - half, y), (16 + half, y)], fill=C("steel"))
        d.line([(15 - half + 1, y + 1), (16 + half - 1, y + 1)], fill=C("steel_d"))
    # arms: one holds a rusty blade
    d.rectangle((8, 9, 9, 15), fill=C("steel"))
    d.rectangle((22, 9, 23, 15), fill=C("steel_d"))
    if pose == "attack":
        for i in range(8):
            px_set(img, 24 + i, 14 - i, C("steel_hi"))
            px_set(img, 25 + i, 14 - i, C("steel"))
        d.rectangle((22, 12, 24, 13), fill=C("wood_d"))
    # skull with dark sockets + gold tooth
    d.ellipse((11 + lean, 1, 20 + lean, 9), fill=C("white"))
    d.rectangle((13 + lean, 4, 15 + lean, 6), fill=C("ink"))
    d.rectangle((16 + lean, 4, 18 + lean, 6), fill=C("ink"))
    px_set(img, 14 + lean, 5, C("yellow"))
    px_set(img, 17 + lean, 5, C("yellow"))
    d.rectangle((13 + lean, 7, 18 + lean, 7), fill=C("steel_d"))
    px_set(img, 16 + lean, 7, C("gold_d"))
    # jaw
    d.rectangle((12 + lean, 8, 19 + lean, 9), fill=C("steel"))
    for x in range(13 + lean, 19 + lean, 2):
        d.line([(x, 8), (x, 9)], fill=C("steel_d"))
    return auto_outline(img)

def paint_orc(pose="idle"):
    """Bulky green brute with tusks + log club. 32x32."""
    img = canvas(32, 32)
    d = ImageDraw.Draw(img)
    # massive torso
    vgrad_fill(d, (7, 8, 24, 20), C("green_hi"), C("green"), C("green_d"))
    # belly straps
    d.line([(7, 12), (24, 12)], fill=C("wood_d"))
    d.line([(7, 16), (24, 16)], fill=C("wood_d"))
    # legs
    d.rectangle((9, 20, 13, 26), fill=C("green_d"))
    d.rectangle((18, 20, 22, 26), fill=C("green_dd"))
    d.rectangle((8, 26, 14, 27), fill=C("wood_d"))
    d.rectangle((17, 26, 23, 27), fill=C("wood_d"))
    # head: green block + jaw
    vgrad_fill(d, (9, 0, 22, 8), C("green_hi"), C("green"), C("green_d"))
    d.rectangle((9, 6, 22, 8), fill=C("green_dd"))
    # red eyes + brows
    d.rectangle((11, 2, 13, 3), fill=C("red"))
    d.rectangle((18, 2, 20, 3), fill=C("red"))
    px_set(img, 12, 2, C("yellow"))
    px_set(img, 19, 2, C("yellow"))
    d.line([(10, 1), (13, 1)], fill=C("green_dd"))
    d.line([(18, 1), (21, 1)], fill=C("green_dd"))
    # tusks
    d.polygon([(12, 8), (13, 6), (14, 8)], fill=C("cream"))
    d.polygon([(18, 8), (19, 6), (20, 8)], fill=C("cream"))
    # arms + club
    if pose == "idle":
        d.rectangle((4, 10, 6, 17), fill=C("green_d"))
        d.rectangle((25, 10, 27, 17), fill=C("green_d"))
        d.rectangle((25, 4, 27, 10), fill=C("wood"))      # club at side
        d.rectangle((25, 4, 25, 10), fill=C("wood_d"))
        d.ellipse((24, 2, 28, 5), fill=C("rock"))
    else:
        d.rectangle((24, 6, 27, 12), fill=C("green_d"))
        d.rectangle((24, 0, 28, 6), fill=C("wood"))        # club raised
        d.ellipse((23, -1, 29, 3), fill=C("rock"))
        d.point((26, 0), fill=C("steel_hi"))
        d.rectangle((4, 12, 6, 17), fill=C("green_d"))
    img = shade_bottom(img, 18, C("ink")[:3], 60)
    gloss(img, 12, 1)
    return auto_outline(img)

def paint_ghost(pose="idle"):
    """Translucent spirit, hollow glowing eyes, trailing tail. 32x32."""
    img = canvas(32, 32)
    d = ImageDraw.Draw(img)
    body = rgb("#cfeef7", 190) if pose == "idle" else rgb("#cfeef7", 150)
    inner = rgb("#eef8fc", 190)
    # ghost body: dome + wavy skirt
    d.ellipse((7, 2, 24, 18), fill=body)
    d.rectangle((7, 12, 24, 22), fill=body)
    d.ellipse((10, 5, 21, 14), fill=inner)
    # wavy bottom edge (3 bumps)
    for bx, by in [(8, 22), (13, 25), (18, 23), (23, 21)]:
        d.ellipse((bx, by - 2, bx + 6, by + 3), fill=body)
    # hollow dark eyes + glow
    d.ellipse((11, 7, 15, 11), fill=C("navy", 235))
    d.ellipse((16, 7, 20, 11), fill=C("navy", 235))
    d.ellipse((12, 8, 14, 10), fill=C("blue", 220))
    d.ellipse((17, 8, 19, 10), fill=C("blue", 220))
    # open mouth
    d.ellipse((14, 13, 17, 15), fill=C("navy", 210))
    # side wisps
    for (sx, sy) in ((5, 8), (26, 10), (6, 16)):
        d.ellipse((sx, sy, sx + 3, sy + 4), fill=rgb("#cfeef7", 90))
    return auto_outline(img)

def paint_warlock(pose="idle"):
    """Hooded cultist with pink runes + skull staff (crimson robe - distinct
    from the purple mage). 32x32."""
    img = canvas(32, 32)
    d = ImageDraw.Draw(img)
    # robe: crimson family so the silhouette never reads as the mage
    vgrad_fill(d, (9, 10, 22, 27), C("red"), C("red_d"), C("purple_d"))
    d.polygon([(9, 10), (22, 10), (25, 27), (6, 27)], fill=C("red_d"))
    d.polygon([(9, 10), (15, 10), (15, 27), (6, 27)], fill=C("red_d"))
    # pink rune trim at hem
    for x in range(8, 24, 4):
        d.point((x, 25), fill=C("pink"))
        d.point((x + 1, 26), fill=C("pink"))
    # hood + inner shadow face with glowing eyes
    d.polygon([(8, 11), (15, 2), (22, 11)], fill=C("purple_d"))
    d.polygon([(8, 11), (15, 2), (15, 11)], fill=C("mauve"))
    d.rectangle((6, 11, 24, 12), fill=C("purple_d"))
    d.ellipse((11, 6, 19, 11), fill=C("ink"))
    d.ellipse((12, 7, 14, 9), fill=C("pink"))
    d.ellipse((16, 7, 18, 9), fill=C("pink"))
    px_set(img, 13, 7, C("white"))
    px_set(img, 17, 7, C("white"))
    # staff with glowing skull orb
    sx = 25
    for y in range(4, 27):
        px_set(img, sx, y, C("wood"))
        px_set(img, sx + 1, y, C("wood_d"))
    oy = 3 if pose == "idle" else 1
    d.ellipse((sx - 3, oy - 2, sx + 4, oy + 5), fill=C("mauve"))
    d.ellipse((sx - 2, oy - 1, sx + 3, oy + 4), fill=C("pink"))
    d.rectangle((sx - 1, oy, sx + 2, oy + 1), fill=C("ink"))
    px_set(img, sx, oy, C("white"))
    if pose == "attack":
        for i in range(6):
            px_set(img, 20 + i, 8 - i, C("pink", 200))
            px_set(img, 24 + i, 14 - i, C("pink", 160))
    img = shade_bottom(img, 22, C("ink")[:3], 50)
    return auto_outline(img)

# ============================================================================
# BOSSES (96 / 128px) - unique designs, glowing eyes, articulated limbs
# ============================================================================

def _boss_canvas(cell):
    return canvas(cell, cell)

def paint_spider_queen(cell=96, pose="idle"):
    """Spider Queen: round abdomen, 8 jointed legs, crown, glowing eyes."""
    img = _boss_canvas(cell)
    d = ImageDraw.Draw(img)
    s = cell / 96.0  # scale factor for other sizes
    # 8 jointed legs (both poses) - long and reaching out
    leg_lift = 0 if pose == "idle" else 4
    legs = [(14, 44, -4, 18, -16, 6), (14, 52, -2, 28, -26, 16),
            (82, 44, 100, 18, 116, 6), (82, 52, 98, 28, 114, 16)]
    for (x0, y0, x1, y1, x2, y2) in legs:
        d.line([(x0, y0), (x1, y1 - leg_lift)], fill=C("purple_d"), width=3)
        d.line([(x1, y1 - leg_lift), (x2, y2 - leg_lift)], fill=C("purple"), width=2)
    # lower legs
    for (x0, y0, x1, y1, x2, y2) in [(20, 58, 2, 68, -4, 60), (76, 58, 94, 68, 100, 60)]:
        d.line([(x0, y0), (x1, y1)], fill=C("purple_d"), width=3)
        d.line([(x1, y1), (x2, y2)], fill=C("purple"), width=2)
    # abdomen: layered 3-band + spots (bigger, queenly)
    vgrad_fill(d, (18, 28, 78, 76), C("purple_hi"), C("purple"), C("purple_d"))
    for (sx, sy, r) in [(34, 44, 5), (58, 46, 6), (46, 60, 4), (66, 62, 4)]:
        d.ellipse((sx - r, sy - r, sx + r, sy + r), fill=C("purple_d"))
        d.ellipse((sx - r + 1, sy - r + 1, sx + r - 2, sy + r - 2), fill=C("mauve"))
    # head plate
    vgrad_fill(d, (36, 58, 60, 76), C("purple_hi"), C("purple"), C("purple_d"))
    # 4 glowing eyes
    for (ex, ey) in [(42, 64), (48, 66), (54, 64), (46, 70)]:
        d.ellipse((ex - 2, ey - 2, ex + 2, ey + 2), fill=C("red"))
        px_set(img, ex, ey, C("yellow"))
    # fangs
    d.polygon([(44, 76), (45, 79), (46, 76)], fill=C("white"))
    d.polygon([(50, 76), (51, 79), (52, 76)], fill=C("white"))
    # gold crown
    d.polygon([(40, 56), (42, 50), (46, 54), (48, 49), (50, 54), (54, 50), (56, 56)], fill=C("gold"))
    d.line([(40, 56), (56, 56)], fill=C("gold_d"))
    # web strand in attack pose
    if pose == "attack":
        for x in range(60, 92, 6):
            px_set(img, x, 20 + (x % 12), C("white", 190))
    gloss(img, 30, 34, 3, 2)
    return auto_outline(img)

def paint_sand_golem(cell=96, pose="idle"):
    """Sand Golem: blocky stone body, glowing core, crack details."""
    img = _boss_canvas(cell)
    d = ImageDraw.Draw(img)
    # legs: thick stumps
    vgrad_fill(d, (28, 66, 44, 88), C("sand"), C("sand_d"), C("sandstone"))
    vgrad_fill(d, (52, 66, 68, 88), C("sand"), C("sand_d"), C("sandstone"))
    # torso: huge block with 3-band shading
    vgrad_fill(d, (18, 18, 78, 68), C("sand"), C("sand_d"), C("sandstone"))
    # carved cracks
    for pts in ([(30, 26), (34, 34), (30, 44)], [(58, 24), (54, 36), (60, 48)],
                [(40, 52), (46, 58), (42, 66)]):
        for i in range(len(pts) - 1):
            d.line([pts[i], pts[i + 1]], fill=C("sandstone"))
    # glowing orange core (heart)
    d.ellipse((42, 36, 54, 48), fill=C("orange_d"))
    d.ellipse((44, 38, 52, 46), fill=C("orange"))
    d.ellipse((46, 40, 50, 44), fill=C("yellow"))
    # shoulders / arms
    vgrad_fill(d, (4, 20, 18, 60), C("sand"), C("sand_d"), C("sandstone"))
    vgrad_fill(d, (78, 20, 92, 60), C("sand"), C("sand_d"), C("sandstone"))
    if pose == "idle":
        d.rectangle((4, 56, 18, 64), fill=C("sandstone"))
        d.rectangle((78, 56, 92, 64), fill=C("sandstone"))
    else:
        # arm raised, fist glowing with charge
        vgrad_fill(d, (78, 4, 92, 24), C("sand"), C("sand_d"), C("sandstone"))
        d.ellipse((79, 2, 91, 10), fill=C("orange"))
        d.ellipse((82, 3, 88, 7), fill=C("yellow"))
    # head: small block with deep-set glowing eyes
    vgrad_fill(d, (34, 4, 62, 18), C("sand"), C("sand_d"), C("sandstone"))
    d.rectangle((38, 9, 58, 11), fill=C("ink"))
    d.ellipse((41, 8, 46, 12), fill=C("orange"))
    d.ellipse((50, 8, 55, 12), fill=C("orange"))
    px_set(img, 43, 9, C("yellow"))
    px_set(img, 52, 9, C("yellow"))
    # rune band on chest
    for x in range(34, 62, 6):
        d.point((x, 30), fill=C("gold_d"))
    gloss(img, 24, 22, 3, 2)
    return auto_outline(img)

def paint_frost_giant(cell=96, pose="idle"):
    """Frost Giant: icy hulk, ice crown, frozen beard, glowing blue eyes."""
    img = _boss_canvas(cell)
    d = ImageDraw.Draw(img)
    # legs
    vgrad_fill(d, (30, 62, 44, 88), C("ice"), C("ice_d"), C("blue_d"))
    vgrad_fill(d, (52, 62, 66, 88), C("ice"), C("ice_d"), C("blue_d"))
    # massive torso
    vgrad_fill(d, (22, 20, 74, 64), C("ice"), C("ice_d"), C("blue_d"))
    # frozen chest ridges
    for (bx, by, bw) in [(32, 34, 10), (44, 30, 12), (56, 38, 8)]:
        d.polygon([(bx, by + bw), (bx + bw // 2, by), (bx + bw, by + bw)], fill=C("white", 190))
    # shoulders
    vgrad_fill(d, (8, 18, 24, 42), C("ice"), C("ice_d"), C("blue_d"))
    vgrad_fill(d, (72, 18, 88, 42), C("ice"), C("ice_d"), C("blue_d"))
    # arms + frozen fists
    vgrad_fill(d, (10, 40, 22, 60), C("ice_d"), C("ice_d"), C("blue_d"))
    vgrad_fill(d, (74, 40, 86, 60), C("ice_d"), C("ice_d"), C("blue_d"))
    if pose == "attack":
        # both fists raised, glowing with frost charge
        vgrad_fill(d, (6, 4, 22, 18), C("ice"), C("ice_d"), C("blue_d"))
        vgrad_fill(d, (74, 4, 90, 18), C("ice"), C("ice_d"), C("blue_d"))
        d.ellipse((8, 2, 20, 8), fill=C("blue"))
        d.ellipse((76, 2, 88, 8), fill=C("blue"))
    # head
    vgrad_fill(d, (34, 2, 62, 22), C("ice"), C("ice_d"), C("blue_d"))
    # glowing eyes
    d.rectangle((38, 8, 58, 10), fill=C("ink"))
    d.ellipse((40, 7, 46, 11), fill=C("blue"))
    d.ellipse((50, 7, 56, 11), fill=C("blue"))
    px_set(img, 43, 8, C("white"))
    px_set(img, 53, 8, C("white"))
    # frozen beard
    for bx in range(38, 58, 4):
        d.polygon([(bx, 14), (bx + 2, 22), (bx + 4, 14)], fill=C("white", 210))
    # ice crown spikes
    for (cx, ch) in [(38, 10), (44, 16), (48, 12), (54, 16), (58, 10)]:
        d.polygon([(cx - 2, 2), (cx, 2 - ch), (cx + 2, 2)], fill=C("white"))
    # breath mist in idle
    if pose == "idle":
        for i in range(4):
            d.ellipse((66 + i * 6, 12 + i, 70 + i * 6, 16 + i), fill=C("ice_d", 120))
    gloss(img, 30, 24, 3, 2)
    return auto_outline(img)

def paint_ancient_dragon(cell=128, pose="idle"):
    """Ancient Dragon: long neck, wings, spikes, glowing eyes + mouth fire."""
    img = _boss_canvas(cell)
    d = ImageDraw.Draw(img)
    k = cell / 128.0
    # wings behind (dark red membranes + bone fingers)
    for side, sgn in ((0, -1), (1, 1)):
        x0 = 56
        pts = [(x0, 48), (x0 + sgn * 26, 16), (x0 + sgn * 58, 10),
               (x0 + sgn * 52, 40), (x0 + sgn * 30, 42), (x0 + sgn * 40, 58)]
        d.polygon(pts, fill=C("red_d"))
        inner = [(x0, 48), (x0 + sgn * 24, 24), (x0 + sgn * 46, 20),
                 (x0 + sgn * 38, 42), (x0 + sgn * 22, 44)]
        d.polygon(inner, fill=C("red"))
        for i in range(1, 4):
            d.line([(x0, 44 + i * 2), (x0 + sgn * (14 + i * 12), 14 + i * 6)], fill=C("orange_d"), width=2)
    # tail curling right
    d.polygon([(60, 78), (86, 84), (112, 72), (120, 56), (112, 52), (96, 62), (78, 68), (60, 70)], fill=C("orange_d"))
    d.polygon([(62, 76), (88, 80), (108, 68), (114, 57), (108, 55), (94, 64)], fill=C("orange_d"))
    # body: 3-band scaled belly
    vgrad_fill(d, (36, 48, 92, 84), C("orange"), C("orange_d"), C("red_d"))
    for by in range(56, 84, 6):
        for bx in range(42, 88, 8):
            d.ellipse((bx, by, bx + 6, by + 4), fill=C("gold_d"))
            d.ellipse((bx + 1, by, bx + 5, by + 2), fill=C("gold"))
    # legs
    vgrad_fill(d, (44, 82, 58, 100), C("orange"), C("orange_d"), C("red_d"))
    vgrad_fill(d, (70, 82, 84, 100), C("orange"), C("orange_d"), C("red_d"))
    for tx in range(44, 56, 3):
        d.polygon([(tx, 100), (tx + 2, 104), (tx + 4, 100)], fill=C("gold_d"))
    # long neck + head
    vgrad_fill(d, (40, 14, 56, 52), C("orange"), C("orange_d"), C("red_d"))
    # neck spikes
    for ny in range(18, 50, 6):
        d.polygon([(40, ny), (34, ny + 4), (40, ny + 6)], fill=C("gold_d"))
    # head
    vgrad_fill(d, (28, 2, 58, 18), C("orange"), C("orange_d"), C("red_d"))
    # glowing eyes (deep sockets + ember)
    d.rectangle((32, 6, 44, 8), fill=C("ink"))
    d.rectangle((48, 6, 56, 8), fill=C("ink"))
    d.ellipse((34, 5, 38, 9), fill=C("yellow"))
    d.ellipse((50, 5, 54, 9), fill=C("yellow"))
    px_set(img, 36, 6, C("white"))
    px_set(img, 52, 6, C("white"))
    # horns
    d.polygon([(30, 2), (22, -2), (26, 6)], fill=C("cream"))
    d.polygon([(56, 2), (64, -2), (60, 6)], fill=C("cream"))
    # jaw + fire breath
    d.polygon([(30, 14), (58, 14), (58, 18), (30, 18)], fill=C("orange_d"))
    for tx in range(32, 56, 4):
        d.polygon([(tx, 18), (tx + 2, 22), (tx + 4, 18)], fill=C("cream"))
    if pose == "attack":
        # fire breath jet to the left
        for i in range(10):
            r = 4 + i * 1.2
            cx = 26 - i * 6
            cy = 12
            d.ellipse((cx - r, cy - r * 0.7, cx + r, cy + r * 0.7),
                      fill=rgb("#f28d35", max(30, 220 - i * 20)))
            if i < 4:
                d.ellipse((cx - r * 0.4, cy - r * 0.4, cx + r * 0.4, cy + r * 0.4),
                          fill=rgb("#f7e26b", 230))
    gloss(img, 48, 52, 3, 2)
    return auto_outline(img)
