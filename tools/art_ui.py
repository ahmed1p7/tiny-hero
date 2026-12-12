"""Chaos Stone - UI atlas (512x256) + 32px anime portraits.

UI atlas layout:
  row 0 (y0):   9-slice panel light 48x48 | dark 48x48 | button 48x16 x3 | bar frames
  row 1 (y64):  joystick base 96 | knob 40 | icons 12px (coin gem heart skull key star lock)
  row 2 (y128): minimap squares 16px x6 | rarity frames 28px x5 | skill icons 24px x4
  row 3 (y192): misc: arrow, cursor, chat bubble, ready check, boss icon
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_core import *

W, H = 512, 256
PANEL = (58, 46, 74, 255)
PANEL_HI = (94, 76, 118, 255)
PANEL_EDGE = (150, 118, 190, 255)
PANEL_EDGE_D = (40, 30, 54, 255)


def panel(c, x, y, light=False):
    base = (72, 60, 92) if not light else (96, 82, 120)
    hi = PANEL_HI if not light else (128, 108, 156)
    edge = PANEL_EDGE
    dk = PANEL_EDGE_D
    c.rect(x, y, 48, 48, base)
    c.rect(x + 2, y + 2, 44, 2, hi)
    c.rect(x + 2, y + 2, 2, 44, hi)
    c.rect(x + 2, y + 44, 44, 2, shade(base, 0.7))
    c.rect(x + 44, y + 2, 2, 44, shade(base, 0.7))
    c.frame(x, y, 48, 48, edge)
    c.frame(x + 1, y + 1, 46, 46, dk)
    # corner studs
    for cx, cy in ((x + 4, y + 4), (x + 42, y + 4), (x + 4, y + 42), (x + 42, y + 42)):
        c.px(cx, cy, edge)


def button(c, x, y, w=48, h=16, pressed=False, accent=GOLD):
    base = (86, 70, 110) if not pressed else (64, 52, 84)
    c.rect(x, y, w, h, base)
    c.rect(x, y, w, 2, PANEL_HI if not pressed else PANEL)
    c.rect(x, y + h - 2, w, 2, shade(base, 0.7))
    c.frame(x, y, w, h, PANEL_EDGE_D)
    c.frame(x + 1, y + 1, w - 2, h - 2, accent)


def bar_frame(c, x, y, w, h, col):
    c.rect(x, y, w, h, (30, 22, 42))
    c.frame(x, y, w, h, (150, 118, 190))
    c.frame(x + 1, y + 1, w - 2, h - 2, (60, 44, 80))
    # 1/3 and 2/3 notches
    c.rect(x + w // 3, y + 2, 1, h - 4, (50, 36, 66))
    c.rect(x + (2 * w) // 3, y + 2, 1, h - 4, (50, 36, 66))


def joystick(c, x, y):
    c.ellipse(x + 48, y + 48, 46, 46, (40, 32, 56, 120))
    for a in range(0, 360, 6):
        import math
        c.px(x + 48 + int(math.cos(math.radians(a)) * 46), y + 48 + int(math.sin(math.radians(a)) * 46), (120, 96, 150, 180))
        c.px(x + 48 + int(math.cos(math.radians(a)) * 38), y + 48 + int(math.sin(math.radians(a)) * 38), (90, 72, 116, 140))
    c.ellipse(x + 48, y + 48, 4, 4, (90, 72, 116, 100))


def knob(c, x, y):
    c.ellipse_shaded(x + 20, y + 20, 18, 18, (226, 190, 120))
    c.ellipse(x + 16, y + 15, 6, 5, (255, 235, 190))
    c.outline()


def icon(c, x, y, kind):
    if kind == "coin":
        c.ellipse(x + 6, y + 6, 5, 5, GOLD)
        c.rect(x + 4, y + 3, 2, 2, shade(GOLD, 1.25))
        c.rect(x + 7, y + 7, 2, 2, GOLD_D)
        c.rect(x + 5, y + 5, 2, 2, GOLD_D)
    elif kind == "gem":
        c.rect(x + 4, y + 2, 4, 2, CYAN)
        c.rect(x + 2, y + 4, 8, 4, (100, 220, 240))
        c.rect(x + 4, y + 8, 4, 2, CYAN)
        c.px(x + 3, y + 4, WHITE); c.px(x + 4, y + 5, WHITE)
    elif kind == "heart":
        c.ellipse(x + 4, y + 4, 3, 3, RED); c.ellipse(x + 8, y + 4, 3, 3, RED)
        c.rect(x + 1, y + 5, 10, 3, RED); c.ellipse(x + 6, y + 8, 3, 2, RED)
        c.px(x + 4, y + 3, (255, 170, 170))
    elif kind == "skull":
        c.rect(x + 2, y + 2, 8, 6, BONE)
        c.rect(x + 3, y + 8, 6, 2, BONE_D)
        c.rect(x + 3, y + 4, 2, 2, (20, 16, 30)); c.rect(x + 7, y + 4, 2, 2, (20, 16, 30))
        c.px(x + 5, y + 8, BONE); c.px(x + 6, y + 8, BONE)
    elif kind == "key":
        c.ellipse(x + 4, y + 5, 3, 3, GOLD)
        c.rect(x + 6, y + 5, 5, 2, GOLD)
        c.rect(x + 9, y + 7, 1, 2, GOLD)
        c.px(x + 4, y + 5, (60, 40, 10))
    elif kind == "star":
        c.rect(x + 5, y + 1, 2, 10, YELLOW)
        c.rect(x + 1, y + 5, 10, 2, YELLOW)
        c.rect(x + 3, y + 3, 2, 2, YELLOW); c.rect(x + 7, y + 7, 2, 2, YELLOW)
        c.rect(x + 7, y + 3, 2, 2, YELLOW); c.rect(x + 3, y + 7, 2, 2, YELLOW)
    elif kind == "lock":
        c.rect(x + 2, y + 6, 8, 6, GOLD)
        c.frame(x + 4, y + 2, 4, 5, GOLD)
        c.px(x + 5, y + 9, GOLD_D); c.px(x + 6, y + 9, GOLD_D)
    c.outline()


def minimap_sq(c, x, y, kind):
    col = (40, 32, 56)
    if kind == 1: col = (90, 74, 110)
    if kind == 2: col = GOLD
    if kind == 3: col = RED
    if kind == 4: col = GREEN
    if kind == 5: col = (70, 60, 90)
    c.rect(x, y, 14, 14, col)
    c.frame(x, y, 14, 14, (130, 104, 164) if kind != 2 else WHITE)


def rarity_frame(c, x, y, col):
    c.rect(x, y, 28, 28, (34, 26, 48))
    c.frame(x, y, 28, 28, col)
    c.frame(x + 1, y + 1, 26, 26, shade(col, 0.5))
    for dx, dy in ((2, 2), (24, 2), (2, 24), (24, 24)):
        c.rect(x + dx, y + dy, 2, 2, col)


def skill_icon(c, x, y, kind):
    c.ellipse(x + 12, y + 12, 11, 11, (40, 30, 56))
    if kind == "knight":
        c.rect(x + 7, y + 4, 10, 13, BLUE)
        c.rect(x + 9, y + 17, 6, 3, BLUE_D)
        c.rect(x + 11, y + 6, 2, 7, WHITE)
    elif kind == "ranger":
        c.line(x + 4, y + 18, x + 19, y + 5, BROWN)
        c.rect(x + 17, y + 3, 4, 4, SILVER)
        c.rect(x + 5, y + 14, 3, 3, WHITE)
    elif kind == "wizard":
        c.ellipse(x + 12, y + 12, 6, 6, ORANGE)
        c.ellipse(x + 11, y + 10, 2, 2, YELLOW)
        c.px(x + 6, y + 6, ORANGE); c.px(x + 17, y + 16, ORANGE)
    else:
        c.rect(x + 5, y + 10, 14, 8, GREY)
        c.rect(x + 10, y + 5, 4, 5, GREY_D)
        c.rect(x + 7, y + 12, 2, 2, RED); c.rect(x + 15, y + 12, 2, 2, RED)
    c.outline()


# ----------------------------------------------------------------- portraits
def portrait(name):
    """32px anime chibi portrait: big eyes with shine, hair highlight, blush."""
    c = sheet(32, 32)
    hair = {"knight": SILVER, "ranger": HAIR_BROWN, "wizard": BLOND, "engineer": HAIR_DARK}[name]
    suit = {"knight": BLUE, "ranger": GREEN, "wizard": PURPLE, "engineer": ORANGE}[name]
    # shoulders
    c.rect(4, 24, 24, 8, suit)
    c.rect(4, 24, 24, 2, shade(suit, 1.2))
    c.rect(14, 24, 4, 8, shade(suit, 0.7))
    # head
    c.ellipse(16, 14, 12, 11, SKIN)
    c.ellipse(16, 18, 12, 7, shade(SKIN, 0.92))
    # hair
    c.ellipse(16, 10, 12, 9, hair)
    c.rect(3, 12, 4, 8, hair)
    c.rect(25, 12, 4, 8, hair)
    c.rect(6, 4, 20, 4, shade(hair, 1.18))
    if name == "wizard":
        c.rect(10, 0, 12, 6, PURPLE)
        c.rect(6, 3, 20, 3, PURPLE)
        c.rect(14, 0, 4, 2, PURPLE_D)
        c.px(22, 1, GOLD)
    if name == "engineer":
        c.rect(6, 5, 20, 5, GREY)
        c.rect(8, 4, 6, 4, (200, 210, 220)); c.rect(18, 4, 6, 4, (200, 210, 220))
        c.rect(9, 5, 4, 2, CYAN); c.rect(19, 5, 4, 2, CYAN)
    if name == "knight":
        c.rect(4, 2, 24, 4, SILVER)
        c.rect(14, 0, 4, 3, RED)          # plume fused to the band
    # eyes: huge anime style
    for ex in (9, 19):
        c.ellipse(ex + 2, 16, 4, 5, WHITE)
        c.ellipse(ex + 2, 17, 3, 4, BLUE if name != "ranger" else GREEN)
        c.ellipse(ex + 2, 18, 2, 2, shade(BLUE if name != "ranger" else GREEN, 0.6))
        c.rect(ex + 1, 13, 4, 2, OUTLINE)
        c.px(ex + 1, 15, WHITE); c.px(ex + 3, 15, WHITE)
    # blush + mouth
    c.px(7, 21, (255, 150, 150)); c.px(24, 21, (255, 150, 150))
    c.rect(14, 22, 4, 1, (180, 80, 90))
    c.rect(15, 23, 2, 1, (180, 80, 90))
    c.outline()
    save(c.image(), os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                                 "assets", "sprites", "portrait_%s.png" % name))
    print("  + portrait_%s.png" % name)


def build():
    c = sheet(W, H)
    panel(c, 0, 0, light=False)
    panel(c, 64, 0, light=True)
    for i in range(3):
        button(c, 128, i * 20, 48, 16, pressed=(i == 2))
    bar_frame(c, 192, 0, 60, 10, RED)
    bar_frame(c, 192, 16, 60, 10, BLUE)
    bar_frame(c, 192, 32, 60, 10, GREEN)
    bar_frame(c, 272, 0, 60, 10, GOLD)
    joystick(c, 0, 64)
    knob(c, 112, 64)
    for i, k in enumerate(["coin", "gem", "heart", "skull", "key", "star", "lock"]):
        icon(c, 176 + i * 20, 64, k)
    for i in range(6):
        minimap_sq(c, 128 + i * 16, 96, i)
    for i, col in enumerate([WHITE, GREEN, BLUE, PURPLE, RED]):
        rarity_frame(c, i * 32, 128, col)
    for i, k in enumerate(["knight", "ranger", "wizard", "engineer"]):
        skill_icon(c, 192 + i * 26, 128, k)
    # misc row
    a = Canvas(16, 16)
    a.rect(2, 2, 4, 12, GOLD); a.rect(2, 2, 12, 4, GOLD); a.outline()
    c.blit(a, 0, 192)                       # arrow cursor
    b = Canvas(16, 16)
    b.ellipse(8, 8, 6, 5, (220, 220, 235))
    b.rect(3, 10, 4, 3, (220, 220, 235)); b.outline()
    c.blit(b, 16, 192)                      # chat bubble
    d = Canvas(16, 16)
    d.ellipse(8, 8, 6, 6, GREEN); d.line(5, 8, 7, 11, WHITE); d.line(7, 11, 12, 5, WHITE); d.outline()
    c.blit(d, 32, 192)                      # check
    e = Canvas(16, 16)
    e.ellipse(8, 8, 6, 6, RED); e.rect(6, 6, 4, 4, BONE); e.px(7, 7, (20, 16, 30)); e.px(9, 7, (20, 16, 30)); e.outline()
    c.blit(e, 48, 192)                       # boss skull
    save(c.image(), os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                                 "assets", "sprites", "ui.png"))
    print("  + ui.png")
    for n in ["knight", "ranger", "wizard", "engineer"]:
        portrait(n)
