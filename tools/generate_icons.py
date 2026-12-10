"""Generate Android launcher icons from the knight sprite sheet.

Run from the repo root or from tools/:
    python3 tools/generate_icons.py
Outputs assets/icons/icon_192.png, icon_fg.png, icon_bg.png.
"""
from PIL import Image
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "assets", "sprites", "knight.png")
OUT = os.path.join(ROOT, "assets", "icons")
BG = (43, 35, 64, 255)  # game background #2b2340


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    sheet = Image.open(SRC).convert("RGBA")
    cell = sheet.crop((0, 0, 16, 16))  # first frame of the knight sheet

    def make(size: int, art: int, with_bg: bool) -> Image.Image:
        img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        if with_bg:
            img.paste(Image.new("RGBA", (size, size), BG), (0, 0))
        scaled = cell.resize((art, art), Image.NEAREST)
        img.paste(scaled, ((size - art) // 2, (size - art) // 2), scaled)
        return img

    make(192, 128, True).save(os.path.join(OUT, "icon_192.png"))
    make(432, 256, True).save(os.path.join(OUT, "icon_fg.png"))
    Image.new("RGBA", (432, 432), BG).save(os.path.join(OUT, "icon_bg.png"))
    print("icons written to", OUT)


if __name__ == "__main__":
    main()
