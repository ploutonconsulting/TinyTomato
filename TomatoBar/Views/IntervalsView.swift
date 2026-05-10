import KeyboardShortcuts
import LaunchAtLogin
import SwiftUI

extension KeyboardShortcuts.Name {
    static let startStopTimer = Self("startStopTimer")
}

struct IntervalsView: View {
    @EnvironmentObject var timer: TBTimer
    private var minStr = NSLocalizedString("IntervalsView.min", comment: "min")
    private let maxInterval = 90

    var body: some View {
        Form {
            Section {
                Stepper(value: $timer.workIntervalLength, in: 1 ... maxInterval) {
                    HStack {
                        Text(NSLocalizedString("IntervalsView.workIntervalLength.label",
                                               comment: "Work interval label"))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(String.localizedStringWithFormat(minStr, timer.workIntervalLength))
                            .monospacedDigit()
                            .foregroundColor(.tbLabelSub)
                    }
                }
                Stepper(value: $timer.shortRestIntervalLength, in: 1 ... maxInterval) {
                    HStack {
                        Text(NSLocalizedString("IntervalsView.shortRestIntervalLength.label",
                                               comment: "Short rest interval label"))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(String.localizedStringWithFormat(minStr, timer.shortRestIntervalLength))
                            .monospacedDigit()
                            .foregroundColor(.tbLabelSub)
                    }
                }
                Stepper(value: $timer.longRestIntervalLength, in: 1 ... maxInterval) {
                    HStack {
                        Text(NSLocalizedString("IntervalsView.longRestIntervalLength.label",
                                               comment: "Long rest interval label"))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(String.localizedStringWithFormat(minStr, timer.longRestIntervalLength))
                            .monospacedDigit()
                            .foregroundColor(.tbLabelSub)
                    }
                }
                .help(NSLocalizedString("IntervalsView.longRestIntervalLength.help",
                                        comment: "Long rest interval hint"))
                Stepper(value: $timer.workIntervalsInSet, in: 1 ... maxInterval) {
                    HStack {
                        Text(NSLocalizedString("IntervalsView.workIntervalsInSet.label",
                                               comment: "Work intervals in a set label"))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text("\(timer.workIntervalsInSet)")
                            .monospacedDigit()
                            .foregroundColor(.tbLabelSub)
                    }
                }
                .help(NSLocalizedString("IntervalsView.workIntervalsInSet.help",
                                        comment: "Work intervals in set hint"))
            } header: {
                Text(NSLocalizedString("TBPreferencesView.intervals.tab",
                                       comment: "Intervals group"))
                    .textCase(.uppercase)
                    .font(.system(size: 11, weight: .medium))
                    .tracking(0.4)
                    .foregroundColor(.tbLabelSub)
            }
        }
        .formStyle(.grouped)
    }
}











#if DEBUG
    func debugSize(proxy: GeometryProxy) -> some View {
        print("Optimal popover size:", proxy.size)
        return Color.clear
    }
#endif
