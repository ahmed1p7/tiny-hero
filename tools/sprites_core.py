"""Tiny Hero - pixel art core: palette, helpers, entity pixel maps (v2).

Entities are now 32x32 (heroes/enemies) with 3-4 shade shading, dark
colored outlines and clear highlights. Bosses are painted procedurally in
sprites_assets.py at 96-128px.
"""
from PIL import Image, ImageDraw, ImageFilter

# ~32 color warm palette with colored (never pure black) shadows
PALETTE = {
    "ink": "#3a2e4f", "dusk": "#55436e", "mauve": "#7b6a9e",
    "steel": "#b7b3c4", "steel_d": "#7e7a8e", "white": "#f7f3e8",
    "cream": "#f2c9a0", "skin_d": "#d19a6b",
    "wood": "#a06a42", "wood_d": "#7a4e2f",
    "red": "#d94a4a", "red_d": "#a33333",
    "orange": "#f28d35", "orange_d": "#c96a1e",
    "gold": "#f7d154", "gold_d": "#dba129", "yellow": "#f7e26b",
    "green": "#8ec548", "green_d": "#5a9e3c", "green_dd": "#37663a",
    "teal": "#3fb8a2",
    "blue": "#7ec4e8", "blue_d": "#4a90d9", "navy": "#2e5f8a",
    "purple": "#9b59d0", "purple_d": "#6b3fa0", "pink": "#e884b4",
    "ice": "#cfeef7", "ice_d": "#9fd4e0",
    "sand": "#e8d19a", "sand_d": "#c9a86b", "sandstone": "#b8895a",
    "rock": "#8f8aa0", "rock_d": "#635f75",
    # v2 additions (kept within the same family)
    "steel_hi": "#e4e2ea", "navy_d": "#223f5e", "green_hi": "#b6e076",
    "purple_hi": "#c9a6ec", "skin": "#f7dfba",
}

def C(name, alpha=255):
    """Palette color as (r,g,b,a)."""
    h = PALETTE[name].lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), alpha)

def rgb(hexstr, alpha=255):
    h = hexstr.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), alpha)

def stable_hash(*parts):
    """Deterministic across processes (unlike built-in hash())."""
    import hashlib
    s = "|".join(str(p) for p in parts)
    return int(hashlib.md5(s.encode()).hexdigest()[:8], 16)

def from_map(rows, colormap=None, outline=None):
    """rows: list of strings, chars map via colormap (dict char->color-name)."""
    w = max(len(r) for r in rows)
    img = Image.new("RGBA", (w, len(rows)), (0, 0, 0, 0))
    px = img.load()
    if colormap is None:
        colormap = {}
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch == ".":
                continue
            col = colormap.get(ch)
            if col is None:
                col = C(ch)
            if isinstance(col, str):
                col = C(col)
            px[x, y] = col
    return img

def squash_y(img):
    """Breathe/squash: compress 1px vertically (bottom rows)."""
    w, h = img.size
    out = img.copy()
    out = out.resize((w, h - 1), Image.NEAREST)
    canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    canvas.paste(out, (0, 1), out)
    return canvas

