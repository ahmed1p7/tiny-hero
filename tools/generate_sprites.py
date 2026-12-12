#!/usr/bin/env python3
"""Chaos Stone - generate ALL pixel art into assets/sprites/ (deterministic).
Run from repo root:  python3 tools/generate_sprites.py
"""
import os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import art_chars
import art_enemies
import art_world
import art_fx
import art_ui

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "sprites")


def main():
    os.makedirs(OUT, exist_ok=True)
    print("Chaos Stone art ->", OUT)
    art_chars.build_all()
    art_enemies.build_all()
    art_world.build_all()
    art_fx.build()
    art_ui.build()
    print("DONE")


if __name__ == "__main__":
    main()
