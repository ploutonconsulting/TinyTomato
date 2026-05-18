import KeyboardShortcuts
import SwiftData
import SwiftState
import SwiftUI

/// App-wide Pomodoro timer. Owns the state machine, the per-second tick
/// loop, every user preference (`@AppStorage`), the auto-start/stop
/// scheduler, and the schedule-preset CRUD surface (in an extension).
/// Single source of truth for SwiftUI views.
///
/// Threading: must be created and mutated on the main thread. The
/// internal `DispatchSourceTimer` runs on a private queue but always
/// hops back to main before publishing changes.
class TBTimer: ObservableObject {
    /// Singleton. Views and AppKit glue read state through this.
    static let shared = TBTimer()

    /// If `true`, transition to `.idle` after a rest instead of looping
    /// back to `.work`. Bound by the "Stop after break" toggle.
    @AppStorage("stopAfterBreak") var stopAfterBreak = false
    /// Show the remaining time next to the menu-bar icon while running.
    @AppStorage("showTimerInMenuBar") var showTimerInMenuBar = true

    /// Name of the preset the popover / Cadence picker treats as currently
    /// active. Defaults empty; `bootstrapSchedules()` forces it to
    /// `defaultScheduleName` on every launch so a previous session's pick
    /// doesn't survive a relaunch.
    @AppStorage("activeScheduleName") var activeScheduleName = ""

    /// Name of the preset that drives auto-start and that the popover falls
    /// back to when the active preset is deleted.
    @AppStorage("defaultScheduleName") var defaultScheduleName = ""

    /// Schedules currently loaded from SwiftData, sorted by name.
    @Published var schedules: [TBSchedule] = []
    /// SwiftData write context. Injected by `App.swift` after the model
    /// container boots; CRUD helpers no-op until it's wired.
    var modelContext: ModelContext?

    /// In-memory pointer to the preset that the in-flight timer was started
    /// against. Captured in `onWorkStart`/`onRestStart`, cleared in
    /// `onIdleStart`. Forward-compat for pause/resume — see plan doc. Lets
    /// the user switch the active preset mid-session via the popover without
    /// mutating the current run's lengths.
    private var runningScheduleName: String?

    /// The schedule the user has currently selected for manual starts.
    /// Computed from `activeScheduleName`; falls back to the first available
    /// preset so reads never crash when bootstrap is mid-flight.
    var activeSchedule: TBSchedule? {
        schedules.first { $0.name == activeScheduleName } ?? schedules.first
    }

    /// The schedule auto-start should fire with. Falls back to active when
    /// the persisted default name doesn't resolve.
    var defaultSchedule: TBSchedule? {
        schedules.first { $0.name == defaultScheduleName } ?? activeSchedule
    }

    /// The schedule the in-flight timer belongs to. Preferred over
    /// `activeSchedule` inside timer-path reads so popover schedule switches
    /// mid-session do not change the running cycle's lengths.
    var runningSchedule: TBSchedule? {
        guard let name = runningScheduleName else { return activeSchedule }
        return schedules.first { $0.name == name } ?? activeSchedule
    }

    /// Proxy to the active schedule's work interval length, with a sensible
    /// fallback when no schedule is loaded yet. Writes clamp and persist.
    var workIntervalLength: Int {
        get { activeSchedule?.workIntervalLength ?? 25 }
        set { writeIntField(\.workIntervalLength, value: newValue, min: TBSchedule.minimumLength) }
    }

    /// Proxy to the active schedule's short-rest length.
    var shortRestIntervalLength: Int {
        get { activeSchedule?.shortRestIntervalLength ?? 5 }
        set { writeIntField(\.shortRestIntervalLength, value: newValue, min: TBSchedule.minimumLength) }
    }

    /// Proxy to the active schedule's long-rest length.
    var longRestIntervalLength: Int {
        get { activeSchedule?.longRestIntervalLength ?? 30 }
        set { writeIntField(\.longRestIntervalLength, value: newValue, min: TBSchedule.minimumLength) }
    }

