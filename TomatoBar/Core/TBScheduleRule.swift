//
//  TBScheduleRule.swift
//  TomatoBar
//
//  Created by Pierre Oosthuizen on 2026/05/10.
//

import Foundation

/// A pure value type that decides whether a scheduled action (auto-start or
/// auto-stop) should fire "now". Kept free of `TBTimer` state so the same
/// rule type can power both schedules and be reasoned about in isolation.
struct TBScheduleRule {
    let enabled: Bool
    /// Scheduled time-of-day expressed as minutes since midnight (0–1439).
    let minutesSinceMidnight: Int
    /// Bitmask of allowed weekdays. Bit 0 = Sunday … bit 6 = Saturday,
    /// matching `Calendar.weekday - 1`.
    let daysBitmask: Int

    /// Returns true when `now` falls on an allowed weekday and the
    /// scheduled time-of-day has been reached. The caller is responsible
    /// for once-per-day deduplication and for any state-based guards
    /// (e.g. "only start if the timer is idle").
    func shouldFire(now: Date, calendar: Calendar = .current) -> Bool {
        guard enabled else { return false }
        let weekday = calendar.component(.weekday, from: now)
        let dayBit = 1 << (weekday - 1)
        guard daysBitmask & dayBit != 0 else { return false }
        let currentMinutes = calendar.component(.hour, from: now) * 60
            + calendar.component(.minute, from: now)
        return currentMinutes >= minutesSinceMidnight
    }
}
