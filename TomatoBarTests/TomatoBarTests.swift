import AppKit
@testable import TomatoBar
import Testing
import Foundation
import SwiftData

// MARK: - TBScheduleRule Tests

struct ScheduleRuleTests {
    /// Fixed calendar (Monday = day 2) for deterministic tests.
    private static func calendar() -> Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }

    /// Builds a Date at the given hour:minute on a specific weekday.
    /// weekday: 1=Sun, 2=Mon, …, 7=Sat (Calendar convention).
    private static func date(weekday: Int, hour: Int, minute: Int) -> Date {
        let cal = calendar()
        // 2026-04-13 is a Monday (weekday 2). Offset to desired weekday.
        var comps = DateComponents()
        comps.year = 2026
        comps.month = 4
        comps.day = 13 + (weekday - 2) // Mon=13, Tue=14, ..., Sun=12
        comps.hour = hour
        comps.minute = minute
        comps.timeZone = TimeZone(secondsFromGMT: 0)
        return cal.date(from: comps)!
    }

    // -- Enabled / disabled --

    /// Disabled rule never fires regardless of matching time and day.
    @Test func disabledRuleNeverFires() {
        let rule = TBScheduleRule(enabled: false, minutesSinceMidnight: 540, daysBitmask: 0b1111111)
        let now = Self.date(weekday: 2, hour: 9, minute: 0) // Mon 09:00
        #expect(!rule.shouldFire(now: now, calendar: Self.calendar()))
    }

    // -- Day matching --

    /// Fires on Monday when Monday bit is set.
    @Test func firesOnMatchingWeekday() {
        let mondayBit = 1 << 1 // bit 1 = Monday
        let rule = TBScheduleRule(enabled: true, minutesSinceMidnight: 540, daysBitmask: mondayBit)
        let now = Self.date(weekday: 2, hour: 9, minute: 0)
        #expect(rule.shouldFire(now: now, calendar: Self.calendar()))
    }

    /// Does not fire on Tuesday when only Monday bit is set.
    @Test func doesNotFireOnWrongWeekday() {
        let mondayBit = 1 << 1
        let rule = TBScheduleRule(enabled: true, minutesSinceMidnight: 540, daysBitmask: mondayBit)
        let now = Self.date(weekday: 3, hour: 9, minute: 0) // Tuesday
        #expect(!rule.shouldFire(now: now, calendar: Self.calendar()))
    }

    /// Fires on Sunday (bit 0) — edge of bitmask.
    @Test func firesOnSunday() {
        let sundayBit = 1 << 0
        let rule = TBScheduleRule(enabled: true, minutesSinceMidnight: 600, daysBitmask: sundayBit)
        let now = Self.date(weekday: 1, hour: 10, minute: 0)
        #expect(rule.shouldFire(now: now, calendar: Self.calendar()))
    }

    /// Fires on Saturday (bit 6) — other edge of bitmask.
    @Test func firesOnSaturday() {
        let saturdayBit = 1 << 6
        let rule = TBScheduleRule(enabled: true, minutesSinceMidnight: 600, daysBitmask: saturdayBit)
        let now = Self.date(weekday: 7, hour: 10, minute: 0)
        #expect(rule.shouldFire(now: now, calendar: Self.calendar()))
    }

    /// Empty bitmask (no days selected) never fires.
    @Test func emptyBitmaskNeverFires() {
        let rule = TBScheduleRule(enabled: true, minutesSinceMidnight: 540, daysBitmask: 0)
        let now = Self.date(weekday: 2, hour: 9, minute: 0)
        #expect(!rule.shouldFire(now: now, calendar: Self.calendar()))
    }

    /// All-days bitmask fires on every weekday.
    @Test func allDaysBitmaskFiresEveryDay() {
        let rule = TBScheduleRule(enabled: true, minutesSinceMidnight: 540, daysBitmask: 0b1111111)
        for weekday in 1...7 {
            let now = Self.date(weekday: weekday, hour: 9, minute: 0)
            #expect(rule.shouldFire(now: now, calendar: Self.calendar()),
                    "Should fire on weekday \(weekday)")
        }
    }

    /// Default Mon–Fri bitmask (0b0111110) fires weekdays, not weekends.
    @Test func monFriBitmask() {
        let rule = TBScheduleRule(enabled: true, minutesSinceMidnight: 540, daysBitmask: 0b0111110)
        // Mon(2)–Fri(6) should fire
        for weekday in 2...6 {
            let now = Self.date(weekday: weekday, hour: 9, minute: 0)
            #expect(rule.shouldFire(now: now, calendar: Self.calendar()),
                    "Should fire on weekday \(weekday)")
        }
        // Sun(1) and Sat(7) should not
        for weekday in [1, 7] {
            let now = Self.date(weekday: weekday, hour: 9, minute: 0)
            #expect(!rule.shouldFire(now: now, calendar: Self.calendar()),
                    "Should not fire on weekday \(weekday)")
        }
    }

    // -- Time matching --

    /// Fires when current time equals scheduled time exactly.
    @Test func firesAtExactTime() {
        let rule = TBScheduleRule(enabled: true, minutesSinceMidnight: 540, daysBitmask: 0b1111111)
        let now = Self.date(weekday: 2, hour: 9, minute: 0) // 540 min
        #expect(rule.shouldFire(now: now, calendar: Self.calendar()))
    }

    /// Fires when current time is after scheduled time (same day).
    @Test func firesAfterScheduledTime() {
        let rule = TBScheduleRule(enabled: true, minutesSinceMidnight: 540, daysBitmask: 0b1111111)
        let now = Self.date(weekday: 2, hour: 10, minute: 30) // 630 min
        #expect(rule.shouldFire(now: now, calendar: Self.calendar()))
    }

    /// Does not fire before scheduled time.
    @Test func doesNotFireBeforeScheduledTime() {
        let rule = TBScheduleRule(enabled: true, minutesSinceMidnight: 540, daysBitmask: 0b1111111)
        let now = Self.date(weekday: 2, hour: 8, minute: 59) // 539 min
        #expect(!rule.shouldFire(now: now, calendar: Self.calendar()))
    }

    /// Midnight schedule (0 minutes) fires at 00:00.
    @Test func midnightSchedule() {
        let rule = TBScheduleRule(enabled: true, minutesSinceMidnight: 0, daysBitmask: 0b1111111)
        let now = Self.date(weekday: 2, hour: 0, minute: 0)
        #expect(rule.shouldFire(now: now, calendar: Self.calendar()))
    }

    /// Late-night schedule (23:59 = 1439 minutes) fires at 23:59.
    @Test func lateNightSchedule() {
        let rule = TBScheduleRule(enabled: true, minutesSinceMidnight: 1439, daysBitmask: 0b1111111)
        let now = Self.date(weekday: 2, hour: 23, minute: 59)
        #expect(rule.shouldFire(now: now, calendar: Self.calendar()))
    }

    /// Late-night schedule does not fire one minute early.
    @Test func lateNightScheduleOneMinuteEarly() {
        let rule = TBScheduleRule(enabled: true, minutesSinceMidnight: 1439, daysBitmask: 0b1111111)
        let now = Self.date(weekday: 2, hour: 23, minute: 58)
        #expect(!rule.shouldFire(now: now, calendar: Self.calendar()))
    }
}