    /// Proxy to the active schedule's sets-per-cycle count. Replaces the
    /// legacy global `@AppStorage("workIntervalsInSet")` — bootstrap
    /// migrates the old value onto every seeded schedule.
    var workIntervalsInSet: Int {
        get { activeSchedule?.workIntervalsInSet ?? 4 }
        set { writeIntField(\.workIntervalsInSet, value: newValue, min: 1) }
    }

    /// Generic setter for `TBSchedule` Int fields. Clamps to `minimum`,
    /// triggers `objectWillChange` (SwiftData mutation alone won't), and
    /// persists. Silently no-ops when no schedule is active.
    private func writeIntField(_ keyPath: ReferenceWritableKeyPath<TBSchedule, Int>,
                               value: Int, min minimum: Int) {
        guard let schedule = activeSchedule else { return }
        objectWillChange.send()
        schedule[keyPath: keyPath] = max(minimum, value)
        try? modelContext?.save()
    }

    /// SwiftUI Binding<Int> facades for `CKnob` and any other control that
    /// needs a two-way binding to an active-schedule field.
    var workIntervalLengthBinding: Binding<Int> {
        Binding(get: { self.workIntervalLength }, set: { self.workIntervalLength = $0 })
    }
    var shortRestIntervalLengthBinding: Binding<Int> {
        Binding(get: { self.shortRestIntervalLength }, set: { self.shortRestIntervalLength = $0 })
    }
    var longRestIntervalLengthBinding: Binding<Int> {
        Binding(get: { self.longRestIntervalLength }, set: { self.longRestIntervalLength = $0 })
    }
    var workIntervalsInSetBinding: Binding<Int> {
        Binding(get: { self.workIntervalsInSet }, set: { self.workIntervalsInSet = $0 })
    }

    // This preference is "hidden"
    @AppStorage("overrunTimeLimit") var overrunTimeLimit = -90.0
    @AppStorage("autoStartEnabled") var autoStartEnabled = false
    // Minutes since midnight, default 540 = 9:00 AM
    @AppStorage("autoStartMinutesSinceMidnight") var autoStartMinutesSinceMidnight = 540
    // Bitmask: bit 0 = Sunday, bit 1 = Monday … bit 6 = Saturday
    // Default 0b0111110 (62) = Mon–Fri
    @AppStorage("autoStartDays") var autoStartDays = 0b0111110
    @AppStorage("autoStopEnabled") var autoStopEnabled = false
    // Minutes since midnight, default 1020 = 5:00 PM
    @AppStorage("autoStopMinutesSinceMidnight") var autoStopMinutesSinceMidnight = 1020
    // Same bitmask layout as autoStartDays. Default Mon–Fri.
    @AppStorage("autoStopDays") var autoStopDays = 0b0111110
    // Unified Design C "working hours" days bitmask. Replaces per-rule
    // `autoStartDays`/`autoStopDays` from the user's perspective; the older
    // keys are still read once at first launch as a migration source.
    @AppStorage("workingDays") var workingDays = 0
    // Optional metronome under each focus block.
    @AppStorage("tickDuringWork") var tickDuringWork = false
    // User-chosen Preferences theme: "auto" | "light" | "dark".
    @AppStorage("themeMode") var themeModeRaw = "auto"

    private var stateMachine = TBStateMachine(state: .idle)
    public let player = TBPlayer()
    private var consecutiveWorkIntervals: Int = 0
    @AppStorage("notificationsEnabled") var notificationsEnabled = true {
        didSet { notificationCenter.notificationsEnabled = notificationsEnabled }
    }
    private let notificationCenter = TBNotificationCenter()
    private var finishTime: Date!
    private var timerFormatter = DateComponentsFormatter()
    private lazy var autoScheduler = TBAutoScheduler(host: self)
    @Published var timeLeftString: String = ""
    @Published var timer: DispatchSourceTimer?

