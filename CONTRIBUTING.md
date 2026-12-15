# Contributing

1. Fork, then create a branch named `feature/…` or `fix/…`.
2. `swift test` must pass.
3. Keep logic that can be tested without AppKit in `WallwakeCore`, and add tests for it.
4. Pull requests that change the overlay should include before/after screenshots.

Bug reports should include your macOS version, chip, Dock position, and the output of `pmset -g assertions`.
