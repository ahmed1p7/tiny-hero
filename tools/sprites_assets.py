"""Tiny Hero - icons, VFX textures, props, grounds (procedural + pixel maps)."""
from PIL import Image, ImageDraw, ImageFilter
import random
from sprites_core import C, rgb, from_map, auto_outline, PALETTE, stable_hash

def canvas(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))

def draw_icon(fn, w=16, h=16, outline=True):
    """Decorate an image-producing fn: build, outline, return."""
    img = fn(canvas(w, h), ImageDraw.Draw(canvas(w, h)))
    if outline:
        img = auto_outline(img)
    return img

# ---------------- VFX textures ----------------

def vfx_slash():
    img = canvas(24, 24)
    d = ImageDraw.Draw(img)
    # crescent arc
    d.arc((2, 2, 21, 21), 210, 330, fill=C("white"), width=3)
    d.arc((4, 4, 19, 19), 215, 325, fill=C("yellow"), width=2)
    return img

def vfx_wave():
    img = canvas(24, 16)
    d = ImageDraw.Draw(img)
    d.polygon([(0, 8), (4, 2), (20, 2), (24, 8), (20, 6), (4, 6)], fill=C("steel"))
    d.polygon([(3, 8), (6, 4), (18, 4), (21, 8)], fill=C("white"))
    d.line([(2, 10), (22, 10)], fill=C("steel_d"))
    return auto_outline(img)

def vfx_arrow():
    img = canvas(12, 4)
    d = ImageDraw.Draw(img)
    d.rectangle((1, 1, 9, 2), fill=C("wood"))
    d.polygon([(9, 0), (12, 2), (9, 4), (9, 3)], fill=C("steel"))
    d.point((2, 0), fill=C("wood_d"))
    d.rectangle((0, 0, 1, 3), fill=C("white"))
    return auto_outline(img)

def vfx_fireball():
    img = canvas(10, 10)
    d = ImageDraw.Draw(img)
    d.ellipse((1, 1, 8, 8), fill=C("orange"))
    d.ellipse((3, 3, 6, 6), fill=C("yellow"))
    d.polygon([(4, 0), (6, 1), (5, 2)], fill=C("orange_d"))
    return auto_outline(img)

def vfx_meteor():
    img = canvas(12, 12)
    d = ImageDraw.Draw(img)
    d.ellipse((2, 2, 9, 9), fill=C("rock"))
    d.ellipse((3, 3, 6, 6), fill=C("orange"))
    d.polygon([(0, 0), (5, 2), (2, 5)], fill=C("orange_d"))
    d.point((8, 4), fill=C("yellow"))
    return auto_outline(img)

def vfx_bolt():
    import math
    img = canvas(8, 24)
    d = ImageDraw.Draw(img)
    pts = [(5, 0), (2, 7), (5, 8), (2, 15), (5, 16), (3, 24)]
    for i in range(len(pts) - 1):
        d.line([pts[i], pts[i + 1]], fill=C("ice"), width=2)
    d.line([(5, 0), (3, 7)], fill=C("white"))
    return img

def vfx_orb():
    img = canvas(8, 8)
    d = ImageDraw.Draw(img)
    d.ellipse((0, 0, 7, 7), fill=C("teal"))
    d.point((2, 2), fill=C("white"))
    d.arc((0, 0, 7, 7), 180, 360, fill=C("ice"))
    return auto_outline(img)

def vfx_axe():
    img = canvas(14, 14)
    d = ImageDraw.Draw(img)
    d.line([(3, 13), (11, 2)], fill=C("wood"), width=2)
    d.polygon([(9, 0), (14, 3), (12, 8), (8, 5)], fill=C("steel"))
    d.polygon([(10, 1), (12, 2), (11, 4)], fill=C("white"))
    return auto_outline(img)

def vfx_ring(size=48, color="ice_d", width=4, soft=True):
    img = canvas(size, size)
    d = ImageDraw.Draw(img)
    m = size // 2
    d.ellipse((2, 2, size - 3, size - 3), outline=C(color), width=width)
    if soft:
        img = img.filter(ImageFilter.GaussianBlur(0.6))
    return img

def vfx_pool():
    img = canvas(20, 20)
    d = ImageDraw.Draw(img)
    d.ellipse((0, 3, 19, 17), fill=rgb("#5a9e3c", 130))
    d.ellipse((3, 6, 14, 13), fill=rgb("#8ec548", 120))
    d.ellipse((5, 7, 9, 10), fill=rgb("#8ec548", 190))
    return img

