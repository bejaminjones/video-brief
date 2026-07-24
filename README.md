# Video Brief

A [Claude Code](https://claude.com/claude-code) skill that turns a video into a structured brief: **metadata → transcript → summary**, saved as markdown. With `--verify`, it also fact-checks the video's factual claims using parallel agents.

Works with:

- **YouTube** and **1000+ other sites** — anything [yt-dlp](https://github.com/yt-dlp/yt-dlp) supports (Vimeo, TikTok, Twitter/X, Twitch, news sites, podcasts, and [many more](https://github.com/yt-dlp/yt-dlp/blob/master/supportedsites.md)).
- **Local video & audio files** — pass a file path, or just **drag a file straight into the command line** and Claude Code will drop the path in for you.

## Install

This repo is a Claude Code plugin marketplace. Add it, then install the plugin:

```
/plugin marketplace add bejaminjones/video-brief
/plugin install video-brief@video-brief
```

## Use

```
/video-brief <url-or-file> [--verify]
```

Examples:

```
# A remote video (any yt-dlp-supported site)
/video-brief https://www.youtube.com/watch?v=jNQXAC9IVRw

# Fact-check the claims too
/video-brief https://www.youtube.com/watch?v=jNQXAC9IVRw --verify

# A local file — drag it into the terminal to paste the path
/video-brief ~/Movies/interview.mp4
```

## Requirements

- [`yt-dlp`](https://github.com/yt-dlp/yt-dlp) — `brew install yt-dlp` — for remote URLs (metadata + subtitles).
- Python 3 — bundled on macOS; parses metadata and cleans subtitles.
- [`ffmpeg`](https://ffmpeg.org/) — `brew install ffmpeg` — required for local files (reads metadata via `ffprobe`), and used by Whisper.
- [`openai-whisper`](https://github.com/openai/whisper) — `pip3 install openai-whisper` — needed to transcribe **local files** and as a fallback for remote videos that have no subtitles.

The skill degrades gracefully: for a remote video with no subtitles and no Whisper installed, it summarizes from the video's description and labels the brief as description-only.

## Fact-checking (`--verify`)

When you pass `--verify`, the skill extracts the video's factual claims and dispatches parallel agents to check them against primary sources. Two things make the output trustworthy rather than just plausible:

- **Ambiguity is flagged, not guessed.** Each claim is tagged at extraction time, and where a garbled or ambiguous transcript line would flip the verdict, it comes back **Unclear** — with the competing readings named — instead of a confident false. (A misheard number is the most common way naive fact-checking goes wrong.)
- **Every verdict sits beside its source.** Findings are grouped **Accurate / Stretched / False / Unclear**, and each one is pinned directly under the verbatim transcript quote it was checked against — so you can see exactly what was judged, next to the words that were judged.

## Output

Briefs are written to `~/Documents/video-briefs/YYYY-MM-DD-<title-slug>.md` with a summary, the full transcript, and — when `--verify` is used — the grouped, quote-anchored fact-check described above.

## License

MIT
