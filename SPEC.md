# Pinpoint — v1 spec

**Working name:** Pinpoint (placeholder — swap freely).
**One line:** Hotkey → talk at your screen while dropping pins → Stop → a structured, AI-ready feedback prompt. Wispr Flow feel, but the output is a multimodal feedback packet, not dictated text. Free / OSS.

---

## Decisions locked (2026-07-19)

| Fork | Call |
|---|---|
| Surface | Whole **Mac desktop**, screenshot-based (any app) |
| Output | One self-contained `session.html` (human) **+** portable model payload (`prompt.md` + `shots/`) — both rendered from one `session.json` |
| Features (all in v1) | Auto-structure · live transcription overlay · severity tags · replay + one-tap AI targets |
| Stack | **Swift native, macOS-only** — ScreenCaptureKit + global hotkey + local whisper.cpp |
| Identity | Standalone **OSS first**; Conductor-embeddable later via the portable contract, not the native UI |
| Voice | Local whisper.cpp (private, free); optional cloud toggle later |

## The bridge (Mac-native vs Conductor-web)

The Swift app owns the **capture experience**. The reusable "module" Conductor embeds later is the **contract**, not the UI:
- `session.json` schema (portable)
- the HTML / MD renderers (plain templates)

Keep all output logic out of the Swift view layer so the contract ports cleanly. Conductor re-implements capture in web and reuses format + renderer.

## Capture loop

1. Global hotkey (default `⌥Space`, configurable) starts a session.
2. HUD appears: floating pill — rec dot, live transcript line, pin count, **Stop**. Always-on-top, click-through except the pill.
3. Click anywhere → freeze a full-screen capture at that instant → drop a numbered marker at the click point → open an inline note.
4. Note = typed text **or** hold-to-talk (whisper). One-key severity: `1`=nit `2`=bug `3`=idea `4`=question.
5. Repeat. `Esc` cancels a pin; hotkey-again or Stop ends the session.
6. Stop → auto-structure pass → render both outputs → toast: "copied + saved".

## Data model — `session.json`

```json
{
  "id": "…", "startedAt": "…", "endedAt": "…", "displayScale": 2,
  "pins": [{
    "n": 1, "ts": "…", "x": 812, "y": 344, "displayId": 1,
    "screenshotPath": "shots/pin-1.png",
    "crop": { "x": 700, "y": 260, "w": 400, "h": 240 },
    "noteRaw": "verbatim transcript/text",
    "noteClean": "after auto-structure",
    "severity": "bug",
    "source": "voice"
  }]
}
```

## Outputs — two renders, one source

1. **`session.html`** — self-contained: base64 shots inline, numbered issues, markers drawn, severity chips. For humans / archive / dropping in a doc.
2. **Model payload** — `prompt.md` (clean numbered issues, each "see shot-N") + `shots/` folder of PNGs. This is what **copy** and **Send to…** use (text prompt + *real* image attachments the vision model can read).

## Auto-structure

On Stop: pins → a cleaner pass. Strip filler, fix transcription, one line per issue, group by screen region when obvious. Local small model or a cheap API call (user's key). **Never invent content — only clean + order.**

## Feature build order (inside "full v1")

1. Capture + pins + screenshot + severity tags + `session.json`  ← foundation
2. Whisper hold-to-talk + auto-structure + the two renderers     ← the value (dogfoodable here)
3. Live transcription overlay in the HUD                          ← perceived quality
4. Replay scrubber (review / delete pins pre-export)              ← editing
5. One-tap Send-to Claude / ChatGPT / Cursor                      ← last, fragile

## Tech notes

- **Capture:** ScreenCaptureKit (macOS 12.3+). Needs Screen Recording permission — prompt once, guide clearly.
- **Hotkey:** global monitor (HotKey lib or CGEvent tap).
- **Voice:** whisper.cpp via Swift wrapper; base/small model bundled; stream partials for the live overlay.
- **HUD:** borderless, non-activating, always-on-top `NSPanel`.
- **Menubar:** start/stop, last session, settings.

## Risks to watch

1. **Send-to deep-links are the fragile 20%** — Claude/ChatGPT UIs change and staging images into them cleanly is hard. Ship last; degrade gracefully to "copied — drag the shots in."
2. **Whisper latency vs the live-overlay promise** — needs partial-decode streaming or it feels laggy.
3. **Screen-recording permission friction on first run** — one clean onboarding screen or people bounce before the magic.
4. **"Full v1" is big** — the order above means you dogfood after step 2 even if 3–5 aren't done.

## Not in v1

Windows / Linux, team / cloud sync, browser element-anchoring, per-target integrations beyond copy + 2–3 send buttons.
