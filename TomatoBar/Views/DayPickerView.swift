//
//  DayPickerView.swift
//  TomatoBar
//
//  Created by Pierre Oosthuizen on 2026/04/24.
//

import SwiftUI

/// Design C "weekly chips" — 7 capsule pills (M T W T F S S in the locale's
/// preferred weekday order) bound to a day-of-week bitmask.
///
/// Bit 0 (Sunday) through bit 6 (Saturday) represent selected days, matching
/// `Calendar.weekday - 1`. Active chips render with the tomato accent and a
/// subtle glow; inactive chips fall back to the dim panel surface.
struct WeekChipRow: View {
    @Binding var selection: Int
    private let calendar: Calendar
    private let symbols: [String]

    init(selection: Binding<Int>, calendar: Calendar = .current) {
        self._selection = selection
        self.calendar = calendar
        self.symbols = calendar.veryShortWeekdaySymbols
    }

    private var orderedWeekdays: [Int] {
        let first = calendar.firstWeekday
        return (0 ..< 7).map { (first - 1 + $0) % 7 + 1 }
    }

    var body: some View {
        HStack(spacing: 6) {
            ForEach(orderedWeekdays, id: \.self) { weekday in
                let bit = 1 << (weekday - 1)
                let isOn = selection & bit != 0
                Button {
                    selection ^= bit
                } label: {
                    Text(symbols[weekday - 1])
                        .font(.system(size: 11, weight: .semibold))
                        .frame(width: 24, height: 24)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(isOn ? Color.tbTomato : Color.tbTomato.opacity(0.08))
                        )
                        .foregroundColor(isOn ? .white : .tbLabelSub)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// Backwards-compat shim. Older `SettingsView` callers pass a `days`
/// binding; this re-routes to the Design C `WeekChipRow`. Will be removed
/// once `BehaviorView` replaces `SettingsView`.
struct DayPickerView: View {
    @Binding var days: Int
    var body: some View { WeekChipRow(selection: $days) }
}
