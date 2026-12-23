#!/usr/bin/env python3
"""Writes the grip loop (assets/sounds/grip.ogg): soft, steady bubbling.

    uv run --with numpy --with soundfile tools/make_grip_sound.py <bubbles-loop1-amp.wav> [output]

The source is "Bubble Sound Effects" (CC0), https://opengameart.org/content/bubble-sound-effects,
file `bubbles-loop1-amp.wav`: single bubbles with pauses, already a seamless loop. Several copies
of it, each turned round the loop by another share of its length, are laid over each other: the
pauses fill up, and the result is still seamless (a turned loop stays a loop).
"""
import sys
from pathlib import Path

import numpy as np
import soundfile as sf

# Where each copy starts in the loop (share of its length) and how loud it is.
LAYERS = [(0.0, 1.0), (0.21, 0.8), (0.43, 0.9), (0.62, 0.7), (0.81, 0.85)]
# Peak level of the file (0 to 1).
PEAK = 0.7


def main() -> None:
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    root = Path(__file__).resolve().parent.parent
    path = Path(sys.argv[2]) if len(sys.argv) > 2 else root / "assets" / "sounds" / "grip.ogg"
    source, rate = sf.read(sys.argv[1])
    if source.ndim > 1:
        source = source.mean(axis=1)
    loop = np.zeros(len(source))
    for share, gain in LAYERS:
        loop += np.roll(source, int(len(source) * share)) * gain
    loop *= PEAK / np.abs(loop).max()
    sf.write(path, loop, rate, format="OGG", subtype="VORBIS")
    print(f"wrote {path}: {len(loop) / rate:.2f} s")


if __name__ == "__main__":
    main()
