"""Chaos Stone - core pixel-art helpers (stdlib + PIL only).

Style contract (Soul Knight look):
  - chibi proportions: big head, small body
  - hard 1px dark outline around every opaque silhouette
  - 2-tone shading: bottom/right darker, top/left lighter
  - saturated characters on dark dungeon backgrounds
"""
import os
from PIL import Image

# ----------------------------------------------------------------- palette
OUTLINE = (26, 18, 38, 255)          # very dark purple, never pure black
WHITE = (255, 255, 255, 255)
BLACK = (0, 0, 0, 255)
T = (0, 0, 0, 0)

SKIN = (255, 213, 163, 255)
SKIN_D = (224, 168, 118, 255)
HAIR_BROWN = (146, 89, 46, 255)
HAIR_DARK = (62, 45, 58, 255)
BLOND = (240, 198, 92, 255)
RED = (226, 74, 74, 255)
ORANGE = (240, 144, 52, 255)
YELLOW = (250, 222, 88, 255)
GREEN = (86, 190, 92, 255)
GREEN_D = (48, 130, 58, 255)
CYAN = (74, 210, 226, 255)
BLUE = (74, 134, 224, 255)
BLUE_D = (44, 84, 158, 255)
PURPLE = (150, 86, 200, 255)
PURPLE_D = (98, 54, 150, 255)
PINK = (240, 128, 176, 255)
BROWN = (146, 100, 60, 255)
BROWN_D = (100, 66, 40, 255)
GREY = (156, 156, 168, 255)
GREY_D = (104, 104, 118, 255)
SILVER = (214, 220, 232, 255)
SILVER_D = (150, 158, 176, 255)
BONE = (238, 232, 210, 255)
BONE_D = (196, 184, 152, 255)
GOLD = (244, 196, 48, 255)
GOLD_D = (184, 134, 24, 255)


def shade(rgb, f):
    """Scale a color's brightness by f (0..1)."""
    return (max(0, min(255, int(rgb[0] * f))),
            max(0, min(255, int(rgb[1] * f))),
            max(0, min(255, int(rgb[2] * f))), 255 if len(rgb) < 4 else rgb[3])


def mix(a, b, t):
    """Blend two colors; accepts 3- or 4-component tuples, always returns RGBA."""
    a4 = tuple(a) + (255,) * (4 - len(a))
    b4 = tuple(b) + (255,) * (4 - len(b))
    return tuple(int(a4[i] + (b4[i] - a4[i]) * t) for i in range(4))


