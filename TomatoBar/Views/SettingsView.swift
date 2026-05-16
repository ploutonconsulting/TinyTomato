//
//  SettingsView.swift
//  TomatoBar
//
//  Created by Pierre Oosthuizen on 2026/04/24.
//

import SwiftUI
import KeyboardShortcuts
import LaunchAtLogin

/// Design C "Behavior" panel — unified working-hours band, six setting
/// rows, global-shortcut card, and theme picker. Replaces the legacy
/// `Form { Section { ... } }` layout that lived in this file.
struct BehaviorView: View {
    @EnvironmentObject var timer: TBTimer
    @Environment(\.tbPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            workingHoursCard
            settingsCard
            shortcutCard
            themePicker
        }
    }

    // MARK: Working hours

    private var workingHoursCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                groupLabel("WorkingHours")
                Spacer()
                if timer.isInWorkingHours {
                    HStack(spacing: 6) {
                        Circle().fill(palette.green).frame(width: 6, height: 6)
                            .shadow(color: palette.greenGlow, radius: 4)
                        Text(NSLocalizedString("ActiveNow", comment: ""))
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(palette.green)
                    }
                }
            }
            HStack(alignment: .center, spacing: 12) {
                Text(timeLabel(timer.autoStartMinutesSinceMidnight))
                    .font(.system(size: 22, design: .monospaced))
                TwoThumbHoursSlider(
                    start: $timer.autoStartMinutesSinceMidnight,
                    end: $timer.autoStopMinutesSinceMidnight
                )
                .frame(height: 24)
                Text(timeLabel(timer.autoStopMinutesSinceMidnight))
                    .font(.system(size: 22, design: .monospaced))
            }
            HStack {
                WeekChipRow(selection: $timer.workingDays)
                Spacer()
                Text(String.localizedStringWithFormat(
                    NSLocalizedString("WorkingHours.daysCount", comment: "%d / 7 days"),
                    activeDayCount
                ))
                .font(.system(size: 11, design: .monospaced))
                .foregroundColor(palette.dim)
            }
            defaultScheduleCaption
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 8).fill(palette.tomatoDim.opacity(0.5))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8).stroke(palette.border2, lineWidth: 1)
        )
    }

    private var activeDayCount: Int {
        (0 ..< 7).reduce(0) { $0 + ((timer.workingDays >> $1) & 1) }
    }

    /// Read-only line stating which preset auto-start fires with, plus a
    /// "Change" button that posts `.tbPrefsJumpToCadence` so the
    /// Preferences sidebar can swap to the Cadence tab. Decoupled via
    /// notification — see plan decision #9.
    private var defaultScheduleCaption: some View {
        HStack(spacing: 6) {
            Text(String.localizedStringWithFormat(
                NSLocalizedString("Behavior.defaultSchedule.caption", comment: ""),
                timer.defaultSchedule?.name ?? "—"
            ))
            .font(.system(size: 10))
            .foregroundColor(palette.dim)
            Spacer()
            Button {
                NotificationCenter.default.post(name: .tbPrefsJumpToCadence, object: nil)
            } label: {
                Text(NSLocalizedString("Behavior.defaultSchedule.change", comment: ""))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(palette.tomato)
            }
            .buttonStyle(.plain)
        }
    }

    private func timeLabel(_ minutes: Int) -> String {
        String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }

    // MARK: Settings rows

    private var settingsCard: some View {
        VStack(spacing: 0) {
            settingRow(labelKey: "SettingsView.autoStartEnabled.label",
                       hintKey: "Behavior.autoStart.hint",
                       isOn: $timer.autoStartEnabled)
            divider
            settingRow(labelKey: "SettingsView.autoStopEnabled.label",
                       hintKey: "Behavior.autoStop.hint",
                       isOn: $timer.autoStopEnabled)
            divider
            settingRow(labelKey: "SettingsView.showTimerInMenuBar.label",
                       hintKey: nil,
                       isOn: $timer.showTimerInMenuBar)
                .onChange(of: timer.showTimerInMenuBar) { _ in
                    timer.updateTimeLeft()
                }
            divider
            settingRow(labelKey: "SettingsView.notificationsEnabled.label",
                       hintKey: nil,
                       isOn: $timer.notificationsEnabled)
            divider
            settingRow(labelKey: "SettingsView.stopAfterBreak.label",
                       hintKey: nil,
                       isOn: $timer.stopAfterBreak)
            divider
            launchAtLoginRow
        }
        .background(
            RoundedRectangle(cornerRadius: 8).fill(palette.panel2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8).stroke(palette.border2, lineWidth: 1)
        )
    }

    private func settingRow(labelKey: String, hintKey: String?,
                            isOn: Binding<Bool>) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(NSLocalizedString(labelKey, comment: ""))
                    .font(.system(size: 12))
                if let hintKey {
                    Text(NSLocalizedString(hintKey, comment: ""))
                        .font(.system(size: 10))
                        .foregroundColor(palette.dim)
                }
            }
            Spacer()
            CToggle(isOn: isOn)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var launchAtLoginRow: some View {
        HStack {
            Text(NSLocalizedString("SettingsView.launchAtLogin.label", comment: ""))
                .font(.system(size: 12))
            Spacer()
            LaunchAtLogin.Toggle { EmptyView() }
                .toggleStyle(.switch)
                .tint(palette.tomato)
                .labelsHidden()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private var divider: some View {
        Rectangle().fill(palette.border2).frame(height: 1)
    }

    // MARK: Shortcut + theme

    private var shortcutCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(NSLocalizedString("Shortcut", comment: ""))
                    .font(.system(size: 12))
                Text(NSLocalizedString("Behavior.shortcut.hint", comment: ""))
                    .font(.system(size: 10))
                    .foregroundColor(palette.dim)
            }
            Spacer()
            KeyboardShortcuts.Recorder(for: .startStopTimer)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 8).fill(palette.panel2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8).stroke(palette.border2, lineWidth: 1)
        )
    }

    private var themePicker: some View {
        HStack {
            Text(NSLocalizedString("TBPreferencesView.theme.label", comment: ""))
                .font(.system(size: 12))
            Spacer()
            Picker("", selection: Binding(
                get: { TBTheme(rawValue: timer.themeModeRaw) ?? .auto },
                set: { timer.themeModeRaw = $0.rawValue }
            )) {
                Text(NSLocalizedString("TBPreferencesView.theme.auto", comment: "")).tag(TBTheme.auto)
                Text(NSLocalizedString("TBPreferencesView.theme.light", comment: "")).tag(TBTheme.light)
                Text(NSLocalizedString("TBPreferencesView.theme.dark", comment: "")).tag(TBTheme.dark)
            }
            .pickerStyle(.segmented)
            .frame(width: 220)
            .labelsHidden()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 8).fill(palette.panel2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8).stroke(palette.border2, lineWidth: 1)
        )
    }

    private func groupLabel(_ key: String) -> some View {
        Text(NSLocalizedString(key, comment: ""))
            .font(.system(size: 10, weight: .medium))
            .tracking(1.5)
            .textCase(.uppercase)
            .foregroundColor(palette.dim2)
    }
}

