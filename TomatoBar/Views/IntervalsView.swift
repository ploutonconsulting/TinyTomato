import KeyboardShortcuts
import SwiftUI

extension KeyboardShortcuts.Name {
    static let startStopTimer = Self("startStopTimer")
}

/// Design C "Cadence" panel — proportional cycle bar over a row of four
/// knob cards, plus a footer hint card. Reads/writes the existing
/// `TBTimer` interval AppStorage values so the cycle bar and knobs stay
/// in lock-step.
struct CadenceView: View {
    @EnvironmentObject var timer: TBTimer
    @Environment(\.tbPalette) private var palette

    private var totalMinutes: Int {
        // Two work + two short + one work + one long ≈ the spec mock.
        timer.workIntervalLength * 3
            + timer.shortRestIntervalLength * 2
            + timer.longRestIntervalLength
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            cycleBar
            knobRow
            footerCard
        }
    }

    // MARK: Cycle bar

    private var cycleBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(String.localizedStringWithFormat(
                    NSLocalizedString("CadenceView.cycleCaption",
                                      comment: "One full set summary"),
                    totalMinutes
                ))
                .font(.system(size: 11))
                .foregroundColor(palette.dim)
                Spacer()
                legend
            }
            HStack(spacing: 2) {
                block(minutes: timer.workIntervalLength, color: palette.tomato)
                block(minutes: timer.shortRestIntervalLength, color: palette.cycleShortFill)
                block(minutes: timer.workIntervalLength, color: palette.tomato)
                block(minutes: timer.shortRestIntervalLength, color: palette.cycleShortFill)
                block(minutes: timer.workIntervalLength, color: palette.tomato)
                block(minutes: timer.longRestIntervalLength, color: palette.green)
            }
            .frame(height: 56)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            HStack {
                Text("00:00").font(.system(size: 9, design: .monospaced))
                    .foregroundColor(palette.dim2)
                Spacer()
                Text(timeString(totalMinutes / 2))
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundColor(palette.dim2)
                Spacer()
                Text(timeString(totalMinutes))
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundColor(palette.dim2)
            }
        }
    }

    private var legend: some View {
        HStack(spacing: 10) {
            legendSwatch(color: palette.tomato, key: "Cadence.legend.work")
            legendSwatch(color: palette.cycleShortFill, key: "Cadence.legend.short")
            legendSwatch(color: palette.green, key: "Cadence.legend.long")
        }
    }

    private func legendSwatch(color: Color, key: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 8, height: 8)
            Text(NSLocalizedString(key, comment: ""))
                .font(.system(size: 10))
                .foregroundColor(palette.dim)
        }
    }

    private func block(minutes: Int, color: Color) -> some View {
        ZStack(alignment: .topLeading) {
            Rectangle().fill(color)
            Text("\(minutes)M")
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .foregroundColor(palette.knobInk)
                .padding(6)
        }
        .frame(maxWidth: .infinity)
        .layoutPriority(Double(max(minutes, 1)))
    }

    private func timeString(_ mins: Int) -> String {
        let hours = mins / 60
        let minutes = mins % 60
        return String(format: "%02d:%02d", hours, minutes)
    }

    // MARK: Knob row

    private var knobRow: some View {
        HStack(spacing: 8) {
            CKnob(titleKey: "Cadence.knob.work",
                  value: timer.workIntervalLengthBinding,
                  unitKey: "Cadence.unit.min",
                  accent: palette.tomato,
                  range: 1 ... 90)
            CKnob(titleKey: "Cadence.knob.short",
                  value: timer.shortRestIntervalLengthBinding,
                  unitKey: "Cadence.unit.min",
                  accent: palette.cycleShortFill,
                  range: 1 ... 90)
            CKnob(titleKey: "Cadence.knob.long",
                  value: timer.longRestIntervalLengthBinding,
                  unitKey: "Cadence.unit.min",
                  accent: palette.green,
                  range: 1 ... 90)
            CKnob(titleKey: "Cadence.knob.sets",
                  value: $timer.workIntervalsInSet,
                  unitKey: "Cadence.unit.sets",
                  accent: palette.tomato,
                  range: 1 ... 12)
        }
    }

    // MARK: Footer card

    private var footerCard: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(palette.tomatoDim).frame(width: 28, height: 28)
                Text("i").font(.system(size: 13, weight: .semibold))
                    .foregroundColor(palette.tomato)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(NSLocalizedString("Cadence.footer.hint", comment: ""))
                    .font(.system(size: 12))
                Text(String.localizedStringWithFormat(
                    NSLocalizedString("Cadence.footer.totalToday", comment: ""),
                    "2h 30m"
                ))
                .font(.system(size: 11))
                .foregroundColor(palette.dim)
            }
            Spacer()
            Text(NSLocalizedString("Cadence.footer.preview", comment: ""))
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(palette.tomato)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(
                    Capsule().fill(palette.tomatoDim)
                )
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 8).fill(palette.panel2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8).stroke(palette.border2, lineWidth: 1)
        )
    }
}

#if DEBUG
    func debugSize(proxy: GeometryProxy) -> some View {
        print("Optimal popover size:", proxy.size)
        return Color.clear
    }
#endif
