---
name: video-brief
description: Use when given a video URL (YouTube or any yt-dlp-supported site) to summarize, transcribe, fact-check, or answer "what is this video about / are its claims true". Invoked as /video-brief <url> [--verify].
---

# Video Brief

Turn a video URL into a structured brief: metadata → transcript → summary, saved as markdown. With `--verify`, also fact-check the video's factual claims with parallel agents.

## Stage 1 — Fetch

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/video-brief/get_transcript.sh" "<url>" <scratchpad-dir>/video
```

Produces `metadata.json` + `transcript.txt`. Exit codes: 1 = yt-dlp missing (offer the printed install command, stop); 2 = video inaccessible (report the reason, stop); 3 = no subtitles and no Whisper — if the user wants transcription, offer the install command; otherwise summarize from `metadata.json`'s description only and label the brief as description-only.

## Stage 2 — Summarize

Read the transcript and metadata, then write a brief with these parts, in order:

1. **Thesis** — the video's core claim in 1–2 sentences.
2. **Key data points** — each figure/claim cited, with the source the speaker names for it.
3. **Conclusion/pitch** — what the video asks the viewer to believe or do.
4. **Context note** — speaker incentives (what do they sell? does the video's advice point at it?) and a clickbait check: does the title's hook actually appear in the content?

## Stage 3 — Verify (only when `--verify` passed)

1. Extract the factual claims and cluster into ~3 thematic groups.
2. Dispatch one general-purpose agent per cluster **in parallel** (single message, multiple Agent calls). Each prompt must include: today's date, the claims verbatim, the named sources to check first, and this requirement: *for each claim return VERDICT (accurate / partly accurate / misleading / false / unverifiable) + the actual figure + source URL; primary sources preferred*.
3. Synthesize into three groups — **Accurate / Stretched / False** — noting where a real number was given a false framing (rankings and "highest in the world" claims are the usual offenders).

## Stage 4 — Save and report

Write `~/Documents/video-briefs/YYYY-MM-DD-<title-slug>.md` (create the dir if missing; date = today; slug = lowercased title, a few words):

```markdown
# <Title>
- Channel / URL / uploaded / duration / views / date checked

## Summary        (Stage 2 output)
## Fact-check     (Stage 3 output + sources list — omit section if not run)
## Transcript     (full text)
```

Deliver the summary (and fact-check) in chat with the saved path. Don't paste the transcript into chat.

## Common mistakes

- Trusting the title — summarize from the transcript; titles routinely promise content that never appears.
- Fact-check agents returning prose without URLs — the verdict format above is required, not optional.
- Running verification agents sequentially — dispatch the cluster agents in one message.
