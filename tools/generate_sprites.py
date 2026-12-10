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
    auto_outline, shadow_ellipse,
    KNIGHT, KNIGHT_ATTACK, KNIGHT_COLORS, MAGE, MAGE_ATTACK, MAGE_COLORS,
    HUNTER, HUNTER_ATTACK, HUNTER_COLORS,
    SLIME, SLIME_COLORS, BAT, BAT_COLORS, SKELETON, SKELETON_COLORS,
    ORC, ORC_COLORS, GHOST, GHOST_COLORS, WARLOCK, WARLOCK_COLORS,
    SPIDER, SPIDER_COLORS, GOLEM, GOLEM_COLORS, GIANT, GIANT_COLORS,
    DRAGON, DRAGON_COLORS,
)
import sprites_assets as A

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

def hero_sheet(base_rows, attack_rows, colors):
    base = from_map(base_rows, colors)
    attack = from_map(attack_rows, colors)
    idle = [base, squash_y(base)]
    walk = [base, bob_up(shift_bottom(base, 1)), base, bob_up(shift_bottom(base, -1))]
    attack_f = [attack, squash_x_y(attack, 1.12, 0.9)]
    return sheet([idle, walk, attack_f], 16, 4, 3)

def enemy_sheet(base_rows, colors, hop=False):
    base = from_map(base_rows, colors)
    if hop:
        idle = [base, squash_x_y(base, 1.15, 0.85)]
        walk = [base, squash_x_y(base, 1.2, 0.78), base, squash_x_y(base, 0.86, 1.18)]
    else:
        idle = [base, squash_y(base)]
        walk = [base, bob_up(shift_bottom(base, 1)), base, bob_up(shift_bottom(base, -1))]
    attack = [squash_x_y(base, 1.18, 0.86), squash_x_y(base, 0.9, 1.12)]
    return sheet([idle, walk, attack], 16, 4, 3)

def boss_sheet(base_rows, colors):
    base = from_map(base_rows, colors)
    idle = [base, squash_y(base)]
    lean = shift_all(base, 3, 1)
    attack = [lean, squash_x_y(lean, 1.08, 0.92)]
    return sheet([idle, attack], 32, 2, 2)

def portraits():
    out = {}
    for name, rows, colors in [
        ("knight", KNIGHT, KNIGHT_COLORS),
        ("mage", MAGE, MAGE_COLORS),
        ("hunter", HUNTER, HUNTER_COLORS),
    ]:
        base = from_map(rows, colors)
        head = base.crop((1, 1, 15, 9)).resize((42, 24), Image.NEAREST)
        out["portrait_" + name] = auto_outline(head.resize((42, 24)))
    return out

def main():
    print("Tiny Hero sprite generation")
    print("palette size:", len(PALETTE))
    # heroes
    save(hero_sheet(KNIGHT, KNIGHT_ATTACK, KNIGHT_COLORS), "knight")
    save(hero_sheet(MAGE, MAGE_ATTACK, MAGE_COLORS), "mage")
    save(hero_sheet(HUNTER, HUNTER_ATTACK, HUNTER_COLORS), "hunter")
    # enemies
    save(enemy_sheet(SLIME, SLIME_COLORS, hop=True), "slime")
    save(enemy_sheet(BAT, BAT_COLORS), "bat")
    save(enemy_sheet(SKELETON, SKELETON_COLORS), "skeleton")
    save(enemy_sheet(ORC, ORC_COLORS), "orc")
    save(enemy_sheet(GHOST, GHOST_COLORS), "ghost")
    save(enemy_sheet(WARLOCK, WARLOCK_COLORS), "warlock")
    # bosses
    save(boss_sheet(SPIDER, SPIDER_COLORS), "spider_queen")
    save(boss_sheet(GOLEM, GOLEM_COLORS), "sand_golem")
    save(boss_sheet(GIANT, GIANT_COLORS), "frost_giant")
    save(boss_sheet(DRAGON, DRAGON_COLORS), "ancient_dragon")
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
    # grounds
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
