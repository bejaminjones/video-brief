---
name: video-brief
description: Use when given a video URL (YouTube or any yt-dlp-supported site) to summarize, transcribe, fact-check, or answer "what is this video about / are its claims true". Invoked as /video-brief <url> [--verify].
---

# Video Brief

Turn a video into a structured brief: metadata → transcript → summary, saved as markdown. The source can be a **remote URL** (YouTube or any yt-dlp-supported site) or a **local video/audio file path** (users may drag a file into the terminal to supply the path). With `--verify`, also fact-check the video's factual claims with parallel agents.

## Stage 1 — Fetch

```bash
"${CLAUDE_PLUGIN_ROOT}/skills/video-brief/get_transcript.sh" "<url-or-file>" <scratchpad-dir>/video
```

Pass the URL or the local file path as the first argument — the script detects which it is. A local file skips yt-dlp entirely: metadata comes from `ffprobe` and the transcript from Whisper.

Produces `metadata.json` + `transcript.txt`. Exit codes: 1 = missing dependency (yt-dlp for URLs, or ffmpeg for local files — offer the printed install command, stop); 2 = video inaccessible / file unreadable (report the reason, stop); 3 = no transcript obtainable — for a local file or a subtitle-less remote video this means Whisper isn't installed; offer the printed install command. For remote videos only, you may instead summarize from `metadata.json`'s description and label the brief as description-only (local files have no description, so Whisper is required).

## Stage 2 — Summarize

Read the transcript and metadata, then write a brief with these parts, in order:

1. **Thesis** — the video's core claim in 1–2 sentences.
2. **Key data points** — each figure/claim cited, with the source the speaker names for it.
3. **Conclusion/pitch** — what the video asks the viewer to believe or do.
4. **Context note** — speaker incentives (what do they sell? does the video's advice point at it?) and a clickbait check: does the title's hook actually appear in the content?

## Stage 3 — Verify (only when `--verify` passed)

1. **Extract claims — with confidence.** Pull each factual claim, and for every one record two things: the **verbatim transcript snippet** it came from, and an **extraction confidence**:
   - *clear* — the claim is stated unambiguously in the transcript.
   - *ambiguous* — the phrasing is unclear or likely garbled: mangled or run-together numbers, homophones, an unclear antecedent ("it"/"they" with no obvious referent), or auto-caption artifacts.

   This is the dominant failure mode: a bad transcript yields a wrong claim, and the agent then faithfully verifies a strawman. Flagging it here is what stops that. Cluster the claims into ~3 thematic groups.
2. **Verify.** Dispatch one general-purpose agent per cluster **in parallel** (single message, multiple Agent calls). Each prompt must include: today's date; for every claim its verbatim snippet, the paraphrased claim, and its confidence flag; the named sources to check first; and these requirements:
   - Return VERDICT (accurate / partly accurate / misleading / false / unverifiable) + the actual figure + source URL; primary sources preferred.
   - For a claim flagged *ambiguous*: verify what the snippet most plausibly means, but if the ambiguity is load-bearing — a different reading flips the verdict — return **"unclear — transcript ambiguous"** and name the readings weighed. Do not resolve ambiguity by guessing.
3. **Synthesize** into **Accurate / Stretched / False**, plus an **Unclear** group for claims blocked by transcript ambiguity. Keep *Unclear* (a transcript problem) separate from *unverifiable — no source found* (a sourcing problem). Note where a real number was given a false framing (rankings and "highest in the world" claims are the usual offenders).

## Stage 4 — Save and report

Write `~/Documents/video-briefs/YYYY-MM-DD-<title-slug>.md` (create the dir if missing; date = today; slug = lowercased title, a few words):

```markdown
# <Title>
- Channel / URL / uploaded / duration / views / date checked

## Summary        (Stage 2 output)
## Fact-check     (see layout below — omit the whole section if --verify wasn't run)
## Transcript     (full text)
```

**Fact-check layout.** Group verdicts under **Accurate / Stretched / False / Unclear** headings. Under each, list every claim as its **verbatim transcript snippet** in a blockquote, immediately followed by the verdict line — so each judgement sits directly beside the words it was checked against:

```markdown
## Fact-check

### ❌ False
> "…verbatim transcript quote…"
**False** — <the actual figure / what's true>. [source](url)

### ⚠️ Stretched
> "…quote…"
**Partly accurate** — <real number + the framing that overreaches>. [source](url)

### ✅ Accurate
> "…quote…"
**Accurate** — <confirmation>. [source](url)

### ❓ Unclear
> "…garbled or ambiguous quote…"
Transcript ambiguous — <the readings that disagree and how the verdict flips>.
```

Omit any heading that has no claims. The blockquotes double as anchors into the full transcript saved below.

Deliver the summary (and fact-check) in chat with the saved path. Don't paste the transcript into chat.

## Common mistakes

- Trusting the title — summarize from the transcript; titles routinely promise content that never appears.
- Fact-check agents returning prose without URLs — the verdict format above is required, not optional.
- Running verification agents sequentially — dispatch the cluster agents in one message.
- Silently resolving a garbled or ambiguous claim — flag it *ambiguous* and pass the verbatim snippet; a confident verdict on a misheard number is worse than an honest "unclear".
