#!/usr/bin/env bash
# Converts the intro's voice memos (INTRO_PLAN.md 3.1) into the game's sound files.
#
# Usage: tools/make_intro_sounds.sh [memo folder]   (default: apf-memos)
#
# Reads plopp_memo_1.mp4 to plopp_memo_5.mp4 (AAC in MP4) and writes
# assets/sounds/intro_1.ogg to intro_5.ogg (Vorbis, mono, 44.1 kHz). Each memo is
# decoded with GStreamer, trimmed and leveled by tools/level_intro_memo.py (silence of
# more than 0.3 s at the ends cut, all five equally loud, well above the music), and
# encoded with GStreamer again. A new recording: drop it in under the same name and
# run this again.
#
# Needs gst-launch-1.0 with qtdemux (plugins-good), an AAC decoder (avdec_aac from
# gstreamer1.0-libav or faad from plugins-bad), audioconvert, audioresample, wavparse,
# wavenc, vorbisenc and oggmux (plugins-base/-good), and python3.
#
# Environment:
#   GST_LAUNCH   gst-launch-1.0 binary to use (default: gst-launch-1.0)

set -euo pipefail

cd "$(dirname "$0")/.." || exit 2

GST_LAUNCH="${GST_LAUNCH:-gst-launch-1.0}"
MEMOS="${1:-apf-memos}"
OUT=assets/sounds
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

for n in 1 2 3 4 5; do
	memo="$MEMOS/plopp_memo_$n.mp4"
	if [[ ! -f "$memo" ]]; then
		echo "missing: $memo" >&2
		exit 1
	fi
	"$GST_LAUNCH" -q filesrc location="$memo" ! qtdemux name=demux demux.audio_0 \
		! decodebin ! audioconvert ! audioresample \
		! audio/x-raw,format=S16LE,channels=1,rate=44100 \
		! wavenc ! filesink location="$WORK/decoded_$n.wav"
	python3 tools/level_intro_memo.py "$WORK/decoded_$n.wav" "$WORK/leveled_$n.wav"
	"$GST_LAUNCH" -q filesrc location="$WORK/leveled_$n.wav" ! wavparse ! audioconvert \
		! vorbisenc quality=0.4 ! oggmux ! filesink location="$OUT/intro_$n.ogg"
	python3 tools/level_intro_memo.py --report "$WORK/leveled_$n.wav" |
		sed "s|^$WORK/leveled_$n.wav|$OUT/intro_$n.ogg|"
done