def vfx_bone():
    img = canvas(10, 6)
    d = ImageDraw.Draw(img)
    d.rectangle((2, 2, 7, 3), fill=C("white"))
    d.ellipse((0, 1, 2, 3), fill=C("white"))
    d.ellipse((7, 2, 9, 4), fill=C("white"))
    return auto_outline(img)

def vfx_spit():
    img = canvas(6, 6)
    d = ImageDraw.Draw(img)
    d.ellipse((0, 0, 5, 5), fill=C("purple"))
    d.point((2, 1), fill=C("white"))
    return auto_outline(img)

def vfx_spark():
    img = canvas(5, 5)
    d = ImageDraw.Draw(img)
    d.polygon([(2, 0), (4, 2), (2, 4), (0, 2)], fill=C("white"))
    d.point((2, 2), fill=C("yellow"))
    return img

def glow_ring():
    img = canvas(48, 48)
    d = ImageDraw.Draw(img)
    d.ellipse((4, 4, 43, 43), outline=rgb("#f7d154", 130), width=3)
    d.ellipse((8, 8, 39, 39), outline=rgb("#f7d154", 90), width=2)
    return img.filter(ImageFilter.GaussianBlur(1.0))

def warn_ring():
    """Red pulsing danger decal for boss telegraphs (dash lines / blast zones)."""
    img = canvas(64, 16)
    d = ImageDraw.Draw(img)
    d.ellipse((2, 2, 61, 13), fill=rgb("#d94a4a", 70))
    d.ellipse((8, 5, 55, 10), fill=rgb("#d94a4a", 60))
    return img.filter(ImageFilter.GaussianBlur(0.6))

def warn_zone():
    """Round red danger zone decal (radial bursts / shockwaves)."""
    img = canvas(64, 64)
    d = ImageDraw.Draw(img)
    d.ellipse((2, 2, 61, 61), outline=rgb("#d94a4a", 150), width=3)
    d.ellipse((10, 10, 53, 53), outline=rgb("#d94a4a", 90), width=2)
    d.ellipse((22, 22, 41, 41), fill=rgb("#d94a4a", 60))
    return img.filter(ImageFilter.GaussianBlur(0.7))

