# Changelog

## Unreleased

### Added
- Keep-awake engine: holds display and system sleep assertions only while on AC power, and releases them on unplug.
- Power-source watcher (IOKit notifications, adapter wattage).
- "Who's holding it" scanner: lists every app holding the Mac or display awake.
- `Wallwake --status` prints power, awake status, and holders.
- Dock-side pills: a status pill (dot, label, icons of apps holding the Mac awake) left of the Dock, and a power pill (adapter W, battery %) right of it. Both are click-through and follow screen and Dock changes.
- `Wallwake --render-pills <dir>` renders the pills to PNG for docs.
- Menu bar icon: a status line using the pill's wording, a three-mode picker for when plugged in (Mac and screen on / Mac on, screen can lock / Off), Start at login, and Quit. Choices persist; the icon can be hidden with `defaults write dev.wallwake.Wallwake showMenuBarIcon -bool false`.
- Launch at login (`SMAppService`), registered automatically on first launch.
- `scripts/install.sh` installs to `/Applications`.
- Pills hug the Dock's live edges (read via Accessibility) and glide as it grows or shrinks; corner fallback without permission.
- Stats pill with two rows: power draw, battery, download/upload speed, CPU, GPU, RAM, SoC temperature, sampled every second (only the stats shown).
- "Stats beside the Dock" menu: per-stat show, top/bottom row, move left/right, reset.
- Pills take the Dock's exact height and a Dock-like corner radius, centered on it, and sit one level below the Dock so its icons draw on top.
- `bundle.sh` signs with an Apple Development or Developer ID certificate when available, so Accessibility survives rebuilds.
- `--status` prints the Dock frame.
- Optional lid-closed mode (`pmset disablesleep`) behind a one-time, two-command sudo rule (`scripts/setup-lid-mode.sh`); plugged-in only, resets on unplug, quit and relaunch.
- Lid-closed mode also works on battery (single menu option with an info line; the limit is selectable from 30 minutes to no limit): until the Mac has had no input for 1 hour, then normal sleep returns.
- Fix: lid-closed mode on battery now also holds the display, so the battery display-sleep timer no longer locks the Mac with the lid shut.
- Menu is now two tabs: **Laptop** (default) mirrors the Mac with battery level and a cable when plugged in, a Close lid / Open lid button for lid-closed mode, a timer (idle limit on battery, shows time left) and a lock switch; **Options** holds the rest.
- Lid-closed mode has no time limit by default and lets the Mac sleep at 5% battery. An app using a microphone (a voice call) counts as activity for the idle timer.
- Fix: Wallwake now reads the real sleep setting every 30 seconds and after each wake, and sets it again if something else reset it.
- Fix: one failed attempt no longer turns lid-closed mode off. Wallwake keeps retrying, and the pill and menu show "LID-CLOSED MODE FAILED" in red.
- `scripts/lid-audio-report.sh` and `docs/LID-AUDIO-TEST.md` for testing voice calls with the lid shut; `docs/AUDIT-2026-12-22.md` lists known gaps.
- While lid-closed mode is active, the status pill shows a bright amber laptop badge, amber outline and "LID-CLOSED MODE ON" (also when collapsed), and the menu bar icon becomes a laptop.
- Responsive pills: compact labels, then "+n" hidden stats; status pill collapses to icons, then to its dot.
- SwiftPM scaffold: `WallwakeCore` library, `Wallwake` app, Swift Testing suite.
- `AwakePolicy`: holds the Mac awake only when enabled and on AC power.
- `scripts/bundle.sh` to build an ad-hoc signed `Wallwake.app`.
- GitHub Actions CI: test and universal bundle.
