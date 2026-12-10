"""Tiny Hero - pixel art core: palette, helpers, entity pixel maps."""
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
}

def C(name, alpha=255):
    """Palette color as (r,g,b,a)."""
    h = PALETTE[name].lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), alpha)

def rgb(hexstr, alpha=255):
    h = hexstr.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), alpha)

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

def stretch_y(img):
    w, h = img.size
    small = img.resize((w, h - 1), Image.NEAREST)
    canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    small = small.crop((0, 0, w, h - 1))
    tall = small.resize((w, h), Image.NEAREST)
    return tall

def shift_bottom(img, dx, rows=4):
    """Walk frame: shift bottom rows sideways."""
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
# HEROES 16x16 (rows use letters mapped per-sprite below)
# ----------------------------------------------------------------------------
KNIGHT_COLORS = {
    "k": "ink", "S": "steel", "s": "steel_d", "F": "cream", "f": "skin_d",
    "B": "navy", "b": "blue_d", "G": "gold", "g": "gold_d", "w": "white", "d": "dusk",
}
KNIGHT = [
    "................",
    "......kkkk......",
    ".....kSSSSk.....",
    ".....kSGGSk.....",
    ".....kSSSSk.....",
    "....kSFFFFSk....",
    "....kSFkkFSk....",
    ".....kFFFFk.....",
    "....kBBbBBk.....",
    "...kBbBBbBk.....",
    "...kBkBkBk......",
    "...kBkBkBk......",
    "....kBBBk.......",
    "....kssssk......",
    "....ks..sk......",
    "....kk..kk......",
]
KNIGHT_ATTACK = [
    "................",
    "......kkkk......",
    ".....kSSSSk.....",
    ".....kSGGSk.....",
    ".....kSSSSk.....",
    "....kSFFFFSk....",
    "....kSFkkFSk....",
    ".....kFFFFk.....",
    "....kBBbBBkwwk..",
    "...kBbBBbBkwsk..",
    "...kBkBkBkkwk...",
    "...kBkBkBk......",
    "....kBBBk.......",
    "....kssssk......",
    "....ks..sk......",
    "....kk..kk......",
]

MAGE_COLORS = {
    "k": "ink", "P": "purple", "p": "purple_d", "F": "cream", "f": "skin_d",
    "w": "white", "Y": "yellow", "G": "gold", "g": "gold_d", "T": "teal", "d": "dusk",
}
MAGE = [
    "................",
    "......kkk.......",
    ".....kGGGk......",
    "....kGGGGGk.....",
    "....kFFPk.......",
    "....kFkFPk......",
    "....kFFFFk......",
    ".....kPPPk......",
    "....kPPpPPk.....",
    "...kPPpPpPPk....",
    "...kPpPPPpPkTkkk",
    "...kPPpPpPPkTgk.",
    "...kPPPPPPPk.kk.",
    "....kPPPPk......",
    "....kP..Pk......",
    "....kk..kk......",
]
MAGE_ATTACK = [
    "................",
    "......kkk.......",
    ".....kGGGk......",
    "....kGGGGGk.....",
    "....kFFPk.......",
    "....kFkFPk......",
    "....kFFFFk......",
    ".....kPPPk......",
    "....kPPpPPkYwkk",
    "...kPPpPpPPkYwk.",
    "...kPpPPPpPk.kk.",
    "...kPPpPpPPk....",
    "...kPPPPPPPk....",
    "....kPPPPk......",
    "....kP..Pk......",
    "....kk..kk......",
]

