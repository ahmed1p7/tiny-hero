#!/usr/bin/env python3
"""Tiny Hero - generate ALL pixel art sprite sheets + assets into assets/sprites/.
Run from repo root or tools/:  python3 tools/generate_sprites.py
"""
import os
import sys
import json

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from PIL import Image

from sprites_core import (
    PALETTE, C, rgb, from_map, squash_y, squash_x_y, shift_bottom, bob_up,
    auto_outline, shadow_ellipse, tint, recolor_hurt, stable_hash,
)
import sprites_assets as A
import sprites_tiles as T
import sprites_entities as E

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sprites")
MANIFEST = {}

def save(img, name):
    os.makedirs(OUT, exist_ok=True)
    img.save(os.path.join(OUT, name + ".png"))
    MANIFEST[name] = list(img.size)
    print("  + %s.png  %s" % (name, MANIFEST[name]))

def sheet(frames_rows, cell, cols, rows, pad_color=None):
    """frames_rows: list of rows, each a list of PIL images."""
    img = Image.new("RGBA", (cols * cell, rows * cell), (0, 0, 0, 0))
    for r, row_frames in enumerate(frames_rows):
        for c, frame in enumerate(row_frames):
            if c >= cols:
                break
            img.paste(frame, (c * cell, r * cell))
    return img

def shift_all(img, dx, dy=0):
    w, h = img.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.paste(img, (dx, dy))
    return out

# ---------------- entity sheets ----------------

# 32px entity sheet: 8 cols x 4 rows
#   row 0: idle x4   row 1: walk x6   row 2: attack x2 + hurt x2   row 3: spare

def stretch_y(img):
    w, h = img.size
    small = img.resize((w, h - 3), Image.NEAREST)
    tall = small.resize((w, h), Image.NEAREST)
    return tall

def entity_sheet(idle_img, attack_img, kind="walk"):
    idle = [idle_img, bob_up(idle_img), squash_y(idle_img), bob_up(squash_y(idle_img))]
    if kind == "hop":
        walk = [squash_x_y(idle_img, 1.18, 0.84), idle_img, stretch_y(idle_img),
                idle_img, squash_x_y(idle_img, 1.18, 0.84), idle_img]
    elif kind == "flap":
        walk = [attack_img, idle_img, bob_up(attack_img), bob_up(idle_img),
                attack_img, idle_img]
    else:
        walk = [shift_bottom(idle_img, 3, 8), idle_img, shift_bottom(idle_img, -3, 8),
                bob_up(idle_img), shift_bottom(idle_img, 3, 8), idle_img]
    attack_f = [attack_img, squash_x_y(attack_img, 1.1, 0.92)]
    hurt_f = [recolor_hurt(idle_img), squash_x_y(recolor_hurt(idle_img), 1.12, 0.9)]
    return sheet([idle, walk, attack_f + hurt_f], 32, 8, 4)

def boss_sheet(idle_img, attack_img, cell):
    idle = [idle_img, squash_y(idle_img)]
    attack = [attack_img, squash_x_y(attack_img, 1.06, 0.94)]
    return sheet([idle, attack], cell, 2, 2)

def portraits():
    out = {}
    for name in ("knight", "mage", "hunter"):
        base = {"knight": E.paint_knight, "mage": E.paint_mage, "hunter": E.paint_hunter}[name]("idle")
        head = base.crop((8, 0, 24, 13)).resize((42, 26), Image.NEAREST)
        out["portrait_" + name] = auto_outline(head)
    return out

def main():
    print("Tiny Hero sprite generation (v2 - 32px entities, 96-128px bosses)")
    print("palette size:", len(PALETTE))
    # heroes
    save(entity_sheet(E.paint_knight("idle"), E.paint_knight("attack")), "knight")
    save(entity_sheet(E.paint_mage("idle"), E.paint_mage("attack")), "mage")
    save(entity_sheet(E.paint_hunter("idle"), E.paint_hunter("attack")), "hunter")
    # enemies (each with a signature motion style)
    save(entity_sheet(E.paint_slime("idle"), E.paint_slime("attack"), "hop"), "slime")
    save(entity_sheet(E.paint_bat("idle"), E.paint_bat("attack"), "flap"), "bat")
    save(entity_sheet(E.paint_skeleton("idle"), E.paint_skeleton("attack")), "skeleton")
    save(entity_sheet(E.paint_orc("idle"), E.paint_orc("attack")), "orc")
    save(entity_sheet(E.paint_ghost("idle"), E.paint_ghost("attack")), "ghost")
    save(entity_sheet(E.paint_warlock("idle"), E.paint_warlock("attack")), "warlock")
    # bosses (96px + 128px dragon)
    save(boss_sheet(E.paint_spider_queen(96, "idle"), E.paint_spider_queen(96, "attack"), 96), "spider_queen")
    save(boss_sheet(E.paint_sand_golem(96, "idle"), E.paint_sand_golem(96, "attack"), 96), "sand_golem")
    save(boss_sheet(E.paint_frost_giant(96, "idle"), E.paint_frost_giant(96, "attack"), 96), "frost_giant")
    save(boss_sheet(E.paint_ancient_dragon(128, "idle"), E.paint_ancient_dragon(128, "attack"), 128), "ancient_dragon")
    # portraits
    for name, img in portraits().items():
        save(img, name)
    # icons
    for name, img in A.icon_images().items():
        save(img, name)
    # vfx
    for name, img in [
        ("vfx_slash", A.vfx_slash()),
        ("vfx_wave", A.vfx_wave()),
        ("vfx_arrow", A.vfx_arrow()),
        ("vfx_fireball", A.vfx_fireball()),
        ("vfx_meteor", A.vfx_meteor()),
        ("vfx_bolt", A.vfx_bolt()),
        ("vfx_orb", A.vfx_orb()),
        ("vfx_axe", A.vfx_axe()),
        ("vfx_icering", A.vfx_ring(48, "ice_d", 4)),
        ("vfx_shock", A.vfx_ring(48, "gold", 5)),
        ("vfx_pool", A.vfx_pool()),
        ("vfx_bone", A.vfx_bone()),
        ("vfx_spit", A.vfx_spit()),
        ("vfx_spark", A.vfx_spark()),
        ("vfx_shadow", shadow_ellipse(16, 7)),
        ("vfx_glow_ring", A.glow_ring()),
        ("vfx_warn_ring", A.warn_ring()),
        ("vfx_warn_zone", A.warn_zone()),
        ("light_gradient", A.light_gradient()),
    ]:
        save(img, name)
    # joystick
    base, knob = A.joystick()
    save(base, "joy_base")
    save(knob, "joy_knob")
    # props
    for name, img in A.prop_images().items():
        save(img, name)
    # map tilesets (TileMapLayer atlases) + landmark props
    for mid in ("forest", "desert", "ice"):
        save(T.build_tileset(mid), "tileset_" + mid)
    for name, img in T.landmark_images().items():
        save(img, name)
    # grounds (legacy baked ground - kept as fallback / thumbnails source)
    for mid in ("forest", "desert", "ice"):
        save(A.generate_ground(mid), "ground_" + mid)
    # map thumbs
    for name, img in A.map_thumbs().items():
        save(img, "map_" + name)
    # manifest
    with open(os.path.join(OUT, "manifest.json"), "w") as f:
        json.dump(MANIFEST, f, indent=1)
    print("\nDONE: %d assets written to %s" % (len(MANIFEST), OUT))

if __name__ == "__main__":
    main()