    /// Converts minutes-since-midnight to/from a Date for
    /// DatePicker binding in the settings UI.
    var autoStartTime: Date {
        get { Self.date(fromMinutes: autoStartMinutesSinceMidnight) }
        set { autoStartMinutesSinceMidnight = Self.minutes(from: newValue, defaultHour: 9) }
    }

    /// DatePicker binding for the auto-stop time-of-day.
    var autoStopTime: Date {
        get { Self.date(fromMinutes: autoStopMinutesSinceMidnight) }
        set { autoStopMinutesSinceMidnight = Self.minutes(from: newValue, defaultHour: 17) }
    }

    /// Lazy-built rule struct for "should auto-start now?". Reads the
    /// current settings each access — kept derived so toggling the
    /// enabled/time/day fields takes effect on the next 30s poll.
    var startRule: TBScheduleRule {
        TBScheduleRule(
            enabled: autoStartEnabled,
            minutesSinceMidnight: autoStartMinutesSinceMidnight,
            daysBitmask: workingDays
        )
    }

    /// Lazy-built rule struct for "should auto-stop now?". See `startRule`.
    var stopRule: TBScheduleRule {
        TBScheduleRule(
            enabled: autoStopEnabled,
            minutesSinceMidnight: autoStopMinutesSinceMidnight,
            daysBitmask: workingDays
        )
    }

    /// True when the wall-clock is on a `workingDays` weekday and the
    /// time-of-day falls within `[autoStartMinutesSinceMidnight,
    /// autoStopMinutesSinceMidnight]`. Used by the Behavior tab's
    /// "Active now" indicator.
    var isInWorkingHours: Bool {
        let calendar = Calendar.current
        let now = Date()
        let weekday = calendar.component(.weekday, from: now)
        let dayBit = 1 << (weekday - 1)
        guard workingDays & dayBit != 0 else { return false }
        let mins = calendar.component(.hour, from: now) * 60
            + calendar.component(.minute, from: now)
        return mins >= autoStartMinutesSinceMidnight
            && mins <= autoStopMinutesSinceMidnight
    }

    /// One-shot migration: if `workingDays` has not been written yet
    /// (still the default `0`) but either of the legacy per-rule day
    /// bitmasks has user content, seed `workingDays` with their union.
    /// Idempotent — once `workingDays != 0`, the migration is a no-op.
    static func migrateWorkingDaysIfNeeded(workingDays: Int,
                                           autoStartDays: Int,
                                           autoStopDays: Int) -> Int? {
        guard workingDays == 0 else { return nil }
        let merged = autoStartDays | autoStopDays
        return merged == 0 ? nil : merged
    }

    /// Shared conversion from minutes-since-midnight to a `Date` whose
    /// hour and minute match. Used by both `autoStartTime` and `autoStopTime`.
    private static func date(fromMinutes minutes: Int) -> Date {
        let hour = minutes / 60
        let minute = minutes % 60
        return Calendar.current.date(
            from: DateComponents(hour: hour, minute: minute)
        ) ?? Date()
    }

    /// Shared conversion from a `Date` to minutes-since-midnight,
    /// substituting `defaultHour` if the Date has no hour component.
    private static func minutes(from date: Date, defaultHour: Int) -> Int {
        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (components.hour ?? defaultHour) * 60 + (components.minute ?? 0)
    }

