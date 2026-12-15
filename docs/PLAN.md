# Wallwake — Plan

A macOS app that keeps a plugged-in Mac awake and unlocked. It shows **who** is keeping the Mac awake, and live system stats, in the empty space beside the Dock. It has no menu bar item.

Status: **approved 2026-12-15.** M0 done; M1 done except the 10-min idle test; M2 pills live.

---

## 1. Findings on the reference Mac (2026-12-15)

| Fact | Value | Why it matters |
|---|---|---|
| macOS / chip | 27.2.1, Apple Silicon (M1 Pro/Max 16") | Target arm64 first; universal build is cheap |
| Toolchain | Xcode 27.3, Swift 6.4 | Swift 6 strict concurrency from day one |
| `pmset sleep` | `1` minute, "prevented by **Muse, powerd, Claude**" | Muse and Claude already block *system* sleep |
| `pmset displaysleep` | `2` minutes | **This is why the screen locks.** Nothing blocks display sleep except a Chrome tab, sometimes |
| Assertions seen | Muse `PreventUserIdleSystemSleep`, Claude `NoIdleSleepAssertion`, Chrome `NoDisplaySleepAssertion` | The "who's holding it" feature is real and readable without root |
| Dock | Bottom, default size, not auto-hidden | Bottom-dock layout is the v1 target |
| Display | 3456×2234 Retina, notch | The overlay lives at the bottom, so the notch is irrelevant |
| Stats.app, Muse.app | installed | Stats has no API or overlay, so Wallwake reads its own metrics |

**Key insight:** Muse and Claude keep the Mac awake, but they let the **display** sleep, and display sleep is what locks the screen. Wallwake's main job is holding a **display** assertion while on AC power, and showing what else holds one.

---

## 2. Product

### 2.1 Features (v1)
1. **Wallwake mode.** While on AC power, hold `PreventUserIdleDisplaySleep` and `PreventUserIdleSystemSleep`. On battery, release both automatically. No sudo, and no `pmset` changes. The effect ends when the app quits, which is safer than a global setting.
2. **Awake indicator ("who's holding it").** Lists every process with a sleep or display-sleep assertion (Muse, Claude, Chrome, …) with its app icon. It works like the camera and mic dots, but for sleep.
3. **Dock-side overlay.** Two small floating pills sit in the empty bottom strip left and right of the Dock, like a game's FPS counter.
   - **Left pill:** Wallwake state, power source, and the icons of apps holding the Mac awake.
   - **Right pill:** stats (CPU %, GPU %, RAM, SoC temp, package power W, network ↑↓). Which ones show is configurable.
4. **Settings window**, with no menu bar item. You open it by:
   - clicking a pill (pills are click-through by default; holding ⌥ makes them clickable), or
   - re-launching the app from Spotlight or Finder, or
   - a global hotkey (default ⌃⌥W).
5. **Launch at login** via `SMAppService.mainApp`.

### 2.2 Overlay mockup
```
                ┌───────────────────── Dock ─────────────────────┐
 ╭───────────╮  │  🙂 📱 🌐 ⬛ ✳️ >_ ≡ ◉ 𝓜 ⚙️ │ 📷 🐱 📈 💬 T ✦ │ 🗑 │  ╭──────────────────────────╮
 │ ● AWAKE ⚡ │  └────────────────────────────────────────────────┘  │ CPU 12%  GPU 4%  RAM 21G │
 │ 🅼 ✳️ 🌐    │                                                      │ 48°C  6.2W  ↓1.2 ↑0.1MB/s│
 ╰───────────╯                                                      ╰──────────────────────────╯
   left gap                                                            right gap
```
- Dot colors: **green** = Wallwake holding display awake, **amber** = only *other* apps hold system awake (the screen will still lock), **grey** = nothing; the Mac can sleep.
- Monospaced digits, translucent HUD material, about 70% opacity, and full opacity on hover with ⌥ held.

### 2.3 Icon options (pick one; drawn as SVG, exported to `.icns`)
| # | Concept | Reads as |
|---|---|---|
| A | Plug + sun | "plugged in, staying awake" |
| B | Plug + open eye | "plugged in, watching" (closest to the camera/mic indicator idea) |
| C | Bolt in a ring | "power held on" (simplest at 16 px) |

### 2.3a Stats modules (decided 2026-12-15)
Stats.app keeps only network ↑↓ in the menu bar. Wallwake's right pill takes over CPU, GPU, RAM and temp.

- **Modules:** Power (W, battery %), CPU %, GPU %, RAM, SoC temp, and Network ↑↓ (off by default).
- **Per module:** **on/off**, **row** (top or bottom), and **order** within the row, all set independently.
- **Default layout:** top row has Power; bottom row has CPU · GPU · RAM · Temp.
- **Responsive:** the pill reflows to the width it's given (see 2.3b). When space runs short it switches to compact labels (`C 12%` instead of `CPU 12%`), then drops modules from the end of each row. A "+n" hint shows when modules are hidden. It never overlaps the Dock. Resizes and reflows animate (about 0.2 s ease) so the pill glides to its new shape instead of jumping. Readings use fixed-width digits so the pill doesn't jitter as numbers change.
- **Pure logic** lives in `WallwakeCore` (`ModuleConfig`, `ModuleLayout.fit(width:)`) with tests. Settings UI arrives in M4. Until then the layout is read from `defaults` (`defaults write dev.wallwake.Wallwake modules …`).

### 2.3b Dock-anchored pills (fixes overlap when the Dock grows)
The Dock widens as apps launch and shrinks as they quit, so pills in fixed corners can end up under it.

- Read the Dock's live frame (Accessibility API: Dock process → `AXList` position and size). Re-read on app launch and quit (`NSWorkspace` notifications) and on a 2 s timer.
- Anchor each pill to the Dock's edge with an 8 pt gap. Left pill: right edge at `dock.minX − 8`. Right pill: left edge at `dock.maxX + 8`. Pills hug the Dock like a companion strip.
- Available width per side = distance from the screen edge to the Dock, minus margins. That width goes into the module reflow above. Below a minimum, the status pill collapses to dot + icons, and then to the dot only.
- **Without Accessibility permission:** fall back to the corner placement used today. The README explains the one-time permission prompt.

### 2.4 Out of scope for v1
- **Lid-closed (clamshell) sleep without an external display.** Assertions can't stop it. It needs `pmset disablesleep 1` (root) and a privileged helper. This is a v2 candidate, documented in the README.
- Dock on the left or right side. v1 falls back to the bottom corners of the screen.
- Intel Macs. The build may work, but it's untested.

---

## 3. Architecture

**Stack:** Swift 6, SwiftUI views hosted in AppKit `NSPanel`s, and `LSUIElement` (no Dock icon, no menu bar). Minimum macOS **14**, for `@Observable` and modern `SMAppService`.

```
WallwakeApp
├─ PowerMonitor        IOPSNotificationCreateRunLoopSource → onAC: Bool, adapter W
├─ AwakeEngine         policy(enabled, onAC) → hold/release IOPMAssertion (display + system)
├─ AssertionScanner    IOPMCopyAssertionsByProcess every 2 s → [pid: [AssertionType]] → NSRunningApplication icons
├─ Metrics/
│   ├─ CPU             host_processor_info deltas
│   ├─ Memory          host_statistics64 (used = active+wired+compressed)
│   ├─ GPU             IOKit IOAccelerator "PerformanceStatistics" → Device Utilization %
│   ├─ Thermal/Power   IOHIDEventSystemClient temperature sensors (SoC avg); SMC for package W
│   └─ Network         getifaddrs byte-counter deltas
├─ DockGeometry        NSScreen.visibleFrame → dock strip height (no permission)
│                      optional AX (Dock → AXList frame) → exact gap widths (Accessibility permission)
├─ OverlayController   two NSPanels: borderless, nonactivating, level above Dock,
│                      collectionBehavior [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle],
│                      ignoresMouseEvents toggled by ⌥ flagsChanged monitor
├─ Settings            SwiftUI Settings scene + @AppStorage
└─ LoginItem           SMAppService.mainApp
```

### 3.1 Design decisions
| Decision | Choice | Rejected alternative, and why |
|---|---|---|
| Keep-awake | IOKit assertions, AC-gated | `pmset -c` needs sudo, is global, and outlives the app. Users forget they set it. |
| Placement | Dock strip corners from `visibleFrame` | Reading `com.apple.dock` tile size × count is fragile with magnification and spacers |
| Exact gap fit | Optional AX permission | Required AX would add onboarding friction for a cosmetic gain |
| Stats source | Own readers; borrow Stats' SMC/HID sensor code if its license allows | Stats exposes no API, and scraping its menu bar isn't possible |
| Project file | **SwiftPM** `Package.swift` + `scripts/bundle.sh` (changed from XcodeGen at M0, because XcodeGen isn't installed and Homebrew is absent) | A committed `.pbxproj` causes merge noise; XcodeGen adds an install step for contributors |
| Sampling | 1 s for stats, 2 s for assertions; pause when screens sleep | Keeps the app's own CPU use around 0.3%, which the README states with a measurement |

### 3.2 Edge cases to handle
- **Dock auto-hide:** when `visibleFrame.minY == frame.minY`, pills dock to the bottom corners at 8 px, or optionally hide.
- **Dock on another display:** follow the screen whose `visibleFrame` has the bottom inset.
- **Fullscreen apps and games:** the pills show via `.fullScreenAuxiliary`, with a setting to hide them in fullscreen.
- **Unplugging:** release assertions within 1 s. The left pill turns grey with a "battery, sleep allowed" tooltip.
- **Screen saver:** verify that `PreventUserIdleDisplaySleep` also suppresses the screen saver idle timer. If it doesn't, also post `IOPMAssertionDeclareUserActivity` on a timer (to verify in M1).

---

## 4. Repo layout (open source)

```
wallwake/
├─ README.md            hero GIF, screenshots, install, permissions, FAQ, "how it works"
├─ LICENSE              MIT
├─ CONTRIBUTING.md
├─ CHANGELOG.md
├─ Package.swift        SwiftPM (open in Xcode to edit)
├─ Sources/WallwakeCore pure, testable logic
├─ Sources/Wallwake     app sources (structure as §3)
├─ Tests/WallwakeCoreTests  AwakeEngine policy, DockGeometry math, formatters, assertion parsing fixtures
├─ Resources/Info.plist LSUIElement bundle metadata
├─ Assets/icon/         icon.svg (source) → AppIcon.icns via script
├─ docs/
│  ├─ screenshots/      overlay-left.png, overlay-right.png, settings.png, fullscreen.png, hero.gif
│  └─ how-it-works.md   assertions vs pmset, why display sleep = lock
├─ scripts/
│  ├─ build-icon.sh     svg → iconset → icns (rsvg/sips + iconutil)
│  ├─ screenshots.sh    screencapture -R of each pill region, at a fixed scale
│  └─ release.sh        archive → zip → (notarize if credentials present) → GitHub Release
└─ .github/workflows/
   ├─ ci.yml            xcodegen + xcodebuild test on macos-latest
   └─ release.yml       on tag v*: build, zip, attach to release
```

**Screenshots:** take them on this Mac with `screencapture -R` crops of each pill plus a full-width Dock shot. The hero GIF shows unplug → pill goes grey → replug → green. Every README image has alt text.

---

## 5. Milestones

| # | Deliverable | Done when |
|---|---|---|
| M0 ✅ | Repo scaffold, SwiftPM, CI, MIT license | `swift test` passes locally (4/4); `.app` bundles, signs and launches; arm64 + universal. CI not yet run (no remote) |
| M1 🟡 | PowerMonitor + AwakeEngine + AssertionScanner + `--status` | ✅ battery: app holds nothing; ✅ the same IOKit calls appear in `pmset` and in `--status`, and release cleanly; ✅ 12/12 tests; ✅ AC (2026-12-15): the app holds display + system, as shown in `pmset` and `--status`. ⏳ Still to check: no lock after 10 min idle on AC. Note: `dasd` (an Apple daemon) shows as a holder, so consider hiding it in M2 |
| M2 🟡 | Overlay pills in the Dock gaps (no stats yet) | ✅ both pills are on screen at window layer 21 (Dock is 20), left at x=12 and right at the right edge, centered in the 90 pt Dock strip; ✅ click-through; ✅ renders checked as PNG (`--render-pills`). Right pill shows power (W, battery %) until M3. ⏳ To check by eye: Space switches and fullscreen. Moved to M4: ⌥ makes pills clickable (nothing to click until Settings exists) |
| M2.1 ✅ | Dock-anchored pills (§2.3b) | Pills follow the Dock edge within 2 s when apps launch or quit, never overlap it, and collapse when space is tight; corner fallback works without permission |
| M3 ✅ | Metrics readers + configurable two-row modules (§2.3a; network added by request, set from the menu rather than `defaults`) | Values match Stats.app within ±5% over 1 min; Wallwake itself uses <1% CPU |
| M4 | Settings, hotkey, login item, icon | Fresh install → onboarding → reboot → app auto-starts |
| M5 | README, screenshots, GIF, v0.1.0 release | Someone can install from the Release zip by following only the README |

---

## 6. Open decisions

1. **Icon:** A, B or C?
2. **Signing:** releases are unsigned until an Apple Developer ID is available, so users must right-click → Open the first time. Accessibility permission (optional AX) also resets on every unsigned rebuild.
