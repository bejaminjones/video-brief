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

## Output

Briefs are written to `~/Documents/video-briefs/YYYY-MM-DD-<title-slug>.md` with a summary, an optional fact-check section, and the full transcript.

## License

MIT