    /// Wires the singleton's collaborators on first access.
    ///
    /// Runs the `workingDays` migration (legacy per-rule day bitmasks →
    /// unified mask), builds the `TBStateMachine` transition table and
    /// per-state handlers, configures the menu-bar time formatter, binds
    /// the global startStop keyboard shortcut, installs the notification
    /// action handler, registers the `veridian://` URL scheme handler with
    /// NSAppleEventManager, and starts the 30s auto-start/stop scheduler.
    ///
    /// Side effects: writes to `@AppStorage("workingDays")` when the
    /// migration is required, mutates `NSAppleEventManager.shared`,
    /// registers a global keyboard hook, and schedules a repeating timer
    /// on the main run loop. Must run on the main thread.
    init() {
        // One-shot migration for users coming from the per-rule day
        // bitmask scheme; no-op once workingDays has user content.
        if let migrated = Self.migrateWorkingDaysIfNeeded(
            workingDays: workingDays,
            autoStartDays: autoStartDays,
            autoStopDays: autoStopDays
        ) {
            workingDays = migrated
        }

        configureStateMachine()
        configureFormatter()

        KeyboardShortcuts.onKeyUp(for: .startStopTimer, action: startStop)
        notificationCenter.setActionHandler(handler: onNotificationAction)

        let aem: NSAppleEventManager = NSAppleEventManager.shared()
        aem.setEventHandler(self,
                            andSelector: #selector(handleGetURLEvent(_:withReplyEvent:)),
                            forEventClass: AEEventClass(kInternetEventClass),
                            andEventID: AEEventID(kAEGetURL))

        autoScheduler.start()
    }

    /// `true` when the state machine is currently idle (no work or rest).
    /// Exposed so `TBAutoScheduler` can poll without holding a ref to
    /// `stateMachine`.
    var isIdle: Bool {
        stateMachine.state == .idle
    }

    /// Builds the `TBStateMachine` transition table and per-state handlers.
    private func configureStateMachine() {
        /*
         * State diagram
         *
         *                 start/stop
         *       +--------------+-------------+
         *       |              |             |
         *       |  start/stop  |  timerFired |
         *       V    |         |    |        |
         * +--------+ |  +--------+  | +--------+
         * | idle   |--->| work   |--->| rest   |
         * +--------+    +--------+    +--------+
         *   A                  A        |    |
         *   |                  |        |    |
         *   |                  +--------+    |
         *   |  timerFired (!stopAfterBreak)  |
         *   |             skipRest           |
         *   |                                |
         *   +--------------------------------+
         *      timerFired (stopAfterBreak)
         *
         */
        stateMachine.addRoutes(event: .startStop, transitions: [
            .idle => .work, .work => .idle, .rest => .idle,
        ])
        stateMachine.addRoutes(event: .timerFired, transitions: [.work => .rest])
        stateMachine.addRoutes(event: .timerFired, transitions: [.rest => .idle]) { _ in
            self.stopAfterBreak
        }
        stateMachine.addRoutes(event: .timerFired, transitions: [.rest => .work]) { _ in
            !self.stopAfterBreak
        }
        stateMachine.addRoutes(event: .skipRest, transitions: [.rest => .work])

        // "Finish" handlers fire when the interval ended naturally;
        // "End" handlers fire on natural end OR cancellation.
        stateMachine.addAnyHandler(.any => .work, handler: onWorkStart)
        stateMachine.addAnyHandler(.work => .rest, order: 0, handler: onWorkFinish)
        stateMachine.addAnyHandler(.any => .rest, handler: onRestStart)
        stateMachine.addAnyHandler(.rest => .work, handler: onRestFinish)
        stateMachine.addAnyHandler(.any => .idle, handler: onIdleStart)
        stateMachine.addAnyHandler(.any => .any, handler: { ctx in
            logger.append(event: TBLogEventTransition(fromContext: ctx))
        })

        stateMachine.addErrorHandler { ctx in fatalError("state machine context: <\(ctx)>") }
    }

    /// Configures the menu-bar time-left formatter (mm:ss, zero-padded).
    private func configureFormatter() {
        timerFormatter.unitsStyle = .positional
        timerFormatter.allowedUnits = [.minute, .second]
        timerFormatter.zeroFormattingBehavior = .pad
    }

