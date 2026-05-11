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
    /// User-facing preset label (e.g. "Classic 25/5/15").
    var name: String

    /// Focus block length in minutes.
    var workIntervalLength: Int
    /// Short rest length in minutes — used between work blocks within a set.
    var shortRestIntervalLength: Int
    /// Long rest length in minutes — used after a completed set.
    var longRestIntervalLength: Int

    init(name: String,
         workIntervalLength: Int,
         shortRestIntervalLength: Int,
         longRestIntervalLength: Int) {
        self.name = name
        self.workIntervalLength = workIntervalLength
        self.shortRestIntervalLength = shortRestIntervalLength
        self.longRestIntervalLength = longRestIntervalLength
    }
}