// MARK: - Working Days Migration Tests

struct WorkingDaysMigrationTests {
    /// When `workingDays` already has user content, the migration is a no-op.
    @Test func noMigrationWhenAlreadySet() {
        let result = TBTimer.migrateWorkingDaysIfNeeded(
            workingDays: 0b0000010,
            autoStartDays: 0b0111110,
            autoStopDays: 0b0111110
        )
        #expect(result == nil)
    }

    /// When both legacy bitmasks are empty too, the migration returns nil.
    @Test func noMigrationWhenEverythingZero() {
        let result = TBTimer.migrateWorkingDaysIfNeeded(
            workingDays: 0,
            autoStartDays: 0,
            autoStopDays: 0
        )
        #expect(result == nil)
    }

    /// Identical legacy bitmasks copy through unchanged.
    @Test func migrationCopiesIdenticalBitmasks() {
        let result = TBTimer.migrateWorkingDaysIfNeeded(
            workingDays: 0,
            autoStartDays: 0b0111110,
            autoStopDays: 0b0111110
        )
        #expect(result == 0b0111110)
    }

    /// Divergent legacy bitmasks OR-merge into one set.
    @Test func migrationMergesDivergentBitmasks() {
        let result = TBTimer.migrateWorkingDaysIfNeeded(
            workingDays: 0,
            autoStartDays: 0b0011110,
            autoStopDays: 0b1000000
        )
        #expect(result == 0b1011110)
    }