    /// NSAppleEventManager callback for the `veridian://` URL scheme.
    /// Only `veridian://startstop` is recognised; other hosts log and
    /// drop. Parse failures go to stdout for inspection in Console.app.
    @objc func handleGetURLEvent(_ event: NSAppleEventDescriptor,
                                 withReplyEvent: NSAppleEventDescriptor) {
        guard let urlString = event.forKeyword(AEKeyword(keyDirectObject))?.stringValue else {
            print("url handling error: cannot get url")
            return
        }
        guard let url = URL(string: urlString),
              let scheme = url.scheme,
              let host = url.host else {
            print("url handling error: cannot parse url")
            return
        }
        guard scheme.caseInsensitiveCompare("veridian") == .orderedSame else {
            print("url handling error: unknown scheme \(scheme)")
            return
        }
        switch host.lowercased() {
        case "startstop":
            startStop()
        default:
            print("url handling error: unknown command \(host)")
            return
        }
    }

    /// Toggle work/idle. Idempotent: fires `.startStop` against the
    /// state machine; routing decides the actual transition.
    func startStop() {
        stateMachine <-! .startStop
    }

    /// Cuts a rest short and jumps straight to the next work interval.
    func skipRest() {
        stateMachine <-! .skipRest
    }

    /// Refreshes the "time left" string and the menu-bar title from
    /// `finishTime`. Called from the per-second tick and from the timer
    /// cancel handler so the title clears on stop.
    func updateTimeLeft() {
        timeLeftString = timerFormatter.string(from: Date(), to: finishTime)!
        if timer != nil, showTimerInMenuBar {
            TBStatusItem.shared.setTitle(title: timeLeftString)
        } else {
            TBStatusItem.shared.setTitle(title: nil)
        }
    }

    /// Starts a fresh `DispatchSourceTimer` that fires every second on
    /// its own queue. `seconds` is the total interval length; the
    /// `finishTime` field is consulted by the tick handler to know when
    /// to fire `.timerFired`.
    private func startTimer(seconds: Int) {
        finishTime = Date().addingTimeInterval(TimeInterval(seconds))

        let queue = DispatchQueue(label: "Timer")
        timer = DispatchSource.makeTimerSource(flags: .strict, queue: queue)
        timer!.schedule(deadline: .now(), repeating: .seconds(1), leeway: .never)
        timer!.setEventHandler(handler: onTimerTick)
        timer!.setCancelHandler(handler: onTimerCancel)
        timer!.resume()
    }

    /// Cancels the running `DispatchSourceTimer`. The cancel handler
    /// hops to main and re-renders the title via `updateTimeLeft`.
    private func stopTimer() {
        timer!.cancel()
        timer = nil
    }

    /// Per-second timer callback. Updates the title, plays a tick if
    /// configured, and either fires `.timerFired` when the interval ends
    /// or `.startStop` when the machine has been asleep past the overrun
    /// budget (sleep/wake can skip many ticks at once).
    private func onTimerTick() {
        /* Cannot publish updates from background thread */
        DispatchQueue.main.async { [self] in
            updateTimeLeft()
            if tickDuringWork, stateMachine.state == .work {
                player.playTick()
            }
            let timeLeft = finishTime.timeIntervalSince(Date())
            if timeLeft <= 0 {
                /*
                 Ticks can be missed during the machine sleep.
                 Stop the timer if it goes beyond an overrun time limit.
                 */
                if timeLeft < overrunTimeLimit {
                    stateMachine <-! .startStop
                } else {
                    stateMachine <-! .timerFired
                }
            }
        }
    }

    /// `DispatchSourceTimer` cancel callback. Posts back to main so the
    /// title update happens on the UI thread.
    private func onTimerCancel() {
        DispatchQueue.main.async { [self] in
            updateTimeLeft()
        }
    }

    /// Handles taps on the rich notification's "Skip rest" action.
    private func onNotificationAction(action: TBNotification.Action) {
        if action == .skipRest, stateMachine.state == .rest {
            skipRest()
        }
    }

