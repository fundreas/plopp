#!/usr/bin/env python3
"""Writes the grip loop (assets/sounds/grip.ogg): a rubbery creak, exactly one second long.

    python3 tools/make_grip_sound.py [output file]

The game plays it while two thumbs hold a pimple and changes its pitch with the side pressure.
A pitch change also changes the speed, so the loop has no rhythm: it is a band of harmonics,
each one smeared into a cluster of components with random phases, plus a little friction noise.
Every component has a whole number of periods in the loop, so the end joins the start without a
click. The spectrum is built directly and turned into samples with one inverse FFT.

Needs only Python and libsndfile (with Ogg Vorbis, as in most Linux distributions); without
libsndfile it writes a WAV next to the output path instead.
"""
import cmath
import ctypes
import ctypes.util
import math
import random
import struct
import sys
from pathlib import Path

# 2^15 samples at 2^15 Hz: one second, and the inverse FFT can be radix 2. Godot resamples.
RATE = 32768
LENGTH = RATE
SEED = 7
# The tone: fundamental (Hz), how many harmonics, and how far each one is smeared (Hz, grows with
# the harmonic number): the smear makes the creak, a narrow one would sound like a flute.
FUNDAMENTAL = 230.0
HARMONICS = 16
SMEAR = 7.0
# A rubbery formant lifts the harmonics around this frequency (Hz) by up to FORMANT_GAIN.
FORMANT = 1100.0
FORMANT_WIDTH = 600.0
FORMANT_GAIN = 2.5
# Friction noise between these frequencies (Hz), relative to the strongest harmonic.
NOISE_LOW = 600.0
NOISE_HIGH = 4000.0
NOISE_LEVEL = 0.05
# Peak level of the file (0 to 1) and the Vorbis quality (0 to 1).
PEAK = 0.7
QUALITY = 0.5


