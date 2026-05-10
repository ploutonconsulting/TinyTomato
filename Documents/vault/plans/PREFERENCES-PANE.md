# Plan: Preferences window + slimmed popover

## Context

Currently clicking the menu-bar icon opens a transient popover that bundles **everything**: Start/Stop, three tabs of settings (Intervals, Settings, Sounds), and About/Quit buttons. This conflates "control the timer" with "configure the app", and the popover is crowded.

Move all configuration into a proper macOS **Preferences window** (SwiftUI `Settings` scene with a `TabView` for Intervals / Settings / Sounds). The popover keeps the Start/Stop button and shrinks to a short menu list: **Preferences…**, **About**, **Quit**. Preferences sits directly above About per the user's spec.

## Files to modify

| File | Change |
|------|--------|
| `TomatoBar/App.swift` (line 23) | Replace empty `Settings {}` scene with `Settings { TBPreferencesView() }` injecting `TBTimer` and `TBPlayer` env objects. Need access to the shared `TBTimer` instance — read it from `TBStatusItem` or hoist ownership to `TBApp` as an `@StateObject`. |
| `TomatoBar/Views/TBPopoverView.swift` | Remove segmented `Picker`, `GroupBox` with child views (lines 42–63), and the `activeChildView` `@State` (line 13). Keep Start/Stop button. Add a new **Preferences…** button styled identically to About/Quit, placed **above** About (around line 65). Remove `IntervalsView/SettingsView/SoundsView` instantiations and their `environmentObject` wiring. Popover height auto-shrinks via existing `intrinsicContentSize` logic. |
| `TomatoBar/Views/IntervalsView.swift` | Remove the now-unused `enum ChildView` (currently lives at top of this file per exploration). |
| `TomatoBar/Views/TBPreferencesView.swift` (**new**) | SwiftUI view: `TabView` with three tabs using `.tabItem { Label(..., systemImage: ...) }`. Each tab hosts the existing `IntervalsView()`, `SettingsView()`, `SoundsView()` unchanged. Set a fixed `.frame(width:height:)` per macOS Settings convention. Inject env objects per tab: `SoundsView` needs `timer.player`; others need `timer`. |
| `TomatoBar/en.lproj/Localizable.strings` | Add `TBPopoverView.preferences.label = "Preferences…";` plus new tab-title keys: `TBPreferencesView.intervals.tab`, `TBPreferencesView.settings.tab`, `TBPreferencesView.sounds.tab`. Remove orphaned `TBPopoverView.intervals.label / settings.label / sounds.label`. |
| `TomatoBar/ko.lproj/Localizable.strings` | Mirror new keys (e.g. `환경설정…`). |
| `TomatoBar/zh-Hans.lproj/Localizable.strings` | Mirror new keys (e.g. `偏好设置…`). |

## Implementation notes

### Opening the Preferences window from the popover

Deployment target: **macOS 13.5** (per `project.pbxproj`). `showSettingsWindow:` is macOS 14+; `showPreferencesWindow:` is macOS 13. Runtime branch:

```swift
NSApp.activate(ignoringOtherApps: true)
if #available(macOS 14, *) {
    NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
} else {
    NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil)
}
popover.performClose(nil)
```

Place inside the new Preferences button action in `TBPopoverView`. Closing the popover after triggering matches macOS norms (About currently leaves it open — recommend closing for consistency).

### Sharing TBTimer between popover and Settings scene

`TBTimer` must be the **same instance** in both surfaces, otherwise `@AppStorage` writes are fine but in-memory state diverges. Currently `TBPopoverView` owns/receives the timer; `Settings { ... }` is a separate scene constructed by SwiftUI.

Options (pick during implementation after re-reading `TBPopoverView` lines 1–20 and `App.swift` lines 14–25):

1. **Hoist to `TBApp` as `@StateObject`** — pass via env to both `TBStatusItem`'s hosting view and the `Settings` scene. Cleanest, idiomatic.
2. **`static let shared` on `TBTimer`** — pragmatic, matches the existing AppKit-singleton coupling already noted in `CLAUDE.md` Gotchas.

### Tab construction in `TBPreferencesView`

