#!/usr/bin/env python3
"""Trims and levels one decoded voice memo (16 bit mono WAV), for tools/make_intro_sounds.sh.

    python3 tools/level_intro_memo.py <in.wav> <out.wav>
    python3 tools/level_intro_memo.py --report <file.wav> [...]

Silence (quieter than SILENCE_BELOW the loudest stretch) of more than MAX_SILENCE at the start or
the end is cut down to KEEP_SILENCE, with a short fade so the cut does not click. Then the memo is
brought to TARGET_DB of speech loudness: the RMS of the 50 ms windows that hold speech (within
SPEECH_RANGE of the loudest one), so pauses between the words do not count. The few peaks the
gain pushes over PEAK_DB are rounded off softly instead of clipping. All five memos end up equally
loud, and much louder than the music (MUSIC_VOLUME_DB in sound_manager.gd lowers it further).

`--report` only prints length, speech loudness and peak. Pure Python, no packages needed.
"""
import array
import math
import sys
import wave

WINDOW = 0.05
SILENCE_BELOW = 40.0
MAX_SILENCE = 0.3
KEEP_SILENCE = 0.15
FADE = 0.02
SPEECH_RANGE = 20.0
TARGET_DB = -17.0
PEAK_DB = -1.0
FULL = 32767.0


def read(path: str) -> tuple[array.array, int]:
    with wave.open(path, "rb") as source:
        if source.getnchannels() != 1 or source.getsampwidth() != 2:
            sys.exit(f"{path}: expected 16 bit mono")
        samples = array.array("h", source.readframes(source.getnframes()))
        if sys.byteorder == "big":
            samples.byteswap()
        return samples, source.getframerate()


def window_levels(samples: array.array, rate: int) -> list[float]:
    """dBFS of each WINDOW long stretch."""
    size = int(rate * WINDOW)
    levels = []
    for start in range(0, len(samples) - size + 1, size):
        power = sum(s * s for s in samples[start : start + size]) / size
        levels.append(10 * math.log10(power / FULL / FULL + 1e-12))
    return levels


def speech_db(levels: list[float]) -> float:
    loudest = max(levels)
    active = [level for level in levels if level > loudest - SPEECH_RANGE]
    power = sum(10 ** (level / 10) for level in active) / len(active)
    return 10 * math.log10(power)


def peak_db(samples: array.array) -> float:
    return 20 * math.log10(max(max(samples), -min(samples), 1) / FULL)


def report(path: str) -> None:
    samples, rate = read(path)
    levels = window_levels(samples, rate)
    print(
        f"{path}: {len(samples) / rate:.2f} s, speech {speech_db(levels):.1f} dBFS,"
        f" peak {peak_db(samples):.1f} dBFS"
    )


def trimmed(samples: array.array, rate: int) -> array.array:
    levels = window_levels(samples, rate)
    loud = [i for i, level in enumerate(levels) if level > max(levels) - SILENCE_BELOW]
    size = int(rate * WINDOW)
    start = loud[0] * size
    end = min((loud[-1] + 1) * size, len(samples))
    keep = int(rate * KEEP_SILENCE)
    if start > rate * MAX_SILENCE:
        start -= keep
    else:
        start = 0
    if len(samples) - end > rate * MAX_SILENCE:
        end += keep
    else:
        end = len(samples)
    out = samples[start:end]
    fade = int(rate * FADE)
    for i in range(min(fade, len(out))):
        if start > 0:
            out[i] = int(out[i] * i / fade)
        if end < len(samples):
            out[-1 - i] = int(out[-1 - i] * i / fade)
    return out


def leveled(samples: array.array, rate: int) -> array.array:
    gain = 10 ** ((TARGET_DB - speech_db(window_levels(samples, rate))) / 20)
    limit = 10 ** (PEAK_DB / 20) * FULL
    knee = limit * 0.7
    out = array.array("h")
    for sample in samples:
        value = sample * gain
        size = abs(value)
        if size > knee:
            # Above the knee the level bends smoothly towards the limit.
            size = knee + (limit - knee) * math.tanh((size - knee) / (limit - knee))
            value = math.copysign(size, value)
        out.append(int(round(value)))
    return out


def main() -> None:
    if sys.argv[1] == "--report":
        for path in sys.argv[2:]:
            report(path)
        return
    samples, rate = read(sys.argv[1])
    out = leveled(trimmed(samples, rate), rate)
    if sys.byteorder == "big":
        out.byteswap()
    with wave.open(sys.argv[2], "wb") as target:
        target.setnchannels(1)
        target.setsampwidth(2)
        target.setframerate(rate)
        target.writeframes(out.tobytes())


main()
