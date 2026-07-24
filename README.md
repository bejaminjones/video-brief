# Video Brief

A [Claude Code](https://claude.com/claude-code) skill that turns a video URL (YouTube or any [yt-dlp](https://github.com/yt-dlp/yt-dlp)-supported site) into a structured brief: **metadata → transcript → summary**, saved as markdown. With `--verify`, it also fact-checks the video's factual claims using parallel agents.

## Install

This repo is a Claude Code plugin marketplace. Add it, then install the plugin:

```
/plugin marketplace add bejaminjones/video-brief
/plugin install video-brief@video-brief
```

Then invoke it in any session:

```
/video-brief https://www.youtube.com/watch?v=... [--verify]
```

## Requirements

- [`yt-dlp`](https://github.com/yt-dlp/yt-dlp) — `brew install yt-dlp` (for metadata + subtitles)
- Python 3 (bundled on macOS; used to parse metadata and clean subtitles)
- Optional: [`openai-whisper`](https://github.com/openai/whisper) — `pip3 install openai-whisper` — only needed as a fallback when a video has no subtitles

The skill degrades gracefully: no subtitles and no Whisper → it summarizes from the video's description and labels the brief as description-only.

## What you get

Briefs are written to `~/Documents/video-briefs/YYYY-MM-DD-<title-slug>.md` with a summary, an optional fact-check section, and the full transcript.

## License

MIT
