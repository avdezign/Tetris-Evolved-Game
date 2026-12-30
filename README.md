# Tetris Evolved

Two complete, independent, offline-ready editions built from a single shared game engine:

1. **Standalone HTML Edition** — [Tetris_Evolved.html](https://github.com/avdezign/Tetris-Evolved-Game/blob/main/Tetris_Evolved.html) ([Direct Download](https://raw.githubusercontent.com/avdezign/Tetris-Evolved-Game/main/Tetris_Evolved.html)) — one self-contained file, zero external dependencies
2. **Standalone Native macOS Application** — [Tetris Evolved.app](https://github.com/avdezign/Tetris-Evolved-Game/tree/main/Tetris%20Evolved.app) — Universal `arm64` + `x86_64` macOS app bundle with native menus, icon, full-screen, and `~/Library/Application Support` persistence

Both editions run the **exact same game engine** and provide identical modes, difficulty levels, special pieces, visual themes, procedural synth music and SFX, scoring rules, achievements, and progression.

---

## Quick Launch

### Version A — Standalone HTML (`Tetris_Evolved.html`)
- **macOS or Windows:** Double-click `Tetris_Evolved.html` to open it directly in any modern browser (Safari, Chrome, Edge, Firefox).
- No web server, installation, external assets, or internet connection required.
- High scores, achievements, statistics, and settings are saved locally in your browser storage, with built-in **Export / Import JSON** backup in **Settings**.

### Version B — Standalone macOS Application (`Tetris Evolved.app`)
- **macOS (Apple Silicon & Intel, macOS 12+):** Double-click `Tetris Evolved.app` in Finder (or drag it into `/Applications`).
- Launches as an independent native Macintosh application — no browser required, no admin privileges required, 100% offline.
- Persistent save data is stored cleanly outside browser caches at:
  `~/Library/Application Support/Tetris Evolved/save_data.json`
- Native macOS menu bar shortcuts include:
  - **Tetris Evolved**: About, Settings (`⌘,`), Hide (`⌘H`), Quit (`⌘Q`)
  - **Game**: New Game (`⌘N`), Pause / Resume (`⌘P`), Restart Match (`⌘R`), Main Menu (`⇧⌘M`), Toggle Sound (`⌥⌘M`), High Scores (`⌘1`), Achievements (`⌘2`), Statistics (`⌘3`), Save Screenshot… (`⇧⌘S`), Show Save Data in Finder…
  - **View**: Toggle Full Screen (`⌃⌘F`), Reset Window Size (`⌘0`), Visual Theme selector
  - **Window**: Minimize (`⌘M`), Zoom, Bring All to Front
  - **Help**: Special Pieces, Scoring & Controls (`⌘?`)

> **First-launch note on macOS Gatekeeper:** Because the bundle is ad-hoc signed for local distribution, if macOS displays an "unidentified developer" prompt after downloading or copying to another Mac, right-click `Tetris Evolved.app` → **Open** (once).

---

## Shared Features

- **6 Game Modes**: Evolved (Signature Endless with Special Pieces), Classic (Pure SRS), Sprint 40L (Time Attack), Ultra 2:00 (Score Blitz), Survival (Rising Garbage Attack), and Zen Endless.
- **4 Difficulty Levels**: Casual (`0.8×`), Standard (`1.0×`), Veteran (`1.35×`), and Master (`1.75×`).
- **5 Evolved Special Pieces**:
  - **Bomb Core (1×1):** Detonates a 3×3 crater on lock.
  - **Plasma Laser (I-Piece):** Vaporizes its entire row on lock.
  - **Prism Wildcard:** Seals hollow cavities up to 3 rows beneath it.
  - **Time Freeze:** Freezes gravity and Survival garbage timers for 8 seconds.
  - **Golden Multiplier:** Leaves golden blocks that double line-clear scores (`2×`).
- **Modern Guideline Mechanics**: Full SRS wall kicks (including 180° rotation), 7-bag randomizer, Lock Delay with move-reset cap, Ghost piece, Hold piece, 5-piece Next queue, T-Spin & Mini T-Spin detection, Back-to-Back streaks, Combos, Perfect Clears, and customizable DAS/ARR/SDF & key bindings.
- **5 Visual Themes**: Neon Cyber, Midnight Synth, Nordic Frost, Emerald Matrix, and Solar Paper (Light).
- **100% Procedural Web Audio**: 3 original synth soundtracks (*Korobeiniki Evolved*, *Cyber Pulse*, *Zen Drift*) plus synthesized SFX with independent Music/SFX volume and quick Mute (`M`).
- **Progression & 16 Achievements**: Player Level & Rank XP progression, live unlock toasts, per-mode Top 10 high scores, and lifetime statistics.

---

## Default Keyboard Controls

| Action | Key |
|---|---|
| Move Left / Right | `←` / `→` (or `A` / `D`) |
| Soft Drop | `↓` (or `S`) |
| Hard Drop | `Space` |
| Rotate Clockwise | `↑` or `X` |
| Rotate Counter-Clockwise | `Z` |
| Rotate 180° | `E` |
| Hold Piece | `C` or `Shift` |
| Pause / Resume | `P` or `Esc` |
| Quick Restart | `R` |
| Mute / Unmute | `M` |

All gameplay keys can be rebound inside **Settings**.

---

## Project Structure & Maintaining Both Versions Together

```text
Tetris-Evolved-Game/
├── Tetris_Evolved.html          # Deliverable A: Single-file standalone HTML game
├── Tetris Evolved.app/          # Deliverable B: Standalone Universal macOS app bundle
├── macos/                       # Native macOS application source & build tooling
│   ├── Sources/
│   │   ├── main.swift
│   │   ├── AppDelegate.swift
│   │   ├── MainWindowController.swift
│   │   └── StorageManager.swift
│   ├── Resources/
│   │   └── Info.plist
│   ├── generate_icon.swift      # CoreGraphics Retina iconset + .icns generator
│   ├── AppIcon_preview.png      # 512x512 icon preview
│   └── build_macos.sh           # One-command rebuild & packaging script
├── screenshots/                 # Verification screenshots of both versions
│   ├── html_menu.png
│   ├── html_gameplay.png
│   ├── macos_menu.png
│   └── macos_gameplay.png
└── README.md
```

### Rebuilding `Tetris Evolved.app`

Whenever you edit or fix a feature in `Tetris_Evolved.html`, rebuild the macOS app with one command so both editions stay 100% synchronized:

```bash
./macos/build_macos.sh
```

**Requirements to rebuild:** macOS with Xcode Command Line Tools (`swiftc`, `lipo`, `codesign`). The script automatically:
1. Generates all 10 Retina sizes of `AppIcon.icns`.
2. Copies the root `Tetris_Evolved.html` verbatim into `Tetris Evolved.app/Contents/Resources/Tetris_Evolved.html`.
3. Compiles a Universal Binary (`arm64` + `x86_64`) using Swift, Cocoa, and WebKit.
4. Ad-hoc code-signs and verifies `Tetris Evolved.app`.

---

## Screenshots

| Standalone HTML Edition | Native macOS Application |
|---|---|
| ![HTML Main Menu](screenshots/html_menu.png) | ![macOS Main Menu](screenshots/macos_menu.png) |
| ![HTML Active Gameplay](screenshots/html_gameplay.png) | ![macOS Active Gameplay](screenshots/macos_gameplay.png) |