def spectrum(rng: random.Random) -> list[complex]:
    """Bins 0 to LENGTH / 2 (1 Hz apart) with random phases."""
    bins = [0j] * (LENGTH // 2 + 1)
    for k in range(1, HARMONICS + 1):
        center = FUNDAMENTAL * k
        width = SMEAR * math.sqrt(k)
        level = k ** -1.1 * (1.0 + FORMANT_GAIN * math.exp(-(((center - FORMANT) / FORMANT_WIDTH) ** 2)))
        for f in range(int(center - 3 * width), int(center + 3 * width) + 1):
            if 0 < f < len(bins) - 1:
                weight = level * math.exp(-0.5 * ((f - center) / width) ** 2)
                bins[f] += cmath.rect(weight * rng.uniform(0.5, 1.0), rng.uniform(0.0, math.tau))
    for f in range(int(NOISE_LOW), int(NOISE_HIGH)):
        bins[f] += cmath.rect(NOISE_LEVEL * rng.uniform(0.0, 1.0), rng.uniform(0.0, math.tau))
    return bins


def inverse_fft(values: list[complex]) -> list[complex]:
    """Iterative radix-2 inverse FFT (without the 1/n, the samples get normalized anyway)."""
    n = len(values)
    data = values[:]
    j = 0
    for i in range(1, n):
        bit = n >> 1
        while j & bit:
            j ^= bit
            bit >>= 1
        j |= bit
        if i < j:
            data[i], data[j] = data[j], data[i]
    size = 2
    while size <= n:
        step = cmath.exp(2j * math.pi / size)
        for start in range(0, n, size):
            w = 1 + 0j
            for k in range(start, start + size // 2):
                a = data[k]
                b = data[k + size // 2] * w
                data[k] = a + b
                data[k + size // 2] = a - b
                w *= step
        size *= 2
    return data


def samples() -> list[float]:
    half = spectrum(random.Random(SEED))
    full = half + [value.conjugate() for value in reversed(half[1:-1])]
    signal = [value.real for value in inverse_fft(full)]
    peak = max(abs(value) for value in signal)
    return [value * PEAK / peak for value in signal]


def evenness(signal: list[float]) -> float:
    """Spread of the loudness over 50 ms windows (standard deviation over mean): small is even."""
    window = RATE // 20
    levels = []
    for start in range(0, len(signal) - window + 1, window):
        part = signal[start : start + window]
        levels.append(math.sqrt(sum(value * value for value in part) / window))
    mean = sum(levels) / len(levels)
    return math.sqrt(sum((level - mean) ** 2 for level in levels) / len(levels)) / mean


class SfInfo(ctypes.Structure):
    _fields_ = [
        ("frames", ctypes.c_int64),
        ("samplerate", ctypes.c_int),
        ("channels", ctypes.c_int),
        ("format", ctypes.c_int),
        ("sections", ctypes.c_int),
        ("seekable", ctypes.c_int),
    ]


SF_FORMAT_OGG = 0x200000
SF_FORMAT_VORBIS = 0x0060
SFM_WRITE = 0x20
SFC_SET_VBR_ENCODING_QUALITY = 0x1300


def write_ogg(path: Path, signal: list[float]) -> bool:
    """Writes an Ogg Vorbis file with libsndfile. False if it is not there."""
    name = ctypes.util.find_library("sndfile")
    if name is None:
        return False
    sndfile = ctypes.CDLL(name)
    sndfile.sf_open.restype = ctypes.c_void_p
    sndfile.sf_open.argtypes = [ctypes.c_char_p, ctypes.c_int, ctypes.POINTER(SfInfo)]
    sndfile.sf_command.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p, ctypes.c_int]
    sndfile.sf_writef_float.argtypes = [ctypes.c_void_p, ctypes.POINTER(ctypes.c_float), ctypes.c_int64]
    sndfile.sf_writef_float.restype = ctypes.c_int64
    sndfile.sf_close.argtypes = [ctypes.c_void_p]
    sndfile.sf_strerror.restype = ctypes.c_char_p
    sndfile.sf_strerror.argtypes = [ctypes.c_void_p]
    info = SfInfo(0, RATE, 1, SF_FORMAT_OGG | SF_FORMAT_VORBIS, 0, 0)
    handle = sndfile.sf_open(str(path).encode(), SFM_WRITE, ctypes.byref(info))
    if not handle:
        raise RuntimeError(sndfile.sf_strerror(None).decode())
    quality = ctypes.c_double(QUALITY)
    sndfile.sf_command(handle, SFC_SET_VBR_ENCODING_QUALITY, ctypes.byref(quality), ctypes.sizeof(quality))
    buffer = (ctypes.c_float * len(signal))(*signal)
    written = sndfile.sf_writef_float(handle, buffer, len(signal))
    sndfile.sf_close(handle)
    if written != len(signal):
        raise RuntimeError(f"wrote {written} of {len(signal)} frames")
    return True


def write_wav(path: Path, signal: list[float]) -> None:
    data = b"".join(struct.pack("<h", round(value * 32767)) for value in signal)
    header = struct.pack(
        "<4sI4s4sIHHIIHH4sI", b"RIFF", 36 + len(data), b"WAVE", b"fmt ", 16, 1, 1, RATE, RATE * 2, 2, 16,
        b"data", len(data),
    )
    path.write_bytes(header + data)


def main() -> None:
    root = Path(__file__).resolve().parent.parent
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else root / "assets" / "sounds" / "grip.ogg"
    signal = samples()
    print(f"evenness (loudness spread over 50 ms windows): {evenness(signal):.3f}")
    print(f"jump at the loop point: {abs(signal[0] - signal[-1]):.4f} (largest step inside: "
          f"{max(abs(a - b) for a, b in zip(signal, signal[1:])):.4f})")
    if write_ogg(path, signal):
        print(f"wrote {path}")
    else:
        wav = path.with_suffix(".wav")
        write_wav(wav, signal)
        print(f"no libsndfile: wrote {wav} instead")


if __name__ == "__main__":
    main()