def light_gradient():
    size = 128
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for r in range(size // 2, 0, -2):
        alpha = int(255 * (1.0 - r / (size / 2)))
        d.ellipse((size // 2 - r, size // 2 - r, size // 2 + r - 1, size // 2 + r - 1), fill=(255, 240, 200, alpha))
    return img.filter(ImageFilter.GaussianBlur(2.0))

def joystick():
    base = canvas(96, 96)
    d = ImageDraw.Draw(base)
    d.ellipse((4, 4, 91, 91), outline=rgb("#f7f3e8", 120), width=4)
    d.ellipse((12, 12, 83, 83), outline=rgb("#f7f3e8", 50), width=2)
    knob = canvas(48, 48)
    d2 = ImageDraw.Draw(knob)
    d2.ellipse((2, 2, 45, 45), fill=rgb("#55436e", 220))
    d2.ellipse((6, 6, 41, 41), outline=rgb("#f7f3e8", 200), width=3)
    return base, knob

# ---------------- pixel-mapped icons ----------------

ICON_MAPS = {}

def _map_icon(rows, colors):
    return lambda img, d: from_map(rows, colors)

def icon_images():
    """All ability + ui icons as dict name->Image."""
    out = {}
    # sword (diagonal blade, gold guard)
    sword = canvas(16, 16)
    d = ImageDraw.Draw(sword)
    for i in range(8):
        d.point((4 + i, 11 - i), fill=C("steel"))
        d.point((5 + i, 11 - i), fill=C("steel"))
        d.point((4 + i, 10 - i), fill=C("white"))
    d.rectangle((2, 12, 3, 13), fill=C("gold"))
    d.point((1, 13), fill=C("wood"))
    d.point((2, 14), fill=C("wood"))
    out["icon_sword"] = auto_outline(sword)

    wave = out["icon_sword"].copy()
    dw = ImageDraw.Draw(wave)
    dw.ellipse((8, 8, 15, 15), outline=C("steel_d"), width=2)
    out["icon_sword_ev"] = wave

    fire = canvas(16, 16)
    d = ImageDraw.Draw(fire)
    d.ellipse((4, 4, 11, 11), fill=C("orange"))
    d.ellipse((6, 6, 9, 9), fill=C("yellow"))
    d.polygon([(7, 0), (10, 3), (8, 5)], fill=C("orange"))
    out["icon_fireball"] = auto_outline(fire)

    meteor = canvas(16, 16)
    d = ImageDraw.Draw(meteor)
    d.ellipse((4, 4, 11, 11), fill=C("rock"))
    d.ellipse((6, 6, 8, 8), fill=C("orange"))
    for i in range(4):
        d.line([(13 - i, 1 + i), (15 - i, 3 + i)], fill=C("orange_d"))
    out["icon_fireball_ev"] = auto_outline(meteor)

    arrows = canvas(16, 16)
    d = ImageDraw.Draw(arrows)
    d.line([(2, 14), (12, 4)], fill=C("wood"), width=2)
    d.polygon([(12, 2), (15, 5), (11, 6)], fill=C("steel"))
    d.line([(5, 14), (13, 6)], fill=C("wood"), width=1)
    out["icon_arrows"] = auto_outline(arrows)

    storm = canvas(16, 16)
    d = ImageDraw.Draw(storm)
    for ang_lines in [(2, 14, 12, 4), (2, 6, 12, 2), (6, 14, 14, 10)]:
        d.line([ang_lines[0], ang_lines[1]], fill=C("wood"), width=1)
    out["icon_arrows_ev"] = auto_outline(storm)

    bolt = canvas(16, 16)
    d = ImageDraw.Draw(bolt)
    d.line([(9, 0), (5, 7), (9, 7), (4, 15)], fill=C("yellow"), width=2)
    out["icon_lightning"] = auto_outline(bolt)

    bolts = canvas(16, 16)
    d = ImageDraw.Draw(bolts)
    d.line([(9, 0), (5, 7), (9, 7), (4, 15)], fill=C("yellow"), width=2)
    d.line([(12, 2), (8, 9), (12, 9), (7, 15)], fill=C("ice"), width=2)
    out["icon_lightning_ev"] = auto_outline(bolts)

    orb = canvas(16, 16)
    d = ImageDraw.Draw(orb)
    d.ellipse((3, 5, 12, 14), fill=C("teal"))
    d.point((5, 7), fill=C("white"))
    out["icon_orbit"] = auto_outline(orb)

    orbs4 = canvas(16, 16)
    d = ImageDraw.Draw(orbs4)
    for pos in [(2, 2), (10, 2), (2, 10), (10, 10)]:
        d.ellipse((pos[0], pos[1], pos[0] + 4, pos[1] + 4), fill=C("gold"))
    out["icon_orbit_ev"] = auto_outline(orbs4)

    axe = canvas(16, 16)
    d = ImageDraw.Draw(axe)
    d.line([(4, 14), (12, 4)], fill=C("wood"), width=2)
    d.polygon([(10, 1), (15, 5), (12, 9)], fill=C("steel"))
    out["icon_axe"] = auto_outline(axe)

    axes2 = canvas(16, 16)
    d = ImageDraw.Draw(axes2)
    d.line([(2, 12), (12, 4)], fill=C("wood"), width=2)
    d.line([(2, 4), (12, 12)], fill=C("wood"), width=2)
    d.polygon([(10, 1), (14, 4), (11, 7)], fill=C("steel"))
    d.polygon([(10, 15), (14, 12), (11, 9)], fill=C("steel"))
    out["icon_axe_ev"] = auto_outline(axes2)

    ice = canvas(16, 16)
    d = ImageDraw.Draw(ice)
    for ang in (0, 60, 120):
        import math
        for r1 in range(2, 7):
            x = 8 + r1 * math.cos(math.radians(ang * 3))
            y = 8 + r1 * math.sin(math.radians(ang * 3))
            d.point((int(x), int(y)), fill=C("ice"))
    out["icon_ice"] = auto_outline(ice)

    crystal = canvas(16, 16)
    d = ImageDraw.Draw(crystal)
    d.polygon([(8, 1), (13, 8), (8, 15), (3, 8)], fill=C("ice"))
    d.polygon([(8, 3), (11, 8), (8, 12), (5, 8)], fill=C("ice_d"))
    out["icon_ice_ev"] = auto_outline(crystal)

    poison = canvas(16, 16)
    d = ImageDraw.Draw(poison)
    d.polygon([(8, 2), (12, 8), (8, 14), (4, 8)], fill=C("green_d"))
    d.point((7, 6), fill=C("green"))
    out["icon_poison"] = auto_outline(poison)

    plague = canvas(16, 16)
    d = ImageDraw.Draw(plague)
    d.ellipse((3, 6, 12, 15), fill=C("green_d"))
    d.ellipse((5, 3, 10, 8), fill=C("steel"))
    d.point((6, 5), fill=C("ink"))
    d.point((9, 5), fill=C("ink"))
    out["icon_poison_ev"] = auto_outline(plague)

    # passives
    might = canvas(16, 16)
    d = ImageDraw.Draw(might)
    d.polygon([(3, 10), (8, 2), (13, 10), (10, 10), (10, 14), (6, 14), (6, 10)], fill=C("red"))
    d.point((8, 5), fill=C("white"))
    out["icon_p_might"] = auto_outline(might)

    haste = canvas(16, 16)
    d = ImageDraw.Draw(haste)
    d.polygon([(3, 1), (12, 1), (12, 6), (7, 6), (7, 8), (11, 8), (11, 12), (7, 12), (7, 15), (3, 15)], fill=C("gold"))
    out["icon_p_haste"] = auto_outline(haste)

    boots = canvas(16, 16)
    d = ImageDraw.Draw(boots)
    d.rectangle((4, 2, 8, 10), fill=C("wood"))
    d.polygon([(3, 10), (12, 10), (12, 13), (3, 13)], fill=C("wood_d"))
    d.line([(3, 12), (12, 12)], fill=C("gold"))
    out["icon_p_boots"] = auto_outline(boots)

    heart = canvas(16, 16)
    d = ImageDraw.Draw(heart)
    d.ellipse((2, 3, 7, 8), fill=C("red"))
    d.ellipse((8, 3, 13, 8), fill=C("red"))
    d.polygon([(3, 6), (12, 6), (8, 13)], fill=C("red"))
    d.point((5, 5), fill=C("white"))
    out["icon_p_vitality"] = auto_outline(heart)

    regen = canvas(16, 16)
    d = ImageDraw.Draw(regen)
    d.ellipse((2, 4, 7, 9), fill=C("green"))
    d.ellipse((8, 4, 13, 9), fill=C("green"))
    d.polygon([(3, 7), (12, 7), (8, 14)], fill=C("green"))
    d.rectangle((7, 5, 8, 11), fill=C("white"))
    d.rectangle((5, 7, 10, 8), fill=C("white"))
    out["icon_p_regen"] = auto_outline(regen)

    magnet = canvas(16, 16)
    d = ImageDraw.Draw(magnet)
    d.arc((3, 3, 12, 12), 180, 360, fill=C("red"), width=3)
    d.rectangle((3, 8, 5, 13), fill=C("red"))
    d.rectangle((10, 8, 12, 13), fill=C("red"))
    d.rectangle((3, 12, 5, 13), fill=C("steel"))
    d.rectangle((10, 12, 12, 13), fill=C("steel"))
    out["icon_p_magnet"] = auto_outline(magnet)

    area = canvas(16, 16)
    d = ImageDraw.Draw(area)
    d.ellipse((3, 3, 12, 12), outline=C("purple"), width=2)
    d.ellipse((5, 5, 10, 10), outline=C("purple_d"), width=1)
    out["icon_p_area"] = auto_outline(area)

    luck = canvas(16, 16)
    d = ImageDraw.Draw(luck)
    for pos in [(4, 4), (8, 4), (4, 8), (8, 8)]:
        d.ellipse((pos[0], pos[1], pos[0] + 4, pos[1] + 4), fill=C("green"))
    d.rectangle((7, 8, 8, 13), fill=C("green_d"))
    out["icon_p_luck"] = auto_outline(luck)

    # ultimates
    whirl = canvas(16, 16)
    d = ImageDraw.Draw(whirl)
    d.arc((2, 2, 13, 13), 0, 300, fill=C("steel"), width=2)
    d.arc((5, 5, 10, 10), 0, 300, fill=C("white"), width=1)
    out["icon_ult_whirl"] = auto_outline(whirl)

    ult_meteor = canvas(16, 16)
    d = ImageDraw.Draw(ult_meteor)
    d.ellipse((4, 6, 11, 13), fill=C("orange"))
    d.ellipse((6, 8, 9, 11), fill=C("yellow"))
    d.line([(13, 0), (10, 5)], fill=C("orange_d"))
    d.line([(14, 2), (11, 6)], fill=C("orange_d"))
    out["icon_ult_meteor"] = auto_outline(ult_meteor)

    rain = canvas(16, 16)
    d = ImageDraw.Draw(rain)
    for x in (4, 8, 12):
        d.line([(x, 2), (x, 13)], fill=C("steel"))
        d.polygon([(x - 1, 12), (x + 1, 12), (x, 15)], fill=C("steel"))
    out["icon_ult_rain"] = auto_outline(rain)

    reroll = canvas(16, 16)
    d = ImageDraw.Draw(reroll)
    d.arc((2, 2, 13, 13), 20, 300, fill=C("blue"), width=2)
    d.polygon([(11, 1), (15, 4), (10, 5)], fill=C("blue_d"))
    out["icon_reroll"] = auto_outline(reroll)

    # gems / coin / chest
    gem = canvas(16, 16)
    d = ImageDraw.Draw(gem)
    d.polygon([(8, 2), (13, 7), (8, 13), (3, 7)], fill=C("blue"))
    d.polygon([(8, 4), (11, 7), (8, 10), (5, 7)], fill=C("ice"))
    d.line([(5, 5), (8, 3)], fill=C("white"))
    out["gem"] = auto_outline(gem)

    gem_mid = canvas(16, 16)
    d = ImageDraw.Draw(gem_mid)
    d.polygon([(8, 2), (13, 7), (8, 13), (3, 7)], fill=C("purple"))
    d.polygon([(8, 4), (11, 7), (8, 10), (5, 7)], fill=C("pink"))
    out["gem_mid"] = auto_outline(gem_mid)

    gem_big = canvas(16, 16)
    d = ImageDraw.Draw(gem_big)
    d.polygon([(8, 1), (14, 7), (8, 14), (2, 7)], fill=C("gold"))
    d.polygon([(8, 3), (11, 7), (8, 11), (5, 7)], fill=C("yellow"))
    out["gem_big"] = auto_outline(gem_big)

    coin = canvas(16, 16)
    d = ImageDraw.Draw(coin)
    d.ellipse((2, 2, 13, 13), fill=C("gold"))
    d.ellipse((4, 4, 11, 11), outline=C("gold_d"), width=2)
    d.rectangle((7, 5, 8, 10), fill=C("gold_d"))
    out["coin"] = auto_outline(coin)

    chest = canvas(16, 16)
    d = ImageDraw.Draw(chest)
    d.rectangle((1, 5, 14, 14), fill=C("wood"))
    d.rectangle((1, 2, 14, 5), fill=C("wood_d"))
    d.rectangle((1, 8, 14, 9), fill=C("gold"))
    d.rectangle((6, 6, 9, 11), fill=C("gold_d"))
    d.point((7, 8), fill=C("white"))
    out["chest"] = auto_outline(chest)

    return out

# ---------------- props ----------------

def prop_images():
    out = {}
    tree = canvas(28, 36)
    d = ImageDraw.Draw(tree)
    d.ellipse((2, 0, 25, 22), fill=C("green_d"))
    d.ellipse((6, 4, 18, 16), fill=C("green"))
    d.ellipse((10, 2, 16, 8), fill=rgb("#8ec548", 200))
    d.rectangle((12, 20, 16, 33), fill=C("wood"))
    d.ellipse((4, 30, 24, 34), fill=rgb("#55436e", 80))
    out["prop_tree"] = auto_outline(tree)

    tree2 = canvas(22, 30)
    d = ImageDraw.Draw(tree2)
    d.polygon([(10, 0), (19, 14), (10, 22), (1, 14)], fill=C("green_dd"))
    d.polygon([(10, 5), (15, 14), (10, 18), (5, 14)], fill=C("green_d"))
    d.rectangle((9, 22, 13, 28), fill=C("wood"))
    out["prop_tree2"] = auto_outline(tree2)

    rock = canvas(18, 12)
    d = ImageDraw.Draw(rock)
    d.polygon([(1, 11), (3, 3), (9, 1), (15, 5), (17, 11)], fill=C("rock"))
    d.polygon([(4, 4), (9, 2), (12, 5), (7, 7)], fill=rgb("#b7b3c4", 200))
    out["prop_rock"] = auto_outline(rock)

    rock2 = canvas(14, 10)
    d = ImageDraw.Draw(rock2)
    d.polygon([(1, 9), (3, 3), (7, 1), (11, 5), (13, 9)], fill=C("rock_d"))
    d.point((5, 4), fill=C("rock"))
    out["prop_rock2"] = auto_outline(rock2)

    bush = canvas(16, 12)
    d = ImageDraw.Draw(bush)
    d.ellipse((1, 4, 14, 11), fill=C("green_d"))
    d.ellipse((4, 2, 11, 8), fill=C("green"))
    d.point((6, 4), fill=rgb("#8ec548", 220))
    out["prop_bush"] = auto_outline(bush)

    flower_r = canvas(6, 6)
    d = ImageDraw.Draw(flower_r)
    d.point((2, 2), fill=C("red"))
    d.point((3, 2), fill=C("red"))
    d.point((2, 3), fill=C("red_d"))
    d.point((3, 3), fill=C("yellow"))
    d.point((3, 4), fill=C("green_d"))
    out["prop_flower_r"] = auto_outline(flower_r)

    flower_b = canvas(6, 6)
    d = ImageDraw.Draw(flower_b)
    d.point((2, 2), fill=C("blue"))
    d.point((3, 2), fill=C("blue"))
    d.point((2, 3), fill=C("blue_d"))
    d.point((3, 3), fill=C("white"))
    d.point((3, 4), fill=C("green_d"))
    out["prop_flower_b"] = auto_outline(flower_b)

    tuft = canvas(12, 6)
    d = ImageDraw.Draw(tuft)
    for i, x in enumerate((1, 4, 7, 10)):
        d.line([(x, 5), (x - 1, 1)], fill=C("green_d"))
        d.point((x - 1, 1), fill=C("green"))
    out["prop_tuft"] = tuft

    cactus = canvas(12, 24)
    d = ImageDraw.Draw(cactus)
    d.rectangle((4, 4, 8, 22), fill=C("green_d"))
    d.rectangle((1, 10, 4, 13), fill=C("green"))
    d.rectangle((8, 14, 11, 17), fill=C("green"))
    d.point((6, 5), fill=C("green"))
    out["prop_cactus"] = auto_outline(cactus)

    cactus2 = canvas(10, 18)
    d = ImageDraw.Draw(cactus2)
    d.rectangle((3, 3, 6, 16), fill=C("green_dd"))
    d.rectangle((1, 7, 3, 9), fill=C("green_d"))
    out["prop_cactus2"] = auto_outline(cactus2)

    deadtree = canvas(22, 28)
    d = ImageDraw.Draw(deadtree)
    d.rectangle((10, 14, 12, 27), fill=C("wood_d"))
    d.line([(10, 14), (3, 4)], fill=C("wood_d"), width=2)
    d.line([(12, 14), (19, 6)], fill=C("wood_d"), width=2)
    d.line([(11, 10), (16, 2)], fill=C("wood_d"), width=1)
    out["prop_deadtree"] = auto_outline(deadtree)

    pike = canvas(10, 22)
    d = ImageDraw.Draw(pike)
    d.polygon([(5, 0), (8, 6), (6, 6), (6, 21), (4, 21), (4, 6), (2, 6)], fill=C("ice"))
    d.polygon([(5, 2), (6, 5), (4, 5)], fill=C("white"))
    out["prop_icepike"] = auto_outline(pike)

    pike2 = canvas(8, 30)
    d = ImageDraw.Draw(pike2)
    d.polygon([(4, 0), (6, 5), (5, 5), (5, 29), (3, 29), (3, 5), (2, 5)], fill=C("ice_d"))
    out["prop_icepike2"] = auto_outline(pike2)

    crystal = canvas(10, 14)
    d = ImageDraw.Draw(crystal)
    d.polygon([(5, 0), (9, 7), (5, 13), (1, 7)], fill=C("blue"))
    d.polygon([(5, 2), (7, 7), (5, 10), (3, 7)], fill=C("ice"))
    out["prop_crystal"] = auto_outline(crystal)

    bones = canvas(16, 8)
    d = ImageDraw.Draw(bones)
    d.ellipse((2, 1, 5, 4), fill=C("steel"))
    d.ellipse((9, 3, 12, 6), fill=C("steel"))
    d.line([(4, 3), (10, 5)], fill=C("steel_d"))
    out["prop_skullpile"] = auto_outline(bones)

    return out

# ---------------- grounds ----------------

GROUND_SPECS = {
    "forest": {
        "variants": ["green_dd", "green_d", "green", "green"],
        "weights": [30, 30, 20, 20],
        "speckles": ["green", "green_dd", "gold_d"],
        "puddles": 3,
    },
    "desert": {
        "variants": ["sand", "sand_d", "sandstone", "sand"],
        "weights": [40, 25, 15, 20],
        "speckles": ["sand_d", "sandstone", "gold_d"],
        "puddles": 0,
    },
    "ice": {
        "variants": ["ice_d", "ice", "blue_d", "ice_d"],
        "weights": [30, 30, 10, 30],
        "speckles": ["ice", "white", "navy"],
        "puddles": 2,
    },
}

def generate_ground(map_id, size=1920, tile=24, seed=7):
    spec = GROUND_SPECS[map_id]
    rng = random.Random(seed + stable_hash(map_id) % 1000)
    img = Image.new("RGBA", (size, size))
    d = ImageDraw.Draw(img)
    n = size // tile
    for ty in range(n):
        for tx in range(n):
            r = rng.random() * 100
            acc = 0
            variant = spec["variants"][0]
            for i, w in enumerate(spec["weights"]):
                acc += w
                if r < acc:
                    variant = spec["variants"][i]
                    break
            base = C(variant)
            # subtle per-tile brightness jitter
            jit = rng.randint(-8, 8)
            col = (max(0, base[0] + jit), max(0, base[1] + jit), max(0, base[2] + jit), 255)
            d.rectangle((tx * tile, ty * tile, tx * tile + tile - 1, ty * tile + tile - 1), fill=col)
            # speckles
            for _ in range(rng.randint(0, 3)):
                sx = tx * tile + rng.randint(2, tile - 3)
                sy = ty * tile + rng.randint(2, tile - 3)
                d.point((sx, sy), fill=C(spec["speckles"][rng.randint(0, len(spec["speckles"]) - 1)]))
            # grass blade tufts for forest
            if map_id == "forest" and rng.random() < 0.12:
                bx = tx * tile + rng.randint(4, tile - 4)
                by = ty * tile + rng.randint(4, tile - 4)
                d.line([(bx, by), (bx - 1, by - 4)], fill=C("green"))
                d.line([(bx + 2, by), (bx + 3, by - 3)], fill=C("green_d"))
    # puddles (visual only)
    for i in range(spec["puddles"]):
        cx, cy = rng.randint(200, size - 200), rng.randint(200, size - 200)
        rw, rh = rng.randint(40, 90), rng.randint(24, 50)
        d.ellipse((cx - rw, cy - rh, cx + rw, cy + rh), fill=rgb("#2e5f8a", 255))
        d.ellipse((cx - rw + 4, cy - rh + 4, cx + rw - 4, cy + rh - 4), fill=rgb("#4a90d9", 255))
        d.ellipse((cx - rw // 3, cy - rh // 3, cx + rw // 3, cy + rh // 3), fill=rgb("#7ec4e8", 230))
    # darker border ring
    border = 24
    for t in range(12):
        shade = int(6 * t / 12) + 10
        overlay = (28, 22, 46, 26)
        d.rectangle((t * 24, t * 24, size - 1 - t * 24, size - 1 - t * 24), outline=rgb("#3a2e4f", 40), width=24)
    return img

def map_thumbs():
    out = {}
    specs = {
        "forest": ("green_d", "green", "prop_tree"),
        "desert": ("sand", "sand_d", "prop_cactus"),
        "ice": ("ice_d", "ice", "prop_icepike"),
    }
    for mid, (base, light, _) in specs.items():
        img = canvas(48, 32)
        d = ImageDraw.Draw(img)
        d.rectangle((0, 0, 47, 31), fill=C(base))
        rng = random.Random(stable_hash(mid) % 999)
        for _ in range(40):
            d.point((rng.randint(1, 46), rng.randint(1, 30)), fill=C(light))
        for _ in range(5):
            x0 = rng.randint(2, 40)
            y0 = rng.randint(2, 24)
            d.ellipse((x0, y0, x0 + 4, y0 + 4), fill=rgb("#3a2e4f", 90))
        d.rectangle((0, 0, 47, 31), outline=C("ink"), width=2)
        out[mid] = img
    return out