HUNTER_COLORS = {
    "k": "ink", "H": "green_d", "h": "green_dd", "F": "cream", "f": "skin_d",
    "B": "wood", "b": "wood_d", "G": "gold", "w": "white", "g": "gold_d", "d": "dusk",
}
HUNTER = [
    "................",
    "......kkkk......",
    ".....kHHHHk.....",
    "....kHHHHHHk....",
    "....kFFFFHk.....",
    "....kFkkFHk.....",
    ".....kFFFk......",
    "....kHhHHhHk....",
    "....kHhHHhHk....",
    "....kHhHHhHk....",
    "....kFhHHhFk....",
    ".....kHHHk.......",
    ".....khhhk.......",
    ".....kh.hk.......",
    "....kk...kk......",
    "................",
]
HUNTER_ATTACK = [
    "................",
    "......kkkk......",
    ".....kHHHHk.....",
    "....kHHHHHHk....",
    "....kFFFFHk.....",
    "....kFkkFHk.....",
    ".....kFFFk......",
    "....kHhHHhHkwkk.",
    "....kHhHHhHkwBk.",
    "....kHhHHhHkkBk.",
    "....kFhHHhFk.kk.",
    ".....kHHHk.......",
    ".....khhhk.......",
    ".....kh.hk.......",
    "....kk...kk......",
    "................",
]

# ----------------------------------------------------------------------------
# ENEMIES 16x16
# ----------------------------------------------------------------------------
SLIME_COLORS = {"k": "ink", "G": "green", "g": "green_d", "d": "green_dd", "w": "white", "y": "yellow"}
SLIME = [
    "................",
    "................",
    "................",
    "................",
    "......kkkk......",
    "....kkGGGGkk....",
    "...kGGwGGGGGk...",
    "..kGGGGkGGGGGk..",
    "..kGGGGkGGGGGk..",
    ".kGGGGGGGGGGGGk.",
    ".kGGGGGGGGGGGGk.",
    ".kgGGGGGGGGGgdk.",
    ".kggGGGGGGggddk.",
    ".kdgggggggdddk..",
    "..kkkkkkkkkkk...",
    "................",
]
BAT_COLORS = {"k": "ink", "P": "purple", "p": "purple_d", "w": "white", "y": "yellow", "m": "mauve", "E": "yellow"}
BAT = [
    "................",
    "................",
    "................",
    ".k...........k..",
    "kpk.........kpk.",
    "kppk..kkk..kppk.",
    "kpppkkpppkkpppk.",
    "kpppppPPPpppppk.",
    ".kpppPPEPPpppk..",
    "..kkPPyPyPPkk...",
    "....PPPPP.......",
    "....kpPpk.......",
    ".....kkk........",
    "................",
    "................",
    "................",
]
SKELETON_COLORS = {"k": "ink", "w": "steel", "s": "steel_d", "W": "white", "r": "red_d", "d": "dusk"}
SKELETON = [
    "................",
    "......kkkk......",
    ".....kWWWWk.....",
    ".....kWWWWk.....",
    ".....kWkkWk.....",
    ".....kWWWWk.....",
    "......kwwk......",
    "....kWkkkkWk....",
    "...kWsWWWWsWk...",
    "...kskWWWWksk...",
    "....k.kWWk.k....",
    "......kWWk......",
    "......kwwk......",
    ".....kWk.Wk.....",
    ".....kk..kk.....",
    "................",
]
ORC_COLORS = {"k": "ink", "G": "green", "g": "green_d", "d": "green_dd", "w": "white", "B": "wood", "b": "wood_d", "F": "cream", "f": "skin_d"}
ORC = [
    "................",
    "....kkkkkkk.....",
    "...kGGGGGGGk....",
    "..kGGGGGGGGGk...",
    "..kGGkkkGGGGk...",
    "..kGGkkkGGGGk...",
    "..kGGGGGGGGGk...",
    "..kwkGGGGGkwk...",
    "...kkFwkwFkk....",
    "..kGgkkkkkGgk...",
    "..kGgGGGGGGgk.B.",
    "..kGgGGGGGGgkBb.",
    "..kGgGGGGGGgkkb.",
    "...kGgGGGGgk..k.",
    "...kkk...kkk....",
    "................",
]
GHOST_COLORS = {"k": "ink", "I": "ice", "i": "ice_d", "b": "blue", "w": "white", "m": "mauve"}
GHOST = [
    "................",
    "......kkkk......",
    ".....kIIIIk.....",
    "....kIIIIIIk....",
    "....kIkkkIIk....",
    "....kIkkkIIk....",
    "....kIIIIIIk....",
    "....kIiiiiIk....",
    "....kIiiiiIk....",
    "....kIiiiiIk....",
    "....kIiiiiIk....",
    "....kIiiiiiIk...",
    "....kIi.ii.iik..",
    "....kIi.i..iik..",
    ".....ki.i...ik..",
    "......k....kk...",
]
WARLOCK_COLORS = {"k": "ink", "R": "pink", "r": "red_d", "P": "purple_d", "p": "purple", "Y": "yellow", "F": "cream", "f": "skin_d", "d": "dusk", "w": "white", "m": "mauve"}
WARLOCK = [
    "................",
    "....kkkkkk......",
    "...krrrrrrk.....",
    "....kFFFFk......",
    "....kFkkFk......",
    "....kFFFFk......",
    ".....kFFk.......",
    "....kPRRPkYwkk..",
    "...kPRrrrRPkYwk.",
    "...kPRrrrRPk.kk.",
    "...kPRrrrRPk....",
    "..kPPRrrrRPPk...",
    "..kPPPRRRPPPkmk.",
    "..kPPPPPPPPPk...",
    "...kPPPPPPPkk...",
    "....kkkkkkk.....",
]