    /// State-machine `any => .work` handler. Pins the running schedule,
    /// updates the menu-bar icon, plays the start chime, sends the
    /// "Work started" notification, and arms the per-second timer.
    private func onWorkStart(context _: TBStateMachine.Context) {
        captureRunningSchedule()
        TBStatusItem.shared.setIcon(name: .work)
        player.playStart()
        notificationCenter.send(
            title: NSLocalizedString("TBTimer.onWorkStart.title", comment: "Work started title"),
            body: NSLocalizedString("TBTimer.onWorkStart.body", comment: "Work started body"),
            category: .workStarted
        )
        startTimer(seconds: (runningSchedule?.workIntervalLength ?? 25) * 60)
    }

    /// State-machine `.work => .rest` finish handler. Tallies the work
    /// interval and plays the end chime before the rest handler fires.
    private func onWorkFinish(context _: TBStateMachine.Context) {
        consecutiveWorkIntervals += 1
        player.playEnd()
    }

    /// State-machine `any => .rest` handler. Chooses short vs long rest
    /// based on `consecutiveWorkIntervals` vs the running schedule's
    /// `workIntervalsInSet`, swaps the menu-bar icon, fires the
    /// notification, and starts the timer for the chosen length.
    private func onRestStart(context _: TBStateMachine.Context) {
        captureRunningSchedule()
        var body = NSLocalizedString("TBTimer.onRestStart.short.body", comment: "Short break body")
        var length = runningSchedule?.shortRestIntervalLength ?? 5
        var imgName = NSImage.Name.shortRest
        let setsTarget = runningSchedule?.workIntervalsInSet ?? 4
        if consecutiveWorkIntervals >= setsTarget {
            body = NSLocalizedString("TBTimer.onRestStart.long.body", comment: "Long break body")
            length = runningSchedule?.longRestIntervalLength ?? 30
            imgName = .longRest
            consecutiveWorkIntervals = 0
        }
        notificationCenter.send(
            title: NSLocalizedString("TBTimer.onRestStart.title", comment: "Time's up title"),
            body: body,
            category: .restStarted
        )
        TBStatusItem.shared.setIcon(name: imgName)
        startTimer(seconds: (length) * 60)
    }

    /// Pins the in-flight cycle to whichever schedule was active at start
    /// time so popover switches mid-session don't change running lengths.
    private func captureRunningSchedule() {
        if runningScheduleName == nil {
            runningScheduleName = activeScheduleName
        }
    }

    /// State-machine `.rest => .work` finish handler. Suppresses the
    /// "break is over" notification when the user explicitly skipped.
    private func onRestFinish(context ctx: TBStateMachine.Context) {
        if ctx.event == .skipRest {
            return
        }
        notificationCenter.send(
            title: NSLocalizedString("TBTimer.onRestFinish.title", comment: "Break is over title"),
            body: NSLocalizedString("TBTimer.onRestFinish.body", comment: "Break is over body"),
            category: .restFinished
        )
    }

    /// State-machine `any => .idle` handler. Cancels the running timer,
    /// resets the cycle counter, and clears `runningScheduleName` so the
    /// next manual start picks up the current `activeScheduleName`.
    private func onIdleStart(context _: TBStateMachine.Context) {
        stopTimer()
        TBStatusItem.shared.setIcon(name: .idle)
        consecutiveWorkIntervals = 0
        runningScheduleName = nil
    }

}

// MARK: - AutoSchedulerHost conformance

extension TBTimer: AutoSchedulerHost {
    /// Resolves the preferred auto-start preset name, falling back to
    /// active when the stored default no longer exists.
    var autoStartPreferredScheduleName: String {
        defaultSchedule?.name ?? ""
    }
}

// MARK: - Schedule CRUD

extension TBTimer {
    /// Result of an attempted insert. `.conflict(existing:)` lets the UI
    /// prompt the user to overwrite the matching row instead of just
    /// failing silently.
    enum AddOutcome { case inserted(TBSchedule), conflict(existing: TBSchedule), invalid }

    /// Result of an attempted rename of the currently-active schedule.
    enum RenameOutcome { case success, conflict(existing: TBSchedule), invalid }