/// Two-thumb working-hours slider. Writes back minute-since-midnight values
/// snapped to 5-minute steps and ordered (start ≤ stop − 30 min). The
/// background `Capsule` doubles as a hit target so a single drag inside the
/// active region also nudges the nearer thumb.
struct TwoThumbHoursSlider: View {
    @Binding var start: Int
    @Binding var end: Int
    @Environment(\.tbPalette) private var palette

    private let lowerBound = 0
    private let upperBound = 1439
    private let snap = 5
    private let minSpan = 30

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let startX = position(start, width: width)
            let endX = position(end, width: width)
            ZStack(alignment: .leading) {
                Capsule().fill(palette.track).frame(height: 4)
                Capsule().fill(palette.tomato)
                    .frame(width: max(0, endX - startX), height: 4)
                    .offset(x: startX)
                    .shadow(color: palette.tomatoGlow40, radius: 6)
                thumb
                    .position(x: startX, y: proxy.size.height / 2)
                    .gesture(drag(width: width, isStart: true))
                thumb
                    .position(x: endX, y: proxy.size.height / 2)
                    .gesture(drag(width: width, isStart: false))
            }
        }
    }

    private var thumb: some View {
        Circle()
            .fill(.white)
            .frame(width: 12, height: 12)
            .shadow(color: palette.tomatoGlow40, radius: 6)
            .overlay(Circle().stroke(palette.border, lineWidth: 1))
    }

    private func position(_ minutes: Int, width: CGFloat) -> CGFloat {
        let span = CGFloat(upperBound - lowerBound)
        return CGFloat(minutes - lowerBound) / span * width
    }

    private func drag(width: CGFloat, isStart: Bool) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let span = CGFloat(upperBound - lowerBound)
                let raw = Int((value.location.x / width) * span) + lowerBound
                let snapped = (raw / snap) * snap
                if isStart {
                    start = min(max(snapped, lowerBound), end - minSpan)
                } else {
                    end = max(min(snapped, upperBound), start + minSpan)
                }
            }
    }
}

/// Backwards-compat shim — kept until every call site references
/// `BehaviorView` directly. SwiftUI's `Settings` scene no longer uses this
/// type but the symbol may still be reachable via debug previews.
struct SettingsView: View {
    var body: some View { BehaviorView() }
}
