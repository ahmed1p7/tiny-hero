"""Chaos Stone - enemies: 12 chibi monsters (16px, 8x1 sheet: walk 0-3, attack 4-5, hurt 6-7)
and 3 bosses (bigger cells, 1 row: idle 0-1, attack 2-3, hurt 4).
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_core import *

CELL = 16
# id -> dict(kind, main, dark, accent, eye, size, extra)
ENEMIES = {
    "goblin":        dict(main=GREEN, dark=GREEN_D, accent=BROWN, eye=RED),
    "archer_skel":   dict(main=BONE, dark=BONE_D, accent=BROWN, eye=BLACK),
    "ice_slime":     dict(main=CYAN, dark=shade(CYAN, .7), accent=WHITE, eye=BLUE_D),
    "shaman":        dict(main=PURPLE, dark=PURPLE_D, accent=GREEN, eye=GREEN),
    "skeleton_knight": dict(main=BONE, dark=BONE_D, accent=SILVER, eye=RED),
    "necromancer":   dict(main=(40, 30, 60, 255), dark=(24, 16, 40, 255), accent=GREEN, eye=GREEN),
    "ghost":         dict(main=(225, 235, 245, 235), dark=shade((225, 235, 245, 255), .8), accent=WHITE, eye=BLUE_D),
    "frost_archer":  dict(main=BLUE, dark=BLUE_D, accent=WHITE, eye=CYAN),
    "robot_soldier": dict(main=GREY, dark=GREY_D, accent=ORANGE, eye=RED),
    "drone":         dict(main=SILVER, dark=SILVER_D, accent=CYAN, eye=RED),
    "mad_scientist": dict(main=WHITE, dark=shade(WHITE, .82), accent=GREEN, eye=BLACK),
    "alien":         dict(main=(120, 210, 120, 255), dark=(70, 150, 74, 255), accent=PURPLE, eye=BLACK),
}

BOSSES = {
    "mandragora":   dict(cell=48, main=GREEN, dark=GREEN_D, accent=PINK, eye=YELLOW),
    "skeleton_king": dict(cell=48, main=BONE, dark=BONE_D, accent=GOLD, eye=RED),
    "varkolyn_leader": dict(cell=64, main=(110, 90, 150, 255), dark=(70, 50, 110, 255), accent=CYAN, eye=GREEN),
}


# ----------------------------------------------------------------- enemies
def enemy_body(c, x, y, d, step=0, arm=0, angry=False, alpha=255):
    """Generic chibi monster body at cell (x,y): blob/zombie/robot variants by kind handled by caller."""
    main = (d["main"][0], d["main"][1], d["main"][2], alpha)
    dark = (d["dark"][0], d["dark"][1], d["dark"][2], alpha)
    body = Canvas(10, 7)
    body.rect(1, 1, 8, 5, main)
    body.rect(1, 4, 8, 1, dark)
    body.outline()
    c.blit(body, x + 3, y + 5)
    # stubby feet
    c.rect(x + 3 + step, y + 11, 3, 2, dark)
    c.rect(x + 9 - step, y + 11, 3, 2, dark)
    c.outline()
    # eyes on body top
    ey = y + 6
    c.rect(x + 4, ey, 2, 2, WHITE)
    c.rect(x + 9, ey, 2, 2, WHITE)
    c.px(x + 4, ey + 1, d["eye"]); c.px(x + 9, ey + 1, d["eye"])
    if angry:
        c.line(x + 3, ey - 1, x + 6, ey, OUTLINE)
        c.line(x + 11, ey - 1, x + 9, ey, OUTLINE)


def build_enemy(name, d):
    c = sheet(8 * CELL, CELL)
    kind = name
    for i in range(4):                       # walk
        enemy_body(c, i * CELL, 0, d, step=(i % 2), angry=False)
        if kind == "goblin":
            c.rect(i * CELL + 3, 3, 3, 3, GREEN)                    # ear (fused)
            c.rect(i * CELL + 10, 3, 3, 3, GREEN)
            c.outline()
        elif kind in ("archer_skel", "skeleton_knight", "frost_archer"):
            c.rect(i * CELL + 5, 1, 6, 5, BONE if kind != "frost_archer" else BLUE)  # skull/hood (fused)
            c.px(i * CELL + 6, 3, BLACK); c.px(i * CELL + 9, 3, BLACK)
            if kind == "skeleton_knight":
                c.rect(i * CELL + 12, 4, 3, 6, SILVER)             # shield
                c.outline()
            elif kind == "archer_skel":
                c.frame(i * CELL + 12, 3, 3, 6, BROWN)             # bow
            else:
                c.rect(i * CELL + 13, 4, 1, 5, WHITE)             # ice bow string
        elif kind == "ice_slime":
            c.ellipse_shaded(i * CELL + 8, 8, 6, 4, CYAN)
            c.rect(i * CELL + 5, 6, 2, 2, WHITE); c.rect(i * CELL + 9, 6, 2, 2, WHITE)
            c.px(i * CELL + 5, 7, BLUE_D); c.px(i * CELL + 9, 7, BLUE_D)
        elif kind in ("shaman", "necromancer"):
            c.rect(i * CELL + 4, 1, 8, 3, d["dark"])               # hood
            c.rect(i * CELL + 13, 3, 2, 7, BROWN)                  # staff
            c.ellipse(i * CELL + 14, 2, 2, 2, d["accent"])         # orb
            c.outline()
        elif kind == "ghost":
            c.ellipse_shaded(i * CELL + 8, 7, 6, 5, d["main"])
            c.rect(i * CELL + 5, 6, 2, 2, BLUE_D); c.rect(i * CELL + 9, 6, 2, 2, BLUE_D)
            c.px(i * CELL + 6, 12, T); c.px(i * CELL + 9, 13, T)
        elif kind == "robot_soldier":
            c.rect(i * CELL + 4, 2, 8, 3, GREY_D)                  # visor
            c.rect(i * CELL + 5, 3, 6, 1, RED)
            c.rect(i * CELL + 13, 6, 2, 4, GREY_D)                 # gun arm
        elif kind == "drone":
            c.ellipse_shaded(i * CELL + 8, 8, 5, 3, SILVER)
            c.rect(i * CELL + 5, 7, 2, 1, RED); c.rect(i * CELL + 9, 7, 2, 1, RED)
            c.rect(i * CELL + 2, 4 + i % 2, 12, 1, GREY_D)         # rotor
        elif kind == "mad_scientist":
            c.rect(i * CELL + 4, 3, 8, 2, d["main"])               # hair wild
            c.rect(i * CELL + 2, 4, 2, 2, d["main"]); c.rect(i * CELL + 12, 4, 2, 2, d["main"])
            c.rect(i * CELL + 13, 7, 2, 4, GREEN)                  # flask
        elif kind == "alien":
            c.rect(i * CELL + 4, 1, 2, 3, d["main"])               # antennae
            c.rect(i * CELL + 10, 1, 2, 3, d["main"])
            c.px(i * CELL + 4, 0, PURPLE); c.px(i * CELL + 10, 0, PURPLE)
            c.outline()
    for i in range(2):                       # attack
        x = (4 + i) * CELL
        enemy_body(c, x, 0, d, step=0, angry=True)
        c.rect(x + 12, 4 - i, 3, 3, d["accent"])                   # attack flash
        c.outline()
    for i in range(2):                       # hurt
        x = (6 + i) * CELL
        enemy_body(c, x, 0 + i, d, step=0)
        c.rect(x + 4, 6, 2, 2, WHITE); c.rect(x + 9, 6, 2, 2, WHITE)
        c.px(x + 4, 7, RED); c.px(x + 9, 7, RED)
    c.outline()
    save(c.image(), os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                                 "assets", "sprites", name + ".png"))
    print("  + %s.png (enemy)" % name)


# ----------------------------------------------------------------- bosses
def build_boss(name, d):
    cell = d["cell"]
    main, dark, accent = d["main"], d["dark"], d["accent"]
    c = sheet(cell * 5, cell)                 # idle 0-1, attack 2-3, hurt 4

    def monster(x, y, attack=False, hurt=False, alt=False):
        if name == "mandragora":
            # stem + giant flower head with petals
            c.rect(x + cell // 2 - 4, y + cell - 12, 8, 10, GREEN_D)
            c.rect(x + cell // 2 - 2, y + cell - 14, 4, 10, GREEN)
            for a in range(8):
                import math
                ang = math.radians(a * 45 + (22 if alt else 0))
                px_ = x + cell // 2 + int(math.cos(ang) * (cell * 0.36))
                py_ = y + cell // 2 + int(math.sin(ang) * (cell * 0.36))
                c.ellipse(px_, py_, cell * 0.16, cell * 0.13, PINK if a % 2 else shade(PINK, .8))
            c.ellipse_shaded(x + cell // 2, y + cell // 2, cell * 0.3, cell * 0.3, PINK)
            c.ellipse_shaded(x + cell // 2, y + cell // 2, cell * 0.18, cell * 0.18, accent if attack else YELLOW)
            c.rect(x + cell // 2 - 6, y + cell // 2 - 4, 4, 4, (40, 20, 30, 255))   # maw
            c.rect(x + cell // 2 - 6, y + cell // 2 - 4, 4, 2, (10, 5, 10, 255))
        elif name == "skeleton_king":
            c.ellipse_shaded(x + cell // 2, y + cell // 2 + 4, cell * 0.36, cell * 0.3, BONE)
            c.rect(x + cell // 2 - 10, y + 6, 20, 8, BONE)           # skull
            c.rect(x + cell // 2 - 10, y + 12, 20, 2, BONE_D)
            c.rect(x + cell // 2 - 8, y + 8, 4, 4, (0, 0, 0, 255))
            c.rect(x + cell // 2 + 4, y + 8, 4, 4, (0, 0, 0, 255))
            c.rect(x + cell // 2 - 8, y + 9, 2, 2, RED); c.rect(x + cell // 2 + 4, y + 9, 2, 2, RED)
            c.rect(x + cell // 2 - 14, y + 2, 28, 5, GOLD)          # crown
            for i in range(3):
                c.rect(x + cell // 2 - 12 + i * 9, y, 3, 3, GOLD)
            if attack:                                             # raised sword
                c.rect(x + cell // 2 + 12, y - 6, 4, 22, SILVER)
                c.rect(x + cell // 2 + 10, y + 14, 8, 3, GOLD)
            else:
                c.rect(x + cell // 2 + 12, y + 14, 4, 16, SILVER)
        else:  # varkolyn_leader
            c.ellipse_shaded(x + cell // 2, y + cell // 2 + 8, cell * 0.34, cell * 0.3, main)
            c.rect(x + cell // 2 - 2, y + 4, 4, 10, main)           # neck
            c.ellipse_shaded(x + cell // 2, y + 12, cell * 0.24, cell * 0.2, main)  # head
            c.rect(x + cell // 2 - 10, y + 8, 20, 3, dark)          # brow
            c.rect(x + cell // 2 - 8, y + 10, 4, 3, GREEN)          # eyes
            c.rect(x + cell // 2 + 4, y + 10, 4, 3, GREEN)
            c.rect(x + cell // 2 - 6, y + 2, 3, 6, main)            # antennae
            c.rect(x + cell // 2 + 3, y + 2, 3, 6, main)
            c.px(x + cell // 2 - 5, y + 1, CYAN); c.px(x + cell // 2 + 4, y + 1, CYAN)
            c.rect(x + cell // 2 - 18, y + 18, 10, 14, dark)        # cape L
            c.rect(x + cell // 2 + 8, y + 18, 10, 14, dark)
            if attack:
                c.rect(x + cell // 2 + 14, y + 6, 3, 24, BROWN)     # staff
                c.ellipse(x + cell // 2 + 15, y + 4, 4, 4, accent)
        c.outline()

    monster(0, 0)
    monster(cell, 0, alt=True)
    monster(cell * 2, 0, attack=True)
    monster(cell * 3, 0, attack=True, alt=True)
    monster(cell * 4, 0, hurt=True)
    save(c.image(), os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                                 "assets", "sprites", name + ".png"))
    print("  + %s.png (boss %dpx)" % (name, cell))


def build_all():
    for name, d in ENEMIES.items():
        build_enemy(name, d)
    for name, d in BOSSES.items():
        build_boss(name, d)
