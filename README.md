<h1 align="center">Wallwake</h1>

<p align="center">
  <b>Keep a plugged-in Mac awake and unlocked, and see who is keeping it awake, right beside your Dock.</b>
</p>

<p align="center">
  <a href="https://github.com/askakhil/wallwake/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/askakhil/wallwake/actions/workflows/ci.yml/badge.svg"></a>
  <img alt="macOS 14+" src="https://img.shields.io/badge/macOS-14%2B-black">
  <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-orange">
  <a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-blue"></a>
</p>

<p align="center">
  <img src="docs/screenshots/pill-status.png" alt="Status pill: green dot, 'Awake · Wallwake · on power', with Claude and Muse app icons" height="73">
  &nbsp;&nbsp;&nbsp;
  <img src="docs/screenshots/pill-power.png" alt="Power pill: lightning bolt, '20 W · 87%'" height="59">
</p>

> **Status: early development (v0.0.1).** Keep-awake and the Dock pills work. Live stats, settings and a signed release are on the [roadmap](#roadmap).

---

## Contents

- [Why](#why)
- [Features](#features)
- [Install](#install)
- [Usage](#usage)
- [How it works](#how-it-works)
- [Limitations](#limitations)
- [Roadmap](#roadmap)
- [Development](#development)
- [FAQ](#faq)
- [License](#license)

## Why

Apps like Claude and Muse stop your Mac from going to **sleep**, but they still let the **display** sleep, and display sleep is what locks the screen. macOS shows a dot when an app uses your camera or mic, but nothing shows when an app is holding your Mac awake.

Wallwake fixes both:

- It keeps the display and the Mac awake **only while plugged in**, and lets go the moment you unplug.
- It shows **which apps** are keeping your Mac awake, in small pills next to the Dock instead of the crowded menu bar.

## Features

| | |
|---|---|
| 🔌 **Awake on power only** | Holds display and system sleep off on AC; releases within a second of unplugging |
| 🧹 **Nothing to undo** | No `sudo`, no `pmset` changes; quitting or crashing releases everything |
| 👀 **Who's holding it** | Shows the icon of every app keeping the Mac awake; a green corner dot means it keeps the display on |
| 🧭 **Dock-side pills** | Sit in the empty space beside the Dock, follow Dock and screen changes, show on every Space and over fullscreen apps, and are click-through |
| ⚡ **Power at a glance** | Adapter wattage and battery % |
| 🖥️ **CLI status** | `Wallwake --status` prints the same information in Terminal |

### Status dot

| Dot | Label | Meaning |
|---|---|---|
| 🟢 | **Awake** | Something holds the display on, so the screen won't sleep or lock |
| 🟠 | **Screen can lock** | The Mac stays awake, but the display can still sleep and lock |
| ⚪ | **Can sleep** | Nothing is holding the Mac awake |

## Install

There's no signed download yet, so build from source. You need macOS 14+ and Xcode 16+ (or the Swift 6 toolchain).

```bash
git clone https://github.com/askakhil/wallwake.git
cd wallwake
scripts/install.sh
```

`install.sh` builds the app, copies it to `/Applications` and launches it. On first launch Wallwake adds itself to **Login Items**, so it starts again after every restart, even if you quit it. You can turn this off from the menu bar icon or in System Settings → General → Login Items.

`scripts/bundle.sh --universal` builds for both Apple Silicon and Intel.

## Usage

Once it's running, the pills appear in the bottom corners beside the Dock. Wallwake has no Dock icon.

**Menu bar icon (⚡ in a circle)**

```
 ● Awake: screen won't sleep or lock
 ─────────────────────────────────────
 When plugged in:
   ◉ Keep Mac and screen on (no auto-lock)
   ○ Keep Mac on, let screen sleep & lock
   ○ Off: normal sleep
 ─────────────────────────────────────
 ✓ Start at login
   Quit Wallwake
```

The top line uses the same wording as the pill. Pick one mode:

| Mode | Mac sleeps? | Screen sleeps and locks? |
|---|---|---|
| Keep Mac and screen on (no auto-lock) | No | No |
| Keep Mac on, let screen sleep & lock | No | Yes |
| Off: normal sleep | Your macOS settings | Your macOS settings |

Modes apply only while plugged in. On battery, Wallwake always lets your Mac sleep. The icon is filled while Wallwake holds the Mac awake, and slashed when the mode is Off. Your choice persists across restarts. **Start at login** brings Wallwake back after every restart, and **Quit** releases everything.

To keep the menu bar clean, hide the icon (the pills keep working), then relaunch Wallwake:

```bash
defaults write dev.wallwake.Wallwake showMenuBarIcon -bool false
```

If you don't see the icon on a notched MacBook, it may be hidden behind the notch or switched off in System Settings → Menu Bar.

**Check from Terminal**

```bash
build/Wallwake.app/Contents/MacOS/Wallwake --status
```

```
Power:   AC (20 W adapter)
Status:  ● display awake: screen will not sleep or lock
Holders:
  Wallwake (21297)  display+system  Wallwake is keeping this Mac awake while on power; …
  Claude (86689)    system          Electron
  Muse (1878)       system          Muse is set to keep this Mac awake
```

- `display` means the app keeps the screen on, so it won't lock.
- `system` means the Mac stays awake, but the screen can still sleep and lock.

You can cross-check with macOS's own tool: `pmset -g assertions`.

`--status` also prints a `Login:` line showing whether Wallwake starts at login.

**Quit:** use the menu bar icon, or:

```bash
pkill -f Wallwake.app/Contents/MacOS/Wallwake
```

## How it works

Wallwake uses the same IOKit **power assertions** as `caffeinate`, gated on the power source.

| Piece | API | What it does |
|---|---|---|
| Power watcher | `IOPSNotificationCreateRunLoopSource` | Notices plug and unplug, adapter W and battery % |
| Awake engine | `IOPMAssertionCreateWithName` | Holds `PreventUserIdleDisplaySleep` and `PreventUserIdleSystemSleep` only on AC |
| Holder scanner | `IOPMCopyAssertionsByProcess` | Every 2 s, lists other apps' sleep and display assertions (hides `powerd` and `WindowServer` internals) |
| Pills | `NSPanel` + SwiftUI | Borderless, non-activating, click-through panels one level above the Dock, placed in the Dock strip from `NSScreen.visibleFrame` |

macOS ties assertions to the process, so they disappear if Wallwake quits or crashes. Your Mac can never get stuck awake.

Read more in [docs/PLAN.md](docs/PLAN.md) (design decisions, edge cases, milestones).

## Limitations

- **Closing the lid** still sleeps the Mac unless an external display is connected. Assertions can't override clamshell sleep.
- **Dock on the left or right side:** the pills fall back to the bottom corners of the screen.
- **No signed release yet:** you build it yourself (see [Install](#install)).
- **Pills sit on the bottom corners**, which assumes the gaps beside the Dock are wide enough. With a very wide Dock they may overlap it (fix planned via an optional Accessibility check).

## Roadmap

| Milestone | | |
|---|---|---|
| M0 | ✅ | SwiftPM scaffold, CI, tests |
| M1 | ✅ | AC-only keep-awake engine, holder scanner, `--status` |
| M2 | ✅ | Dock-side pills |
| M3 | ⏳ | Live stats in the right pill: CPU, GPU, RAM, temp, power draw, network |
| M4 | 🟡 | ✅ menu bar on/off, ✅ launch at login; ⏳ settings window (stats layout), ⌥-click pills, hotkey, app icon |
| M5 | ⏳ | Signed release, hero GIF |

## Development

```bash
swift test                                              # unit tests (Swift Testing)
swift build                                             # debug build
.build/debug/Wallwake --render-pills docs/screenshots   # regenerate README pill images
```

You can also open `Package.swift` in Xcode.

| Path | What |
|---|---|
| `Sources/WallwakeCore` | Pure, testable logic: awake policy, assertion parsing, pill layout, status text |
| `Sources/Wallwake/System` | IOKit glue: power watcher, awake engine, holder scanner |
| `Sources/Wallwake/Overlay` | Pill panels, SwiftUI views, PNG renderer |
| `Tests/WallwakeCoreTests` | Tests, including fixtures captured from a real Mac |
| `Resources/Info.plist` | Bundle metadata (`LSUIElement`: no Dock or menu bar icon) |
| `scripts/bundle.sh` | Build → `.app` → ad-hoc sign → verify |
| `scripts/install.sh` | Bundle → copy to `/Applications` → launch (registers the login item) |
| `docs/` | Plan, verification checklist, screenshots |

See [CONTRIBUTING.md](CONTRIBUTING.md) and [docs/VERIFY.md](docs/VERIFY.md).

## FAQ

**Why not just run `sudo pmset -c sleep 0`?**
That's a global setting that outlives everything and is easy to forget. Wallwake's effect lasts only while it runs and you're plugged in.

**Does it drain my battery?**
No. On battery it holds nothing, so your normal sleep settings apply.

**Why can't I click the pills?**
They're click-through so they never get in the way. Clicking with ⌥ held comes with Settings in M4.

## License

[MIT](LICENSE)