    /// Migration still seeds when only one legacy key has content.
    @Test func migrationFromOneSidedLegacy() {
        let result = TBTimer.migrateWorkingDaysIfNeeded(
            workingDays: 0,
            autoStartDays: 0b0000010,
            autoStopDays: 0
        )
        #expect(result == 0b0000010)
    }
}

// MARK: - Log Event Encoding Tests

struct LogEventEncodingTests {
    /// AppStart event encodes with correct type field.
    @Test func appStartEventType() throws {
        let event = TBLogEventAppStart()
        let data = try JSONEncoder().encode(event)
        let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        #expect(json["type"] as? String == "appstart")
        #expect(json["timestamp"] != nil)
    }

    /// AppStart event timestamp is close to now.
    @Test func appStartTimestamp() throws {
        let before = Date()
        let event = TBLogEventAppStart()
        let after = Date()
        #expect(event.timestamp >= before)
        #expect(event.timestamp <= after)
    }
}

// MARK: - Notification Enum Tests

struct NotificationEnumTests {
    /// Category raw values match what UNNotificationCategory expects.
    @Test func categoryRawValues() {
        #expect(TBNotification.Category.workStarted.rawValue == "workStarted")
        #expect(TBNotification.Category.restStarted.rawValue == "restStarted")
        #expect(TBNotification.Category.restFinished.rawValue == "restFinished")
    }

    /// Action raw value matches UNNotificationAction identifier.
    @Test func actionRawValue() {
        #expect(TBNotification.Action.skipRest.rawValue == "skipRest")
    }
}

// MARK: - Schedule CRUD Tests

