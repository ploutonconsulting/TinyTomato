<p align="center">
<img src="TomatoBar/Assets.xcassets/AppIcon.appiconset/icon_128x128%402x.png" width="128" height="128"/>
</p>

<h1 align="center">Tiny Tomato Bar</h1>

<p align="center">
A focused Pomodoro timer that lives in your macOS menu bar.
</p>

<p align="center">
<a href="https://apps.apple.com/app/id6762198642"><img src="https://developer.apple.com/assets/elements/badges/download-on-the-app-store.svg" height="40"/></a>
</p>

<img
  src="screenshot.png"
  alt="Screenshot of Tiny Tomato Bar"
  width="50%"
  align="right"
/>

## Overview

Tiny Tomato Bar is a lightweight, fully sandboxed Pomodoro timer for macOS. It stays out of your way in the menu bar, plays gentle sounds at interval transitions, and fires actionable system notifications — so you can stay in flow without switching apps.

## Features

- Configurable work, short rest, and long rest intervals
- Multiple named schedule presets — switch between work modes instantly
- Auto-start and auto-stop scheduling with per-day frequency limits
- Proportional cycle progress bar in the menu bar
- Custom timer sounds (ding, ticking, windup) plus all macOS system sounds
- Global keyboard shortcut to start/stop without leaving your current app
- Actionable notifications — start your next session directly from the notification
- Localized in English, Korean, and Simplified Chinese
- Launch at login
- Fully sandboxed — no entitlements beyond `com.apple.security.app-sandbox`

## Installation

### Mac App Store

The easiest way — updates automatically.

[**Download on the Mac App Store →**](https://apps.apple.com/app/id6762198642)

### Build from Source

Requirements: Xcode 15+, macOS 14+

```bash
git clone https://github.com/ploutonconsulting/tomato_bar.git
cd tomato_bar
xcodebuild build -scheme TomatoBar -configuration Debug -destination 'platform=macOS'
```

## Integration

### URL Scheme

Control the timer from scripts, shortcuts, or other apps via `veridian://` URLs:

```bash
open veridian://startStop
```

### Event Log

Tiny Tomato Bar writes state-transition events in newline-delimited JSON to:

```
~/Library/Containers/com.ploutonconsulting.veridian/Data/Library/Caches/TomatoBar.log
```

Each line is a JSON object with a `type` field (`workStart`, `workFinish`, `restStart`, `restFinish`, `idle`) and an ISO-8601 `timestamp`. Useful for time-tracking integrations.

## Development

```bash
# Build
xcodebuild build -scheme TomatoBar -configuration Debug -destination 'platform=macOS'

# Test
xcodebuild test -scheme TomatoBar -destination 'platform=macOS' -only-testing TomatoBarTests

# Lint (autofix)
swiftlint --fix TomatoBar/

# Lint (report only)
swiftlint lint TomatoBar/
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for the full contribution guide.

## Sound Credits

- **Ding** — "bell ding 2" by [5ro4](https://freesound.org/people/5ro4/sounds/611112/) — CC0
- **Ticking** — "Loopable Ticking Clock" by [Ashe Kirk / Owlish Media (OwlStorm)](https://freesound.org/people/OwlStorm/sounds/212181/) — CC0
- **Windup** — "wuc_key_and_windup" by [nemoDaedalus](https://freesound.org/people/nemoDaedalus/sounds/75324/) — [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)

## Acknowledgements

Tiny Tomato Bar grew out of [TomatoBar](https://github.com/ivoronin/TomatoBar) by Ilya Voronin. The original laid the foundation; this project has since taken a different direction with a redesigned UI, multi-schedule presets, SwiftData persistence, and deeper macOS integration.

## License

MIT License — see [LICENSE](LICENSE) for details.
