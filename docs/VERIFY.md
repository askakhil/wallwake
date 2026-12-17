# Verification checklist (v0.0.1, M0–M2)

Run these on a Mac after cloning. Tick each box. Anything that fails goes in an issue with the step number, plus the output of `pmset -g assertions`.

## Setup

```bash
git clone https://github.com/askakhil/wallwake.git
cd wallwake
```

## A. Build and tests

- [ ] **A1.** `swift test` reports **41 tests in 8 suites passed**.
- [ ] **A2.** `scripts/bundle.sh` ends with `Done: build/Wallwake.app`, and `archs: arm64`.
- [ ] **A3.** The repo's **Actions** tab shows a green CI run on `main`.

## B. Keep-awake (plug in first)

- [ ] **B1.** `open build/Wallwake.app` starts it with no Dock icon (only the menu bar icon and the pills).
- [ ] **B2.** `pmset -g assertions | grep Wallwake` shows **two** lines: `PreventUserIdleSystemSleep` and `PreventUserIdleDisplaySleep`.
- [ ] **B3.** `build/Wallwake.app/Contents/MacOS/Wallwake --status` says `Power: AC` and `● display awake`, and lists `Wallwake … display+system`.
- [ ] **B4.** **Unplug.** Within ~2 s, B2's command shows **nothing**, and `--status` says `Power: Battery`.
- [ ] **B5.** **Plug back in.** The two lines from B2 come back.
- [ ] **B6.** On AC, leave the Mac idle for **longer than your display-sleep time** (System Settings → Lock Screen; default 2–10 min). The screen stays on and doesn't lock.

## C. Pills

- [ ] **C1.** A pill sits in the **bottom-left**, centered in the Dock's height, with a green dot, "Awake" and "Wallwake · on power".
- [ ] **C2.** A pill sits right of the Dock with two rows of stats (see F4).
- [ ] **C3.** Neither pill overlaps a Dock icon.
- [ ] **C4.** The left pill shows icons of other apps keeping the Mac awake (for example Claude or Muse), matching the `--status` list.
- [ ] **C5.** Start a YouTube video in Chrome. Within ~2 s Chrome's icon appears **with a small green dot**. Pause it and close the tab, and it disappears.
- [ ] **C6.** **Unplug.** The dot turns 🟠 (if another app still holds the Mac awake) or ⚪, the subtitle says "On battery · Wallwake off", and the right pill shows a battery icon.
- [ ] **C7.** Clicking a pill clicks **through** it to whatever is behind.
- [ ] **C8.** Switch to another Space (Ctrl →). The pills are still there.
- [ ] **C9.** Make an app full-screen. The pills stay visible over it.
- [ ] **C10.** Change the Dock size (System Settings → Desktop & Dock). Within ~2 s the pills re-center in the new Dock height.
- [ ] **C11.** Turn on Dock auto-hide. The pills move to 12 pt above the bottom edge.

## E. Menu bar and login (run `scripts/install.sh` first)

- [ ] **E1.** A ⚡-in-a-circle icon appears in the menu bar. Its menu shows a status line, "When plugged in:" with three modes (one selected), Start at login, and Quit.
- [ ] **E2.** Pick **Off: normal sleep**. The icon turns slashed, and `pmset -g assertions | grep -c "Wallwake is keeping"` prints 0.
- [ ] **E3.** Pick **Keep Mac on, let screen sleep & lock**. The same command prints 1 (only `PreventUserIdleSystemSleep`). The status line and pill turn 🟠 unless another app holds the display.
- [ ] **E3b.** Pick **Keep Mac and screen on**. It prints 2, and the status line reads "● Awake: screen won't sleep or lock".
- [ ] **E4.** `/Applications/Wallwake.app/Contents/MacOS/Wallwake --status` shows `Login: on (starts at login)`, and Wallwake is listed in System Settings → General → Login Items.
- [ ] **E5.** Quit from the menu, then restart the Mac. Wallwake is running again after login, with the same toggle choices.

## D. Quit

- [ ] **D1.** `pkill -f Wallwake.app/Contents/MacOS/Wallwake` makes the pills disappear, and B2's command shows nothing.

## F. Dock anchoring and stats

- [ ] **F1.** On first launch macOS asks for Accessibility; allow it. The menu then shows **✓ Following the Dock's edges**.
- [ ] **F2.** The status pill's right edge and the stats pill's left edge each sit about 8 pt from the Dock.
- [ ] **F3.** Open an app that isn't in the Dock. Within about a second, both pills glide outward. Quit it, and they glide back.
- [ ] **F4.** The stats pill shows two rows: ⚡ W, battery %, ↓, ↑ on top; CPU, GPU, RAM, temp below. Values update every second.
- [ ] **F5.** Values roughly match Activity Monitor (CPU %, Memory Used) and `ioreg -rw0 -c IOAccelerator | grep "Device Utilization"` (GPU).
- [ ] **F6.** Start a big download. ↓ climbs to MB/s.
- [ ] **F7.** Menu → Stats beside the Dock → GPU → Show off. GPU disappears instantly. Turn it back on.
- [ ] **F8.** Temperature → Top row. Temp moves to the end of the top row. Move left: it swaps with its neighbour.
- [ ] **F9.** Quit and relaunch. The stats layout from F7–F8 is kept. **Reset stats layout** restores the defaults.
- [ ] **F10.** Make the Dock bigger (System Settings → Desktop & Dock → Size). Labels shorten, then stats drop with "+n", and the status pill collapses to icons, then to its dot. Neither pill overlaps the Dock.
- [ ] **F11.** In Activity Monitor, Wallwake uses about 1% CPU or less.

## G. Lid-closed mode (plug in first)

- [ ] **G10.** Menu opens on the Laptop tab; switching to Options shows modes, stats, Dock, Start at login; the timer chip cycles and the lock chip toggles.
- [ ] **G9.** With lid-closed mode on, unplug: `pmset -g | grep SleepDisabled` stays 1 and the badge stays. Untick it: flag returns to 0.

- [ ] **G1.** Before setup, menu → Laptop tab → **Close lid** shows a "One-time setup needed" alert and stays off. (Developer-tested: the flag turns on, resets on quit, and a stale flag is cleared on launch.)
- [ ] **G2.** Run `scripts/setup-lid-mode.sh`. It prints the rule, asks for your password once, and ends with `OK: installed`.
- [ ] **G3.** Click **Close lid** on the Laptop tab. `pmset -g | grep SleepDisabled` shows `1`.
- [ ] **G4.** Close the lid with no external display. After a minute, open it: the Mac never slept (a download or `ping` kept running).
- [ ] **G5.** Unplug the charger. `pmset -g | grep SleepDisabled` goes back to `0` within a few seconds, and the menu item stays ticked but inactive until you plug in again.
- [ ] **G6.** Plug in again: it returns to `1`. Quit Wallwake: it goes to `0`.
- [ ] **G7.** `scripts/setup-lid-mode.sh --remove` deletes the rule and sets it to `0`.
- [ ] **G8.** While it's on (G3), the left pill has an amber laptop badge, amber glow and "LID-CLOSED MODE ON", and the menu bar icon is a laptop. Turn it off or unplug: both go back to normal.
