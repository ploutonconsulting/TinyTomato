# Plan: Multiple TBSchedule presets — Cadence CRUD, popover picker, default-for-auto-start

## Context

`TBSchedule` is now a `@Model` SwiftData entity (commit `4236dc7`) that holds work/short/long minute lengths plus a unique `name`. The Cadence tab in Preferences and the timer engine both read the **active** schedule, but there is currently no UI to manage more than one preset, no way to switch the active preset outside of code, and no concept of a "default" schedule for auto-start.

The user wants:
1. **Cadence view** — manage multiple `TBSchedule` presets (create, rename, duplicate, delete, edit lengths).
2. **Popover start button** — a dropdown attached to the Start/Stop button so the user can pick which schedule a session uses.
3. **Default schedule** — one schedule flagged as default; the auto-start scheduler in Behavior always launches sessions from this preset, regardless of which preset was last active in the popover.

End state: presets are first-class persisted data with both a *currently-active* selection (drives manual starts) and a *default* selection (drives auto-start), each with its own UI.

## Decisions

1. **No `isDefault` Bool on `TBSchedule`.** Default and active are stored as `@AppStorage` name keys on `TBTimer` — `defaultScheduleName` and `activeScheduleName`. `TBSchedule.name` already carries `@Attribute(.unique)`, so name-keyed references are stable and avoid cross-row invariant maintenance.
2. **Active resets to default on every app launch.** Popover picks are ephemeral — they persist for the rest of the running session but `bootstrapSchedules()` always forces `activeScheduleName = defaultScheduleName` at launch.
3. **Delete rules — default is undeletable; deleting a running schedule stops the run.** The default schedule's chip never shows a Delete action (with a tooltip "Set another preset as default first"). Deleting any other schedule succeeds even mid-session: if the deleted schedule is currently active and the timer is running, `deleteActive()` calls `startStop()` to cancel, then switches `activeScheduleName` to `defaultScheduleName`. The cycle-bar / cadence UI re-renders against the default's lengths.
4. **Inline editing only.** Tapping a chip activates that schedule; the existing `CKnob` row edits its lengths live (writes flow through the existing `workIntervalLengthBinding` etc.). The editor sheet only handles **name** capture for Create and Rename. No standalone full-form editor.
5. **`workIntervalsInSet` moves onto `TBSchedule`.** Each preset owns its own sets-per-cycle count. On first launch, the legacy global `@AppStorage("workIntervalsInSet")` value is read and stamped onto every seeded preset; the global key is then ignored. The Cadence "Sets" knob writes into the active schedule's `workIntervalsInSet`.
6. **CRUD lives inline in `IntervalsView.swift`** under the existing pbxproj-locked file. New helper structs (`SchedulePickerBar`, `ScheduleNameSheet`, `ScheduleChip`) inline into that file. No new Swift files.
7. **Popover dropdown is a split button.** Main Start/Stop button stays as today; a new chevron button to its right opens a SwiftUI `Menu` listing schedules (checkmark on active) + "Manage schedules…" footer that opens Preferences → Cadence.
8. **Auto-start switches to the default schedule before firing.** `TBTimer.checkSchedule()` resolves the default schedule from `defaultScheduleName`, calls `setActiveByName(_:)` on it, then `startStop()`. Manual popover starts respect whatever the user last picked from the dropdown within this run.
9. **Behavior tab gets a read-only caption** under the day-chip row: `Auto-starts with: <default schedule name>` with a "Change" link that switches the sidebar to the Cadence tab. No new picker on Behavior — single source of truth lives in Cadence.
10. **"Default for auto-start" toggle is one-way.** The CToggle below the knob row is **disabled** when `activeScheduleName == defaultScheduleName` (with hint "Already the default"). Switching it on for a non-default active preset promotes it to default; you change defaults by activating a different preset and toggling it on, never by toggling the current default off.
11. **New presets clone the current active's lengths.** "+" chip → name sheet only; on Save, `addSchedule(lengths:)` copies the active schedule's `work`/`shortRest`/`longRest`/`workIntervalsInSet` into the new row, then activates it so the knobs immediately edit the new preset.
12. **Name collisions trigger an Overwrite confirmation.** If the user types a name that already exists (in either Create or Rename flow), the Save button presents a confirm dialog: "A preset named '<name>' already exists. Overwrite it?" — Yes replaces the existing schedule's lengths with the in-sheet lengths and discards the prior row; No keeps the sheet open with the offending name highlighted for re-typing. Overwrite on Rename is allowed but treated as "delete-other + rename-current": the target row is removed, the current row's name updates, and (if either was the default / active) `defaultScheduleName` / `activeScheduleName` follow.

