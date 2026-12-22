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
  <img src="docs/screenshots/pill-status.png" alt="Status pill: green dot, 'Awake · Wallwake · on power', with Claude and Muse app icons" height="71">
  &nbsp;&nbsp;
  <img src="docs/screenshots/pill-stats.png" alt="Stats pill, two rows: power 14.1 W, battery 83%, download 6 KB/s, upload 48 KB/s; CPU 15%, GPU 12%, RAM 21.2 GB, temp 40°C" height="74">
</p>

> **Status: early development (v0.0.1).** Keep-awake, the Dock-hugging pills and live stats work. A settings window and a signed release are on the [roadmap](#roadmap).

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

- It keeps the display and the Mac awake **while plugged in**, and lets go the moment you unplug, unless you turn on lid-closed mode.
- It shows **which apps** are keeping your Mac awake, in small pills next to the Dock instead of the crowded menu bar.

## Features

| | |
|---|---|
| 🔌 **Awake on power only** | Holds display and system sleep off on AC; releases within a second of unplugging |
| 🧹 **Nothing to undo** | No `sudo`, no `pmset` changes; quitting or crashing releases everything. Lid-closed mode is the one exception (see below) |
| 👀 **Who's holding it** | Shows the icon of every app keeping the Mac awake; a green corner dot means it keeps the display on |
| 🧭 **Dock-hugging pills** | Sit right against the Dock's edges at the Dock's exact height, tucked below its icons, and glide along as it grows, shrinks or is resized; show on every Space and over fullscreen apps; click-through |
| 📊 **Live stats** | Power draw, battery, download/upload speed, CPU, GPU, RAM, SoC temperature. Updated every second; each can be turned on or off, put in the top or bottom row, and reordered |
| 📐 **Responsive** | When the gap beside the Dock shrinks, labels shorten, then stats drop off with a "+n", then the status pill collapses to icons and finally to its dot |
| 🔒 **Lid-closed mode** | Optional. Keeps the Mac awake with the lid shut and no external display, plugged in or on battery (down to 5%, with an optional idle timer). Re-checks itself every 30 seconds and turns red if macOS refuses; resets on quit |
| 🖥️ **CLI status** | `Wallwake --status` prints the same information in Terminal |

### Status dot

| Dot | Label | Meaning |
|---|---|---|
| 🟢 | **Awake** | Something holds the display on, so the screen won't sleep or lock |
| 🟠 | **Screen can lock** | The Mac stays awake, but the display can still sleep and lock |
| ⚪ | **Can sleep** | Nothing is holding the Mac awake |

### Stats pill

| Stat | Source | Default row |
|---|---|---|
| ⚡ Power draw (W) | Whole-system load from the battery's power telemetry (falls back to adapter watts) | Top |
| 🔋 Battery % | Power-source info | Top |
| ↓ Download / ↑ Upload | Byte counters on physical interfaces (no VPN tunnels or loopback) | Top |
| CPU % | All cores, busy vs idle ticks | Bottom |
| GPU % | GPU "Device Utilization" | Bottom |
| RAM | Memory used, counted like Activity Monitor (app + wired + compressed) | Bottom |
| Temp | Average of the SoC die sensors | Bottom |

Only the stats you turn on are sampled, and sampling pauses while the displays sleep. Wallwake itself uses about 0.3% CPU.

As the gap gets tighter the pill adapts:

At the Dock's height (here 66 pt), both pills look like this:

<p>
  <img src="docs/screenshots/pill-status-dock-height.png" alt="Status pill at Dock height" height="94">
  &nbsp;
  <img src="docs/screenshots/pill-stats-dock-height.png" alt="Stats pill at Dock height" height="94">
</p>

Narrower gaps:

<p>
  <img src="docs/screenshots/pill-stats-compact.png" alt="Compact stats pill without text labels" height="74">
  &nbsp;
  <img src="docs/screenshots/pill-stats-tight.png" alt="Tight stats pill with two stats hidden, shown as +2" height="74">
  &nbsp;
  <img src="docs/screenshots/pill-status-icons.png" alt="Status pill collapsed to dot and app icons" height="62">
  &nbsp;
  <img src="docs/screenshots/pill-status-dot.png" alt="Status pill collapsed to the dot only" height="51">
</p>

## Install

There's no signed download yet, so build from source. You need macOS 14+ and Xcode 16+ (or the Swift 6 toolchain).

```bash
git clone https://github.com/askakhil/wallwake.git
cd wallwake
scripts/install.sh
```

`install.sh` builds the app, copies it to `/Applications` and launches it. On first launch Wallwake adds itself to **Login Items**, so it starts again after every restart, even if you quit it. You can turn this off from the menu bar icon or in System Settings → General → Login Items.

On first launch, macOS also asks to give Wallwake **Accessibility** access. That's only used to read where the Dock is, so the pills can hug its edges. Without it, the pills sit in the screen corners instead. You can grant it later from the menu: **Follow the Dock's edges…**.

> On newer macOS versions this list is called **Privacy & Security → Device Control and Data Access** instead of Accessibility. If you can't see the System Settings window, it may have opened on another display.

> `bundle.sh` signs with your Apple Development or Developer ID certificate if you have one, so the Accessibility permission survives rebuilds. Without one, builds are ad-hoc signed, and after each rebuild you may need to turn Wallwake's switch off and on in System Settings → Privacy & Security → Accessibility (or Device Control and Data Access).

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
   Stats beside the Dock              ›
 ✓ Following the Dock's edges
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

**Stats beside the Dock** opens a submenu with one entry per stat (✓ when shown). Each entry has **Show**, **Top row / Bottom row** and **Move left / Move right**, and there's a **Reset stats layout** at the end. Changes apply instantly and persist.

These modes apply only while plugged in. On battery, only lid-closed mode keeps the Mac awake.

### Lid-closed mode (clamshell without an external display)

macOS sleeps a MacBook when you close the lid with no external display, whatever apps ask for. The only way around it is the system flag `pmset disablesleep`, which needs admin rights. Wallwake does it without a password prompt every time, using a narrow one-time rule:

```bash
scripts/setup-lid-mode.sh
```

It asks for your password once, shows the rule, validates it with `visudo`, and installs `/etc/sudoers.d/wallwake`. The rule lets your user run exactly two commands as root, `pmset -a disablesleep 1` and `pmset -a disablesleep 0`, and nothing else. Remove it with `scripts/setup-lid-mode.sh --remove`.

Then click the menu bar icon. The menu opens on the **Laptop** tab (the **Options** tab holds the plugged-in modes, stats, Dock tracking and Start at login). The Laptop tab mirrors your Mac: the battery level, and a cable on the left when it is plugged in. Click **Close lid** to turn lid-closed mode on; the drawn lid shuts and glows amber. Click **Open lid** to turn it off. Wallwake also turns the flag off when you quit, and clears a stale flag on the next launch if it crashed.

- **Timer** (on battery): **No limit** by default. Click it to cycle 30 min, 1 h, 2 h, 4 h or no limit. With a limit, lid-closed mode pauses after that long with no keyboard or mouse input and no app using a microphone, so a voice call never counts as idle. While it counts down it shows the time left.
- **Low battery:** at 5% it lets the Mac sleep, whatever the timer says, so open work survives.
- **Self-check:** every 30 seconds, and after every wake, Wallwake reads the real macOS setting. If something else reset it, Wallwake sets it again. If macOS refuses, the pill turns red with "LID-CLOSED MODE FAILED" and Wallwake keeps retrying.
- **Lock** (on battery): "No lock" (default) keeps the screen from timing out, so the 2-minute battery display sleep can't lock it. "Can lock" lets the screen turn off and lock while the Mac stays awake.
- Plugged in, it stays awake with no time limit.

<p>
  <img src="docs/screenshots/menu-laptop-open.png" alt="Laptop tab: lid open, plugged in" height="230">
  &nbsp;
  <img src="docs/screenshots/menu-laptop-closed-battery.png" alt="Laptop tab: lid closed on battery with 47 minutes left" height="230">
</p>

While it is active the left pill gets a bright amber laptop badge, an amber outline and "LID-CLOSED MODE ON", and the menu bar icon turns into a laptop, so you can't miss it:

<p>
  <img src="docs/screenshots/pill-status-lid.png" alt="Status pill with amber laptop badge and LID-CLOSED MODE ON" height="94">
  &nbsp;
  <img src="docs/screenshots/pill-status-lid-icons.png" alt="Collapsed status pill with amber laptop badge" height="94">
  &nbsp;
  <img src="docs/screenshots/pill-status-lid-failed.png" alt="Status pill in red: LID-CLOSED MODE FAILED" height="94">
</p>

**Voice calls with the lid shut:** connect your AirPods or headset *before* you start the call. macOS cuts the built-in microphone in hardware when the lid closes, and an app usually keeps the microphone it started with. [docs/LID-AUDIO-TEST.md](docs/LID-AUDIO-TEST.md) has a test plan, and `scripts/lid-audio-report.sh` shows which microphone a call used. Known gaps are in [docs/AUDIT-2026-12-22.md](docs/AUDIT-2026-12-22.md).

A closed MacBook in a bag can overheat, so leave this off unless you mean it. With lid-closed mode off, Wallwake lets your Mac sleep normally on battery. The icon is filled while Wallwake holds the Mac awake, and slashed when the mode is Off. Your choice persists across restarts. **Start at login** brings Wallwake back after every restart, and **Quit** releases everything.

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
| Dock tracker | Accessibility (`AXList` of the Dock) | Reads the Dock's frame every 2 s and right after any app launches or quits |
| Pills | `NSPanel` + SwiftUI | Borderless, non-activating, click-through panels one level below the Dock, so Dock icons (and magnification) always draw on top. With a known Dock they take its exact height and are centered on it. Each picks the richest layout that fits the gap and animates to its new frame |
| Stats | `host_processor_info`, `host_statistics64`, IORegistry (`IOAccelerator`, `AppleSmartBattery`), `getifaddrs`, HID temperature sensors | Sampled every second, only for stats that are shown |

macOS ties assertions to the process, so they disappear if Wallwake quits or crashes. Your Mac can never get stuck awake.

Read more in [docs/PLAN.md](docs/PLAN.md) (design decisions, edge cases, milestones).

## Limitations

- **Closing the lid** still sleeps the Mac unless an external display is connected. Assertions can't override clamshell sleep.
- **Dock on the left or right side:** the pills fall back to the bottom corners of the screen.
- **Temperature** uses IOKit functions that aren't in Apple's public headers (the same ones the Stats app uses). If a macOS update removes them, Temp shows "—".
- **No signed release yet:** you build it yourself (see [Install](#install)).

## Roadmap

| Milestone | | |
|---|---|---|
| M0 | ✅ | SwiftPM scaffold, CI, tests |
| M1 | ✅ | AC-only keep-awake engine, holder scanner, `--status` |
| M2 | ✅ | Dock-side pills |
| M2.1 | ✅ | Pills hug the Dock's live edges and reflow to fit |
| M3 | ✅ | Live stats: power, battery, ↓/↑, CPU, GPU, RAM, temp; per-stat show, row and order |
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
| `scripts/lid-audio-report.sh` | Timeline of lid, microphone, Bluetooth and lock events for a call |
| `scripts/install.sh` | Bundle → copy to `/Applications` → launch (registers the login item) |
| `docs/` | Plan, verification checklist, screenshots |

See [CONTRIBUTING.md](CONTRIBUTING.md) and [docs/VERIFY.md](docs/VERIFY.md).

## FAQ

**Why not just run `sudo pmset -c sleep 0`?**
That's a global setting that outlives everything and is easy to forget. Wallwake's effect lasts only while it runs. If it crashes in lid-closed mode, the setting stays until Wallwake next starts.

**Does it drain my battery?**
Not by default: on battery it holds nothing, so your normal sleep settings apply. Lid-closed mode does, because it keeps the Mac running until 5%.

**Why can't I click the pills?**
They're click-through so they never get in the way. Clicking with ⌥ held comes with Settings in M4.

## License

[MIT](LICENSE)