class Canvas:
    """A tiny RGBA pixel canvas."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px_data = [[T for _ in range(w)] for _ in range(h)]

    def px(self, x, y, c):
        x, y = int(x), int(y)
        if len(c) == 3:
            c = (c[0], c[1], c[2], 255)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px_data[y][x] = c

    def get(self, x, y):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px_data[y][x]
        return T

    def rect(self, x, y, w, h, c):
        for yy in range(int(y), int(y + h)):
            for xx in range(int(x), int(x + w)):
                self.px(xx, yy, c)

    def frame(self, x, y, w, h, c):
        for xx in range(int(x), int(x + w)):
            self.px(xx, y, c)
            self.px(xx, y + h - 1, c)
        for yy in range(int(y), int(y + h)):
            self.px(x, yy, c)
            self.px(x + w - 1, yy, c)

    def ellipse(self, cx, cy, rx, ry, c):
        for yy in range(int(cy - ry), int(cy + ry) + 1):
            for xx in range(int(cx - rx), int(cx + rx) + 1):
                dx = (xx - cx) / max(0.001, rx)
                dy = (yy - cy) / max(0.001, ry)
                if dx * dx + dy * dy <= 1.0:
                    self.px(xx, yy, c)

    def ellipse_shaded(self, cx, cy, rx, ry, c, dark_f=0.82, light_f=1.12):
        self.ellipse(cx, cy, rx, ry, c)
        self.ellipse(cx - rx * 0.25, cy - ry * 0.35, rx * 0.55, ry * 0.55, shade(c, light_f))
        self.ellipse(cx + rx * 0.3, cy + ry * 0.45, rx * 0.5, ry * 0.45, shade(c, dark_f))

    def line(self, x0, y0, x1, y1, c):
        x0, y0, x1, y1 = int(x0), int(y0), int(x1), int(y1)
        dx, dy = abs(x1 - x0), abs(y1 - y0)
        sx = 1 if x0 < x1 else -1
        sy = 1 if y0 < y1 else -1
        err = dx - dy
        while True:
            self.px(x0, y0, c)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 > -dy:
                err -= dy
                x0 += sx
            if e2 < dx:
                err += dx
                y0 += sy

    def blit(self, other, ox, oy, flip_x=False):
        for yy in range(other.h):
            sy = yy
            if flip_x:
                for xx in range(other.w):
                    c = other.px_data[sy][other.w - 1 - xx]
                    if c[3] > 0:
                        self.px(ox + xx, oy + yy, c)
            else:
                for xx in range(other.w):
                    c = other.px_data[sy][xx]
                    if c[3] > 0:
                        self.px(ox + xx, oy + yy, c)

    def outline(self, c=OUTLINE, alpha_min=1):
        """Add a 1px outline around every opaque region."""
        adds = []
        for yy in range(self.h):
            for xx in range(self.w):
                if self.px_data[yy][xx][3] >= alpha_min:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = xx + dx, yy + dy
                        if 0 <= nx < self.w and 0 <= ny < self.h:
                            if self.px_data[ny][nx][3] < alpha_min:
                                adds.append((nx, ny, c))
        for x, y, col in adds:
            self.px(x, y, col)

    def darker_below(self, y_from, f):
        for yy in range(int(y_from), self.h):
            for xx in range(self.w):
                c = self.px_data[yy][xx]
                if c[3] > 0:
                    self.px_data[yy][xx] = shade(c, f)

    def image(self):
        img = Image.new("RGBA", (self.w, self.h), T)
        img.putdata([c for row in self.px_data for c in row])
        return img


def sheet(w, h):
    return Canvas(w, h)


def shadow_ellipse(c, cx, cy, rx, ry, alpha=90):
    for yy in range(int(cy - ry), int(cy + ry) + 1):
        for xx in range(int(cx - rx), int(cx + rx) + 1):
            dx = (xx - cx) / max(0.001, rx)
            dy = (yy - cy) / max(0.001, ry)
            if dx * dx + dy * dy <= 1.0:
                old = c.get(xx, yy)
                if old[3] == 0:
                    c.px(xx, yy, (10, 6, 18, alpha))


def save(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)


# ----------------------------------------------------------------- faces
def face(c, x, y, skin, eye_col=HAIR_DARK, blink=False, angry=False, look=-1):
    """Draws a chibi face in a 9x7 zone: big eyes (2px) with 1px shine."""
    # eyes
    ex_l, ex_r = x + 2, x + 6
    ey = y + 3
    if blink:
        c.px(ex_l, ey, eye_col); c.px(ex_l + 1, ey, eye_col)
        c.px(ex_r, ey, eye_col); c.px(ex_r + 1, ey, eye_col)
    else:
        c.rect(ex_l, ey, 2, 2, WHITE)
        c.rect(ex_r, ey, 2, 2, WHITE)
        c.px(ex_l + (0 if look < 0 else 1), ey + 1, eye_col)
        c.px(ex_r + (0 if look < 0 else 1), ey + 1, eye_col)
        c.px(ex_l, ey, (255, 255, 255, 255))
    if angry:
        c.line(x + 1, ey - 1, x + 3, ey, OUTLINE)
        c.line(x + 7, ey - 1, x + 5, ey, OUTLINE)
    # blush / mouth
    c.px(x + 4, y + 5, shade(skin, 0.7))
    c.px(x + 4, y + 5, mix(skin, RED, 0.4) if not angry else OUTLINE)