/// Exercises the multi-schedule extension on `TBTimer` via an in-memory
/// SwiftData store. Each test installs a fresh `ModelContext` on the
/// shared `TBTimer` and resets its `@AppStorage` keys so order-independence
/// is preserved across the suite.
struct ScheduleCRUDTests {
    /// Builds an isolated `ModelContext` over an in-memory store, wires it
    /// into `TBTimer.shared`, seeds the three bundled presets, and clears
    /// the active/default name keys so a clean slate is guaranteed.
    private static func bootstrap() throws -> ModelContext {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: TBSchedule.self, configurations: config)
        let context = ModelContext(container)
        for spec in TBSchedule.bundledDefaults {
            context.insert(TBSchedule(lengths: spec))
        }
        try context.save()
        let timer = TBTimer.shared
        timer.modelContext = context
        timer.activeScheduleName = ""
        timer.defaultScheduleName = ""
        timer.refreshSchedules()
        timer.activeScheduleName = TBSchedule.startingDefaultName
        timer.defaultScheduleName = TBSchedule.startingDefaultName
        return context
    }

    /// `setDefaultByName` writes the chosen preset name to `@AppStorage`.
    @Test func setDefaultByNameRoundTrip() throws {
        _ = try Self.bootstrap()
        let timer = TBTimer.shared
        timer.setDefaultByName("Short 15/3/10")
        #expect(timer.defaultScheduleName == "Short 15/3/10")
        #expect(timer.defaultSchedule?.name == "Short 15/3/10")
    }

    /// `setDefaultByName` rejects unknown names (no-op, no mutation).
    @Test func setDefaultByNameRejectsUnknown() throws {
        _ = try Self.bootstrap()
        let timer = TBTimer.shared
        timer.setDefaultByName("Nonexistent")
        #expect(timer.defaultScheduleName == TBSchedule.startingDefaultName)
    }

    /// `addSchedule` returns `.invalid` for an empty name.
    @Test func addScheduleRejectsEmptyName() throws {
        _ = try Self.bootstrap()
        let outcome = TBTimer.shared.addSchedule(
            lengths: TBSchedule.Lengths(name: "", work: 25, shortRest: 5, longRest: 15)
        )
        if case .invalid = outcome {} else { Issue.record("Expected .invalid") }
    }

    /// `addSchedule` returns `.conflict(existing:)` when the name is taken.
    @Test func addScheduleReturnsConflict() throws {
        _ = try Self.bootstrap()
        let outcome = TBTimer.shared.addSchedule(
            lengths: TBSchedule.Lengths(name: "Classic 25/5/15", work: 50, shortRest: 10, longRest: 20)
        )
        if case .conflict(let existing) = outcome {
            #expect(existing.name == "Classic 25/5/15")
            #expect(existing.workIntervalLength == 25)
        } else {
            Issue.record("Expected .conflict")
        }
    }

    /// `addSchedule` happy path inserts the new row and the next refresh sees it.
    @Test func addScheduleInsertsNewPreset() throws {
        _ = try Self.bootstrap()
        let timer = TBTimer.shared
        let lengths = TBSchedule.Lengths(name: "Sprint", work: 12, shortRest: 3, longRest: 9, setsPerCycle: 5)
        let outcome = timer.addSchedule(lengths: lengths)
        if case .inserted(let new) = outcome {
            #expect(new.name == "Sprint")
            #expect(new.workIntervalsInSet == 5)
            #expect(timer.schedules.contains(where: { $0.name == "Sprint" }))
        } else {
            Issue.record("Expected .inserted")
        }
    }

    /// `renameActive` rewires `activeScheduleName` and `defaultScheduleName`
    /// when either pointed at the old name.
    @Test func renameActivePropagatesToAppStorage() throws {
        _ = try Self.bootstrap()
        let timer = TBTimer.shared
        timer.setActiveByName("Long 50/10/20")
        let outcome = timer.renameActive(to: "Marathon")
        if case .success = outcome {} else { Issue.record("Expected .success") }
        #expect(timer.activeScheduleName == "Marathon")
        #expect(timer.schedules.contains(where: { $0.name == "Marathon" }))
        #expect(!timer.schedules.contains(where: { $0.name == "Long 50/10/20" }))
    }

    /// `renameActive` returns `.conflict` when the target name is taken
    /// by another preset.
    @Test func renameActiveReturnsConflict() throws {
        _ = try Self.bootstrap()
        let timer = TBTimer.shared
        timer.setActiveByName("Short 15/3/10")
        let outcome = timer.renameActive(to: "Classic 25/5/15")
        if case .conflict(let existing) = outcome {
            #expect(existing.name == "Classic 25/5/15")
        } else {
            Issue.record("Expected .conflict")
        }
        #expect(timer.activeScheduleName == "Short 15/3/10")
    }

    /// `renameActiveOverwriting` deletes the conflicting row and rewires
    /// the default pointer if it was aimed at either side.
    @Test func renameActiveOverwritingRewiresDefault() throws {
        _ = try Self.bootstrap()
        let timer = TBTimer.shared
        timer.setActiveByName("Short 15/3/10")
        timer.setDefaultByName("Classic 25/5/15")
        guard let target = timer.schedules.first(where: { $0.name == "Classic 25/5/15" }) else {
            Issue.record("Missing target preset"); return
        }
        timer.renameActiveOverwriting(target, to: "Classic 25/5/15")
        #expect(timer.activeScheduleName == "Classic 25/5/15")
        #expect(timer.defaultScheduleName == "Classic 25/5/15")
        #expect(timer.schedules.filter { $0.name == "Classic 25/5/15" }.count == 1)
        #expect(timer.activeSchedule?.workIntervalLength == 15)
    }

    /// `overwriteSchedule` replaces lengths in place — `persistentModelID`
    /// is preserved so name-keyed references stay valid.
    @Test func overwriteScheduleMutatesInPlace() throws {
        _ = try Self.bootstrap()
        let timer = TBTimer.shared
        guard let target = timer.schedules.first(where: { $0.name == "Short 15/3/10" }) else {
            Issue.record("Missing target preset"); return
        }
        let original = target.persistentModelID
        timer.overwriteSchedule(target, with: TBSchedule.Lengths(
            name: "Short 15/3/10", work: 18, shortRest: 4, longRest: 12, setsPerCycle: 6
        ))
        #expect(target.persistentModelID == original)
        #expect(target.workIntervalLength == 18)
        #expect(target.workIntervalsInSet == 6)
    }

    /// `deleteActive` is a no-op while the active preset is the default.
    @Test func deleteActiveBlockedWhenDefault() throws {
        _ = try Self.bootstrap()
        let timer = TBTimer.shared
        let beforeCount = timer.schedules.count
        timer.deleteActive()
        #expect(timer.schedules.count == beforeCount)
        #expect(timer.activeSchedule?.name == TBSchedule.startingDefaultName)
    }

    /// `deleteActive` removes a non-default preset and re-activates the
    /// default. Active and default pointers both end up pointing at the
    /// surviving default name.
    @Test func deleteActiveRemovesAndFallsBackToDefault() throws {
        _ = try Self.bootstrap()
        let timer = TBTimer.shared
        timer.setActiveByName("Short 15/3/10")
        timer.deleteActive()
        #expect(timer.activeScheduleName == TBSchedule.startingDefaultName)
        #expect(!timer.schedules.contains(where: { $0.name == "Short 15/3/10" }))
    }

    /// `duplicateActive` produces a row with the cloned lengths but a new
    /// name and `persistentModelID`.
    @Test func duplicateActiveClonesLengths() throws {
        _ = try Self.bootstrap()
        let timer = TBTimer.shared
        timer.setActiveByName("Classic 25/5/15")
        let source = timer.activeSchedule!
        let sourceID = source.persistentModelID
        let copy = timer.duplicateActive()
        #expect(copy != nil)
        #expect(copy?.persistentModelID != sourceID)
        #expect(copy?.workIntervalLength == source.workIntervalLength)
        #expect(copy?.shortRestIntervalLength == source.shortRestIntervalLength)
        #expect(copy?.longRestIntervalLength == source.longRestIntervalLength)
        #expect(copy?.name.hasPrefix("Classic 25/5/15 Copy") == true)
        #expect(timer.activeScheduleName == copy?.name)
    }

    /// The interval-length proxies on `TBTimer` write through to the
    /// currently-active schedule, with `minimumLength` clamping non-positive
    /// values.
    @Test func intervalProxiesWriteThroughToActive() throws {
        _ = try Self.bootstrap()
        let timer = TBTimer.shared
        timer.setActiveByName("Classic 25/5/15")
        timer.workIntervalLength = 0
        #expect(timer.activeSchedule?.workIntervalLength == TBSchedule.minimumLength)
        timer.workIntervalLength = 40
        #expect(timer.activeSchedule?.workIntervalLength == 40)
        timer.workIntervalsInSet = -3
        #expect(timer.activeSchedule?.workIntervalsInSet == 1)
    }
}

// MARK: - System Sound Names Tests

struct SystemSoundTests {
    /// All declared system sounds exist at the expected path.
    @Test func allSystemSoundsExist() {
        for name in systemSoundNames {
            let path = "/System/Library/Sounds/\(name).aiff"
            #expect(FileManager.default.fileExists(atPath: path),
                    "Missing system sound: \(name)")
        }
    }

    /// All declared system sounds load as NSSound instances.
    @Test func allSystemSoundsLoadAsNSSound() {
        for name in systemSoundNames {
            let url = URL(fileURLWithPath: "/System/Library/Sounds/\(name).aiff")
            let sound = NSSound(contentsOf: url, byReference: true)
            #expect(sound != nil, "Failed to load NSSound: \(name)")
        }
    }
}
