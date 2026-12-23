#!/usr/bin/env python3
"""Writes the grip loop (assets/sounds/grip.ogg): a soft sizzle, like drops on a hot plate.

    uv run --with numpy --with soundfile tools/make_grip_sound.py <folder with the hisses> [output]

The source is "Steam release sounds" (CC0), https://opengameart.org/content/steam-release-sounds
(`steam_hisses.zip`, five short hisses that die away). Many of them are scattered over the loop
at random places and levels; one that runs past the end goes on at the start, so the loop is
seamless. A gentle low-pass takes the sharpness off.
"""
import sys
from pathlib import Path

import numpy as np
import soundfile as sf

SEED = 3
# Length of the loop (s), how many hisses are scattered over it and their levels (lowest, highest).
LENGTH = 4.0
HISSES = 90
LEVELS = (0.35, 1.0)
# Low-pass: frequencies above this (Hz) fall off, 12 dB per octave.
CUTOFF = 6500.0
# Peak level of the file (0 to 1).
PEAK = 0.7


def main() -> None:
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    root = Path(__file__).resolve().parent.parent
    path = Path(sys.argv[2]) if len(sys.argv) > 2 else root / "assets" / "sounds" / "grip.ogg"
    rng = np.random.default_rng(SEED)
    sources = []
    rate = 0
    for file in sorted(Path(sys.argv[1]).glob("*.wav")):
        data, rate = sf.read(file)
        sources.append(data if data.ndim == 1 else data.mean(axis=1))
    size = int(LENGTH * rate)
    loop = np.zeros(size)
    for _ in range(HISSES):
        hiss = sources[rng.integers(len(sources))][:size] * rng.uniform(*LEVELS)
        places = (rng.integers(size) + np.arange(len(hiss))) % size
        np.add.at(loop, places, hiss)
    # The low-pass in the spectrum keeps the loop a loop.
    spectrum = np.fft.rfft(loop)
    frequencies = np.fft.rfftfreq(size, 1.0 / rate)
    spectrum /= 1.0 + (frequencies / CUTOFF) ** 2
    loop = np.fft.irfft(spectrum, size)
    loop *= PEAK / np.abs(loop).max()
    sf.write(path, loop, rate, format="OGG", subtype="VORBIS")
    print(f"wrote {path}: {len(loop) / rate:.2f} s")


if __name__ == "__main__":
    main()
