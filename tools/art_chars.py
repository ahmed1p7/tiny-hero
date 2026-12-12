"""Chaos Stone - 4 playable heroes, chibi 16px sheets (8x3 = 128x48).

Sheet layout (SpriteDB anims reference these):
  row 0: idle 0-3 | attack 4-5 | hurt 6-7
  row 1: walk 0-7
  row 2: roll 0-3 | dead 4-5 | skill 6-7
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_core import *

CELL = 16
SHEET_W, SHEET_H = 8 * CELL, 3 * CELL

HEROES = {
    "knight":   dict(skin=SKIN, hair=SILVER, hair_dark=SILVER_D, suit=BLUE, suit_d=BLUE_D,
                     trim=GOLD, kind="helmet", plume=RED),
    "ranger":   dict(skin=SKIN, hair=HAIR_BROWN, hair_dark=HAIR_DARK, suit=GREEN, suit_d=GREEN_D,
                     trim=BROWN, kind="hood", plume=None),
    "wizard":   dict(skin=SKIN, hair=BLOND, hair_dark=HAIR_BROWN, suit=PURPLE, suit_d=PURPLE_D,
                     trim=GOLD, kind="hat", plume=None),
    "engineer": dict(skin=SKIN, hair=HAIR_DARK, hair_dark=BLACK, suit=ORANGE, suit_d=shade(ORANGE, .8),
                     trim=GREY, kind="goggles", plume=None),
}


# ----------------------------------------------------------------- pieces
def draw_body(c, x, y, d, legs=(0, 0), arm=0, lean=0):
    """Small 6x5 body + 2 legs. legs=(l_off, r_off) leg x offsets; arm=0 idle, 1 forward, 2 up."""
    body = Canvas(6, 5)
    body.rect(0, 0, 6, 4, d["suit"])
    body.rect(0, 3, 6, 1, d["suit_d"])
    body.rect(2, 0, 2, 2, d["trim"])          # chest emblem
    body.darker_below(2, 0.9)
    body.outline()
    c.blit(body, x, y + lean)
    # legs
    for lx, lo in ((x + 1, legs[0]), (x + 4, legs[1])):
        c.rect(lx + lo, y + 5 + lean, 2, 2, shade(d["suit"], 0.62))
        c.rect(lx + lo, y + 6 + lean, 2, 1, OUTLINE)
        c.px(lx + lo - 1, y + 5 + lean, OUTLINE); c.px(lx + lo + 2, y + 5 + lean, OUTLINE)
    # front arm
    if arm == 0:
        c.rect(x + 6, y + 1 + lean, 2, 3, d["suit"])
        c.px(x + 6, y + 3 + lean, shade(d["suit"], 0.75))
    elif arm == 1:  # forward (weapon grip)
        c.rect(x + 6, y + 1 + lean, 3, 2, d["suit"])
        c.rect(x + 9, y + 1 + lean, 1, 2, d["skin"])
    elif arm == 2:  # raised
        c.rect(x + 6, y - 2 + lean, 2, 3, d["suit"])
        c.rect(x + 6, y - 3 + lean, 2, 1, d["skin"])


def draw_head(c, x, y, d, bob=0, look=-1, blink=False, angry=False, hurt=False):
    """9x11 head: headgear rows 0-2, head box rows 3-10. (x,y) = canvas top-left."""
    y += bob
    head = Canvas(9, 11)
    head.rect(1, 4, 7, 6, d["skin"])
    head.darker_below(7, 0.9)
    face(head, 0, 4, d["skin"], blink=blink, angry=angry, look=look)
    if hurt:
        for ex in (2, 6):
            head.rect(ex, 3, 2, 2, WHITE)
            head.px(ex, 4, RED); head.px(ex + 1, 4, RED)
    kind = d["kind"]
    if kind == "helmet":
        head.rect(3, 0, 3, 2, d["plume"])        # plume (attached)
        head.px(4, 0, d["plume"])
        head.rect(0, 2, 9, 3, SILVER)
        head.rect(0, 5, 2, 1, SILVER)
        head.rect(7, 5, 2, 1, SILVER)
        head.rect(2, 3, 5, 1, shade(SILVER, 1.12))
        head.rect(0, 2, 9, 1, SILVER_D)
    elif kind == "hood":
        head.rect(0, 0, 9, 3, GREEN)
        head.rect(0, 3, 2, 4, GREEN)
        head.rect(7, 3, 2, 4, GREEN)
        head.rect(1, 0, 7, 1, shade(GREEN, 1.15))
    elif kind == "hat":
        head.rect(0, 2, 9, 2, PURPLE)             # brim
        head.rect(2, 0, 5, 2, PURPLE)             # small cone
        head.rect(3, 0, 3, 1, shade(PURPLE, 1.15))
        head.rect(4, 1, 1, 1, GOLD)               # star
        head.rect(0, 2, 9, 1, GOLD)               # hat band
    elif kind == "goggles":
        head.rect(0, 0, 9, 2, d["hair"])
        head.rect(0, 2, 1, 3, d["hair"])
        head.rect(8, 2, 1, 3, d["hair"])
        head.rect(1, 1, 3, 2, GREY)               # goggles
        head.rect(5, 1, 3, 2, GREY)
        head.rect(2, 1, 1, 1, CYAN)
        head.rect(6, 1, 1, 1, CYAN)
        head.rect(1, 2, 7, 1, GREY_D)
    head.outline()
    c.blit(head, x, y)


def draw_cape(c, x, y, d, wave=0):
    """Back cape flowing left (drawn before body)."""
    cape = Canvas(4, 6)
    cape.rect(1, 0, 3, 5, shade(d["suit"], 0.7))
    cape.rect(0, 1 + wave, 1, 4, shade(d["suit"], 0.7))
    cape.outline()
    c.blit(cape, x - 3, y)


# ----------------------------------------------------------------- poses
def pose_stand(c, cx, cy, d, legs=((0, 0)), arm=0, bob=0, look=-1, blink=False,
               angry=False, hurt=False, cape_wave=0, lean=0):
    """Draws a full 16px character with feet at cy+13. cx = left edge of cell."""
    if d["kind"] in ("helmet", "hat"):
        draw_cape(c, cx, cy + 8, d, cape_wave)
    draw_body(c, cx + 5, cy + 8, d, legs=legs, arm=arm, lean=lean)
    draw_head(c, cx + 3, cy + bob, d, 0, look, blink, angry, hurt)


def pose_roll(c, x, y, d, phase):
    """Curled ball: one connected silhouette, face patch rotates by phase."""
    import math
    cx, cy = x + 8, y + 10
    c.ellipse(cx, cy, 5, 5, d["suit"])
    c.ellipse(cx, cy - 1, 4, 3, d["hair"])          # hair cap fused on top
    ang = phase * 90 + 45
    fx = cx + round(math.cos(math.radians(ang)) * 3)
    fy = cy + round(math.sin(math.radians(ang)) * 2) + 1
    c.ellipse(fx, fy, 2, 2, d["skin"])              # face peek
    c.px(fx, fy, OUTLINE)
    # tucked feet nubs (fused bottom)
    c.rect(cx - 3 + (phase % 2), cy + 4, 2, 1, shade(d["suit"], 0.6))
    c.rect(cx + 1, cy + 4, 2, 1, shade(d["suit"], 0.6))
    c.outline()


def build_hero(name, d):
    c = sheet(SHEET_W, SHEET_H)
    for i in range(4):                                    # idle
        pose_stand(c, i * CELL, 0, d, bob=(i in (1, 2) and 1 or 0),
                   blink=(i == 2), cape_wave=i % 2)
    for i in range(2):                                    # attack (cells 4,5 row0)
        pose_stand(c, (4 + i) * CELL, 0, d, legs=((1, -1)) if i == 0 else ((-1, 1)),
                   arm=1 if i == 0 else 2, angry=True, lean=1 if i else 0, cape_wave=i)
    for i in range(2):                                    # hurt (cells 6,7 row0)
        pose_stand(c, (6 + i) * CELL, 0, d, legs=(0, 0), arm=0, hurt=True,
                   lean=-1 if i == 0 else -2, cape_wave=1)
    # walk row (row1): 8 frames
    wlegs = [(1, -1), (0, 0), (-1, 1), (0, 0), (1, -1), (0, 0), (-1, 1), (0, 0)]
    for i in range(8):
        pose_stand(c, i * CELL, CELL, d, legs=wlegs[i], bob=(1 if i in (2, 6) else 0),
                   cape_wave=i % 2)
    for i in range(4):                                    # roll (row2 0-3)
        pose_roll(c, i * CELL, 2 * CELL, d, i)
    for i in range(2):                                    # dead (row2 4-5)
        x = (4 + i) * CELL
        c.ellipse_shaded(x + 8, 2 * CELL + 11, 6, 2, d["suit"])   # lying body
        c.ellipse(x + 3, 2 * CELL + 10, 2, 2, d["skin"])          # head
        c.px(x + 3, 2 * CELL + 9, RED); c.px(x + 2, 2 * CELL + 10, RED)
        c.px(x + 4, 2 * CELL + 9, RED); c.px(x + 5, 2 * CELL + 10, RED)
        c.outline()
    for i in range(2):                                    # skill (row2 6-7)
        x = (6 + i) * CELL
        pose_stand(c, x, 2 * CELL, d, arm=2, bob=(-1 if i else 0), angry=True, cape_wave=1)
        # sparkles around
        for sx, sy in ((2, 3), (13, 4), (4, 12), (11, 12)):
            c.px(x + sx, 2 * CELL + sy, GOLD if i else YELLOW)
    img = c.image()
    save(img, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                           "assets", "sprites", "%s.png" % name))
    print("  + %s.png (hero sheet)" % name)


def build_all():
    for name, d in HEROES.items():
        build_hero(name, d)