```swift
struct TBPreferencesView: View {
    @EnvironmentObject var timer: TBTimer
    var body: some View {
        TabView {
            IntervalsView()
                .environmentObject(timer)
                .tabItem { Label(NSLocalizedString("TBPreferencesView.intervals.tab", comment: ""), systemImage: "clock") }
            SettingsView()
                .environmentObject(timer)
                .tabItem { Label(NSLocalizedString("TBPreferencesView.settings.tab", comment: ""), systemImage: "gearshape") }
            SoundsView()
                .environmentObject(timer.player)
                .tabItem { Label(NSLocalizedString("TBPreferencesView.sounds.tab", comment: ""), systemImage: "speaker.wave.2") }
        }
        .frame(width: 380, height: 360)  // tune after first run
        .padding()
    }
}
```

### Popover layout after pruning

Order top-to-bottom:
1. Large Start/Stop button (unchanged, lines 18–40 of `TBPopoverView`)
2. `Divider()`
3. **Preferences…** button — `⌘ ,` shortcut
4. **About** button — `⌘ A` (existing)
5. **Quit** button — `⌘ Q` (existing)

Drop the segmented Picker, GroupBox, and child-view block entirely.

## Reused code

- `IntervalsView`, `SettingsView`, `SoundsView`, `DayPickerView` — unchanged, just relocated.
- About/Quit button styling pattern in `TBPopoverView.swift:65–87` — copy for the new Preferences button.
- `intrinsicContentSize`-based popover sizing in `App.swift:38–41` — auto-adapts to shorter content.

## Verification

1. **Build:** `/xcode-build-check` — no errors.
2. **Lint:** `swiftlint lint TomatoBar/` — clean.
3. **Localization sync:** `/localization-sync-check` — confirm new keys present in en/ko/zh-Hans, no orphans from removed `TBPopoverView.intervals/settings/sounds.label`.
4. **Manual smoke test:**
   - Click status icon → popover shows Start/Stop + Preferences/About/Quit only. No tabs.
   - Click Preferences → standard macOS Settings window opens with 3 toolbar tabs.
   - Edit work-interval length in Preferences → close window → start timer → confirm new value applied (proves `TBTimer` is shared).
   - `⌘,` system shortcut also opens Preferences.
   - About + Quit still work.
   - Start/Stop button still toggles timer and closes popover.
5. **Tests:** `xcodebuild test -scheme TomatoBar -only-testing TomatoBarTests` — existing tests pass; no new tests required (UI-only relocation, no logic changes).

---

## 2026-05-10 — Design C revision (Bespoke dashboard)

The original Design A "native System Settings" tab look has been superseded by **Design C** (`/Users/pierreo/Downloads/handoff-design-c.md`), a 760×600 sidebar dashboard with custom palette, two-thumb working-hours band, proportional cycle bar, and grouped sound rows. Plan file: `~/.claude/plans/eventual-tumbling-twilight.md`.

### Resolved decisions

1. **Scope:** ship full Design C in one PR (no phasing).
2. **Schedule model:** unify `autoStartDays` + `autoStopDays` → one `workingDays` bitmask. One-shot OR-merge migration runs in `TBTimer.init()` via `migrateWorkingDaysIfNeeded(...)`. Both `startRule` and `stopRule` now feed off `workingDays`.
3. **Window chrome:** keep standard `NSWindow` (titled, closable, resizable). Skipped the borderless/60-px-drag-header for App Store risk reasons; Design C header lives inside the content area.
4. **Theme:** new `@AppStorage("themeMode")` (`auto|light|dark`), independent of system appearance. Override picker sits in the Behavior section.

### New persistent state on `TBTimer`

- `workingDays` (Int bitmask, replaces user-facing per-rule day pickers)
- `tickDuringWork` (Bool — Sound tab metronome row)
- `themeModeRaw` (String, decoded via `TBTheme`)

### Reusable controls (inlined into `App.swift` to avoid pbxproj edits)

`TBTheme`, `TBPalette` (dark + light), `TBPaletteKey` env, `CToggle`, `CKnob`, `CKey`, `CSidebarItem`, sidebar `TBPrefSection` enum, `TBPreferencesView` sidebar layout, `MainHeader`, `PlaceholderPanel`, `TodaySidebarWidget`, `BrandChip`.

### Out-of-scope follow-ups

- Bundling Space Grotesk + JetBrains Mono `.ttf` files (requires pbxproj edit).
- Real History panel.
- Functional cycle-bar drag-to-resize (currently knobs only).
- Custom-chrome borderless window if App Store posture relaxes.