## Files to modify

| File | Change |
|---|---|
| `TomatoBar/Core/Timer.swift` | Replace stored `activeSchedule` with name-keyed lookup. Add `@AppStorage("activeScheduleName") var activeScheduleName: String` and `@AppStorage("defaultScheduleName") var defaultScheduleName: String`. Add an in-memory `private var runningScheduleName: String?` captured in `onWorkStart` / `onRestStart` and cleared in `onIdleStart` — see "Forward-compat: pause/resume". Computed `activeSchedule` / `defaultSchedule` / `runningSchedule` resolve by name from `schedules`, fall back to first. Add `refreshSchedules()`, `addSchedule(lengths:)`, `renameActive(to:)`, `duplicateActive()`, `deleteActive()`, `setActiveByName(_:)`, `setDefaultByName(_:)`. `deleteActive()` cancels the timer (`startStop()`) if `runningScheduleName == active.name`, then switches active to default. Timer-path reads (`onWorkStart`, `onRestStart`, `startTimer(seconds:)`) prefer `runningSchedule` over `activeSchedule` so popover schedule switches mid-session do not mutate the in-flight run. `checkSchedule()` selects default before auto-start. Remove the global `@AppStorage("workIntervalsInSet")` — surface a `workIntervalsInSet` proxy + `workIntervalsInSetBinding` that read/write the active schedule, mirroring the length proxies. Existing length proxies keep working through the new computed `activeSchedule`. |
| `TomatoBar/Core/Schedule.swift` | Add `var workIntervalsInSet: Int = 4` to `TBSchedule` (clamped to `>= 1` in init). Extend `TBSchedule.Lengths` with `setsPerCycle: Int = 4`. `bundledDefaults` keeps `setsPerCycle = 4`. Add `static var startingDefaultName: String { "Classic 25/5/15" }` so bootstrap and reset logic share one constant. |
| `TomatoBar/App.swift` | `bootstrapSchedules()` — after seeding, if `defaultScheduleName` is empty, set it to `TBSchedule.startingDefaultName` (or first schedule's name). **Always overwrite** `activeScheduleName` with `defaultScheduleName` at launch (decision #2). One-shot migration: if the legacy `@AppStorage("workIntervalsInSet")` UserDefaults key is non-zero and any seeded schedule still has the default 4, stamp the legacy value onto every schedule and clear the legacy key from `UserDefaults`. Re-fetch and assign `TBTimer.shared.schedules`. Wire a notification observer for `.tbPrefsJumpToCadence` inside `TBPreferencesView`. |
| `TomatoBar/Views/IntervalsView.swift` | Above the existing cycle bar, add a `SchedulePickerBar` — horizontal `ScrollView` of `ScheduleChip`s plus a trailing "+" chip. Tapping a chip activates that schedule (knobs immediately edit its lengths). Right-click / long-press opens a context menu (Rename / Duplicate / Delete / Set as default). The Delete item is **hidden** when the chip is the default schedule (decision #3). The "+" chip opens `ScheduleNameSheet` (name-only); the same sheet handles Rename. Add a `CToggle` row beneath the knob row labelled "Default for auto-start" bound to `Binding<Bool>` that calls `timer.setDefaultByName(timer.activeScheduleName)` on enable; toggle is disabled when `activeScheduleName == defaultScheduleName` (decision #10). The "Sets" knob in `knobRow` now binds to `timer.workIntervalsInSetBinding`. |
| `TomatoBar/Views/TBPopoverView.swift` | Wrap the Start/Stop button in an `HStack` with a trailing chevron `Menu` button. Menu lists `timer.schedules` (checkmark on `activeScheduleName`); selection calls `timer.setActiveByName(_:)`. Footer divider + "Manage schedules…" closes the popover and calls `TBStatusItem.shared.showPreferences()` (Cadence is the first sidebar tab). |
| `TomatoBar/Views/SettingsView.swift` (`BehaviorView`) | Inside `workingHoursCard`, under the chips row, add a one-line caption: `Auto-starts with: <defaultScheduleName>` plus a small "Change" link button that posts `Notification.Name.tbPrefsJumpToCadence`. |
| `TomatoBar/{en,ko,zh-Hans}.lproj/Localizable.strings` | Add keys: `Cadence.schedules.title`, `Cadence.schedule.new`, `Cadence.schedule.rename`, `Cadence.schedule.duplicate`, `Cadence.schedule.delete`, `Cadence.schedule.deleteConfirm.title`, `Cadence.schedule.deleteConfirm.body`, `Cadence.schedule.cannotDeleteLast`, `Cadence.schedule.defaultToggle`, `Cadence.schedule.defaultBadge`, `Cadence.schedule.namePlaceholder`, `TBPopoverView.schedule.menuTitle`, `TBPopoverView.schedule.manage`, `Behavior.defaultSchedule.caption`, `Behavior.defaultSchedule.change`. Keep all three locales in lockstep — run `/localization-sync-check`. |
| `TomatoBarTests/TomatoBarTests.swift` | Add tests: (a) `setDefaultByName` round-trips through `@AppStorage`; (b) deleting a non-default schedule falls back to `defaultSchedule`; (c) `addSchedule(lengths:)` returns `.invalid` for empty names and `.conflict(existing:)` for duplicate names without inserting; (d) `checkSchedule()` activates `defaultSchedule` before firing auto-start (inject wall-clock + non-default active schedule, assert active flips to default); (e) `renameActive(to:)` returns `.conflict(existing:)` when the target name is taken; (f) `renameActiveOverwriting(_:to:)` deletes the conflicting row and rewires `defaultScheduleName` / `activeScheduleName` if either pointed at it; (g) `overwriteSchedule(_:with:)` mutates in place — `persistentModelID` preserved, lengths replaced; (h) `deleteActive()` is a no-op when called on the default schedule; (i) deleting the running schedule cancels the timer and re-activates default; (j) bootstrap forces `activeScheduleName = defaultScheduleName` on launch; (k) `workIntervalsInSet` legacy-key migration stamps every seeded schedule once and clears the legacy `UserDefaults` key; (l) new-preset clone — `addSchedule(lengths:)` driven with the active schedule's lengths produces a row whose lengths match the active row but whose `name` and `persistentModelID` differ. |

## Implementation notes

### TBTimer schedule resolution

```swift
@AppStorage("activeScheduleName")  var activeScheduleName  = ""
@AppStorage("defaultScheduleName") var defaultScheduleName = ""

var activeSchedule: TBSchedule? {
    schedules.first { $0.name == activeScheduleName } ?? schedules.first
}
var defaultSchedule: TBSchedule? {
    schedules.first { $0.name == defaultScheduleName } ?? activeSchedule
}

func setActiveByName(_ name: String) {
    guard schedules.contains(where: { $0.name == name }) else { return }
    objectWillChange.send()
    activeScheduleName = name
}

func setDefaultByName(_ name: String) {
    guard schedules.contains(where: { $0.name == name }) else { return }
    objectWillChange.send()
    defaultScheduleName = name
}
```

The current stored `@Published var activeSchedule: TBSchedule?` is removed; all read sites already accept `Optional<TBSchedule>` with fallback defaults, so no further refactor is required.

### Auto-start swap

```swift
private func checkSchedule() {
    let now = Date()
    let calendar = Calendar.current
    if !isSameDayAsNow(lastAutoStartDate, calendar: calendar, now: now),
       stateMachine.state == .idle,
       startRule.shouldFire(now: now, calendar: calendar) {
        lastAutoStartDate = now
        if let defaultName = defaultSchedule?.name {
            setActiveByName(defaultName)   // ensures next onWorkStart reads default
        }
        startStop()
    }
    // stopRule unchanged
}
```

### CRUD helpers

```swift
enum AddOutcome { case inserted(TBSchedule), conflict(existing: TBSchedule), invalid }

func addSchedule(lengths: TBSchedule.Lengths) -> AddOutcome {
    guard let ctx = modelContext, !lengths.name.isEmpty else { return .invalid }
    if let existing = schedules.first(where: { $0.name == lengths.name }) {
        return .conflict(existing: existing)
    }
    let schedule = TBSchedule(lengths: lengths)
    ctx.insert(schedule)
    try? ctx.save()
    refreshSchedules()
    return .inserted(schedule)
}

/// Caller-side overwrite path used after the UI's "overwrite existing?" confirm.
/// Replaces the target row's lengths in-place — keeps `persistentModelID`, so
/// `activeScheduleName` / `defaultScheduleName` references stay valid.
func overwriteSchedule(_ target: TBSchedule, with lengths: TBSchedule.Lengths) {
    guard let ctx = modelContext else { return }
    target.workIntervalLength      = max(TBSchedule.minimumLength, lengths.work)
    target.shortRestIntervalLength = max(TBSchedule.minimumLength, lengths.shortRest)
    target.longRestIntervalLength  = max(TBSchedule.minimumLength, lengths.longRest)
    target.workIntervalsInSet      = max(1, lengths.setsPerCycle)
    try? ctx.save()
    refreshSchedules()
}

func deleteActive() {
    guard schedules.count > 1,
          let active = activeSchedule,
          let ctx = modelContext,
          active.name != defaultScheduleName        // default is undeletable
    else { return }
    if timer != nil { startStop() }                 // cancel run if active was running
    ctx.delete(active)
    try? ctx.save()
    refreshSchedules()
    activeScheduleName = defaultScheduleName        // always fall back to default
}

enum RenameOutcome { case ok, conflict(existing: TBSchedule), invalid }

func renameActive(to newName: String) -> RenameOutcome {
    guard !newName.isEmpty, let active = activeSchedule else { return .invalid }
    if let existing = schedules.first(where: {
        $0.name == newName && $0.persistentModelID != active.persistentModelID
    }) {
        return .conflict(existing: existing)
    }
    let oldName = active.name
    active.name = newName
    try? modelContext?.save()
    refreshSchedules()
    if activeScheduleName  == oldName { activeScheduleName  = newName }
    if defaultScheduleName == oldName { defaultScheduleName = newName }
    return .ok
}

/// Overwrite-on-rename: caller confirmed the destination should be replaced.
/// Deletes the conflicting row, renames the active row to its name, and patches
/// `activeScheduleName` / `defaultScheduleName` if either pointed at either row.
func renameActiveOverwriting(_ target: TBSchedule, to newName: String) {
    guard let active = activeSchedule, active.persistentModelID != target.persistentModelID,
          let ctx = modelContext else { return }
    let oldName = active.name
    if defaultScheduleName == target.name { defaultScheduleName = oldName }   // freed by deletion below
    ctx.delete(target)
    active.name = newName
    try? ctx.save()
    refreshSchedules()
    if activeScheduleName  == oldName { activeScheduleName  = newName }
    if defaultScheduleName == oldName { defaultScheduleName = newName }
}

private func refreshSchedules() {
    guard let ctx = modelContext else { return }
    let descriptor = FetchDescriptor<TBSchedule>(sortBy: [SortDescriptor(\.name)])
    schedules = (try? ctx.fetch(descriptor)) ?? []
}
```

`duplicateActive()` reuses `addSchedule(lengths:)` with `<name> Copy` (then `Copy 2`, `Copy 3`…) until a free name is found.

### SchedulePickerBar (Cadence)

```swift
private struct SchedulePickerBar: View {
    @EnvironmentObject var timer: TBTimer
    @Environment(\.tbPalette) private var palette
    @State private var editing: TBSchedule.Lengths? = nil      // sheet trigger
    @State private var pendingDelete: TBSchedule? = nil

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(timer.schedules, id: \.persistentModelID) { schedule in
                    ScheduleChip(schedule: schedule)
                }
                addChip
            }
        }
        .sheet(item: $editing) { lengths in ScheduleEditorSheet(initial: lengths) }
        .alert(item: $pendingDelete) { _ in /* confirm + call timer.deleteActive() */ }
    }
}
```

`ScheduleChip` shows the name, a monospace `25/5/15` badge, and a small star icon when the chip is the default. Selection highlight uses `palette.tomato`.

### Popover split button

```swift
HStack(spacing: 0) {
    Button {
        timer.startStop()
        TBStatusItem.shared.closePopover(nil)
    } label: { /* existing label */ }
        .keyboardShortcut(.defaultAction)
    Menu {
        ForEach(timer.schedules, id: \.persistentModelID) { schedule in
            Button {
                timer.setActiveByName(schedule.name)
            } label: {
                if schedule.name == timer.activeScheduleName {
                    Label(schedule.name, systemImage: "checkmark")
                } else {
                    Text(schedule.name)
                }
            }
        }
        Divider()
        Button(NSLocalizedString("TBPopoverView.schedule.manage", comment: "")) {
            TBStatusItem.shared.closePopover(nil)
            TBStatusItem.shared.showPreferences()
        }
    } label: {
        Image(systemName: "chevron.down").frame(width: 22, height: 28)
    }
    .menuStyle(.borderlessButton)
    .menuIndicator(.hidden)
    .fixedSize()
}
```

### Behavior caption

```swift
extension Notification.Name {
    static let tbPrefsJumpToCadence = Notification.Name("tbPrefsJumpToCadence")
}

HStack(spacing: 4) {
    Text(String.localizedStringWithFormat(
        NSLocalizedString("Behavior.defaultSchedule.caption", comment: ""),
        timer.defaultSchedule?.name ?? "—"
    ))
    .font(.system(size: 10))
    .foregroundColor(palette.dim)
    Button(NSLocalizedString("Behavior.defaultSchedule.change", comment: "")) {
        NotificationCenter.default.post(name: .tbPrefsJumpToCadence, object: nil)
    }
    .buttonStyle(.plain)
    .font(.system(size: 10, weight: .medium))
    .foregroundColor(palette.tomato)
}
```

`TBPreferencesView` observes `.tbPrefsJumpToCadence` and sets `selection = .cadence`.

## Reused code

- `TBSchedule.Lengths` DTO + `seedDefaultsIfNeeded(in:)` — already in `Schedule.swift`.
- `CToggle`, `CKnob`, `CKey` — Design C controls already in `App.swift`.
- `modelContext` + `bootstrapSchedules()` — already wired in `TBApp.init()`; only minor extensions for default-name seeding.
- `TBStatusItem.shared.showPreferences()` — reused by the popover "Manage schedules…" footer and Behavior's "Change" link.
- `TBSchedule.minimumLength` clamp — reused by the editor sheet's add/edit form.

## Verification

1. **Build:** `xcodebuild build -scheme TomatoBar -configuration Debug -destination 'platform=macOS'` — clean.
2. **Lint:** `swiftlint lint TomatoBar/` — clean (no new violations).
3. **Tests:** `xcodebuild test -scheme TomatoBar -destination 'platform=macOS' -only-testing TomatoBarTests` — including the five new schedule-CRUD + auto-start-uses-default tests.
4. **Localization sync:** `/localization-sync-check` — three locales in lockstep.
5. **Manual smoke (run app, click menu-bar icon):**
   - Popover Start button has a chevron next to it; opening it shows all seeded presets with a checkmark on the active one and a "Manage schedules…" footer.
   - Click chevron → pick "Short 15/3/10" → close popover → reopen → checkmark moved → starting a session uses 15 min work.
   - Click "Manage schedules…" → Preferences opens on Cadence.
   - In Cadence, a horizontal chip row shows three presets + a "+" chip. The active chip is highlighted; the default chip shows a star.
   - Tap a non-default chip — it becomes active; the existing `CKnob` row immediately edits its lengths (inline, no sheet).
   - Tap "+" → name sheet → enter name → Save → chip appears. New preset's lengths and sets count match the previously-active schedule (decision #11); knobs now edit the clone, not the source.
   - Tap "+" again with the same name as an existing preset → confirm dialog "Overwrite '<name>'?" appears. Cancel keeps the sheet open with the name field focused; Overwrite replaces the existing row's lengths in place (its `persistentModelID` is preserved, so any references survive).
   - Right-click → Rename → type an existing preset's name → same Overwrite confirm fires; accepting deletes the target row, the active row inherits the name, and the default-schedule pointer follows correctly when either was involved.
   - Right-click a chip → Rename / Duplicate / Delete / Set as default behave as expected. Right-click the default chip — Delete option is hidden.
   - Activate a non-default chip, start a session, then delete it from its context menu → timer stops, active switches back to default, cycle bar redraws against default's lengths.
   - "Default for auto-start" toggle is disabled when the active chip is already the default. Activate another chip → toggle becomes enabled → flipping it on moves the star.
   - In Behavior, the "Auto-starts with: <name>" caption matches the Cadence default; the "Change" link flips the sidebar to Cadence.
   - Set auto-start time to 1 minute in the future, manually activate a non-default schedule via the popover, wait for the auto-start fire — session starts using the *default* schedule, not the active one (and the active chip / popover check flips to default).
   - Quit and relaunch the app — active resets to the default; popover shows the checkmark on default again (per decision #2).
6. **App Store sanity:** sandbox still on (`.entitlements` untouched), no new entitlements, no new dylibs.

## Plan-mode note

Per the active plan-mode constraints I can only edit this plan file. The user requested the plan land under `Documents/`. After plan approval (ExitPlanMode), the **first execution step** will be to copy this plan to `Documents/vault/plans/SCHEDULES-MULTI.md` so it joins the existing `PREFERENCES-PANE.md` for review.

## Forward-compat: pause/resume

A pause/resume feature is queued and **this plan must not paint pause/resume into a corner**. Concrete guardrails baked into the current design:

1. **Decouple "active schedule" from "running schedule".** Add a private `runningScheduleName: String?` on `TBTimer` that is captured in `onWorkStart` (and the rest-start handlers) at the moment the timer is created, and cleared in `onIdleStart`. Every read inside the timer path (`startTimer(seconds:)`, `onWorkStart`, `onRestStart`) resolves lengths via `runningScheduleName` first, falling back to `activeSchedule`. The user-facing popover/Cadence picker continues to write `activeScheduleName`. Result: switching the active schedule mid-session (or while paused) never mutates the in-flight run.
2. **Auto-start swap uses the same channel.** `checkSchedule()` sets `activeScheduleName = defaultScheduleName` before `startStop()`, and `onWorkStart` captures the active value into `runningScheduleName` — so pause/resume on an auto-started session sticks to the default even if the user fiddles with the popover during the break.
3. **Delete rules extend cleanly to paused state.** `deleteActive()` already cancels `startStop()` when the row being deleted is currently driving the timer. Once pause/resume lands, the same check (`runningScheduleName == active.name`) covers paused runs: the deletion cancels the paused session, clears `runningScheduleName`, and re-points `activeScheduleName` at `defaultScheduleName`. No additional decisions needed at delete time.
4. **`workIntervalsInSet` per-schedule continues to work.** `consecutiveWorkIntervals` already lives on `TBTimer`, not on the schedule; pause/resume only freezes a `DispatchSourceTimer` deadline. Comparing `consecutiveWorkIntervals` against `runningSchedule?.workIntervalsInSet ?? activeSchedule?.workIntervalsInSet` keeps long-rest cadence stable across switches and pauses.
5. **Persistence boundary.** `runningScheduleName` is in-memory only — quitting the app while paused still loses the run (matches today's behaviour). When pause/resume formally ships, deciding whether to persist it across launches is a one-line addition (`@AppStorage("runningScheduleName")`) — until then the in-memory variant is the smaller, safer footprint.

These are design hooks, not implementation steps for this plan — but the proxy/reader changes in `TBTimer.swift` should land in the form described above so the pause/resume PR is purely additive.

## Out of scope (track separately)

- Sharing / exporting / importing presets across devices.
- iCloud sync of `TBSchedule` via CloudKit.
- Drag-to-reorder schedules in the picker bar.
- Per-schedule sound / theme overrides (Sound tab stays global).
- History tab (still placeholder from prior Design C plan).
