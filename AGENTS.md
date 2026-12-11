# mkff — instructions for coding agents

For Claude Code (`CLAUDE.md`), Gemini / Antigravity (`GEMINI.md`) and ChatGPT Codex (`AGENTS.md`): the first two are links to this file. If your tool did not load it by itself, read it in full first.

## What it is

**mkff** (Media Key Forwarder for foobar2000) is a tiny macOS menu-bar app (Swift 5, AppKit, macOS 14+, no dependencies). It routes the keyboard media keys (play/pause, next, previous) **only** to foobar2000:

- foobar2000 running → the keys go to foobar2000, even while Safari or another browser plays audio;
- foobar2000 not running → the keys do nothing (Apple Music never auto-starts).

Public repository `github.com/qns7/mkff`, branch `main`, release **v1.0.0** (`mkff.zip`, 2026-04-25). It is a personal utility; it is finished and in daily use (login item). The owner's macOS setup links to it (`github.com/qns7/macOS.qotfiles`, README "Own apps"). Change it only when the owner asks.

## How it works (the hard-won part)

macOS delivers media keys on two separate paths; mkff has to hold both:

1. **`NX_SYSDEFINED` events** (classic keyboard path, used by Apple Music's auto-start): `EventTap/MediaKeyEventTap.swift` sits at `cghidEventTap` and consumes every media key event. A health-check timer (every 5 s) re-enables the tap if the system disables it.
2. **The `mediaremoted` daemon** (Now Playing; used by Safari and browsers) never passes through the event tap. `MediaControl/MediaPlayerController.swift` registers `MPRemoteCommandCenter` handlers and calls the private `MediaRemote.framework` function **`MRMediaRemoteSetNowPlayingApplicationOverrideEnabled(true)`** (loaded at runtime with `dlopen` / `dlsym`, so the app still starts if Apple removes it). That is what keeps the Now Playing slot even against an app that is really playing audio.

Tried and dropped during development (2026-04-24), so don't re-add them: re-asserting Now Playing on a timer (300 ms or 1 s), a silent `AVAudioEngine` loop, `MRMediaRemoteSetCanBeNowPlayingApplication` alone (only "a candidate", not enough). A 15-minute test with Safari playing showed the override alone holds.

`MediaControl/FoobarBridge.swift` sends foobar2000's global hotkeys straight to its process (`postToPid`): ⌃⇧⌥⌘F7 previous (key code 98), ⌃⇧⌥⌘F8 play/pause (100), ⌃⇧⌥⌘F9 next (101). foobar2000 must have exactly these hotkeys set (README, "Requirements"). Menu: status, Pause, Open at login (`SMAppService`), Hide from menu bar.

## Build, test, release

- Build: `xcodebuild -project mediakeyforwardfoobar.xcodeproj -scheme mediakeyforwardfoobar -configuration Release -derivedDataPath build` → `build/Build/Products/Release/mediakeyforwardfoobar.app`. The owner wants every test build copied to a **new, timestamped** `.app` (e.g. `mediakeyforwardfoobar_YYYYMMDD_HHMMSS.app`) so it is clear which build is which (ignored by Git).
- Ad-hoc signed (`CODE_SIGN_IDENTITY = "-"`), not notarized: users right-click → Open once. After replacing the app, Accessibility permission may have to be granted again.
- There are no automated tests. Manual check, every time:
  1. foobar2000 closed, nothing playing → play/pause → Apple Music must **not** open;
  2. foobar2000 open → play/pause, next, previous reach foobar2000;
  3. Safari actively playing, foobar2000 open → keys reach foobar2000, Safari does not react;
  4. Safari actively playing, foobar2000 closed → nothing happens;
  5. leave it running 10–15 minutes with Safari playing, then repeat 3.
- Release: zip the Release `.app` as `mkff.app` → `mkff.zip`, `gh release create vX.Y.Z mkff.zip`, bump `MARKETING_VERSION` in the project.

## Rules

- Ask the owner before every commit, push, release, or install into `/Applications`. Never change system settings, TCC permissions or login items yourself.
- Read the private-framework headers / symbol lists read-only; never modify anything under `/System`.
- Answer in plain language, and put the whole answer in your last message (the owner reads only that).

## Open points (not started)

- **Licence notice:** mkff grew out of MacMediaKeyForwarder (MIT, © 2026 Philipp Meyer; the untouched original is in `../macmediakeyforwarder-master/` on the owner's Mac, and the bundle ID still reads `eu.meyer.mediakeyforwardfoobar`). The README says MIT, but the repository has no `LICENSE` file; MIT asks to keep the original copyright notice. Suggest adding a `LICENSE` with both notices, and possibly an own bundle ID — the owner decides.
- Nice-to-haves from the first review: named constants for the key codes, consistent `Logger` instead of `print`, menu checkmarks refreshed on change, not only on open.
