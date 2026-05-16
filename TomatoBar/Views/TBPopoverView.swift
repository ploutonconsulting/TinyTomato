//
//  TBPopoverView.swift
//  TomatoBar
//
//  Created by Pierre Oosthuizen on 2026/04/24.
//

import SwiftUI

struct TBPopoverView: View {
    @ObservedObject var timer = TBTimer.shared
    @State private var buttonHovered = false

    private var startLabel = NSLocalizedString("TBPopoverView.start.label", comment: "Start label")
    private var stopLabel = NSLocalizedString("TBPopoverView.stop.label", comment: "Stop label")

    /// Display string used inside the schedule dropdown — preset name plus
    /// its monospaced `work/short/long` cadence so the popover doubles as a
    /// quick at-a-glance recap.
    private func scheduleLabel(_ schedule: TBSchedule) -> String {
        "\(schedule.name) — \(schedule.workIntervalLength)/\(schedule.shortRestIntervalLength)/\(schedule.longRestIntervalLength)"
    }

    /// Single-line caption under the Start button telling the user which
    /// preset the next session will fire with. Without this the chevron
    /// dropdown is the only place that exposes the active schedule name.
    private var activeScheduleCaption: some View {
        HStack(spacing: 4) {
            Image(systemName: "clock")
                .font(.system(size: 9))
                .foregroundColor(Color.tbLabelSub)
            Text(timer.activeSchedule?.name ?? NSLocalizedString(
                "TBPopoverView.schedule.none", comment: "No schedule selected"
            ))
            .font(.system(size: 10, weight: .medium))
            .foregroundColor(Color.tbLabelSub)
            if let active = timer.activeSchedule {
                Text("\(active.workIntervalLength)/\(active.shortRestIntervalLength)/\(active.longRestIntervalLength)")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(Color.tbLabelSub.opacity(0.7))
            }
            Spacer()
        }
        .padding(.horizontal, 2)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Button {
                    timer.startStop()
                    TBStatusItem.shared.closePopover(nil)
                } label: {
                    Text(timer.timer != nil ?
                         (buttonHovered ? stopLabel : timer.timeLeftString) :
                            startLabel)
                        /*
                          When appearance is set to "Dark" and accent color is set to "Graphite"
                          "defaultAction" button label's color is set to the same color as the
                          button, making the button look blank. #24
                         */
                        .foregroundColor(Color.white)
                        .font(.system(.body).monospacedDigit())
                        .frame(maxWidth: .infinity)
                }
                .onHover { over in
                    buttonHovered = over
                }
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)

                Menu {
                    ForEach(timer.schedules, id: \.persistentModelID) { schedule in
                        Button {
                            timer.setActiveByName(schedule.name)
                        } label: {
                            if schedule.name == timer.activeScheduleName {
                                Label(scheduleLabel(schedule), systemImage: "checkmark")
                            } else {
                                Text(scheduleLabel(schedule))
                            }
                        }
                    }
                    if !timer.schedules.isEmpty {
                        Divider()
                    }
                    Button(NSLocalizedString("TBPopoverView.schedule.manage",
                                             comment: "Manage schedules menu item")) {
                        TBStatusItem.shared.closePopover(nil)
                        TBStatusItem.shared.showPreferences()
                    }
                } label: {
                    Image(systemName: "chevron.down")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .controlSize(.large)
            }
            activeScheduleCaption

            Group {
                Button {
                    TBStatusItem.shared.closePopover(nil)
                    TBStatusItem.shared.showPreferences()
                } label: {
                    Text(NSLocalizedString("TBPopoverView.preferences.label",
                                           comment: "Preferences label"))
                    Spacer()
                    Text("⌘ ,").foregroundColor(Color.gray)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(",")
                Button {
                    NSApp.activate(ignoringOtherApps: true)
                    NSApp.orderFrontStandardAboutPanel()
                } label: {
                    Text(NSLocalizedString("TBPopoverView.about.label",
                                           comment: "About label"))
                    Spacer()
                    Text("⌘ A").foregroundColor(Color.gray)
                }
                .buttonStyle(.plain)
                .keyboardShortcut("a")
                Button {
                    NSApplication.shared.terminate(self)
                } label: {
                    Text(NSLocalizedString("TBPopoverView.quit.label",
                                           comment: "Quit label"))
                    Spacer()
                    Text("⌘ Q").foregroundColor(Color.gray)
                }
                .buttonStyle(.plain)
                .keyboardShortcut("q")
            }
        }
        #if DEBUG
            /*
             After several hours of Googling and trying various StackOverflow
             recipes I still haven't figured a reliable way to auto resize
             popover to fit all it's contents (pull requests are welcome!).
             The following code block is used to determine the optimal
             geometry of the popover.
             */
            .overlay(
                GeometryReader { proxy in
                    debugSize(proxy: proxy)
                }
            )
        #endif
            /* Use values from GeometryReader */
//            .frame(width: 240, height: 276)
            .padding(12)
    }
}