# ----------------------------------------------------------------------------
# BOSSES 32x32
# ----------------------------------------------------------------------------
SPIDER_COLORS = {"k": "ink", "P": "purple", "p": "purple_d", "d": "dusk", "y": "yellow", "w": "white", "r": "red", "m": "mauve"}
SPIDER = [
    "................................",
    "................................",
    "....k......................k....",
    "....kk..................kk......",
    "...kppk................kppk.....",
    "...kppkk..............kkppk.....",
    "...kpppk..............kpppk.....",
    "....kpppkk..........kkpppk......",
    ".....kpppkk..kkkk..kkpppk.......",
    "......kpppkkkPPPPkkkpppk........",
    ".......kppPPPPPPPPPPppk.........",
    "........kPPPPPPPPPPPPk..........",
    ".........kPPPPPPPPPPk...........",
    "....kkykPPPPPPPPPPPPk...........",
    "...kyykkPPPkkPPkkPPPkk..........",
    "..kyyyykkPykkPPkkPyyk...........",
    "..kywyykkPPPPPPPPPPkk...........",
    "..kyyyykPPPPPPPPPPPPk...........",
    "..kkykkkPPPPPPPPPPkk...........",
    "...kkk.kPPPPPPPPPPk............",
    "......kPPkkkkkkkPPk............",
    ".....kPPk......kPPk............",
    "....kPPk........kPPk............",
    "...kPPk..........kPPk..........",
    "..kPPk............kPPk.........",
    "..kPk..............kPk..........",
    ".kPk................kPk.........",
    ".kk..................kk.........",
    "................................",
    "................................",
    "................................",
    "................................",
]
GOLEM_COLORS = {"k": "ink", "S": "sand", "s": "sand_d", "t": "sandstone", "y": "yellow", "w": "white", "o": "orange_d"}
GOLEM = [
    "................................",
    "................................",
    "..........kkkkkkkk..............",
    ".........kttttttttk.............",
    "........ktsstsststk............",
    "........ktsstkktsstk...........",
    "........ktsstkyykstk...........",
    "........ktsstykystk............",
    ".........ktsstkkstk.............",
    "..........ktsstsstk.............",
    ".....kkkkkttttttttk.............",
    "....ktssssttttttttttk...........",
    "...ktssttttttttttttstk..........",
    "...ktstttttttttttttstk..........",
    "..ktstttttttttttttttstk..........",
    "..ktsttttttttttttttttsk.........",
    "..ktstttttssttttsttttsk.........",
    "..ktssttttskttttsttttsk.........",
    "..ktsstttttttttttstttsk.........",
    "...ktssttttttttttstsstk.........",
    "...ktssttttttttttstsstk.........",
    "....kttsstttttttssttk...........",
    ".....kktssttttssttk.............",
    ".......ktsssstssk...............",
    "......kttttttttttk..............",
    ".....ktsttttttttstk.............",
    "....ktstttt.k.ttttstk............",
    "....ktstttkkkkttttstk............",
    "....ktssttttttttsstk.............",
    ".....kkkkkkkkkkkkkk..............",
    "................................",
    "................................",
]
GIANT_COLORS = {"k": "ink", "I": "ice", "i": "ice_d", "b": "blue_d", "w": "white", "m": "mauve", "t": "teal"}
GIANT = [
    "................................",
    "..........kkkkkkkk..............",
    ".........kIIIIIIIIk.............",
    "........kIIIIIIIIIIk............",
    "........kIiiiiiiiiIk............",
    "........kIikkkkkiIk.............",
    "........kIikkkkkiIk.............",
    "........kIIiiiiiiIk.............",
    ".........kIIIIIIIIk..............",
    "......kkkiiiiiiiiiikkk..........",
    ".....kIIIIIIIIIIIIIIIk..........",
    "....kIiIiIiIiIiIiIiIiIk..........",
    "....kIIIIIIIIIIIIIIIIIk..........",
    "....kIiIiiiiiiiiiiIiIk..........",
    "....kIIIIIIIIIIIIIIIIk..........",
    "....kIiIiIiIiIiIiIiIiIk..........",
    "....kIIIIIIIIIIIIIIIIk..........",
    ".....kIiIiIiIiIiIiIik...........",
    "......kIIIIIIIIIIIIk.............",
    ".....kIIkiiiiiiiikIIk............",
    "....kIiIkkkkkkkkkIiIik............",
    "....kIIkwwk....kwwkIIk...........",
    "....kIIkkkk....kkkkIIk...........",
    ".....kk..............kk..........",
    "......kIIIIk..kIIIIk.............",
    ".....kIiiIkkkkIiiIk..............",
    ".....kIiiIk..kIiiIk...............",
    "....kIiiiIk..kIiiiIk..............",
    "....kkkkkkk..kkkkkkk..............",
    "................................",
    "................................",
    "................................",
]
DRAGON_COLORS = {"k": "ink", "O": "orange", "o": "orange_d", "r": "red", "y": "yellow", "w": "white", "g": "gold_d"}
DRAGON = [
    "................................",
    "....k....................k......",
    "...kok..................kok.....",
    "...kook................kook.....",
    "..kooOk..k..........k..kOook...",
    "..koOOOkkok........kokkOOOok...",
    "..koOOOOOook.kkkk.koOOOOOok...",
    "...koOOOOOOokkOOkkOOOOOOOok....",
    "....kOOOOOOOkOOOOkOOOOOOOok....",
    ".....koOOOOOOkOyOkOOOOOOook.....",
    "......koOOOOOOOOOOOOOOOOok......",
    "....kkoOOOOOOOOOOOOOOOOkk......",
    "...kOokkoOOOOOOOOOOOkkOok......",
    "..kOOrOOOOOOOOOOOOOOOOrOOok.....",
    "..koOrOoOoOoOoOoOoOoOrOOok.....",
    "..koOrOrOrOrOrOrOrOrOrOOok.....",
    "..koOoOoOoOoOoOoOoOoOoOook.....",
    "...koOOOOOOOOOOOOOOOOOOok......",
    "....koOOOoOOOoOOOoOOOook.......",
    ".....koOOOOOOOOOOOOOOook........",
    "......koOoOoOoOoOoOoOok.........",
    ".....kOOOOOOOOOOOOOOOOOOk.......",
    "....kOOokkoOOOOOOOOokkOOOk......",
    "...kOOk....koOOOOk....kOOk.....",
    "...kOk......koOOk......kOok.....",
    "..kOOk.......koOk......kOok.....",
    "..kok.........kok......kok......",
    "..kk..........kk.......kk.......",
    "................................",
    "................................",
    "................................",
    "................................",
]