    /// Switches the popover / Cadence picker selection to `name` if it
    /// resolves to a real preset. No-op otherwise so callers can pipe
    /// possibly-stale strings without an extra guard.
    func setActiveByName(_ name: String) {
        guard schedules.contains(where: { $0.name == name }) else { return }
        objectWillChange.send()
        activeScheduleName = name
    }

    /// Sets the auto-start default. Guarded by membership check so a stale
    /// name from a deleted preset cannot become the new default.
    func setDefaultByName(_ name: String) {
        guard schedules.contains(where: { $0.name == name }) else { return }
        objectWillChange.send()
        defaultScheduleName = name
    }

    /// Inserts a new preset. Returns `.conflict(existing:)` so the UI can
    /// offer an overwrite confirmation instead of silently failing.
    @discardableResult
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

    /// Replaces `target`'s lengths in-place. Preserves `persistentModelID`
    /// so `activeScheduleName` / `defaultScheduleName` pointers stay valid
    /// across an overwrite.
    func overwriteSchedule(_ target: TBSchedule, with lengths: TBSchedule.Lengths) {
        guard let ctx = modelContext else { return }
        objectWillChange.send()
        target.workIntervalLength = max(TBSchedule.minimumLength, lengths.work)
        target.shortRestIntervalLength = max(TBSchedule.minimumLength, lengths.shortRest)
        target.longRestIntervalLength = max(TBSchedule.minimumLength, lengths.longRest)
        target.workIntervalsInSet = max(1, lengths.setsPerCycle)
        try? ctx.save()
        refreshSchedules()
    }

    /// Renames the active schedule. Returns `.conflict(existing:)` so the
    /// UI can offer the same overwrite flow as `addSchedule`.
    @discardableResult
    func renameActive(to newName: String) -> RenameOutcome {
        guard !newName.isEmpty, let active = activeSchedule else { return .invalid }
        if let existing = schedules.first(where: {
            $0.name == newName && $0.persistentModelID != active.persistentModelID
        }) {
            return .conflict(existing: existing)
        }
        let oldName = active.name
        objectWillChange.send()
        active.name = newName
        try? modelContext?.save()
        refreshSchedules()
        if activeScheduleName == oldName { activeScheduleName = newName }
        if defaultScheduleName == oldName { defaultScheduleName = newName }
        return .success
    }

    /// Overwrite-on-rename. Deletes the conflicting row, renames the active
    /// row to its name, and rewires the active / default pointers.
    func renameActiveOverwriting(_ target: TBSchedule, to newName: String) {
        guard let active = activeSchedule,
              active.persistentModelID != target.persistentModelID,
              let ctx = modelContext else { return }
        let oldName = active.name
        if defaultScheduleName == target.name { defaultScheduleName = oldName }
        ctx.delete(target)
        objectWillChange.send()
        active.name = newName
        try? ctx.save()
        refreshSchedules()
        if activeScheduleName == oldName { activeScheduleName = newName }
        if defaultScheduleName == oldName { defaultScheduleName = newName }
    }

    /// Inserts a copy of the current active schedule under a free name.
    /// Cycles through "<name> Copy", "Copy 2", … until an unused suffix is
    /// found, then activates the new preset so the knobs edit it.
    @discardableResult
    func duplicateActive() -> TBSchedule? {
        guard let active = activeSchedule else { return nil }
        let base = "\(active.name) Copy"
        var candidate = base
        var counter = 2
        while schedules.contains(where: { $0.name == candidate }) {
            candidate = "\(base) \(counter)"
            counter += 1
        }
        let lengths = TBSchedule.Lengths(
            name: candidate,
            work: active.workIntervalLength,
            shortRest: active.shortRestIntervalLength,
            longRest: active.longRestIntervalLength,
            setsPerCycle: active.workIntervalsInSet
        )
        guard case let .inserted(new) = addSchedule(lengths: lengths) else { return nil }
        setActiveByName(new.name)
        return new
    }

