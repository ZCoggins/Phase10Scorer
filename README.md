# Phase 10 Scorekeeper (iOS)

A native SwiftUI iPhone app for tracking Phase 10 scores, phase progress, dealer rotation, and round-by-round history.

## Features

- **2–8 Players** with a color picker menu (setup and mid-game), drag-to-reorder seating, and automatic dealer rotation (tap the dealer pill to advance manually).
- **4 Game Modes**:
  - **Classic (1–10)** — official Phase 10 sequence
  - **Choice Mode** — complete all 10 phases in any order
  - **Quick — Odd Phases** (1, 3, 5, 7, 9)
  - **Quick — Even Phases** (2, 4, 6, 8, 10)
- **Thumb-Friendly Card Counter & Direct Points Entry** with haptic feedback:
  - Tap remaining hand cards (`1–9 = 5`, `10–12 = 10`, `Skip = 15`, `Wild = 25`) to tally points automatically, or switch to Direct Points mode.
  - One-tap **Went Out (0)** sets points to `0`, clears cards, and marks the player's phase complete.
  - **Score Entry Barrier** ensures a score is entered for every player before a round can be saved.
- **Full Round-by-Round Score Sheet** — tap any round row to edit scores/phases or undo the last round; all totals and phase progress recompute automatically.
- **Official Win & Tie-Breaker Rules** — resolves same-round Phase 10 finishes by lowest score and supports sudden-death tie-breaker rounds.
- **Phase Reference Sheet**, **Past Games History with One-Tap Rematch**, **Light & Dark Mode**, and 100% offline local persistence.

## Install onto Your iPhone

1. Copy `Config/Local.xcconfig.template` to `Config/Local.xcconfig` (gitignored) and set your own Apple Team ID and bundle identifier:
   ```bash
   cp Config/Local.xcconfig.template Config/Local.xcconfig
   ```
   *(Or select your Apple ID directly under **Signing & Capabilities → Team** in Xcode.)*
2. Open `Phase10Scorer.xcodeproj` in **Xcode**.
3. Connect your iPhone, select it as the run destination, and press **⌘R** (Run).
4. On first install with a free Apple ID, trust your developer profile under **Settings → General → VPN & Device Management** on your iPhone.
