#!/usr/bin/env python3
"""Tiny Hero - generate all SFX + chiptune music WAVs into assets/audio/.
Run: python3 tools/generate_audio.py
"""
import os
import wave
import numpy as np

SR = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio")

def t_axis(dur):
    return np.arange(int(SSR(dur))) / SR

def SSR(dur):
    return int(dur * SR)

def pulse(freq, dur, vol=0.5, duty=0.25):
    t = np.arange(SSR(dur)) / SR
    ph = (t * freq) % 1.0
    return vol * np.where(ph < duty, 1.0, -1.0)

def square(freq, dur, vol=0.5):
    t = np.arange(SSR(dur)) / SR
    return vol * np.sign(np.sin(2 * np.pi * freq * t))

def triangle(freq, dur, vol=0.5):
    t = np.arange(SSR(dur)) / SR
    return vol * (2 * np.abs(2 * ((t * freq) % 1.0) - 1.0) - 1.0)

def saw(freq, dur, vol=0.4):
    t = np.arange(SSR(dur)) / SR
    return vol * (2 * ((t * freq) % 1.0) - 1.0)

def sine(freq, dur, vol=0.5):
    t = np.arange(SSR(dur)) / SR
    return vol * np.sin(2 * np.pi * freq * t)

def noise(dur, vol=0.5):
    return vol * np.random.uniform(-1, 1, SSR(dur))

def sweep(f0, f1, dur, vol=0.5, wavef=pulse):
    t = np.arange(SSR(dur)) / SR
    freqs = f0 + (f1 - f0) * (t / dur)
    phase = 2 * np.pi * np.cumsum(freqs) / SR
    if wavef == pulse:
        ph = (phase / (2 * np.pi)) % 1.0
        return vol * np.where(ph < 0.5, 1.0, -1.0)
    return vol * np.sin(phase)

def env(data, attack=0.005, release=None):
    n = len(data)
    rel = release if release is not None else n
    a = np.linspace(0, 1, max(1, int(attack * SR)))
    r = np.linspace(1, 0, max(1, int(rel * SR)))
    out = np.array(data, dtype=np.float64)
    na = len(a)
    nr = min(n, int(rel * SR))
    out[:na] *= a[:min(n, na)]
    if nr > 0:
        out[-nr:] *= r[:min(n, nr)]
    return out

def mix_at(base, clip, at_sec):
    pos = int(at_sec * SR)
    need = pos + len(clip) - len(base)
    if need > 0:
        base = np.concatenate([base, np.zeros(need)])
    base[pos:pos + len(clip)] += clip
    return base

def padmix(*clips):
    n = max(len(c) for c in clips)
    out = np.zeros(n)
    for c in clips:
        out[:len(c)] += c
    return out

def write(name, data):
    os.makedirs(OUT, exist_ok=True)
    data = np.clip(data, -1.0, 1.0)
    pcm = (data * 32000).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(pcm.tobytes())
    print("  + %s.wav (%.2fs)" % (name, len(pcm) / SR))

N = {}

# ---------------- SFX ----------------
write("hit", env(padmix(noise(0.07, 0.5), triangle(90, 0.07, 0.4)), 0.002, 0.05))
write("hurt", env(padmix(sweep(420, 120, 0.22, 0.5, square), noise(0.1, 0.2)), 0.002, 0.12))
write("die", env(padmix(sweep(500, 80, 0.28, 0.45, saw), noise(0.2, 0.25)), 0.002, 0.18))
write("pickup", env(sweep(620, 980, 0.09, 0.4, pulse), 0.004, 0.03))
write("coin", env(np.concatenate([pulse(1318, 0.06, 0.4), pulse(1760, 0.1, 0.4)]), 0.003, 0.06))
write("levelup", env(np.concatenate([pulse(523, 0.08, 0.4), pulse(659, 0.08, 0.4),
                                    pulse(784, 0.08, 0.4), pulse(1046, 0.16, 0.45)]), 0.004, 0.1))
