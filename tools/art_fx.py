"""Chaos Stone - FX + weapon sprites atlas (512x160, 32px grid, some 16px sub-cells).

Rows:
  0: 16 bullet types (16px cells inside 32px grid, sprite centered)
  1: muzzle flashes / hit sparks / status icons (16px cells)
  2: explosion 5 frames | warn ring | warn zone | shield | magic circle (32px)
  3: weapon sprites A-H (16px, grey base -> rarity tinted at runtime)
  4: weapon sprites I-P
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_core import *

W, H = 512, 160
G = 32


def cell16(c, gx, gy, draw):
    """Draw a 16px sprite centered in the 32px grid cell (gx, gy)."""
    sub = Canvas(16, 16)
    draw(sub)
    sub.outline()
    c.blit(sub, gx * G + 8, gy * G + 8)


# ----------------------------------------------------------------- bullets
def b_pellet(c):    # player pistol
    c.ellipse(8, 8, 3, 3, YELLOW)
    c.ellipse(7, 7, 1, 1, WHITE)
    c.rect(10, 8, 3, 2, shade(YELLOW, 0.8))


def b_bolt(c):      # energy/laser
    c.rect(4, 6, 8, 4, CYAN)
    c.rect(4, 7, 6, 2, WHITE)
    c.rect(10, 6, 2, 4, shade(CYAN, 0.7))


def b_orb(c):       # magic
    c.ellipse_shaded(7, 8, 4, 4, PURPLE)
    c.px(5, 6, WHITE); c.px(8, 9, shade(PURPLE, 0.7))


def b_fire(c):      # fireball
    c.ellipse(6, 8, 4, 4, ORANGE)
    c.ellipse(6, 8, 2, 2, YELLOW)
    c.rect(10, 6, 4, 4, (240, 90, 40)); c.rect(13, 7, 2, 2, (255, 160, 60))


def b_rocket(c):
    c.rect(3, 6, 7, 4, GREY)
    c.rect(9, 5, 4, 6, RED)
    c.rect(13, 6, 2, 4, ORANGE)
    c.rect(0, 6, 3, 2, (255, 170, 60))


def b_laser(c):
    c.rect(2, 7, 12, 2, (255, 80, 80))
    c.rect(2, 7, 8, 1, WHITE)


def b_arrow(c):
    c.rect(2, 7, 10, 2, BROWN)
    c.rect(11, 6, 3, 4, SILVER)
    c.rect(0, 6, 2, 3, WHITE); c.rect(0, 9, 2, 2, WHITE)


def b_bone(c):
    c.rect(5, 7, 6, 2, BONE)
    c.ellipse(4, 7, 2, 2, BONE); c.ellipse(11, 8, 2, 2, BONE)
    c.ellipse(4, 9, 2, 2, BONE); c.ellipse(11, 7, 2, 2, BONE)


def b_web(c):
    c.ellipse(8, 8, 4, 4, WHITE)
    c.line(8, 8, 4, 4, GREY); c.line(8, 8, 12, 4, GREY)
    c.line(8, 8, 4, 12, GREY); c.line(8, 8, 12, 12, GREY)


def b_poison(c):
    c.ellipse_shaded(7, 8, 4, 4, GREEN)
    c.ellipse(6, 6, 2, 2, shade(GREEN, 1.3))


def b_snow(c):
    c.ellipse_shaded(7, 8, 4, 4, (200, 235, 255))
    c.px(5, 6, WHITE)


def b_star(c):
    c.rect(7, 3, 2, 10, YELLOW)
    c.rect(3, 7, 10, 2, YELLOW)
    c.rect(5, 5, 2, 2, YELLOW); c.rect(9, 9, 2, 2, YELLOW)
    c.rect(9, 5, 2, 2, YELLOW); c.rect(5, 9, 2, 2, YELLOW)
    c.px(7, 7, WHITE)


def b_wave(c):      # shockwave ring small
    c.ellipse(8, 8, 6, 6, (255, 220, 120))
    c.ellipse(8, 8, 4, 4, T)


def b_needle(c):
    c.rect(2, 7, 10, 2, PINK)
    c.rect(11, 6, 2, 4, WHITE)


def b_cannon(c):
    c.ellipse(8, 8, 4, 4, (60, 60, 70))
    c.ellipse(7, 7, 1, 1, GREY)


def b_holy(c):
    c.rect(7, 2, 2, 12, WHITE)
    c.rect(3, 6, 10, 2, WHITE)
    c.rect(6, 5, 4, 4, (255, 250, 200))


def b_frostbolt(c):
    c.rect(4, 7, 8, 2, CYAN)
    c.rect(10, 5, 2, 2, WHITE); c.rect(10, 9, 2, 2, WHITE)


def b_gear(c):
    c.ellipse(8, 8, 4, 4, GREY)
    c.rect(7, 2, 2, 2, GREY); c.rect(7, 12, 2, 2, GREY)
    c.rect(2, 7, 2, 2, GREY); c.rect(12, 7, 2, 2, GREY)
    c.px(8, 8, GREY_D)


BULLETS = [b_pellet, b_bolt, b_orb, b_fire, b_rocket, b_laser, b_arrow, b_bone,
           b_web, b_poison, b_snow, b_star, b_wave, b_needle, b_cannon, b_holy]


def muzzle_small(c):
    c.rect(6, 6, 4, 4, YELLOW)
    c.rect(7, 5, 2, 6, YELLOW); c.rect(5, 7, 6, 2, YELLOW)
    c.rect(7, 7, 2, 2, WHITE)


def muzzle_long(c):
    c.rect(2, 7, 10, 2, ORANGE)
    c.rect(6, 6, 4, 4, YELLOW)
    c.rect(2, 8, 3, 1, WHITE)


def spark_hit(c):
    c.rect(7, 2, 2, 12, WHITE)
    c.rect(2, 7, 12, 2, WHITE)
    c.rect(4, 4, 2, 2, YELLOW); c.rect(10, 10, 2, 2, YELLOW)
    c.rect(10, 4, 2, 2, YELLOW); c.rect(4, 10, 2, 2, YELLOW)


def spark_big(c):
    c.rect(6, 1, 4, 14, YELLOW)
    c.rect(1, 6, 14, 4, YELLOW)
    c.rect(6, 6, 4, 4, WHITE)
    c.px(3, 3, ORANGE); c.px(12, 3, ORANGE); c.px(3, 12, ORANGE); c.px(12, 12, ORANGE)


def sparkle(c):
    c.px(7, 7, WHITE); c.px(6, 6, WHITE); c.px(8, 8, WHITE)
    c.px(5, 7, CYAN); c.px(9, 7, CYAN); c.px(7, 5, CYAN); c.px(7, 9, CYAN)


def smoke(c):
    c.ellipse(6, 9, 3, 2, (120, 120, 130)); c.ellipse(9, 7, 3, 2, (100, 100, 110))


def st_freeze(c):
    c.rect(7, 2, 2, 12, CYAN); c.rect(2, 7, 12, 2, CYAN)
    c.rect(4, 4, 2, 2, CYAN); c.rect(10, 10, 2, 2, CYAN)
    c.rect(10, 4, 2, 2, CYAN); c.rect(4, 10, 2, 2, CYAN)


def st_burn(c):
    c.ellipse(8, 9, 4, 4, ORANGE)
    c.ellipse(8, 7, 2, 3, YELLOW)
    c.px(8, 3, (255, 100, 40)); c.px(6, 4, ORANGE)


def st_shock(c):
    c.line(9, 1, 6, 7, YELLOW); c.line(6, 7, 10, 8, YELLOW)
    c.line(10, 8, 6, 14, YELLOW); c.line(6, 14, 9, 8, YELLOW)


def st_poison(c):
    c.ellipse(8, 8, 5, 5, GREEN_D)
    c.ellipse(6, 6, 2, 2, GREEN)


def st_up(c):       # attack buff arrow
    c.rect(7, 3, 2, 9, ORANGE)
    c.rect(5, 5, 6, 2, ORANGE); c.rect(4, 4, 2, 2, ORANGE); c.rect(8, 4, 2, 2, ORANGE)


def st_shield(c):
    c.rect(5, 3, 6, 9, BLUE)
    c.rect(6, 12, 4, 2, BLUE_D)
    c.rect(7, 4, 2, 6, WHITE)


def coin_small(c):
    c.ellipse(8, 8, 4, 4, GOLD)
    c.rect(6, 6, 2, 2, shade(GOLD, 1.2))
    c.rect(9, 9, 2, 2, GOLD_D)


def heart_small(c):
    c.ellipse(6, 6, 3, 3, RED); c.ellipse(10, 6, 3, 3, RED)
    c.rect(3, 7, 10, 4, RED)
    c.ellipse(8, 11, 4, 3, RED)
    c.px(6, 5, (255, 160, 160))


SMALL = [muzzle_small, muzzle_long, spark_hit, spark_big, sparkle, smoke,
         st_freeze, st_burn, st_shock, st_poison, st_up, st_shield,
         coin_small, heart_small, None, None]


# ----------------------------------------------------------------- big effects
def explosion(c, f):
    r = [6, 10, 13, 12, 9][f]
    if f < 3:
        c.ellipse(16, 16, r, r, (255, 140, 40) if f < 2 else (200, 90, 30))
        c.ellipse(16, 16, r * 0.6, r * 0.6, YELLOW if f < 2 else ORANGE)
        if f == 0:
            c.ellipse(16, 16, 3, 3, WHITE)
    else:
        for _ in range(10):
            import random
            rr = random.Random(f * 7 + _)
            a = rr.randrange(0, 360)
            import math
            x = 16 + int(math.cos(math.radians(a)) * r)
            y = 16 + int(math.sin(math.radians(a)) * r)
            c.ellipse(x, y, 3, 3, (90, 80, 80) if f == 3 else (60, 55, 60))


def warn_ring(c):
    for a in range(0, 360, 4):
        import math
        x = 16 + int(math.cos(math.radians(a)) * 14)
        y = 16 + int(math.sin(math.radians(a)) * 14)
        c.px(x, y, RED)
    for a in range(0, 360, 12):
        import math
        x = 16 + int(math.cos(math.radians(a)) * 10)
        y = 16 + int(math.sin(math.radians(a)) * 10)
        c.px(x, y, (255, 120, 120))


def warn_zone(c):
    c.ellipse(16, 16, 14, 14, (255, 60, 60, 70))
    for a in range(0, 360, 4):
        import math
        x = 16 + int(math.cos(math.radians(a)) * 14)
        y = 16 + int(math.sin(math.radians(a)) * 14)
        c.px(x, y, RED)


def shield_bubble(c):
    for a in range(0, 360, 3):
        import math
        x = 16 + int(math.cos(math.radians(a)) * 13)
        y = 16 + int(math.sin(math.radians(a)) * 13)
        c.px(x, y, (120, 200, 255))
    c.ellipse(16, 16, 12, 12, (120, 200, 255, 40))


def magic_circle(c):
    c.ellipse(16, 16, 14, 14, (170, 120, 255, 90))
    for a in range(0, 360, 30):
        import math
        x = 16 + int(math.cos(math.radians(a)) * 11)
        y = 16 + int(math.sin(math.radians(a)) * 11)
        c.ellipse(x, y, 2, 2, (200, 160, 255))
    c.ellipse(16, 16, 5, 5, (255, 255, 255, 120))


# ----------------------------------------------------------------- weapons (16px grey -> rarity tint)
def w_pistol(c):
    c.rect(2, 6, 9, 4, (200, 205, 215))
    c.rect(10, 4, 4, 3, (200, 205, 215))
    c.rect(3, 10, 3, 4, (150, 155, 165))


def w_smg(c):
    c.rect(1, 6, 11, 4, (200, 205, 215))
    c.rect(12, 5, 3, 3, (200, 205, 215))
    c.rect(5, 10, 2, 4, (150, 155, 165))
    c.rect(8, 10, 2, 3, (150, 155, 165))


def w_shotgun(c):
    c.rect(1, 6, 9, 4, (170, 140, 100))
    c.rect(10, 5, 5, 2, (200, 205, 215))
    c.rect(10, 8, 5, 2, (200, 205, 215))
    c.rect(3, 10, 3, 4, (150, 155, 165))


def w_sniper(c):
    c.rect(0, 7, 12, 2, (200, 205, 215))
    c.rect(12, 6, 4, 2, (90, 100, 110))
    c.rect(4, 5, 4, 2, (120, 200, 120))
    c.rect(2, 9, 2, 4, (150, 155, 165))


def w_rocket(c):
    c.rect(1, 6, 12, 5, (150, 100, 70))
    c.rect(12, 5, 4, 7, (200, 90, 70))
    c.rect(13, 7, 2, 3, ORANGE)


def w_laser(c):
    c.rect(1, 6, 9, 4, (120, 140, 180))
    c.rect(10, 5, 5, 3, (80, 220, 240))
    c.rect(10, 8, 4, 2, (80, 220, 240))
    c.rect(3, 10, 3, 3, (90, 100, 120))


def w_sword(c):
    c.line(4, 12, 12, 2, (210, 220, 235))
    c.rect(2, 10, 4, 2, GOLD)
    c.rect(1, 12, 3, 3, BROWN)


def w_axe(c):
    c.rect(7, 2, 2, 12, BROWN)
    c.rect(3, 2, 6, 5, (200, 205, 215))
    c.rect(9, 2, 3, 3, (200, 205, 215))


def w_spear(c):
    c.rect(7, 2, 2, 12, BROWN)
    c.rect(6, 0, 4, 4, (200, 205, 215))
    c.rect(7, 0, 2, 1, WHITE)


def w_hammer(c):
    c.rect(7, 3, 2, 11, BROWN)
    c.rect(3, 1, 10, 5, (150, 155, 170))
    c.rect(3, 6, 10, 1, (100, 105, 120))


def w_dagger(c):
    c.line(6, 10, 11, 3, (210, 220, 235))
    c.rect(4, 10, 3, 2, GOLD)
    c.rect(4, 12, 2, 2, BROWN)


def w_katana(c):
    import math
    for i in range(10):
        c.px(4 + i, 12 - int(i * 0.8), (200, 220, 240))
    c.rect(2, 11, 3, 2, RED)


def w_wand(c):
    c.rect(7, 2, 2, 12, (140, 90, 50))
    c.ellipse(8, 2, 3, 3, (200, 160, 255))
    c.px(7, 1, WHITE)


def w_tome(c):
    c.rect(3, 4, 10, 9, (120, 60, 140))
    c.rect(4, 5, 8, 7, (200, 180, 220))
    c.rect(3, 4, 1, 9, (90, 40, 110))
    c.px(8, 8, PURPLE)


def w_orb(c):
    c.ellipse_shaded(8, 8, 5, 5, (150, 120, 220))
    c.ellipse(7, 6, 2, 2, (220, 200, 255))


def w_staff(c):
    c.rect(7, 4, 2, 10, (140, 90, 50))
    c.ellipse(8, 3, 4, 4, (90, 220, 230))
    c.ellipse(8, 3, 2, 2, WHITE)


def w_fish(c):
    c.ellipse(8, 8, 5, 3, (120, 170, 210))
    c.rect(2, 6, 3, 4, (120, 170, 210))
    c.px(10, 6, (240, 240, 250)); c.px(11, 6, BLACK)


def w_pan(c):
    c.ellipse(7, 6, 4, 4, (150, 155, 165))
    c.rect(7, 10, 2, 5, BROWN)
    c.ellipse(6, 5, 2, 2, (180, 185, 195))


WEAPONS = [w_pistol, w_smg, w_shotgun, w_sniper, w_rocket, w_laser, w_sword, w_axe,
           w_spear, w_hammer, w_dagger, w_katana, w_wand, w_tome, w_orb, w_staff]


def build():
    c = sheet(W, H)
    for i, fn in enumerate(BULLETS):
        cell16(c, i % 16, 0, fn)
    for i, fn in enumerate(SMALL):
        if fn:
            cell16(c, i, 1, fn)
    for i in range(5):
        ec = Canvas(G, G)
        explosion(ec, i)
        ec.outline()
        c.blit(ec, i * G, 2 * G)
    for i, fn in enumerate([warn_ring, warn_zone, shield_bubble, magic_circle]):
        ec = Canvas(G, G)
        fn(ec)
        c.blit(ec, (5 + i) * G, 2 * G)
    for i, fn in enumerate(WEAPONS):
        cell16(c, i % 16, 3, fn)
    for i, fn in enumerate([w_fish, w_pan, w_dagger, w_tome]):
        cell16(c, i, 4, fn)
    save(c.image(), os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                                 "assets", "sprites", "fx.png"))
    print("  + fx.png")
