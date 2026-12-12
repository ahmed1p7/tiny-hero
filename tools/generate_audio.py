#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Chaos Stone - audio pack generator (deterministic, Python stdlib only).

Synthesizes every music track and sound effect of the game into assets/audio/:

  * SFX   -> 22050 Hz / mono / 16-bit WAV  (always)
  * MUSIC -> 22050 Hz / mono / 16-bit WAV, then - if ffmpeg is found -
             transcoded to OGG Vorbis (-b:a 96k) and the temp WAV deleted.
             If ffmpeg is missing the WAVs are kept as-is.

The script is fully deterministic (fixed seeds, no time / environment
dependent input): running it twice produces byte-identical files.  The Ogg
page serial numbers (randomised by libogg) are rewritten to a fixed value and
the page CRCs recomputed, so even the ffmpeg output is reproducible.

Only stdlib is used: wave, math, struct, random, os (os.system drives ffmpeg).

Usage:
    python3 tools/generate_audio.py
"""
import math
import os
import random
import struct
import wave

SR = 22050                 # sample rate of every synthesized file
PEAK = 0.891               # -1 dBFS normalisation target
BASE_SEED = 0x5EED         # all per-sound seeds derive from this
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio")
OGG_SERIAL = 0x43485331    # fixed Ogg stream serial ("CHS1") for reproducible output


# ============================================================================
#  Small numeric / wave helpers
# ============================================================================
def ns(sec):
    """seconds -> sample count"""
    return max(1, int(round(sec * SR)))


def noise(n, rng):
    return [rng.uniform(-1.0, 1.0) for _ in range(n)]


def pulse(freq, n, duty=0.5):
    """Zero-mean pulse wave (duty 0.5 = square, 0.25 / 0.125 = classic NES)."""
    inc = freq / SR
    m = max(duty, 1.0 - duty)
    hi = (1.0 - duty) / m
    lo = -duty / m
    return [hi if (i * inc) % 1.0 < duty else lo for i in range(n)]


def triangle(freq, n):
    inc = freq / SR
    return [4.0 * p if p < 0.25 else (2.0 - 4.0 * p if p < 0.75 else 4.0 * p - 4.0)
            for p in ((i * inc) % 1.0 for i in range(n))]


def saw(freq, n):
    inc = freq / SR
    return [2.0 * ((i * inc) % 1.0) - 1.0 for i in range(n)]


def sine(freq, n):
    w = 2.0 * math.pi * freq / SR
    return [math.sin(w * i) for i in range(n)]


def sweep(kind, f0, f1, dur, duty=0.5, curve="exp", vib=0.0, vib_hz=6.0, rng=None):
    """Phase-accumulating oscillator with linear/exponential pitch glide."""
    n = ns(dur)
    T = n / SR
    two_pi = 2.0 * math.pi
    m = max(duty, 1.0 - duty)
    hi = (1.0 - duty) / m
    lo = -duty / m
    ph = 0.0
    out = []
    exp_glide = curve == "exp" and f1 != f0
    for i in range(n):
        t = i / SR
        if f1 == f0:
            f = f0
        elif exp_glide:
            f = f0 * (f1 / f0) ** (t / T)
        else:
            f = f0 + (f1 - f0) * t / T
        if vib:
            f *= 1.0 + vib * math.sin(two_pi * vib_hz * t)
        ph += f / SR
        p = ph % 1.0
        if kind == "pulse":
            out.append(hi if p < duty else lo)
        elif kind == "tri":
            out.append(4.0 * p if p < 0.25 else (2.0 - 4.0 * p if p < 0.75 else 4.0 * p - 4.0))
        elif kind == "saw":
            out.append(2.0 * p - 1.0)
        elif kind == "sine":
            out.append(math.sin(two_pi * p))
        elif kind == "noise":
            out.append(rng.uniform(-1.0, 1.0))
        else:
            raise ValueError(kind)
    return out


def apply_env(x, attack=0.002, decay=None, sustain=1.0, release=0.003):
    """In-place envelope. Guarantees x[0] == 0 and x[-1] == 0 (no clicks)."""
    n = len(x)
    if n == 0:
        return x
    a = max(1, min(n, int(attack * SR)))
    r = max(1, min(n, int(release * SR)))
    d = max(0, min(n, int(decay * SR))) if decay else 0
    tau = (d / 4.0) if d > 0 else 1.0
    for i in range(n):
        if i < a:
            g = i / a
        elif i < a + d:
            g = sustain + (1.0 - sustain) * math.exp(-(i - a) / tau)
        else:
            g = sustain
        if i >= n - r:
            g *= (n - 1 - i) / r
        x[i] *= g
    return x


def decay_env(x, attack, tau, release=0.003):
    """Percussive envelope: fast attack, exponential decay (time constant tau)."""
    return apply_env(x, attack, tau * 4.0, 0.0, release)


def gain(x, g):
    return [v * g for v in x] if g != 1.0 else x


def lowpass(x, fc):
    a = 1.0 - math.exp(-2.0 * math.pi * fc / SR)
    y = 0.0
    out = []
    for v in x:
        y += a * (v - y)
        out.append(y)
    return out


def highpass(x, fc):
    a = 1.0 - math.exp(-2.0 * math.pi * fc / SR)
    y = 0.0
    out = []
    for v in x:
        y += a * (v - y)
        out.append(v - y)
    return out


def swept_noise(n, fc0, fc1, rng, high=False):
    """Noise through a one-pole filter whose cutoff glides fc0 -> fc1."""
    x = noise(n, rng)
    y = 0.0
    out = []
    ratio = fc1 / fc0
    for i, v in enumerate(x):
        fc = fc0 * ratio ** (i / n)
        a = 1.0 - math.exp(-2.0 * math.pi * fc / SR)
        y += a * (v - y)
        out.append(v - y if high else y)
    return out


def overlay(*parts):
    """Mix (clip, start_sec, gain) tuples into one buffer."""
    n = 0
    for c, at, g in parts:
        n = max(n, int(round(at * SR)) + len(c))
    buf = [0.0] * n
    for c, at, g in parts:
        p = int(round(at * SR))
        for i, v in enumerate(c):
            buf[p + i] += v * g
    return buf


# ============================================================================
#  Note / chord helpers
# ============================================================================
_SEMI = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
CHORD_TYPES = {
    "": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10),
    "maj7": (0, 4, 7, 11), "dim": (0, 3, 6), "sus4": (0, 5, 7), "6": (0, 4, 7, 9),
}


def _midi_hz(midi):
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)


def note_freq(name):
    """Scientific pitch notation -> Hz ('C4', 'F#5', 'Bb3', 'G#4')."""
    letter = name[0].upper()
    rest = name[1:]
    acc = 0
    if rest[:1] in ("#", "b"):
        acc = 1 if rest[0] == "#" else -1
        rest = rest[1:]
    return _midi_hz((int(rest) + 1) * 12 + _SEMI[letter] + acc)


def parse_chord(sym):
    letter = sym[0].upper()
    i = 1
    acc = 0
    if sym[i:i + 1] in ("#", "b"):
        acc = 1 if sym[i] == "#" else -1
        i += 1
    return _SEMI[letter] + acc, CHORD_TYPES[sym[i:]]


def chord_freqs(sym, octave):
    root_pc, ivs = parse_chord(sym)
    return [_midi_hz((octave + 1) * 12 + root_pc + iv) for iv in ivs]


def bass_freq(sym, degree, octave=2):
    root_pc, ivs = parse_chord(sym)
    table = {"R": 0, "O": 12, "5": 7, "O5": 19, "3": ivs[1], "O3": 12 + ivs[1],
             "r5": -5, "b7": 10, "7": ivs[3] if len(ivs) > 3 else 10}
    return _midi_hz((octave + 1) * 12 + root_pc + table[degree])


# ============================================================================
#  Instruments + drum kit (for music)
# ============================================================================
class Inst:
    """Chip instrument: waveform + ADSR-ish envelope, rendered per (freq, n)."""

    def __init__(self, name, kind, duty=0.5, attack=0.002, decay=0.06,
                 sustain=0.75, release=0.025):
        self.name, self.kind, self.duty = name, kind, duty
        self.attack, self.decay, self.sustain, self.release = attack, decay, sustain, release

    def render(self, freq, n):
        if self.kind == "pulse":
            x = pulse(freq, n, self.duty)
        elif self.kind == "tri":
            x = triangle(freq, n)
        else:
            x = saw(freq, n)
        rel = min(self.release, 0.45 * n / SR)
        return apply_env(x, self.attack, self.decay, self.sustain, rel)


LEAD_50 = Inst("lead50", "pulse", 0.5)
LEAD_25 = Inst("lead25", "pulse", 0.25)
LEAD_125 = Inst("lead125", "pulse", 0.125, attack=0.003, decay=0.08, sustain=0.7, release=0.03)
ARP_TRI = Inst("arp_tri", "tri", attack=0.002, decay=0.05, sustain=0.5, release=0.02)
ARP_125 = Inst("arp125", "pulse", 0.125, attack=0.001, decay=0.05, sustain=0.5, release=0.015)
BASS_TRI = Inst("bass_tri", "tri", attack=0.003, decay=0.1, sustain=0.8, release=0.02)
BASS_50 = Inst("bass50", "pulse", 0.5, attack=0.002, decay=0.08, sustain=0.7, release=0.02)
DRONE = Inst("drone", "tri", attack=0.05, decay=0.3, sustain=0.85, release=0.15)
STAB_25 = Inst("stab25", "pulse", 0.25, attack=0.002, decay=0.1, sustain=0.5, release=0.03)


# ---- drum kit -------------------------------------------------------------
def drum_kick(rng, n=None):
    x = sweep("sine", 150, 42, (n or ns(0.16)) / SR)
    decay_env(x, 0.001, 0.045)
    click = highpass(noise(min(ns(0.005), len(x)), rng), 2500)
    decay_env(click, 0.0003, 0.0015)
    return overlay((x, 0.0, 1.0), (click, 0.0, 0.5))


def drum_snare(rng, n=None):
    n = n or ns(0.14)
    body = highpass(lowpass(noise(n, rng), 7000), 500)
    decay_env(body, 0.0005, 0.035)
    tone = sweep("tri", 190, 150, n / SR)
    decay_env(tone, 0.001, 0.03)
    return overlay((body, 0.0, 1.0), (tone, 0.0, 0.6))


def drum_hat(rng, n=None, dur=0.03):
    x = highpass(noise(n or ns(dur), rng), 6500)
    return decay_env(x, 0.0003, (n or ns(dur)) / SR / 3.0)


def drum_hat_open(rng, n=None):
    return drum_hat(rng, n, 0.12)


def _tom(rng, f0, f1, n):
    x = sweep("sine", f0, f1, n / SR)
    decay_env(x, 0.001, n / SR / 3.5)
    skin = lowpass(noise(n, rng), 1500)
    decay_env(skin, 0.0005, 0.006)
    return overlay((x, 0.0, 1.0), (skin, 0.0, 0.35))


def drum_tom_h(rng, n=None):
    return _tom(rng, 175, 110, n or ns(0.2))


def drum_tom_l(rng, n=None):
    return _tom(rng, 120, 68, n or ns(0.25))


def drum_crash(rng, n=None):
    n = n or ns(0.5)
    x = highpass(noise(n, rng), 3500)
    decay_env(x, 0.001, 0.15)
    ring = [a + b for a, b in zip(sine(2400, n), sine(3170, n))]
    decay_env(ring, 0.001, 0.08)
    return overlay((x, 0.0, 1.0), (ring, 0.0, 0.12))


DRUMS = {"kick": drum_kick, "snare": drum_snare, "hat": drum_hat, "hat_open": drum_hat_open,
         "tom_h": drum_tom_h, "tom_l": drum_tom_l, "crash": drum_crash}


# ============================================================================
#  Sequencer
# ============================================================================
class Song:
    """16-steps-per-bar chiptune sequencer with clip caching and strict
    bar-boundary bookkeeping (notes never spill past the loop end)."""

    def __init__(self, bpm, bars, seed, tail=0.0):
        self.step_sec = 60.0 / bpm / 4.0
        self.total_steps = bars * 16
        self.total = self.pos(self.total_steps) + ns(tail)
        self.buf = [0.0] * self.total
        self.rng = random.Random(seed)
        self._inst_cache = {}
        self._drum_cache = {}

    def pos(self, step):
        return int(round(step * self.step_sec * SR))

    def put(self, step, dur, inst, freq, vol=1.0, echo=None):
        p0 = self.pos(step)
        p1 = self.pos(step + dur)
        if p1 > self.total:
            raise ValueError("note at step %d (+%d) runs past the end" % (step, dur))
        n = max(1, p1 - p0)
        key = (inst.name, freq, n)
        clip = self._inst_cache.get(key)
        if clip is None:
            clip = self._inst_cache[key] = inst.render(freq, n)
        self._mix(p0, clip, vol)
        if echo:
            for off, g in echo:
                self.put(step + off, dur, inst, freq, vol * g)

    def drum(self, step, kind, vol):
        pos = self.pos(step)
        max_n = self.total - pos
        if max_n <= 1:
            return
        clip = self._drum_cache.get((kind, 0))
        if clip is None:
            clip = self._drum_cache[(kind, 0)] = DRUMS[kind](self.rng)
        if len(clip) > max_n:                    # last steps of the loop: shorter hit
            key = (kind, max_n)
            clip = self._drum_cache.get(key) or self._drum_cache.setdefault(key, DRUMS[kind](self.rng, max_n))
        self._mix(pos, clip, vol)

    def _mix(self, pos, clip, vol):
        if pos >= self.total:
            return
        end = pos + len(clip)
        if end > self.total:                    # rounding remainder only (<= 1 sample)
            clip = clip[:self.total - pos]
            end = self.total
        seg = self.buf[pos:end]
        if vol == 1.0:
            self.buf[pos:end] = [a + b for a, b in zip(seg, clip)]
        else:
            self.buf[pos:end] = [a + b * vol for a, b in zip(seg, clip)]

    def render(self):
        if abs(self.buf[0]) > 1e-6 or abs(self.buf[-1]) > 0.02:
            raise ValueError("loop edges are not silent (click risk): %r %r" % (self.buf[0], self.buf[-1]))
        self.buf[0] = 0.0
        self.buf[-1] = 0.0
        return self.buf


def parse_pattern(pat):
    out = []
    for tok in pat.split():
        name, _, d = tok.rpartition(":")
        out.append((None if name == "r" else note_freq(name), int(d)))
    return out


def melody(song, start_bar, bars, inst, vol, echo=None):
    """Place melodies written as one 16-step string per bar: 'E5:3 G5:1 r:2 ...'."""
    for b, pat in enumerate(bars):
        events = parse_pattern(pat)
        if sum(d for _, d in events) != 16:
            raise ValueError("bar %d sums to %d steps: %r" % (start_bar + b, sum(d for _, d in events), pat))
        step = (start_bar + b) * 16
        for f, d in events:
            if f:
                song.put(step, d, inst, f, vol, echo)
            step += d


def arp(song, start_bar, bars, prog, pattern, inst, vol, step=2, octave=3):
    """Chord-tone arpeggio; prog is the per-bar chord list of the whole song."""
    for b in range(bars):
        tones = chord_freqs(prog[start_bar + b], octave)
        for k in range(16 // step):
            s = (start_bar + b) * 16 + k * step
            song.put(s, step, inst, tones[pattern[k % len(pattern)] % len(tones)], vol * (1.0 if k % 2 == 0 else 0.8))


def bassline(song, start_bar, bars, prog, pattern, inst, vol):
    """pattern: [(step_in_bar, degree, dur), ...]; degree in R/O/5/O5/3/b7."""
    for b in range(bars):
        chord = prog[start_bar + b]
        for s, deg, dur in pattern:
            song.put((start_bar + b) * 16 + s, dur, inst, bass_freq(chord, deg), vol)


def drums(song, start_bar, bars, pattern, g_kick, g_snare, g_hat):
    """pattern keys: kick, snare, hat (g_hat), hat2 (0.4*g_hat), openhat, tom_h, tom_l."""
    for b in range(bars):
        base = (start_bar + b) * 16
        for s in pattern.get("kick", ()):
            song.drum(base + s, "kick", g_kick)
        for s in pattern.get("snare", ()):
            song.drum(base + s, "snare", g_snare)
        for s in pattern.get("hat", ()):
            song.drum(base + s, "hat", g_hat * (1.0 if s % 4 == 0 else 0.75))
        for s in pattern.get("hat2", ()):
            song.drum(base + s, "hat", g_hat * 0.4)
        for s in pattern.get("openhat", ()):
            song.drum(base + s, "hat_open", g_hat)
        for s in pattern.get("tom_h", ()):
            song.drum(base + s, "tom_h", g_snare * 1.5)
        for s in pattern.get("tom_l", ()):
            song.drum(base + s, "tom_l", g_snare * 1.5)


def fill(song, bar, steps, kind, vol):
    for s in steps:
        song.drum(bar * 16 + s, kind, vol)


HAT8 = [0, 2, 4, 6, 8, 10, 12, 14]
HAT16_OFF = [1, 3, 5, 7, 9, 11, 13, 15]


# ============================================================================
#  MUSIC
# ============================================================================
def build_menu():
    """menu_theme - calm, curious C major at 100 bpm (16 bars = 38.4 s)."""
    s = Song(100, 16, BASE_SEED + 1)
    prog = ["C", "Am", "F", "G", "C", "Am", "Dm7", "G",
            "F", "Em", "Dm", "G", "C", "Am", "F", "G"]
    bassline(s, 0, 16, prog, [(0, "R", 7), (8, "5", 7)], BASS_TRI, 0.30)
    arp(s, 0, 16, prog, [0, 1, 2, 1], ARP_TRI, 0.12, step=2, octave=3)
    melody(s, 0, [
        "E5:3 G5:1 C6:4 G5:2 E5:2 C5:4",
        "A4:3 C5:1 E5:4 C5:2 A4:2 E5:4",
        "F5:2 E5:2 D5:2 C5:2 A4:4 C5:4",
        "B4:4 D5:4 G4:2 B4:2 D5:4",
        "G5:3 E5:1 C5:4 E5:2 G5:2 C6:4",
        "A5:4 E5:4 C5:4 A4:4",
        "D5:2 F5:2 A5:4 F5:2 D5:2 C5:4",
        "B4:2 D5:2 G5:6 F5:2 D5:4",
    ], LEAD_25, 0.20)
    melody(s, 8, [
        "A5:2 G5:2 F5:2 A5:2 C6:4 A5:4",
        "G5:2 E5:2 B4:2 E5:2 G5:4 B5:4",
        "F5:2 A5:2 D6:4 A5:2 F5:2 D5:4",
        "G5:2 B5:2 D6:4 B5:2 G5:2 D5:4",
        "E5:4 G5:2 C6:2 E6:4 C6:4",
        "A5:4 C6:2 E6:2 A5:4 E5:4",
        "F5:2 A5:2 C6:4 A5:4 F5:4",
        "G5:2 F5:2 D5:2 B4:2 D5:8",
    ], LEAD_25, 0.22)
    drums(s, 0, 8, {"kick": [0, 8], "snare": [12], "hat": [4, 12]}, 0.55, 0.22, 0.10)
    drums(s, 8, 8, {"kick": [0, 8], "snare": [4, 12], "hat": [2, 6, 10, 14]}, 0.6, 0.25, 0.11)
    return s.render()


def build_forest():
    """world_forest - upbeat adventurous G major at 130 bpm (24 bars = 44.3 s)."""
    s = Song(130, 24, BASE_SEED + 2)
    prog = ["G", "D", "Em", "C", "G", "D", "C", "D",
            "C", "D", "G", "Em", "C", "D", "G", "G",
            "Em", "C", "G", "D", "Em", "C", "D", "D"]
    bounce = [(0, "R", 2), (2, "O", 2), (4, "5", 2), (6, "O", 2),
              (8, "R", 2), (10, "O", 2), (12, "5", 2), (14, "O", 2)]
    bassline(s, 0, 24, prog, bounce, BASS_TRI, 0.32)
    arp(s, 0, 16, prog, [0, 2, 1, 2], ARP_125, 0.08, step=2, octave=4)
    arp(s, 16, 8, prog, [0, 2, 1, 2], ARP_125, 0.10, step=2, octave=4)
    melody(s, 0, [
        "B4:2 D5:2 G5:4 D5:2 B4:2 D5:4",
        "A5:2 F#5:2 D5:4 A4:2 D5:2 F#5:4",
        "G5:2 E5:2 B4:4 E5:2 G5:2 B5:4",
        "A5:4 G5:2 E5:2 C5:4 G4:4",
        "D5:1 E5:1 D5:2 B4:2 G4:4 B4:2 D5:2 G5:2",
        "A5:2 D5:2 F#5:2 A5:2 F#5:2 D5:2 A4:4",
        "E5:2 G5:2 C6:4 G5:2 E5:2 C5:4",
        "D5:2 E5:2 F#5:2 E5:2 D5:4 A4:4",
        "G5:3 E5:1 C5:4 E5:2 G5:2 C6:4",
        "A5:3 F#5:1 D5:4 F#5:2 A5:2 D6:4",
        "B5:4 G5:2 D5:2 B4:4 D5:4",
        "E5:2 G5:2 B5:2 A5:2 G5:2 E5:2 B4:4",
        "C5:2 E5:2 G5:4 E5:2 C5:2 E5:4",
        "F#5:2 A5:2 D6:4 A5:2 F#5:2 D5:4",
        "G5:2 B5:2 D6:4 B5:2 G5:2 D5:4",
        "A5:2 B5:2 A5:2 G5:2 D5:4 B4:4",
    ], LEAD_25, 0.24)
    melody(s, 16, [
        "E5:1 E5:1 G5:2 B5:2 E6:4 D6:2 B5:2 G5:2",
        "C6:2 B5:2 G5:2 E5:2 G5:4 C6:4",
        "B5:2 G5:2 D5:2 G5:2 B5:4 D6:4",
        "A5:2 F#5:2 D5:2 F#5:2 A5:4 D6:4",
        "E6:2 D6:2 B5:2 G5:2 B5:4 E5:4",
        "G5:2 A5:2 B5:2 C6:2 E6:4 C6:4",
        "D6:4 A5:2 F#5:2 A5:2 D6:2 F#5:4",
        "A5:2 D5:2 F#5:2 A5:2 D6:4 A5:4",
    ], LEAD_25, 0.26)
    drums(s, 0, 16, {"kick": [0, 8, 10], "snare": [4, 12], "hat": HAT8, "openhat": [6]}, 0.6, 0.32, 0.12)
    for b in (3, 7, 11, 15):
        fill(s, b, [13, 14], "tom_h", 0.45)
        fill(s, b, [15], "tom_l", 0.45)
    s.drum(16 * 16, "crash", 0.3)
    drums(s, 16, 8, {"kick": [0, 3, 8, 11], "snare": [4, 12], "hat": HAT8,
                     "hat2": HAT16_OFF, "openhat": [14]}, 0.65, 0.34, 0.13)
    for b in (19, 23):
        fill(s, b, [13, 14], "tom_h", 0.45)
        fill(s, b, [15], "tom_l", 0.45)
    return s.render()


def build_castle():
    """world_castle - dark, sparse A minor at 110 bpm with echo (18 bars = 39.3 s)."""
    s = Song(110, 18, BASE_SEED + 3)
    prog = ["Am", "Am", "F", "F", "Dm", "E"] * 3
    echo = ((3, 0.45), (6, 0.2))
    for b in range(18):
        s.put(b * 16, 15, DRONE, bass_freq(prog[b], "R"), 0.32)
        if prog[b] == "E":
            s.put(b * 16 + 8, 7, DRONE, bass_freq("E", "3"), 0.14)
    for b in range(12, 18):                       # section B gets a bit more pulse
        s.put(b * 16 + 8, 3, BASS_TRI, bass_freq(prog[b], "O"), 0.18)
    for start in (2, 8, 14):
        arp(s, start, 2, prog, [2, 1, 0, 1], ARP_TRI, 0.09, step=2, octave=4)
    melody(s, 0, [
        "A4:6 r:2 E5:4 r:4",
        "C5:6 r:2 B4:4 r:4",
        "A4:4 C5:4 F5:6 r:2",
        "E5:8 r:8",
        "D5:4 F5:4 E5:4 D5:4",
        "B4:6 r:2 G#4:4 r:4",
        "E5:6 r:2 A5:4 r:4",
        "G5:6 r:2 E5:4 r:4",
        "F5:4 E5:4 D5:6 r:2",
        "C5:8 r:8",
        "D5:4 A4:4 F5:4 D5:4",
        "G#5:6 r:2 B4:4 r:4",
    ], LEAD_125, 0.24, echo)
    melody(s, 12, [
        "A5:2 G5:2 E5:2 C5:2 E5:4 A4:4",
        "B4:2 C5:2 D5:2 E5:2 G5:4 E5:4",
        "F5:4 E5:2 D5:2 C5:4 A4:4",
        "D5:6 r:2 C5:4 r:4",
        "D5:2 F5:2 A5:2 G5:2 F5:4 E5:4",
        "E5:4 G#5:4 B5:2 r:6",        # ends early so the echo tail stays inside the loop
    ], LEAD_25, 0.22, echo)
    drums(s, 0, 12, {"kick": [0, 8], "snare": [12], "hat": [4, 12]}, 0.6, 0.3, 0.09)
    for b in (5, 11):
        fill(s, b, [12, 13], "tom_l", 0.45)
        fill(s, b, [14, 15], "tom_h", 0.45)
    drums(s, 12, 6, {"kick": [0, 7, 8], "snare": [4, 12], "hat": [2, 6, 10, 14]}, 0.62, 0.3, 0.09)
    fill(s, 17, [12, 13], "tom_l", 0.45)
    fill(s, 17, [14, 15], "tom_h", 0.45)
    return s.render()


def build_tech():
    """world_tech - driving E minor at 140 bpm, arpeggio-heavy (24 bars = 41.1 s)."""
    s = Song(140, 24, BASE_SEED + 4)
    prog = ["Em", "C", "G", "D"] * 3 + ["Em", "C", "Am", "B"] + ["Em", "C", "D", "D"] * 2
    drive = [(0, "R", 2), (2, "R", 2), (4, "O", 2), (6, "R", 2),
             (8, "R", 2), (10, "5", 2), (12, "O", 2), (14, "R", 2)]
    bassline(s, 0, 24, prog, drive, BASS_50, 0.30)
    arp(s, 0, 12, prog, [0, 1, 2, 3], ARP_125, 0.14, step=1, octave=4)
    arp(s, 12, 12, prog, [0, 2, 1, 3], ARP_125, 0.14, step=1, octave=4)
    melody(s, 0, [
        "E5:1 r:1 E5:1 r:1 G5:2 B5:2 r:2 A5:2 G5:2 E5:2",
        "r:2 G5:2 E5:2 C5:2 r:2 D5:2 E5:4",
        "D5:1 r:1 D5:1 r:1 G5:2 B5:2 r:2 A5:2 G5:2 D5:2",
        "r:2 F#5:2 A5:2 D6:2 r:2 A5:2 F#5:4",
        "E6:2 D6:2 B5:2 G5:2 B5:2 r:2 E5:2 G5:2",
        "C6:2 B5:2 G5:2 E5:2 G5:4 r:4",
        "B5:2 r:2 D6:2 r:2 B5:2 G5:2 D5:2 B4:2",
        "A5:4 F#5:2 D5:2 A4:4 r:4",
        "E5:1 r:1 E5:1 r:1 G5:2 B5:2 D6:2 E6:2 D6:2 B5:2",
        "C6:2 G5:2 E5:2 G5:2 C6:4 G5:4",
        "D6:2 B5:2 G5:2 B5:2 D6:2 r:2 G6:2 D6:2",
        "A5:2 F#5:2 D5:2 A4:2 D5:2 F#5:2 A5:4",
        "E6:1 E6:1 r:1 E6:1 D6:1 r:1 B5:2 G5:2 B5:2 E6:2 D6:2",
        "C6:2 E6:2 G6:2 E6:2 C6:2 r:2 G5:2 C6:2",
        "A5:2 C6:2 E6:2 C6:2 A5:2 E5:2 A5:4",
        "B5:2 D#6:2 F#6:2 D#6:2 B5:2 r:6",
        "E6:2 D6:2 B5:2 G5:2 B5:2 D6:2 E6:2 D6:2",
        "C6:2 r:2 G5:2 r:2 E5:2 G5:2 C6:2 E6:2",
        "D6:2 C6:2 A5:2 F#5:2 A5:2 D6:2 F#6:2 A5:2",
        "A5:2 A5:2 r:2 A5:2 D6:4 r:4",
        "E5:1 r:1 E5:1 r:1 G5:2 B5:2 r:2 A5:2 G5:2 E5:2",
        "r:2 G5:2 E5:2 C5:2 r:2 D5:2 E5:4",
        "D5:1 r:1 D5:1 r:1 A5:2 F#5:2 D5:2 A4:6",
        "A5:2 D6:2 A5:2 F#5:2 D5:4 A4:4",
    ], LEAD_50, 0.22)
    drums(s, 0, 12, {"kick": [0, 4, 8, 12], "snare": [4, 12], "hat": [2, 6, 10, 14],
                     "hat2": HAT16_OFF}, 0.6, 0.36, 0.12)
    s.drum(0, "crash", 0.3)
    for b in (7, 11):
        fill(s, b, [12, 13, 14], "snare", 0.3)
        fill(s, b, [15], "tom_l", 0.5)
    drums(s, 12, 12, {"kick": [0, 4, 8, 12, 14], "snare": [4, 12], "hat": [2, 6, 10],
                      "hat2": HAT16_OFF, "openhat": [14]}, 0.62, 0.38, 0.13)
    s.drum(12 * 16, "crash", 0.3)
    for b in (15, 19):
        fill(s, b, [12, 13, 14], "snare", 0.3)
        fill(s, b, [15], "tom_l", 0.5)
    fill(s, 23, [12, 13, 14, 15], "snare", 0.32)
    fill(s, 23, [15], "tom_l", 0.5)
    return s.render()


def build_boss():
    """boss_battle - fast, aggressive D minor at 150 bpm with tom fills (24 bars = 38.4 s)."""
    s = Song(150, 24, BASE_SEED + 5)
    prog = ["Dm", "Dm", "Bb", "C", "Dm", "Dm", "Gm", "A"] * 2 + \
           ["Bb", "C", "Dm", "Dm", "Gm", "Gm", "A", "A"]
    drive = [(0, "R", 2), (2, "R", 2), (4, "O", 2), (6, "R", 2),
             (8, "R", 2), (10, "O", 2), (12, "5", 2), (14, "R", 2)]
    bassline(s, 0, 24, prog, drive, BASS_50, 0.34)
    arp(s, 8, 16, prog, [0, 1, 2, 1], ARP_125, 0.10, step=1, octave=4)
    riff_a = [
        "D5:1 D5:1 F5:1 D5:1 A5:2 F5:2 D5:2 F5:2 E5:2 D5:2",
        "D5:1 D5:1 F5:1 D5:1 A5:2 D6:2 C6:2 A5:2 F5:2 D5:2",
        "Bb5:1 Bb5:1 A5:1 F5:1 D5:2 F5:2 Bb4:2 D5:2 F5:2 A5:2",
        "C6:2 Bb5:2 G5:2 E5:2 G5:2 Bb5:2 C6:2 E5:2",
        "D5:1 r:1 D5:1 r:1 F5:1 G5:1 A5:1 Bb5:1 A5:2 G5:2 F5:2 E5:2",
        "D5:4 A4:2 D5:2 F5:2 E5:2 D5:2 C5:2",
        "G5:1 G5:1 Bb5:1 G5:1 D5:2 Bb4:2 G4:2 Bb4:2 D5:2 G5:2",
        "A5:2 C#6:2 E6:2 A5:2 E5:2 C#5:2 A4:2 E5:2",
    ]
    melody(s, 0, riff_a, LEAD_50, 0.26)
    melody(s, 8, riff_a[:4] + [
        "D5:1 D5:1 F5:1 D5:1 A5:2 F5:2 D5:2 F5:2 G5:2 A5:2",
        "D5:1 D5:1 F5:1 D5:1 A5:2 D6:2 C6:2 A5:2 F5:2 D5:2",
        "G5:1 G5:1 Bb5:1 G5:1 D6:2 Bb5:2 G5:2 D5:2 G5:2 Bb5:2",
        "A5:2 C#6:2 E6:2 A6:2 G6:2 E6:2 C#6:2 E6:2",
    ], LEAD_50, 0.27)
    melody(s, 16, [
        "Bb5:1 Bb5:1 D6:1 Bb5:1 F5:2 D5:2 Bb4:2 D5:2 F5:2 Bb5:2",
        "C6:1 C6:1 E6:1 C6:1 G5:2 E5:2 C5:2 E5:2 G5:2 C6:2",
        "D6:2 A5:2 F5:2 D5:2 F5:2 A5:2 D6:2 A5:2",
        "D6:1 C6:1 Bb5:1 A5:1 G5:1 F5:1 E5:1 D5:1 E5:2 F5:2 G5:2 E5:2",
        "G5:1 G5:1 Bb5:1 G5:1 D6:2 Bb5:2 G5:2 D5:2 G5:2 Bb5:2",
        "D6:2 C6:2 Bb5:2 A5:2 G5:2 F5:2 G5:4",
        "A5:1 C#6:1 E6:1 A6:1 G6:2 E6:2 C#6:2 A5:2 E6:2 C#6:2",
        "A5:2 E5:2 C#5:2 E5:2 A4:4 r:4",
    ], LEAD_50, 0.28)
    drums(s, 0, 8, {"kick": [0, 3, 8, 11], "snare": [4, 12], "hat": HAT8, "openhat": [14]}, 0.65, 0.4, 0.13)
    s.drum(0, "crash", 0.35)
    drums(s, 8, 8, {"kick": [0, 3, 6, 8, 11, 14], "snare": [4, 12], "hat": HAT8,
                    "hat2": HAT16_OFF}, 0.65, 0.4, 0.14)
    s.drum(8 * 16, "crash", 0.35)
    drums(s, 16, 8, {"kick": [0, 2, 3, 8, 10, 11], "snare": [4, 12], "hat": HAT8,
                     "hat2": HAT16_OFF, "openhat": [14]}, 0.68, 0.42, 0.15)
    s.drum(16 * 16, "crash", 0.35)
    for b in (7, 15):                                   # tom fills
        fill(s, b, [12, 13], "tom_h", 0.55)
        fill(s, b, [14, 15], "tom_l", 0.55)
    fill(s, 19, [13, 14], "tom_h", 0.5)
    fill(s, 19, [15], "tom_l", 0.5)
    fill(s, 23, [8, 9, 12, 13], "tom_h", 0.6)           # big double fill
    fill(s, 23, [10, 11, 14, 15], "tom_l", 0.6)
    return s.render()


def build_victory():
    """victory_jingle - ascending C major fanfare, ~5 s (3 bars at 150 bpm + ring-out)."""
    s = Song(150, 3, BASE_SEED + 6, tail=0.6)
    melody(s, 0, [
        "G4:1 C5:1 E5:1 G5:1 C6:2 E6:2 G6:4 E6:2 G6:2",
        "A6:4 F5:2 A5:2 C6:4 E6:2 G6:2",
        "B5:2 D6:2 G6:4 r:2 C7:6",
    ], LEAD_50, 0.26)
    melody(s, 0, [
        "E4:1 A4:1 C5:1 E5:1 A5:2 C6:2 E6:4 C6:2 E6:2",
        "F5:4 D5:2 F5:2 A5:4 C6:2 E6:2",
        "G5:2 B5:2 D6:4 r:2 E6:6",
    ], LEAD_25, 0.14)
    stabs = [["C", "C", "C", "C"], ["F", "F", "C", "C"], ["G", "G", "C", "C"]]
    for b, bar in enumerate(stabs):
        for k, ch in enumerate(bar):
            dur = 4 if (b, k) != (2, 3) else 10     # final chord rings into the tail
            for f in chord_freqs(ch, 4):
                s.put(b * 16 + k * 4, dur, STAB_25, f, 0.13)
    roots = [["R", "R", "R", "R"], ["R", "R", "R", "R"], ["R", "R", "R", "O"]]
    bass_ch = [["C", "C", "C", "C"], ["F", "F", "C", "C"], ["G", "G", "C", "C"]]
    for b in range(3):
        for k in range(4):
            dur = 3 if (b, k) != (2, 3) else 10
            s.put(b * 16 + k * 4, dur, BASS_TRI, bass_freq(bass_ch[b][k], roots[b][k]), 0.32)
    drums(s, 0, 3, {"kick": [0, 8], "snare": [4, 12], "hat": HAT8}, 0.6, 0.3, 0.1)
    s.drum(0, "crash", 0.4)
    return s.render()


def build_gameover():
    """gameover_jingle - descending, sad A minor phrase, ~6 s (2 bars at 80 bpm + tail)."""
    s = Song(80, 2, BASE_SEED + 7, tail=0.25)
    melody(s, 0, [
        "E5:4 D5:4 C5:4 B4:4",
        "A4:4 C5:2 B4:2 A4:5 r:3",      # last note + its echo end exactly on the bar (6.0 s)
    ], LEAD_25, 0.22, echo=((3, 0.35),))
    half = ["Am", "Am", "Dm", "Am"]                  # 8 steps per chord
    for h, ch in enumerate(half):
        tones = chord_freqs(ch, 3)
        for k in range(4):
            s.put(h * 8 + k * 2, 2, ARP_TRI, tones[[0, 1, 2, 1][k]], 0.11)
    for h, ch in enumerate(half):
        s.put(h * 8, 7, DRONE, bass_freq(ch, "R"), 0.32)
    s.put(24, 8, DRONE, bass_freq("Am", "O"), 0.18)   # last beat: a touch of upper A
    drums(s, 0, 2, {"kick": [0, 8], "snare": [12]}, 0.5, 0.2, 0.0)
    fill(s, 1, [12, 13, 14, 15], "tom_l", 0.4)
    return s.render()


# Music: (name, builder)
MUSIC_TRACKS = [
    ("menu_theme", build_menu),
    ("world_forest", build_forest),
    ("world_castle", build_castle),
    ("world_tech", build_tech),
    ("boss_battle", build_boss),
    ("victory_jingle", build_victory),
    ("gameover_jingle", build_gameover),
]


# ============================================================================
#  SFX
# ============================================================================
def blip(kind, f0, f1, dur, attack, tau, g=1.0, duty=0.5, vib=0.0, vib_hz=6.0, rng=None):
    """Short pitched hit: glide f0->f1 with an exponential decay."""
    x = sweep(kind, f0, f1, dur, duty=duty, vib=vib, vib_hz=vib_hz, rng=rng)
    decay_env(x, attack, tau)
    return gain(x, g)


def fx_shoot_pistol(rng):
    """Short pew: narrow pulse dropping 1500 -> 380 Hz + tick."""
    pew = blip("pulse", 1500, 380, 0.11, 0.001, 0.035, duty=0.25)
    tick = highpass(noise(ns(0.012), rng), 2000)
    decay_env(tick, 0.0005, 0.004)
    return overlay((pew, 0.0, 1.0), (tick, 0.0, 0.4))


def fx_shoot_shotgun(rng):
    """Noise burst boom + low thump."""
    boom = lowpass(noise(ns(0.32), rng), 1600)
    decay_env(boom, 0.001, 0.07)
    thump = sweep("sine", 95, 38, 0.16)
    decay_env(thump, 0.001, 0.06)
    crack = highpass(noise(ns(0.03), rng), 3000)
    decay_env(crack, 0.0005, 0.008)
    return overlay((boom, 0.0, 1.0), (thump, 0.0, 0.8), (crack, 0.0, 0.5))


def fx_shoot_laser(rng):
    """Descending zap: 2400 -> 160 Hz pulse over a sine body."""
    zap = blip("pulse", 2400, 160, 0.2, 0.001, 0.07, duty=0.25)
    body = blip("sine", 1200, 90, 0.2, 0.001, 0.07, 0.5)
    return overlay((zap, 0.0, 1.0), (body, 0.0, 1.0))


def fx_shoot_magic(rng):
    """Sparkly sweep up 350 -> 1900 Hz with shimmer and random sparkle notes."""
    main = sweep("tri", 350, 1900, 0.32)
    apply_env(main, 0.008, 0.26, 0.0, 0.02)
    shimmer = sweep("sine", 1800, 2600, 0.3)
    apply_env(shimmer, 0.01, 0.26, 0.0, 0.02)
    parts = [(main, 0.0, 1.0), (shimmer, 0.0, 0.35)]
    for _ in range(5):
        f = rng.uniform(1500, 2600)
        t = rng.uniform(0.05, 0.28)
        parts.append((blip("sine", f, f, 0.03, 0.001, 0.01), t, 0.45))
    return overlay(*parts)


def fx_shoot_rocket(rng):
    """Whoosh launch: swelling filtered noise + rising saw."""
    hiss = lowpass(noise(ns(0.5), rng), 600)
    apply_env(hiss, 0.08, 0.2, 0.0, 0.05)
    mid = highpass(lowpass(noise(ns(0.5), rng), 4000), 1200)
    apply_env(mid, 0.05, 0.18, 0.0, 0.05)
    rise = sweep("saw", 90, 280, 0.45)
    apply_env(rise, 0.03, 0.25, 0.0, 0.05)
    return overlay((hiss, 0.0, 1.0), (mid, 0.0, 0.35), (rise, 0.0, 0.25))


def fx_slash(rng):
    """Swish: noise sweeping bright, brief sine scrape."""
    swish = swept_noise(ns(0.16), 1000, 5000, rng, high=True)
    apply_env(swish, 0.03, 0.07, 0.0, 0.01)
    scrape = blip("sine", 700, 2600, 0.12, 0.005, 0.05, 0.35)
    return overlay((swish, 0.0, 1.0), (scrape, 0.0, 1.0))


def fx_stab(rng):
    """Short metallic: two detuned partials + click."""
    n = ns(0.12)
    metal = [a + b for a, b in zip(sine(1250, n), sine(1870, n))]
    decay_env(metal, 0.001, 0.03)
    click = highpass(noise(ns(0.02), rng), 3000)
    decay_env(click, 0.0003, 0.006)
    return overlay((metal, 0.0, 1.0), (click, 0.0, 0.5))


def fx_hit_impact(rng):
    """Thud + click."""
    thud = sweep("sine", 120, 55, 0.1)
    decay_env(thud, 0.001, 0.035)
    click = lowpass(noise(ns(0.02), rng), 3000)
    decay_env(click, 0.0005, 0.006)
    return overlay((thud, 0.0, 1.0), (click, 0.0, 0.7))


def fx_hit_crit(rng):
    """Heavier crack: deeper thump, noise crack, descending blip."""
    thump = sweep("sine", 95, 38, 0.22)
    decay_env(thump, 0.001, 0.08)
    crack = highpass(noise(ns(0.1), rng), 800)
    decay_env(crack, 0.0005, 0.03)
    bl = blip("pulse", 600, 180, 0.12, 0.001, 0.04, duty=0.5)
    return overlay((thump, 0.0, 1.0), (crack, 0.0, 0.6), (bl, 0.0, 0.3))


def fx_explosion_small(rng):
    boom = lowpass(noise(ns(0.38), rng), 1100)
    decay_env(boom, 0.001, 0.1)
    sub = sweep("sine", 60, 28, 0.3)
    decay_env(sub, 0.001, 0.08)
    crack = highpass(noise(ns(0.04), rng), 2500)
    decay_env(crack, 0.0005, 0.01)
    return overlay((boom, 0.0, 1.0), (sub, 0.0, 0.7), (crack, 0.0, 0.5))


def fx_explosion_big(rng):
    boom = lowpass(noise(ns(0.8), rng), 800)
    decay_env(boom, 0.001, 0.3)
    sub = sweep("sine", 50, 22, 0.7)
    decay_env(sub, 0.001, 0.25)
    rumble = lowpass(noise(ns(0.8), rng), 120)
    apply_env(rumble, 0.01, 0.5, 0.0, 0.05)
    crack = highpass(noise(ns(0.06), rng), 2000)
    decay_env(crack, 0.0005, 0.015)
    return overlay((boom, 0.0, 1.0), (sub, 0.0, 0.8), (rumble, 0.0, 0.6), (crack, 0.0, 0.6))


def fx_enemy_die(rng):
    """Three quick descending bleeps."""
    parts = []
    for f, t, d in ((760, 0.0, 0.07), (560, 0.07, 0.07), (380, 0.14, 0.14)):
        parts.append((blip("pulse", f, f * 0.85, d, 0.001, 0.05), t, 1.0))
    return overlay(*parts)


def fx_boss_roar(rng):
    """Low growl sweep with heavy vibrato + sub."""
    growl = lowpass(sweep("saw", 120, 50, 0.8, vib=0.18, vib_hz=14.0), 700)
    apply_env(growl, 0.06, 0.7, 0.0, 0.05)
    noise_g = lowpass(noise(ns(0.8), rng), 350)
    apply_env(noise_g, 0.04, 0.5, 0.0, 0.05)
    sub = sweep("sine", 60, 40, 0.8)
    apply_env(sub, 0.05, 0.6, 0.0, 0.05)
    return overlay((growl, 0.0, 1.0), (noise_g, 0.0, 0.5), (sub, 0.0, 0.6))


def fx_boss_phase(rng):
    """Dramatic hit: boom + bright crash + metallic ring."""
    boom = sweep("sine", 90, 32, 0.5)
    decay_env(boom, 0.001, 0.15)
    crash = swept_noise(ns(0.45), 4000, 800, rng, high=True)
    decay_env(crash, 0.001, 0.15)
    n = ns(0.3)
    ring = [a + b for a, b in zip(sine(620, n), sine(930, n))]
    decay_env(ring, 0.001, 0.12)
    return overlay((boom, 0.0, 1.0), (crash, 0.0, 0.5), (ring, 0.0, 0.3))


def fx_pickup_coin(rng):
    """Two rising notes B5 -> E6."""
    return overlay((blip("pulse", 988, 988, 0.06, 0.001, 0.04), 0.0, 1.0),
                   (blip("pulse", 1319, 1319, 0.14, 0.001, 0.08), 0.07, 1.0))


def fx_pickup_weapon(rng):
    """Bright chime (three partials) + quick up-chirp."""
    n = ns(0.4)
    chime = [a + 0.6 * b + 0.35 * c for a, b, c in zip(sine(880, n), sine(1320, n), sine(1760, n))]
    decay_env(chime, 0.002, 0.14)
    chirp = blip("tri", 500, 1300, 0.1, 0.002, 0.04, 0.5)
    return overlay((chime, 0.0, 1.0), (chirp, 0.0, 1.0))


def fx_pickup_gem(rng):
    """Three rising sparkle notes with octave shimmer."""
    parts = []
    for f, t in ((1046, 0.0), (1318, 0.08), (1568, 0.16)):
        n = ns(0.22)
        tone = [a + 0.25 * b for a, b in zip(sine(f, n), sine(f * 2, n))]
        decay_env(tone, 0.002, 0.08)
        parts.append((tone, t, 1.0))
    return overlay(*parts)


def fx_chest_open(rng):
    """Creak (wobbling saw) then chime arpeggio."""
    creak = lowpass(sweep("saw", 85, 140, 0.28, vib=0.25, vib_hz=22.0), 900)
    apply_env(creak, 0.01, 0.3, 0.0, 0.02)
    click = highpass(noise(ns(0.015), rng), 2500)
    decay_env(click, 0.0005, 0.005)
    parts = [(creak, 0.0, 0.5), (click, 0.0, 0.5)]
    for f, t in ((659, 0.28), (784, 0.36), (1046, 0.44)):
        parts.append((blip("tri", f, f, 0.2, 0.002, 0.1), t, 0.5))
    return overlay(*parts)


def fx_door_open(rng):
    """Click + swoosh."""
    click = highpass(noise(ns(0.012), rng), 2000)
    decay_env(click, 0.0003, 0.004)
    swoosh = swept_noise(ns(0.4), 400, 2400, rng)
    apply_env(swoosh, 0.05, 0.3, 0.0, 0.03)
    return overlay((click, 0.0, 0.5), (swoosh, 0.0, 1.0))


def fx_door_locked(rng):
    """Dull clunk, double knock."""
    parts = []
    for t, f0 in ((0.0, 90), (0.08, 110)):
        thud = sweep("sine", f0, f0 * 0.55, 0.12)
        decay_env(thud, 0.001, 0.04)
        parts.append((thud, t, 1.0))
        clunk = lowpass(noise(ns(0.06), rng), 700)
        decay_env(clunk, 0.0005, 0.02)
        parts.append((clunk, t, 0.6))
    return overlay(*parts)


def fx_freeze(rng):
    """Icy tinkle sweep down: detuned high sines + sparkle noise."""
    n = ns(0.36)
    layers = [sweep("sine", 2600, 1400, 0.36), sweep("sine", 2300, 1250, 0.36),
              sweep("sine", 1900, 1000, 0.36)]
    icy = [a + b + c for a, b, c in zip(*layers)]
    decay_env(icy, 0.003, 0.12)
    sparkle = highpass(noise(n, rng), 6000)
    decay_env(sparkle, 0.001, 0.08)
    return overlay((icy, 0.0, 0.5), (sparkle, 0.0, 0.4))


def fx_burn(rng):
    """Crackle: noise with random pop spikes + low hiss."""
    n = ns(0.55)
    crackle = lowpass(noise(n, rng), 3500)
    for _ in range(25):
        pos = rng.randrange(0, n - 8)
        width = rng.randint(2, 8)
        amp = rng.uniform(0.3, 1.0)
        for j in range(width):
            crackle[pos + j] *= 1.0 + amp * (1.0 - j / width)
    apply_env(crackle, 0.005, 0.5, 0.0, 0.01)
    hiss = lowpass(noise(n, rng), 1200)
    apply_env(hiss, 0.02, 0.5, 0.0, 0.01)
    return overlay((crackle, 0.0, 1.0), (hiss, 0.0, 0.3))


def fx_shock(rng):
    """Electric zap: random polarity buzz + saw drop."""
    n = ns(0.2)
    buzz = []
    last = 1.0
    for i in range(n):
        if i % 3 == 0:
            last = rng.choice((-1.0, 1.0))
        buzz.append(last)
    buzz = highpass(buzz, 800)
    decay_env(buzz, 0.0005, 0.06)
    zap = blip("saw", 3200, 600, 0.15, 0.001, 0.05, 0.4)
    return overlay((buzz, 0.0, 1.0), (zap, 0.0, 1.0))


def fx_roll(rng):
    """Whoosh."""
    whoosh = swept_noise(ns(0.3), 300, 1400, rng)
    apply_env(whoosh, 0.08, 0.18, 0.0, 0.02)
    body = blip("sine", 420, 120, 0.25, 0.02, 0.1, 0.25)
    return overlay((whoosh, 0.0, 1.0), (body, 0.0, 1.0))


def fx_player_hurt(rng):
    """Short grunt-like low square blip."""
    grunt = blip("pulse", 230, 120, 0.13, 0.001, 0.06, duty=0.5)
    rough = lowpass(noise(ns(0.08), rng), 1000)
    decay_env(rough, 0.001, 0.03)
    return overlay((grunt, 0.0, 1.0), (rough, 0.0, 0.4))


def fx_player_die(rng):
    """Descending bleeps."""
    parts = []
    for k, (f, d) in enumerate(((660, 0.1), (554, 0.1), (440, 0.1), (330, 0.1), (220, 0.3))):
        parts.append((blip("pulse", f, f, d, 0.001, 0.08, duty=0.25), k * 0.1, 1.0))
    return overlay(*parts)


def fx_heal(rng):
    """Warm rising chime (triangle arpeggio C5 E5 G5 C6)."""
    parts = []
    for f, t in ((523, 0.0), (659, 0.09), (784, 0.18), (1046, 0.27)):
        tone = blip("tri", f, f, 0.22, 0.01, 0.1, 0.7)
        soft = blip("sine", f, f, 0.22, 0.01, 0.1, 0.25)
        parts.append((tone, t, 1.0))
        parts.append((soft, t, 1.0))
    return overlay(*parts)


def fx_skill_cast(rng):
    """Charge sweep up with swell envelope."""
    charge = sweep("sine", 180, 1600, 0.5)
    apply_env(charge, 0.2, 0.25, 0.0, 0.02)
    edge = sweep("pulse", 180, 1600, 0.5, duty=0.125)
    apply_env(edge, 0.2, 0.25, 0.0, 0.02)
    shimmer = sweep("sine", 2400, 3200, 0.5)
    apply_env(shimmer, 0.25, 0.22, 0.0, 0.02)
    return overlay((charge, 0.0, 1.0), (edge, 0.0, 0.3), (shimmer, 0.0, 0.2))


def fx_skill_shield(rng):
    """Ping + hum."""
    ping = sine(1175, ns(0.25))
    decay_env(ping, 0.001, 0.1)
    n = ns(0.62)
    hum = [a + 0.6 * b for a, b in zip(triangle(110, n), sine(165, n))]
    apply_env(hum, 0.05, 0.6, 0.6, 0.15)
    return overlay((ping, 0.0, 1.0), (hum, 0.0, 0.35))


def fx_skill_arrow(rng):
    """Fast bright whoosh."""
    whoosh = swept_noise(ns(0.17), 1500, 5000, rng, high=True)
    apply_env(whoosh, 0.01, 0.08, 0.0, 0.01)
    zip_ = blip("sine", 2200, 600, 0.15, 0.002, 0.06, 0.25)
    return overlay((whoosh, 0.0, 1.0), (zip_, 0.0, 1.0))


def fx_skill_fireball(rng):
    """Deep whoosh + crackle + low boom."""
    whoosh = swept_noise(ns(0.55), 150, 900, rng)
    apply_env(whoosh, 0.08, 0.35, 0.0, 0.03)
    n = ns(0.55)
    crackle = lowpass(noise(n, rng), 3000)
    for _ in range(15):
        pos = rng.randrange(0, n - 6)
        width = rng.randint(2, 6)
        amp = rng.uniform(0.3, 0.9)
        for j in range(width):
            crackle[pos + j] *= 1.0 + amp * (1.0 - j / width)
    apply_env(crackle, 0.03, 0.4, 0.0, 0.02)
    boom = blip("sine", 70, 38, 0.3, 0.005, 0.1, 0.6)
    return overlay((whoosh, 0.0, 1.0), (crackle, 0.0, 0.5), (boom, 0.05, 1.0))


def fx_skill_turret(rng):
    """Mechanical clack x2 + metallic ring."""
    parts = []
    for t in (0.0, 0.09):
        tick = highpass(noise(ns(0.015), rng), 2500)
        decay_env(tick, 0.0003, 0.005)
        thunk = lowpass(noise(ns(0.03), rng), 1200)
        decay_env(thunk, 0.0005, 0.01)
        parts += [(tick, t, 1.0), (thunk, t, 0.5)]
    n = ns(0.2)
    ring = [a + b for a, b in zip(sine(620, n), sine(1240, n))]
    decay_env(ring, 0.001, 0.06)
    parts.append((ring, 0.0, 0.3))
    return overlay(*parts)


def fx_ui_click(rng):
    """Soft click."""
    tick = blip("sine", 640, 480, 0.05, 0.001, 0.025, 0.8)
    noise_t = lowpass(noise(ns(0.012), rng), 1500)
    decay_env(noise_t, 0.0003, 0.004)
    return overlay((tick, 0.0, 1.0), (noise_t, 0.0, 0.3))


def fx_ui_hover(rng):
    """Very short high blip."""
    return blip("sine", 1760, 1760, 0.05, 0.001, 0.02)


def fx_levelup(rng):
    """Ascending arpeggio."""
    parts = []
    for k, f in enumerate((523, 659, 784, 1046, 1318)):
        d = 0.1 if k < 4 else 0.22
        parts.append((blip("pulse", f, f, d, 0.001, 0.08, duty=0.25), k * 0.07, 1.0))
    return overlay(*parts)


def fx_shop_buy(rng):
    """Cha-ching: tick + two bell notes."""
    tick = highpass(noise(ns(0.01), rng), 3000)
    decay_env(tick, 0.0003, 0.004)
    parts = [(tick, 0.0, 0.5)]
    for f, t, d in ((1318, 0.0, 0.1), (1760, 0.08, 0.3)):
        n = ns(d)
        bell = [a + 0.3 * b for a, b in zip(sine(f, n), sine(f * 2, n))]
        decay_env(bell, 0.001, d * 0.5)
        parts.append((bell, t, 1.0))
    return overlay(*parts)


def fx_revive(rng):
    """Rising spiritual chime with slow attacks + soft shimmer."""
    parts = []
    for f, t in ((523, 0.0), (659, 0.12), (784, 0.24), (1046, 0.36)):
        n = ns(0.4)
        tone = [a + 0.2 * b for a, b in zip(sine(f, n), sine(f * 2, n))]
        apply_env(tone, 0.08, 0.25, 0.0, 0.05)
        parts.append((tone, t, 0.6))
    shimmer = highpass(noise(ns(0.8), rng), 6000)
    apply_env(shimmer, 0.1, 0.7, 0.0, 0.05)
    parts.append((shimmer, 0.0, 0.08))
    return overlay(*parts)


def fx_step_dirt(rng):
    """Very short noise tick, soft."""
    n = lowpass(noise(ns(0.07), rng), 900)
    decay_env(n, 0.002, 0.025)
    thump = blip("sine", 150, 90, 0.05, 0.002, 0.02, 0.3)
    return overlay((n, 0.0, 1.0), (thump, 0.0, 1.0))


def fx_step_snow(rng):
    """Crunch: two bright noise bursts."""
    parts = []
    for t, d in ((0.0, 0.04), (0.03, 0.05)):
        c = highpass(lowpass(noise(ns(d), rng), 5000), 1800)
        decay_env(c, 0.001, d * 0.4)
        parts.append((c, t, 1.0 if t == 0.0 else 0.7))
    return overlay(*parts)


def fx_step_metal(rng):
    """Metallic tick + ring."""
    tick = highpass(noise(ns(0.03), rng), 3000)
    decay_env(tick, 0.0003, 0.01)
    n = ns(0.08)
    ring = [a + b for a, b in zip(sine(820, n), sine(1240, n))]
    decay_env(ring, 0.001, 0.03)
    thump = blip("sine", 200, 120, 0.04, 0.001, 0.015, 0.3)
    return overlay((tick, 0.0, 0.6), (ring, 0.0, 0.4), (thump, 0.0, 1.0))


SFX = [
    # Weapons
    ("shoot_pistol", fx_shoot_pistol), ("shoot_shotgun", fx_shoot_shotgun),
    ("shoot_laser", fx_shoot_laser), ("shoot_magic", fx_shoot_magic),
    ("shoot_rocket", fx_shoot_rocket), ("slash", fx_slash), ("stab", fx_stab),
    # Impact
    ("hit_impact", fx_hit_impact), ("hit_crit", fx_hit_crit),
    ("explosion_small", fx_explosion_small), ("explosion_big", fx_explosion_big),
    # Enemies
    ("enemy_die", fx_enemy_die), ("boss_roar", fx_boss_roar), ("boss_phase", fx_boss_phase),
    # Pickups
    ("pickup_coin", fx_pickup_coin), ("pickup_weapon", fx_pickup_weapon),
    ("pickup_gem", fx_pickup_gem), ("chest_open", fx_chest_open),
    # World
    ("door_open", fx_door_open), ("door_locked", fx_door_locked),
    ("freeze", fx_freeze), ("burn", fx_burn), ("shock", fx_shock),
    # Player
    ("roll", fx_roll), ("player_hurt", fx_player_hurt),
    ("player_die", fx_player_die), ("heal", fx_heal),
    # Skills
    ("skill_cast", fx_skill_cast), ("skill_shield", fx_skill_shield),
    ("skill_arrow", fx_skill_arrow), ("skill_fireball", fx_skill_fireball),
    ("skill_turret", fx_skill_turret),
    # UI
    ("ui_click", fx_ui_click), ("ui_hover", fx_ui_hover), ("levelup", fx_levelup),
    ("shop_buy", fx_shop_buy), ("revive", fx_revive),
    # Footsteps
    ("step_dirt", fx_step_dirt), ("step_snow", fx_step_snow), ("step_metal", fx_step_metal),
]


# ============================================================================
#  File output
# ============================================================================
def to_pcm(samples):
    """Normalise to -1 dBFS and convert to 16-bit little-endian PCM (no clipping)."""
    peak = max(abs(v) for v in samples) if samples else 1.0
    g = PEAK / peak if peak > 0 else 1.0
    ints = []
    for v in samples:
        x = int(round(v * g * 32767.0))
        ints.append(-32767 if x < -32767 else (32767 if x > 32767 else x))
    return struct.Struct("<%dh" % len(ints)).pack(*ints)


def write_wav(path, samples):
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(to_pcm(samples))


def find_ffmpeg():
    for d in os.environ.get("PATH", "").split(os.pathsep):
        p = os.path.join(d, "ffmpeg")
        if os.path.isfile(p) and os.access(p, os.X_OK):
            return p
    return None


_CRC_TABLE = []
for _i in range(256):
    _r = _i << 24
    for _ in range(8):
        _r = ((_r << 1) ^ 0x04C11DB7) & 0xFFFFFFFF if _r & 0x80000000 else (_r << 1) & 0xFFFFFFFF
    _CRC_TABLE.append(_r)


def _ogg_crc(data):
    crc = 0
    for b in data:
        crc = ((crc << 8) & 0xFFFFFFFF) ^ _CRC_TABLE[((crc >> 24) & 0xFF) ^ b]
    return crc


def fix_ogg_serial(path):
    """Rewrite every Ogg page serial to a constant and recompute the page CRCs
    (libogg picks a random serial, which would break reproducible builds)."""
    with open(path, "rb") as f:
        data = bytearray(f.read())
    pos = 0
    while pos < len(data):
        if data[pos:pos + 4] != b"OggS":
            raise ValueError("bad Ogg page at %d" % pos)
        nseg = data[pos + 26]
        end = pos + 27 + nseg + sum(data[pos + 27:pos + 27 + nseg])
        struct.pack_into("<I", data, pos + 14, OGG_SERIAL)
        struct.pack_into("<I", data, pos + 22, 0)
        struct.pack_into("<I", data, pos + 22, _ogg_crc(data[pos:end]))
        pos = end
    with open(path, "wb") as f:
        f.write(data)


def encode_ogg(wav_path, ogg_path):
    """ffmpeg -i x.wav -b:a 96k x.ogg.  libvorbis on this build rejects mono
    22050 Hz, so the stream is resampled to 44100 Hz (content is band-limited to
    11 kHz anyway).  Returns True on success."""
    log = ogg_path + ".log"
    cmd = ('ffmpeg -hide_banner -loglevel error -y -i "%s" -c:a libvorbis -b:a 96k '
           '-ar 44100 -ac 1 "%s" > "%s" 2>&1' % (wav_path, ogg_path, log))
    try:
        rc = os.system(cmd)
        ok = rc == 0 and os.path.isfile(ogg_path) and os.path.getsize(ogg_path) > 0
        if ok:
            fix_ogg_serial(ogg_path)
        elif os.path.exists(ogg_path):
            os.remove(ogg_path)
        if not ok:
            with open(log) as f:
                print("  ! ffmpeg failed (rc=%s): %s" % (rc, f.read().strip()[:300]))
        return ok
    finally:
        if os.path.exists(log):
            os.remove(log)


def write_music(name, samples, ffmpeg):
    wav = os.path.join(OUT, name + ".wav")
    write_wav(wav, samples)
    if ffmpeg:
        ogg = os.path.join(OUT, name + ".ogg")
        if encode_ogg(wav, ogg):
            os.remove(wav)
            return ogg
    return wav


def verify(path, music):
    """Sanity-check a written file and return (format, seconds, bytes)."""
    size = os.path.getsize(path)
    if path.endswith(".wav"):
        with wave.open(path) as w:
            assert w.getnchannels() == 1 and w.getsampwidth() == 2 and w.getframerate() == SR, path
            frames = w.getnframes()
            raw = w.readframes(frames)
        vals = struct.unpack("<%dh" % frames, raw)
        peak = max(abs(v) for v in vals)
        assert peak <= 29200, "clipping/over-hot peak %d in %s" % (peak, path)
        assert vals[0] == 0 and vals[-1] == 0, "non-zero edge sample in %s" % path
        assert 0.04 <= frames / SR <= 60, "unexpected duration in %s" % path
        if music:
            assert frames / SR >= 4.0, path
        else:
            assert frames / SR <= 0.8, "SFX longer than 0.8 s: %s" % path
        return "wav", frames / SR, size
    with open(path, "rb") as f:
        head = f.read(4)
    assert head == b"OggS", "not an Ogg file: %s" % path
    assert size > 1000, path
    return "ogg", None, size


def main():
    os.makedirs(OUT, exist_ok=True)
    ffmpeg = find_ffmpeg()
    print("Chaos Stone audio generator  (SR=%d, target peak %.3f)" % (SR, PEAK))
    print("ffmpeg: %s  -> music as %s" % (ffmpeg or "not found", "OGG Vorbis 96k" if ffmpeg else "WAV"))
    print("\nMUSIC")
    total = 0
    rows = []
    for name, builder in MUSIC_TRACKS:
        samples = builder()
        path = write_music(name, samples, ffmpeg)
        fmt, sec, size = verify(path, True)
        dur = len(samples) / SR
        print("  %-15s %-3s %5.1fs loop-length, %8d bytes  %s" % (name, fmt, dur, size, os.path.basename(path)))
        total += size
        rows.append((name, path))
    print("\nSFX")
    for idx, (name, fn) in enumerate(SFX):
        rng = random.Random(BASE_SEED + 1000 + idx * 17 + sum(ord(c) for c in name))
        samples = fn(rng)
        path = os.path.join(OUT, name + ".wav")
        write_wav(path, samples)
        fmt, sec, size = verify(path, False)
        print("  %-15s %-3s %5.2fs  %7d bytes" % (name, fmt, sec, size))
        total += size
        rows.append((name, path))
    print("\n%d files, %.2f MB total (newly generated files)" % (len(rows), total / 1048576.0))
    return rows


if __name__ == "__main__":
    main()
