<p align="center">
  <img src="assets/hero.png" alt="Pinpoint — point at your screen, talk or type, paste into any AI" width="100%">
</p>

<h1 align="center">Pinpoint</h1>

<p align="center">
  <b>Point at your screen. Talk or type. Paste feedback into any AI.</b><br>
  A tiny macOS menubar app that turns what's on your screen + your voice into a clean, AI-ready prompt.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-macOS%2014%2B-black?logo=apple" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Swift-6-orange?logo=swift" alt="Swift 6">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT">
  <img src="https://img.shields.io/badge/PRs-welcome-4c8dff" alt="PRs welcome">
</p>

---

Every time you review a website, a design, or an app, you end up describing what's wrong — clicking around, half-typing notes, half-recording voice memos, then stitching it together into a prompt for an AI. Pinpoint collapses that into one gesture.

Hit a hotkey, drop pins where things are off, **talk or type** a note on each, hit stop. Pinpoint transcribes, structures, and hands you a single prompt — screenshots + notes — ready to **paste into Claude, ChatGPT, Cursor, or anything**.

> It's not really a "website feedback tool." It's a **multimodal prompt composer**. Website critique is the first thing you'll do with it — the same loop does bug reports, "explain this screen," or "turn this into a ticket."

## How it works

<p align="center">
  <img src="assets/overlay.png" alt="Drop pins on any screen, add a note by voice or text with a severity" width="100%">
</p>

1. **`⌃⌥⌘P`** freezes your screen under an overlay.
2. **Click anywhere** to drop a numbered pin. Type a note, or hit 🎤 **Talk** to dictate (on-device, live). ✨ **Tidy** cleans it up. Tag it `nit / bug / idea / question`.
3. **Pause** to navigate to another screen, then capture the next frame.
4. **Stop** → Pinpoint structures your notes and hands you the result.

<table>
  <tr>
    <td width="52%"><img src="assets/hud.png" alt="The floating HUD transport"></td>
    <td width="48%"><img src="assets/result.png" alt="Result card and paste-anywhere confirmation"></td>
  </tr>
  <tr>
    <td align="center"><em>A frosted transport pill — record · pause · stop, with a live transcript line.</em></td>
    <td align="center"><em>One big <b>Copy</b>, then paste anywhere.</em></td>
  </tr>
</table>

## What you get

On stop, one session produces two renders from a single source of truth (`session.json`):

- **`prompt.md` + `shots/`** — the model payload. A numbered, structured prompt with screenshots. This is what lands on your clipboard and what "Open in Claude / ChatGPT" carries.
- **`session.html`** — a self-contained artifact (screenshots + markers inline) for humans: drop it in a doc, share it, keep it.

Everything saves to `~/Documents/Pinpoint/session-…`.

## Features

- 🎯 **Pin anywhere** — full-screen capture of any app, not just the browser
- 🎤 **Voice or text** — on-device dictation with live transcription (no cloud, no key)
- ✨ **Auto-structure** — filler stripped, notes cleaned into a numbered list
- 🏷️ **Severity tags** — one keypress: nit / bug / idea / question
- ⏯️ **Pause & resume** — walk through multiple screens in one session
- 📋 **Copy → paste anywhere** — model-agnostic; works with any AI
- 🔒 **Local & private** — no account, no telemetry, no server
- 🆓 **Free & open source**

## Install

**Build from source** (Xcode command-line tools required):

```bash
git clone https://github.com/sboghossian/pinpoint.git
cd pinpoint
./scripts/build-app.sh
open Pinpoint.app
```

Or run it straight from source during development:

```bash
swift run
```

On first capture, grant **Screen Recording** in System Settings ▸ Privacy & Security, then relaunch once. Voice asks for Microphone + Speech Recognition the first time you use 🎤 Talk.

## Architecture

The Swift app owns the **capture experience**. The reusable contract is `session.json` + the two renderers (`HTMLRenderer`, `MarkdownRenderer`) — kept out of the view layer so the format and output can be embedded elsewhere (a web canvas, another editor) unchanged. The voice engine sits behind a `Transcriber` protocol, so swapping the on-device recognizer for whisper.cpp is a drop-in.

## Roadmap

- [ ] whisper.cpp voice backend (bundled model) behind the same `Transcriber` protocol
- [ ] LLM-powered ✨ Tidy (bring your own key)
- [ ] More send-to targets (Cursor, Raycast, Linear)
- [ ] Configurable hotkey + severity palette
- [ ] Thumbnails in the review list

## Contributing

Issues and PRs welcome. This is a small, focused tool — keep changes minimal and in the house style.

## License

MIT © [Stephane Boghossian](https://stephane.bio)
