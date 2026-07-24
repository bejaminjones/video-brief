#!/bin/bash
# get_transcript.sh <video-url-or-file> <output-dir>
# Fetches video metadata and a plain-text transcript.
# Accepts a remote URL (any yt-dlp-supported site) OR a local video/audio file path.
# Writes: <output-dir>/metadata.json and <output-dir>/transcript.txt
# Exit codes: 0 ok | 1 missing dependency | 2 video inaccessible | 3 no transcript obtainable
set -uo pipefail

SRC="${1:?usage: get_transcript.sh <video-url-or-file> <output-dir>}"
OUT="${2:?usage: get_transcript.sh <video-url-or-file> <output-dir>}"
mkdir -p "$OUT"

# Transcribe a local media file (video or audio) with Whisper.
# $1 = path to the media file. Writes "$OUT/transcript.txt" or exits non-zero.
whisper_transcribe() {
  local MEDIA="$1"
  if ! command -v whisper >/dev/null; then
    echo "ERROR: no subtitles available and whisper is not installed." >&2
    echo "Install with: pip3 install openai-whisper  (or: brew install openai-whisper)" >&2
    exit 3
  fi
  if ! whisper "$MEDIA" --model base --language en --output_format txt --output_dir "$OUT" >/dev/null 2>&1; then
    echo "ERROR: whisper transcription failed." >&2
    exit 3
  fi
  local STEM; STEM=$(basename "$MEDIA"); STEM="${STEM%.*}"
  if [ ! -f "$OUT/$STEM.txt" ]; then
    echo "ERROR: whisper produced no transcript." >&2
    exit 3
  fi
  mv "$OUT/$STEM.txt" "$OUT/transcript.txt"
}

# ======================================================================
# Local file branch — no network, no yt-dlp. Metadata via ffprobe,
# transcript via Whisper (Whisper reads video directly through ffmpeg).
# ======================================================================
if [ -f "$SRC" ]; then
  if ! command -v ffprobe >/dev/null; then
    echo "ERROR: ffprobe (part of ffmpeg) not found. Install with: brew install ffmpeg" >&2
    exit 1
  fi
  ABS=$(cd "$(dirname "$SRC")" && pwd)/$(basename "$SRC")
  if ! ffprobe -v quiet -print_format json -show_format "$SRC" 2>/dev/null \
    | python3 -c '
import json, os, sys
d = json.load(sys.stdin)
fmt = d.get("format", {}) or {}
path = sys.argv[2]
stem = os.path.splitext(os.path.basename(path))[0]
title = (fmt.get("tags") or {}).get("title") or stem
try:
    dur = int(float(fmt.get("duration") or 0))
except (TypeError, ValueError):
    dur = 0
dstr = f"{dur//3600}:{(dur%3600)//60:02d}:{dur%60:02d}" if dur >= 3600 else f"{dur//60}:{dur%60:02d}"
out = {
    "id": os.path.basename(path),
    "title": title,
    "channel": None,
    "uploader": None,
    "upload_date": None,
    "duration": dur,
    "duration_string": dstr,
    "view_count": None,
    "webpage_url": path,
    "description": None,
}
json.dump(out, open(sys.argv[1], "w"), indent=1)
' "$OUT/metadata.json" "$ABS"; then
    echo "ERROR: could not read local file with ffprobe: $SRC" >&2
    exit 2
  fi
  echo "Local file — no subtitles; transcribing with Whisper (this can take a while)..." >&2
  whisper_transcribe "$SRC"
  echo "OK whisper (local): $OUT/transcript.txt ($(wc -w < "$OUT/transcript.txt" | tr -d ' ') words)"
  echo "metadata: $OUT/metadata.json"
  exit 0
fi

# ======================================================================
# Remote URL branch — yt-dlp for metadata + subtitles, Whisper fallback.
# ======================================================================
URL="$SRC"
if ! command -v yt-dlp >/dev/null; then
  echo "ERROR: yt-dlp not found. Install with: brew install yt-dlp" >&2
  exit 1
fi

# --- metadata ---
if ! yt-dlp --skip-download --dump-json "$URL" 2>"$OUT/yt-dlp-error.log" \
  | python3 -c '
import json,sys
d=json.load(sys.stdin)
keep={k:d.get(k) for k in ("id","title","channel","uploader","upload_date","duration","duration_string","view_count","webpage_url","description")}
json.dump(keep,open(sys.argv[1],"w"),indent=1)
' "$OUT/metadata.json" 2>/dev/null; then
  echo "ERROR: could not access video. yt-dlp said:" >&2
  grep -i 'error' "$OUT/yt-dlp-error.log" | tail -2 >&2
  exit 2
fi

# --- subtitles: manual subs preferred, then auto-subs ---
try_subs() {
  yt-dlp --skip-download "$1" --sub-langs "en.*" --sub-format vtt \
    -o "$OUT/video" "$URL" >/dev/null 2>&1
  ls "$OUT"/video*.vtt >/dev/null 2>&1
}

VTT=""
if try_subs --write-subs; then
  VTT=$(ls "$OUT"/video*.vtt | head -1)
elif try_subs --write-auto-subs; then
  # prefer plain en over en-orig when both exist
  VTT=$(ls "$OUT"/video.en.vtt 2>/dev/null || ls "$OUT"/video*.vtt | head -1)
fi

if [ -n "$VTT" ]; then
  python3 - "$VTT" "$OUT/transcript.txt" <<'PY'
import re, sys
out = []
for line in open(sys.argv[1]):
    line = line.strip()
    if not line or '-->' in line or line.startswith(('WEBVTT', 'Kind:', 'Language:')):
        continue
    line = re.sub(r'<[^>]+>', '', line).strip()
    if line and (not out or out[-1] != line):  # drop rolling-caption duplicates
        out.append(line)
open(sys.argv[2], 'w').write(' '.join(out))
PY
  echo "OK subtitles: $OUT/transcript.txt ($(wc -w < "$OUT/transcript.txt" | tr -d ' ') words)"
  echo "metadata: $OUT/metadata.json"
  exit 0
fi

# --- Whisper fallback ---
DUR=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("duration") or 0)' "$OUT/metadata.json")
echo "No subtitles — falling back to Whisper transcription (video is ${DUR}s; expect roughly 1/4 that to transcribe)..." >&2
if ! yt-dlp -f bestaudio -x --audio-format m4a -o "$OUT/audio.%(ext)s" "$URL" >/dev/null 2>&1; then
  echo "ERROR: audio download failed." >&2
  exit 3
fi
whisper_transcribe "$OUT/audio.m4a"
rm -f "$OUT/audio.m4a"
echo "OK whisper: $OUT/transcript.txt ($(wc -w < "$OUT/transcript.txt" | tr -d ' ') words)"
echo "metadata: $OUT/metadata.json"
exit 0
