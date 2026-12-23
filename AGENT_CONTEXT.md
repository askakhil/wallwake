# Agent context: Wallwake

Shared context for AI coding agents. Last checked against the code: 2026-12-22 (`366d626`). `README.md` and `docs/` are the detailed sources; if this file disagrees with the code, trust the code and fix this file.

## What it is

A macOS 14+ menu bar app in Swift 6 (SwiftPM, no third-party dependencies). It keeps a plugged-in Mac awake and unlocked, and shows which apps are holding it awake in two click-through pills beside the Dock.

## Current state

- Version 0.0.1, early development. No signed release; users build from source.
- Working: keep-awake on AC power, holder scanner, Dock-hugging pills, live stats, menu bar icon with Laptop and Options tabs, start at login, optional lid-closed mode.
- Lid-closed mode has no time limit by default, stops at 5% battery, counts an app using the microphone as activity, and re-checks the real macOS setting every 30 seconds.
- `swift test`: 46 tests in 8 suites pass.

## Build, test, run

| Command | Does |
|---|---|
| `swift test` | unit tests (Swift Testing) |
| `swift build` | debug build |
| `scripts/bundle.sh [--universal]` | builds and signs `build/Wallwake.app` |
| `scripts/install.sh` | builds, replaces the copy in `/Applications`, launches it, registers the login item |
| `build/Wallwake.app/Contents/MacOS/Wallwake --status` | prints power, status, holders, login item and Dock frame |
| `.build/debug/Wallwake --render-pills docs/screenshots` | regenerates the README pill images |
| `scripts/setup-lid-mode.sh [--remove]` | installs or removes the sudo rule for lid-closed mode; asks for a password, so the user runs it |

CI (`.github/workflows/ci.yml`) runs the tests and a universal bundle on pull requests and on pushes to `main`.

## Where things are

| Path | What |
|---|---|
| `Sources/WallwakeCore/` | pure logic: awake policy, lid-mode policy, assertion parsing, pill layout, status text |
| `Sources/Wallwake/AppDelegate.swift` | wires everything together; `reevaluate()` is the central decision point |
| `Sources/Wallwake/System/` | macOS glue: power, assertions, Dock frame, lid mode, metrics, temperature |
| `Sources/Wallwake/Overlay/` | pill panels, SwiftUI views, PNG renderer |
| `Sources/Wallwake/StatusItemController.swift`, `LaptopPanel.swift` | menu bar icon and its Laptop tab |
| `Tests/WallwakeCoreTests/` | tests for the core library |
| `docs/PLAN.md` | design decisions, edge cases, milestones |
| `docs/VERIFY.md` | manual checklist for what tests cannot cover |
| `docs/AUDIT-2026-12-22.md` | known bugs and gaps, by id |

## Rules

- Put logic that can be tested without AppKit in `WallwakeCore`, with tests. `swift test` must pass.
- Keep-awake uses process-owned power assertions, so quitting or crashing releases them. Lid-closed mode is the only feature that changes a system setting (`pmset disablesleep`).
- Never widen the sudo rule beyond its two exact `pmset` commands.
- Only undo a sleep override that Wallwake set itself (see `LidOverride`).
- Sample only the stats that are shown.
- Overlay changes need before and after screenshots in the pull request. Add user-visible changes to `CHANGELOG.md`.
- The version lives in `Sources/WallwakeCore/WallwakeInfo.swift`; `bundle.sh` reads it from there.

## Next steps

1. Open audit items in `docs/AUDIT-2026-12-22.md`: A4 (the lock chip has no effect on AC), A5 (read the real lid sensor), A6 (pause pills and stats while the lid is shut), B1 to B3 (microphone warning, internet check, readiness line), heat warning in B4.
2. Run `docs/VERIFY.md` G5 and `docs/LID-AUDIO-TEST.md` on a real Mac; the lid-mode self-repair has only unit tests so far.
3. M4: settings window, option-click on pills, hotkey, app icon.
4. M5: signed release and a hero GIF.