    /// Removes the active schedule. No-op when it's the default, when it's
    /// the only remaining preset, or when no context is wired. Cancels the
    /// timer if the row being deleted is currently running.
    func deleteActive() {
        guard schedules.count > 1,
              let active = activeSchedule,
              let ctx = modelContext,
              active.name != defaultScheduleName else { return }
        if runningScheduleName == active.name {
            startStop()
        }
        ctx.delete(active)
        try? ctx.save()
        refreshSchedules()
        activeScheduleName = defaultScheduleName
    }

    /// Re-fetches the schedule list from SwiftData. Called after every CRUD
    /// mutation so the `@Published` array signals SwiftUI consumers.
    func refreshSchedules() {
        guard let ctx = modelContext else { return }
        let descriptor = FetchDescriptor<TBSchedule>(
            sortBy: [SortDescriptor(\.name)]
        )
        schedules = (try? ctx.fetch(descriptor)) ?? []
    }
}

// MARK: - Auto-scheduler

/// Surface that `TBAutoScheduler` consults each poll. Lets the scheduler
/// stay decoupled from `TBTimer`'s storage and state machine — required
/// for testing without spinning up AppKit singletons.
protocol AutoSchedulerHost: AnyObject {
    /// `true` when the state machine is idle (no work or rest running).
    var isIdle: Bool { get }
    /// Rule that decides "should auto-start now?".
    var startRule: TBScheduleRule { get }
    /// Rule that decides "should auto-stop now?".
    var stopRule: TBScheduleRule { get }
    /// Preferred preset name to switch to before auto-starting. Empty
    /// means "leave the current selection alone".
    var autoStartPreferredScheduleName: String { get }
    /// Switches the active preset if the name resolves.
    func setActiveByName(_ name: String)
    /// Toggles idle ↔ work/rest. Same routing the menu-bar button uses.
    func startStop()
}

/// Polls every `pollInterval` seconds and fires the auto-start /
/// auto-stop transitions at most once per calendar day.
final class TBAutoScheduler {
    private weak var host: AutoSchedulerHost?
    private var pollTimer: Timer?
    private var lastAutoStartDate: Date?
    private var lastAutoStopDate: Date?
    private let pollInterval: TimeInterval
    private let calendar: Calendar

    init(host: AutoSchedulerHost,
         pollInterval: TimeInterval = 30,
         calendar: Calendar = .current) {
        self.host = host
        self.pollInterval = pollInterval
        self.calendar = calendar
    }

    /// Arms the repeating timer. Idempotent: a second call replaces the
    /// previous timer so the poll cadence can be re-configured at runtime.
    func start() {
        stop()
        pollTimer = Timer.scheduledTimer(withTimeInterval: pollInterval,
                                         repeats: true) { [weak self] _ in
            self?.check()
        }
    }

    /// Cancels the repeating timer. Safe to call when not started.
    func stop() {
        pollTimer?.invalidate()
        pollTimer = nil
    }

    /// Single poll. Exposed (internal) so tests can drive without
    /// waiting on `Timer.scheduledTimer`.
    func check(now: Date = Date()) {
        guard let host else { return }

        // Auto-start: once per day, only while idle.
        if !isSameDayAsNow(lastAutoStartDate, now: now),
           host.isIdle,
           host.startRule.shouldFire(now: now, calendar: calendar) {
            lastAutoStartDate = now
            let preferred = host.autoStartPreferredScheduleName
            if !preferred.isEmpty {
                host.setActiveByName(preferred)
            }
            host.startStop()
        }

        // Auto-stop: once per day. Record the "fired today" flag as soon
        // as the scheduled moment passes, even if nothing was running, so
        // a later manual start isn't stopped again later the same day.
        if !isSameDayAsNow(lastAutoStopDate, now: now),
           host.stopRule.shouldFire(now: now, calendar: calendar) {
            lastAutoStopDate = now
            if !host.isIdle {
                host.startStop()
            }
        }
    }

    private func isSameDayAsNow(_ date: Date?, now: Date) -> Bool {
        guard let date else { return false }
        return calendar.isDate(date, inSameDayAs: now)
    }
}