write("card", env(padmix(sine(880, 0.05, 0.35), sine(1760, 0.08, 0.25)), 0.003, 0.05))
write("shoot", env(padmix(noise(0.05, 0.3), sweep(700, 200, 0.06, 0.3, pulse)), 0.001, 0.04))
write("explosion", env(padmix(noise(0.5, 0.55), sine(60, 0.5, 0.5), noise(0.25, 0.3)), 0.002, 0.35))
write("lightning", env(padmix(sweep(2400, 300, 0.18, 0.5, square), noise(0.15, 0.35)), 0.001, 0.12))
write("chest", env(np.concatenate([pulse(659, 0.09, 0.4), pulse(784, 0.09, 0.4),
                                  pulse(988, 0.09, 0.4), pulse(1318, 0.18, 0.45)]), 0.004, 0.08))
write("boss", env(padmix(saw(58, 0.7, 0.5), noise(0.5, 0.2), sweep(120, 55, 0.7, 0.3, saw)), 0.01, 0.4))
write("evolve", env(padmix(sweep(300, 1600, 0.45, 0.45, triangle), sweep(450, 2400, 0.45, 0.25, pulse)), 0.01, 0.25))
write("ui", env(square(1000, 0.03, 0.3), 0.001, 0.02))

# ---------------- MUSIC ----------------
NOTES = {"A2": 110.0, "C3": 130.8, "D3": 146.8, "E3": 164.8, "F3": 174.6, "G3": 196.0,
         "A3": 220.0, "B3": 246.9, "C4": 261.6, "D4": 293.7, "E4": 329.6, "F4": 349.2,
         "G4": 392.0, "A4": 440.0, "B4": 493.9, "C5": 523.3, "D5": 587.3, "E5": 659.3,
         "G5": 784.0, "A5": 880.0}

def game_track():
    bpm = 150
    step = 60.0 / bpm / 4  # 16th
    total = 16 * 4 * 12  # 12 bars of 16ths
    buf = np.zeros(int(SR * (step * total + 1.2)))
    # bass riff (A minor) per bar: A2 A2 C3 A2 / G2... use roots
    roots = ["A2", "A2", "F3", "G3"]
    for bar in range(12):
        root = roots[bar % 4]
        f = NOTES[root]
        for s in range(0, 16, 2):
            at = (bar * 16 + s) * step
            clip = env(pulse(f / 2, step * 1.6, 0.34, 0.5), 0.002, 0.05)
            buf = mix_at(buf, clip, at)
    # lead melody (adventurous minor riff)
    melody = ["A4", "C5", "E5", "D5", "C5", "A4", "B4", "C5",
              "A4", "C5", "E5", "G5", "E5", "D5", "C5", "B4"]
    for bar in range(12):
        for s in range(16):
            at = (bar * 16 + s) * step
            if (s + bar) % 2 == 0:
                note = melody[(s + bar * 3) % len(melody)]
                clip = env(pulse(NOTES[note], step * 1.4, 0.2, 0.25), 0.002, 0.08)
                buf = mix_at(buf, clip, at)
    # drums: kick + hat
    for bar in range(12):
        for s in range(16):
            at = (bar * 16 + s) * step
            if s % 4 == 0:
                buf = mix_at(buf, env(sine(65, 0.09, 0.5), 0.001, 0.07), at)
            if s % 2 == 1:
                buf = mix_at(buf, env(noise(0.02, 0.12), 0.001, 0.01), at)
    return buf

def menu_track():
    bpm = 92
    step = 60.0 / bpm / 2  # 8ths
    total = 8 * 8
    buf = np.zeros(int(SR * (step * total + 1.0)))
    chords = [["A3", "C4", "E4"], ["F3", "A3", "C4"], ["C3", "E3", "G3"], ["G3", "B3", "D4"]]
    for bar in range(8):
        chord = chords[bar % 4]
        for s in range(8):
            at = (bar * 8 + s) * step
            note = NOTES[chord[s % len(chord)]]
            clip = env(triangle(note * 2, step * 0.9, 0.22), 0.01, 0.4)
            buf = mix_at(buf, clip, at)
        # soft bass
        buf = mix_at(buf, env(triangle(NOTES[chord[0]] / 2, step * 3.5, 0.3), 0.02, 1.2), bar * 8 * step)
    return buf

write("music_game", game_track() * 0.9)
write("music_menu", menu_track() * 0.9)
print("\nDONE: audio files in", OUT)