def squash_x_y(img, fx=1.15, fy=0.85):
    w, h = img.size
    nw, nh = max(1, int(w * fx)), max(1, int(h * fy))
    small = img.resize((nw, nh), Image.NEAREST)
    canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    canvas.paste(small, ((w - nw) // 2, h - nh), small)
    return canvas

def shift_bottom(img, dx, rows=6):
    """Walk frame: shift bottom rows sideways (longer legs at 32px)."""
    w, h = img.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.paste(img.crop((0, 0, w, h - rows)), (0, 0))
    part = img.crop((0, h - rows, w, h))
    shifted = Image.new("RGBA", (w, rows), (0, 0, 0, 0))
    shifted.paste(part, (dx, 0))
    out.paste(shifted, (0, h - rows))
    return out

def bob_up(img):
    w, h = img.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.paste(img, (0, -1))
    out.paste(img.crop((0, 0, w, 1)), (0, h - 1))
    return out

def tint(img, name, amount=0.5):
    overlay = Image.new("RGBA", img.size, C(name))
    return Image.blend(img, overlay, amount)

def recolor_hurt(img):
    """Hurt frame: redden everything opaque (keeps silhouette)."""
    px = img.load()
    out = img.copy()
    opx = out.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0:
                nr = min(255, r + 90)
                ng = max(0, int(g * 0.45))
                nb = max(0, int(b * 0.45))
                opx[x, y] = (nr, ng, nb, a)
    return out

def auto_outline(img, color="ink"):
    """Add 1px outline around opaque pixels (already outlined art keeps it)."""
    w, h = img.size
    src = img.copy()
    px = src.load()
    out = img.copy().convert("RGBA")
    opx = out.load()
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + ox, y + oy
                    if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] > 0:
                        opx[x, y] = C(color)
                        break
    return out

def shadow_ellipse(w=16, h=7):
    """Colored soft shadow under entities (violet, not black)."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse((0, 0, w - 1, h - 1), fill=rgb("#55436e", 110))
    return img.filter(ImageFilter.GaussianBlur(0.8))

# ----------------------------------------------------------------------------
# HEROES 32x32 - knight / mage / hunter, distinct silhouettes + 4 shades
# ----------------------------------------------------------------------------

KNIGHT_COLORS = {
    "k": "ink",      # outline
    "S": "steel",    # armor light
    "s": "steel_d",  # armor mid
    "D": "steel_hi", # armor highlight
    "F": "cream",    # face
    "B": "navy",     # tabard
    "b": "navy_d",   # tabard shadow
    "G": "gold",     # trim
    "g": "gold_d",   # trim shadow
    "w": "white",   # eye slit
    "W": "wood",     # sword grip
}
KNIGHT = [
    "......kkkkkkkkkkkk..............",
    ".....kDSSSSSSSSSSk.............",
    "....kDSwwwwwwwSSSSk.............",
    "....kSwwwwwwwwwSSSk.............",
    "....kDSSSSSSSSSSSk.............",
    "....kSsssGGGGsssSk.............",
    "....kDDDDDDDDDDDDk..............",
    "...kkDSSSSSSSSSSDkk.............",
    "..kDDkSSSSSSSSSSkDDk............",
    ".kDDDDkBbBBBBBBkDDDDk...........",
    ".kDDDDkBBBBBBBBkDDDDk...........",
    "kDDDDkkBBBGGBBBkkDDDDk..........",
    "kSSSSk.kBBBGgBBk.kSSSSk.........",
    "kSSSk..kBbBBbBk...kSSSk.........",
    ".kkk...kBBBbBBk....kkk..........",
    ".......kBBBBBBk.................",
    ".......kBbBBbBk.................",
    "......kBBkBBkBBk.................",
    "......kBb.k.kbk.................",
    "......kBb.k.kbk.................",
    "......kSs.k.sSk.................",
    "......kSs...sSk..................",
    ".....kSSs...sSSk..................",
    ".....kGSSs.sSSGk..................",
    "......kkSSSSSkk...................",
    "......kkkkkkkk....................",
    "................................",
    "................................",
    "................................",
    "................................",
]
KNIGHT_ATTACK = [
    "......kkkkkkkkkkkk.......................kWk",
    ".....kDSSSSSSSSSSk.....................kWWWk",
    "....kDSwwwwwwwSSSSk...................kWgGWk",
    "....kSwwwwwwwwwSSSk.................kSSGgSSk",
    "....kDSSSSSSSSSSSk................kSSSSSSSk",
    "....kSsssGGGGsssSk...............kSSSSSSSSk",
    "....kDDDDDDDDDDDDk..............kSSSSSSSSk",
    "...kkDSSSSSSSSSSDkk............kSSSSSSSk..",
    "..kDDkSSSSSSSSSSkDDk..........kSSSSSSSk...",
    ".kDDDDkBbBBBBBBkDDDDk........kSSSSSSk.....",
    ".kDDDDkBBBBBBBBkDDDDk.......kSSSSSSk......",
    "kDDDDkkBBBGGBBBkkDDDDk.....kSSSSSk........",
    "kSSSSk.kBBBGgBBk.kSSSSk...kSSSSSk.........",
    "kSSSk..kBbBBbBk...kSSSk..kSSSSk...........",
    ".kkk...kBBBbBBk....kkk..kSSSk.............",
    ".......kBBBBBBk......kkkkkk...............",
    ".......kBbBBbBk.......kGg.................",
    "......kBBkBBkBBk.......kk.................",
    "......kBb.k.kbk..........................",
    "......kBb.k.kbk..........................",
    "......kSs.k.sSk..........................",
    "......kSs...sSk..........................",
    ".....kSSs...sSSk..........................",
    ".....kGSSs.sSSGk..........................",
    "......kkSSSSSkk...........................",
    "......kkkkkkkk............................",
]
MAGE_COLORS = {
    "k": "ink", "P": "purple", "p": "purple_d", "Q": "purple_hi",
    "F": "cream", "f": "skin_d", "w": "white", "Y": "yellow",
    "G": "gold", "g": "gold_d", "T": "teal",
}
MAGE = [
    "..........kkkkkk................",
    ".........kQGGGGk...............",
    ".........kGGGGk................",
    "........kQGGGGk.................",
    ".......kQGGGGk..................",
    "......kQPGGGk...................",
    ".....kQPPGGk....................",
    "....kQPPPPk.....................",
    "...kQQPPPPk......................",
    "..kQPPPPPPk.......................",
    ".kQQPpPPPPPk......................",
    ".kQPpFkFkPPPk.....................",
    ".kQPFFFkFFPPk.....................",
    ".kQPpFkFkpPPk.....................",
    "..kQpFFFFpPk......................",
    "...kQpFFpPk.......................",
    "..kQQPppPPPPk.....................",
    ".kQPPPPpPPPPPk....................",
    ".kPPPPPPPpPPPPk...................",
    ".kPPpPPPPPPpPPk...................",
    ".kPpPPPPPPPPpPk...................",
    ".kPpPPPPPPPPpPk...................",
    "..kPpPPPPPPpPk....................",
    "...kPpPPPPpPk.....................",
    "....kPpPPpPk......................",
    "....kkPPPPkk.......................",
    ".....kkkkkk........................",
    "................................",
]
MAGE_ATTACK = [
    "..........kkkkkk......................kYk",
    ".........kQGGGGk....................kYYYk",
    ".........kGGGGk...................kYwYYYk",
    "........kQGGGGk..................kYTwYYk",
    ".......kQGGGGk..................kkTwYk",
    "......kQPGGGk....................kgTk.",
    ".....kQPPGGk.....................kgTk..",
    "....kQPPPPk.....................kggTk..",
    "...kQQPPPPk.....................kggGk...",
    "..kQPPPPPPk...................kgGGk....",
    ".kQQPpPPPPPk.................kgGGk.....",
    ".kQPpFkFkPPPk...............kgGGk........",
    ".kQPFFFkFFPPk.............kgGGk..........",
    ".kQPpFkFkpPPk...........kgGGk............",
    "..kQpFFFFpPk...........kgGGk.............",
    "...kQpFFpPk...........kgGk................",
    "..kQQPppPPPPk.........kgk.................",
    ".kQPPPPpPPPPPk.........k..................",
    ".kPPPPPPPpPPPPk..........................",
    ".kPPpPPPPPPpPPk..........................",
    ".kPpPPPPPPPPpPk...........................",
    ".kPpPPPPPPPPpPk...........................",
    "..kPpPPPPPPpPk............................",
    "...kPpPPPPpPk.............................",
    "....kPpPPpPk..............................",
    "....kkPPPPkk...............................",
    ".....kkkkkk................................",
]
HUNTER_COLORS = {
    "k": "ink", "H": "green_d", "h": "green_dd", "E": "green_hi",
    "F": "cream", "f": "skin_d", "B": "wood", "b": "wood_d",
    "G": "gold", "g": "gold_d", "w": "white", "L": "sand_d",
}
HUNTER = [
    "......kkkkkkkkkk..................",
    "....kkHEEEEEEHkk..................",
    "...kHEEEEEEEEEEHk................",
    "..kHEEEEEEEEEEEEHk...............",
    "..kHhhhhhhhhhhhHk................",
    "..kHhFFFFFFFfhHk..................",
    "..kHhFkkkkFfhHk..................",
    "....khFFFFFFhkbBk..................",
    "....khFffffFkbBbGk................",
    ".....khhhhhhkBbGgk.................",
    "....kHHEEHHkBgk..................",
    "...kHHEEEHHkGk....................",
    "..kHHEEEHHkBbk....................",
    "..kHEEEHhHkGk.....................",
    "..kHEEHHhHhkkk.....................",
    "...kHHhHhHhkBbGk..................",
    "....khHhHhkkBbGgk..................",
    "....khHhHhkhkLbGk..................",
    ".....khhHhhkhkLbGk...................",
    ".....khHhHhkhkBbkk....................",
    ".....khHhHhkhkBbBk....................",
    ".....khhHhhkhhkBbBk...................",
    "......khHhHhkhk.kBbk....................",
    "......khHhHhkhk.kBbk....................",
    "......kLhhHhkk...kBbk....................",
    ".......kkLhkkLk..kBbk....................",
    "........kkkkkkk...kkkk...................",
    "................................",
    "................................",
]
HUNTER_ATTACK = [
    "......kkkkkkkkkk..................",
    "....kkHEEEEEEHkk..................",
    "...kHEEEEEEEEEEHk................",
    "..kHEEEEEEEEEEEEHk...............",
    "..kHhhhhhhhhhhhHk................",
    "..kHhFFFFFFFfhHk..................",
    "..kHhFkkkkFfhHk............kGk....",
    "....khFFFFFFhkbBk..........kGgk....",
    "....khFffffFkbBbGk........kBbGgk...",
    ".....khhhhhhkBbGgk........kBkBbGk...",
    "....kHHEEHHkBgk..........kBkBbGk..",
    "...kHHEEEHHkGk............kkkBbGk.",
    "..kHHEEEHHkBbk..............kBbGgk",
    "..kHEEEHhHkGk..............kBbk.",
    "..kHEEHHhHhkkk..............kkk..",
    "...kHHhHhHhkBbGk.................",
    "....khHhHhkkBbGgk................",
    "....khHhHhkhkLbGk................",
    ".....khhHhhkhkLbGk...............",
    ".....khHhHhkhkBbkk...............",
    ".....khHhHhkhkBbBk...............",
    ".....khhHhhkhhkBbBk..............",
    "......khHhHhkhk.kBbk.............",
    "......khHhHhkhk.kBbk.............",
    "......kLhhHhkk...kBbk.............",
    ".......kkLhkkLk..kBbk.............",
    "........kkkkkkk...kkkk.............",
    "................................",
]

# ----------------------------------------------------------------------------
# ENEMIES 32x32
# ----------------------------------------------------------------------------
SLIME_COLORS = {"k": "ink", "G": "green", "g": "green_d", "d": "green_dd",
                "E": "green_hi", "w": "white", "y": "yellow"}
SLIME = [
    "................................",
    "................................",
    "................................",
    "................................",
    "..........kkkkkkkk..............",
    ".......kkkGGGGGGkkk.............",
    "......kGGGEEGGGGGGk..............",
    "....kkGGEEEGGGGGGGGk.............",
    "...kGGGEEGGGGGGGGGGk.............",
    "..kGGGGGGGGGGGGGGGGk.............",
    ".kGGEEGGGGGGGGGGGGGk.............",
    ".kGEEEGGkkGGGGGGGGGk.............",
    "kGGEEGGkkkkGGGGGGGGGk............",
    "kGEEGGGkkkkGGGGGGGGGk............",
    "kGEGGGGGGGGGGGGGGGGk.............",
    "kGGGyyGGGGGGGGGGGGGk............",
    "kGGyyyyGGGGGGGGGGGgk............",
    "kGGGGGGGGGGGGGGGggdk.............",
    "kGGGGGGGGGGGGGGggddk.............",
    ".kGGGGGGGGGGGgggdddk.............",
    ".kgGGGGGGGGGggggddk..............",
    "..kgggggggggggddddk..............",
    "...kkkgggggggggdkk...............",
    ".....kkkkkkkkkkkkk...............",
    "................................",
]
BAT_COLORS = {"k": "ink", "P": "purple", "p": "purple_d", "Q": "purple_hi",
              "w": "white", "y": "yellow", "m": "mauve", "r": "red"}
BAT = [
    "................................",
    "..k.................k..........",
    ".kpk...............kpk..........",
    ".kppk.............kppk..........",
    "kpppk....kkkkk....kpppk..........",
    "kpppkkkkQQQQQkkkkkpppk..........",
    "kpppQQQQPPPPPQQQQpppk...........",
    "kppQQPPPkkkkkPPPQQppk............",
    "kppQPPPPyyPPPQPPPQppk...........",
    ".kpQPPPPPPPPPQPPQpk.............",
    "..kQPPPkkPPkkPPPQk..............",
    "...kPPPwkPkwPPPk.................",
    "....kPPPPPPPPPk..................",
    ".....kPPrPPrPk....................",
    ".....kPPPPPPPk.....................",
    "......kPkkkPk......................",
    "......kpk.kpk......................",
    ".......k...k.......................",
    "................................",
]
SKELETON_COLORS = {"k": "ink", "w": "steel", "s": "steel_d", "W": "white",
                   "D": "steel_hi", "r": "red_d", "y": "yellow"}
SKELETON = [
    "........kkkkkkk...............",
    "......kkWWWWWWWkk...............",
    ".....kWWWWWWWWWWk...............",
    ".....kWkkkkkkWkWk...............",
    ".....kWkryykWkWk.................",
    ".....kWkkkkkWWk.................",
    "......kWrrrWsk..................",
    "......kWsWsWk...................",
    ".......kWWWk.....................",
    "....kkkWkkWkkk....................",
    "...kWsWkWkkkWkWsWk................",
    "..kWssskWWkWWWksssWk.............",
    "..kWsskWWWWWWWWkssWk.............",
    "..kWskWWwWWwWWkssWk.............",
    "..kkkWWWkkkkWWWkkk...............",
    ".....kWWk...kWWk.................",
    ".....kWk.....kWk..................",
    ".....kWk.....kWk..................",
    "....kWWk.....kWWk..................",
    "....kWk.......kWk..................",
    "...kWWWk.....kWWWk..................",
    "...kkkkk.....kkkkk..................",
    "................................",
]
ORC_COLORS = {"k": "ink", "G": "green", "g": "green_d", "d": "green_dd",
              "E": "green_hi", "w": "white", "B": "wood", "b": "wood_d",
              "F": "cream", "r": "red"}
ORC = [
    "....kkkkkkkkkkkk................",
    "...kGGGGGGGGGGGGk...............",
    "..kGEEEGGGGGGGGGk...............",
    "..kGEEkkkkkGGGGGk...............",
    "..kGEEkkkkkGGGGGk...............",
    "..kGGGGGGGGGGGGGk...............",
    "..kGGwkGGGGGkwGk................",
    "..kGGkkGGGGGkkGk................",
    "...kkkFwkkwFkkk..................",
    "..kGGGkkkkkGGGk.................",
    "..kGGGGGGGGGGGk..kBb............",
    ".kGGgGGGGGGGgGk..kBb.............",
    ".kGGgGGGGGGGgGk.kBBb............",
    ".kGGgGGGGGGGgGk.kBBbBk..........",
    ".kGGgGGGGGGGgGk.kBBBBbGk.........",
    ".kGGgGGGGGGGgGk.kBBBBbGk.........",
    "..kGgGGGGGGGgGk..kBBBbGk.........",
    "..kGgGGGGGGGgGk...kBBbk..........",
    "...kGgggggggGk....kkk............",
    "...kkkkkkkkkkk....................",
    "................................",
]
GHOST_COLORS = {"k": "ink", "I": "ice", "i": "ice_d", "b": "blue",
                "w": "white", "m": "mauve", "n": "navy"}
GHOST = [
    "........kkkkkk..................",
    "......kkIIIIIIkk................",
    ".....kIIIIIIIIIIk...............",
    "....kIIwwIIIIwwIIk..............",
    "....kIwwIIIIIIwwIk..............",
    "....kIwIIIIIIIIwIk..............",
    "....kIIIIIIIIIIIk...............",
    "....kIiiiiiiiiIk................",
    "...kIIiiiiiiiiIIk...............",
    "...kIIiiiiiiiiIIk...............",
    "..kIiIiiiiiiiiIiIk..............",
    "..kIiIiiiiiiiiIiIk..............",
    "..kIiIiiiiiiiiIiIk.............",
    "..kIiIiiiiiiiiIiIk.............",
    "..kIiIiiiiiiiiIiIk.............",
    "..kIIiIiiiiiiIiIIk.............",
    "...kIIiIiiiiIiIIk...............",
    "...kIIiiIiiIiiIIk...............",
    "....kIIiiiiiiIIk.................",
    ".....kIIi.i.iIk..................",
    "......kI..I..Ik..................",
    "......kk.kk.kk..................",
    "................................",
]
WARLOCK_COLORS = {"k": "ink", "R": "pink", "r": "red_d", "P": "purple_d",
                  "p": "purple", "Q": "purple_hi", "Y": "yellow",
                  "F": "cream", "f": "skin_d", "m": "mauve", "w": "white"}
WARLOCK = [
    ".......kkkkkkkk..................",
    ".....kkrrrrrrrrkk................",
    "....krrrrrrrrrrrrk...............",
    "....krrkkkkkkkkrrk...............",
    "....krkFFFFFFFFkrk...............",
    "....krkFkkkkFkrk.................",
    "....krkFFFFFFkrk.................",
    ".....kkFFfFFkk...................",
    "......kFFFFk.....................",
    "....kkPPPPPPkk...................p",
    "...kPPPPpppPPPPk................Yk",
    "..kPPPPppppPPPppPk............kYwYk",
    "..kPPpPpppppPppPPPk..........kYYwYYk",
    ".kPPPpppppppPPPppPPk.........kYYwYYk",
    ".kPPpppPpppPPPppPPPk........kYYwYYk",
    ".kPPppppppppPPpppPPk.........kYYk",
    ".kPPPpppppppPPppPPPk..........kYk.",
    "..kPPPPpppPPPPPPPPk...........kYk.",
    "..kPPPPPPPPPPPPPPk............kYk..",
    "...kPPPPPPPPPPPPk.............kYk...",
    "...kPPPPPPPPPPPk..............kYk..",
    "....kPPPPPPPPk................kYk...",
    ".....kkkkkkk...................kk...",
    "................................",
]
