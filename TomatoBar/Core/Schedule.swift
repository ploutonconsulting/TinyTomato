//
//  Schedule.swift
//  TomatoBar
//
//  Created by Pierre Oosthuizen on 2026/05/10.
//

import Foundation
import SwiftData

/// Persisted Pomodoro cadence preset (work / short rest / long rest in minutes).
/// Stored via SwiftData so users can switch between named presets.
@Model
final class TBSchedule {
    /// Minimum allowed length in minutes for any interval.
    /// Guards downstream timer math from zero / negative durations.
    static let minimumLength = 1

    /// Name of the preset that should be active by default on a fresh install.
    /// Shared between `bootstrapSchedules()` and any reset path so the two
    /// agree on what "factory default" means.
    static let startingDefaultName = "Classic 25/5/15"

    /// User-facing preset label (e.g. "Classic 25/5/15").
    @Attribute(.unique)
    var name: String

    /// Focus block length in minutes.
    var workIntervalLength: Int
    /// Short rest length in minutes — used between work blocks within a set.
    var shortRestIntervalLength: Int
    /// Long rest length in minutes — used after a completed set.
    var longRestIntervalLength: Int
    /// Number of work blocks before a long rest replaces the short rest.
    var workIntervalsInSet: Int = 4
    /// Resume work automatically after a short rest finishes.
    var resumeAfterShortRest: Bool = true
    /// Resume work automatically after a long rest finishes.
    var resumeAfterLongRest: Bool = true

    /// Builds a preset. Non-positive lengths are clamped to `minimumLength`
    /// so downstream timer math never sees zero or negative durations.
    init(lengths: Lengths) {
        self.name = lengths.name
        self.workIntervalLength = max(Self.minimumLength, lengths.work)
        self.shortRestIntervalLength = max(Self.minimumLength, lengths.shortRest)
        self.longRestIntervalLength = max(Self.minimumLength, lengths.longRest)
        self.workIntervalsInSet = max(1, lengths.setsPerCycle)
        self.resumeAfterShortRest = lengths.resumeAfterShortRest
        self.resumeAfterLongRest = lengths.resumeAfterLongRest
    }
}

extension TBSchedule {
    /// Named DTO for constructing a `TBSchedule`. Replaces a positional
    /// init where `shortRest` / `longRest` Ints were swap-prone.
    struct Lengths: Identifiable {
        let name: String
        let work: Int
        let shortRest: Int
        let longRest: Int
        var setsPerCycle: Int = 4
        var resumeAfterShortRest: Bool = true
        var resumeAfterLongRest: Bool = true

        var id: String { name }
    }

    /// Bundled presets seeded on first launch.
    static var bundledDefaults: [Lengths] {
        [
            Lengths(name: "Classic 25/5/15", work: 25, shortRest: 5, longRest: 15),
            Lengths(name: "Short 15/3/10", work: 15, shortRest: 3, longRest: 10),
            Lengths(name: "Long 50/10/20", work: 50, shortRest: 10, longRest: 20)
        ]
    }

    /// Inserts bundled defaults if the store has no presets yet.
    /// Idempotent — safe to call on every launch.
    static func seedDefaultsIfNeeded(in context: ModelContext) throws {
        let descriptor = FetchDescriptor<TBSchedule>()
        let existing = try context.fetchCount(descriptor)
        guard existing == 0 else { return }
        for spec in bundledDefaults {
            context.insert(TBSchedule(lengths: spec))
        }
    }
}
