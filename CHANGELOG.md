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
- SwiftPM scaffold: `WallwakeCore` library, `Wallwake` app, Swift Testing suite.
- `AwakePolicy`: holds the Mac awake only when enabled and on AC power.
- `scripts/bundle.sh` to build an ad-hoc signed `Wallwake.app`.
- GitHub Actions CI: test and universal bundle.
