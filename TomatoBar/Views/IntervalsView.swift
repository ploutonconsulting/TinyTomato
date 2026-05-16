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

    private var setsPerCycle: Int { max(1, timer.workIntervalsInSet) }

    /// One full set = N work + (N-1) short rests + 1 long rest, where N is
    /// `workIntervalsInSet`. Drives both the caption and the cycle-bar
    /// proportions so the picture matches the math.
    private var totalMinutes: Int {
        let work = timer.workIntervalLength * setsPerCycle
        let shorts = timer.shortRestIntervalLength * max(setsPerCycle - 1, 0)
        return work + shorts + timer.longRestIntervalLength
    }

    /// Cycle blocks in render order: work, short, work, short, …, work, long.
    private var cycleBlocks: [CycleBlock] {
        var blocks: [CycleBlock] = []
        for index in 0 ..< setsPerCycle {
            blocks.append(CycleBlock(
                id: "work-\(index)",
                minutes: timer.workIntervalLength,
                kind: .work
            ))
            if index < setsPerCycle - 1 {
                blocks.append(CycleBlock(
                    id: "short-\(index)",
                    minutes: timer.shortRestIntervalLength,
                    kind: .short
                ))
            }
        }
        blocks.append(CycleBlock(id: "long", minutes: timer.longRestIntervalLength, kind: .long))
        return blocks
    }

    private func color(for kind: CycleBlock.Kind) -> Color {
        switch kind {
        case .work: return palette.tomato
        case .short: return palette.cycleShortFill
        case .long: return palette.green
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SchedulePickerBar()
            cycleBar
            knobRow
            defaultToggleRow
            footerCard
        }
    }

    private var defaultToggleRow: some View {
        let isDefault = timer.activeScheduleName == timer.defaultScheduleName
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(NSLocalizedString("Cadence.schedule.defaultToggle", comment: ""))
                    .font(.system(size: 12))
                Text(NSLocalizedString(
                    isDefault ? "Cadence.schedule.defaultBadge"
                              : "Cadence.schedule.defaultToggle.hint",
                    comment: ""
                ))
                .font(.system(size: 10))
                .foregroundColor(palette.dim)
            }
            Spacer()
            CToggle(isOn: Binding(
                get: { isDefault },
                set: { newValue in
                    if newValue {
                        timer.setDefaultByName(timer.activeScheduleName)
                    }
                }
            ))
            .disabled(isDefault)
            .opacity(isDefault ? 0.5 : 1)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 8).fill(palette.panel2))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.border2, lineWidth: 1))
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
            GeometryReader { proxy in
                HStack(spacing: 2) {
                    ForEach(cycleBlocks) { entry in
                        block(minutes: entry.minutes, color: color(for: entry.kind))
                            .frame(width: width(for: entry, in: proxy.size.width))
                    }
                }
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
    }

    /// Distributes the available width across the cycle bar in proportion to
    /// each block's minute count. Subtracts the inter-block gutter spend so
    /// the rendered HStack never overshoots its container.
    private func width(for entry: CycleBlock, in available: CGFloat) -> CGFloat {
        guard totalMinutes > 0, available > 0 else { return 0 }
        let gutterCount = CGFloat(max(cycleBlocks.count - 1, 0))
        let usable = max(available - gutterCount * 2, 0)
        return usable * CGFloat(entry.minutes) / CGFloat(totalMinutes)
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
                  value: timer.workIntervalsInSetBinding,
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

/// One segment in the cadence cycle bar — used to drive both the render
/// order (work → short → … → long) and the proportional width allocation.
struct CycleBlock: Identifiable {
    enum Kind { case work, short, long }
    let id: String
    let minutes: Int
    let kind: Kind
}

#if DEBUG
    func debugSize(proxy: GeometryProxy) -> some View {
        print("Optimal popover size:", proxy.size)
        return Color.clear
    }
#endif

// MARK: - Schedule picker

/// Horizontal pill row over the cadence editor. Lists every persisted
/// schedule plus a trailing "+" chip for "new preset". Right-click on a
/// chip opens a context menu with rename / duplicate / delete / set-as-
/// default. The bar drives `activeScheduleName` so the knobs below it
/// always edit whichever schedule is currently highlighted.
struct SchedulePickerBar: View {
    @EnvironmentObject var timer: TBTimer
    @Environment(\.tbPalette) private var palette

    @State private var sheetMode: ScheduleNameSheetMode?
    @State private var overwriteCandidate: OverwritePrompt?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(timer.schedules, id: \.persistentModelID) { schedule in
                    ScheduleChip(
                        schedule: schedule,
                        onRequestRename: { sheetMode = .rename(currentName: schedule.name) }
                    )
                }
                addChip
            }
            .padding(.vertical, 2)
        }
        .sheet(item: $sheetMode) { mode in
            ScheduleNameSheet(
                mode: mode,
                onSubmit: { name in handle(mode: mode, name: name) }
            )
            .environmentObject(timer)
        }
        .alert(item: $overwriteCandidate) { prompt in
            Alert(
                title: Text(String.localizedStringWithFormat(
                    NSLocalizedString("Cadence.schedule.overwriteConfirm.title", comment: ""),
                    prompt.targetName
                )),
                message: Text(NSLocalizedString(
                    "Cadence.schedule.overwriteConfirm.body", comment: ""
                )),
                primaryButton: .destructive(
                    Text(NSLocalizedString("Cadence.schedule.overwriteConfirm.confirm", comment: "")),
                    action: { performOverwrite(prompt) }
                ),
                secondaryButton: .cancel {
                    sheetMode = prompt.reopenSheet
                }
            )
        }
    }

    private var addChip: some View {
        Button {
            sheetMode = .create
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "plus")
                Text(NSLocalizedString("Cadence.schedule.new", comment: ""))
            }
            .font(.system(size: 11, weight: .medium))
            .foregroundColor(palette.dim)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(palette.border, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            )
        }
        .buttonStyle(.plain)
    }

    private func handle(mode: ScheduleNameSheetMode, name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        switch mode {
        case .create:
            let active = timer.activeSchedule
            let seed = TBSchedule.Lengths(
                name: trimmed,
                work: active?.workIntervalLength ?? 25,
                shortRest: active?.shortRestIntervalLength ?? 5,
                longRest: active?.longRestIntervalLength ?? 15,
                setsPerCycle: active?.workIntervalsInSet ?? 4
            )
            switch timer.addSchedule(lengths: seed) {
            case .inserted(let created):
                timer.setActiveByName(created.name)
            case .conflict(let existing):
                overwriteCandidate = OverwritePrompt(
                    targetName: existing.name,
                    seedLengths: seed,
                    reopenSheet: .create
                )
            case .invalid:
                break
            }
        case .rename:
            switch timer.renameActive(to: trimmed) {
            case .success:
                timer.setActiveByName(trimmed)
            case .conflict(let existing):
                overwriteCandidate = OverwritePrompt(
                    targetName: existing.name,
                    seedLengths: nil,
                    renameTo: trimmed,
                    reopenSheet: .rename(currentName: timer.activeScheduleName)
                )
            case .invalid:
                break
            }
        }
    }

    private func performOverwrite(_ prompt: OverwritePrompt) {
        guard let target = timer.schedules.first(where: { $0.name == prompt.targetName }) else { return }
        if let lengths = prompt.seedLengths {
            timer.overwriteSchedule(target, with: lengths)
            timer.setActiveByName(target.name)
        } else if let newName = prompt.renameTo {
            timer.renameActiveOverwriting(target, to: newName)
            timer.setActiveByName(newName)
        }
    }
}

private struct OverwritePrompt: Identifiable {
    let id = UUID()
    let targetName: String
    var seedLengths: TBSchedule.Lengths?
    var renameTo: String?
    var reopenSheet: ScheduleNameSheetMode?
}

enum ScheduleNameSheetMode: Identifiable {
    case create
    case rename(currentName: String)

    var id: String {
        switch self {
        case .create: return "create"
        case .rename(let name): return "rename:\(name)"
        }
    }
}

struct ScheduleChip: View {
    let schedule: TBSchedule
    let onRequestRename: () -> Void
    @EnvironmentObject var timer: TBTimer
    @Environment(\.tbPalette) private var palette

    private var isActive: Bool { schedule.name == timer.activeScheduleName }
    private var isDefault: Bool { schedule.name == timer.defaultScheduleName }

    var body: some View {
        Button {
            timer.setActiveByName(schedule.name)
        } label: {
            HStack(spacing: 6) {
                if isDefault {
                    Image(systemName: "star.fill")
                        .font(.system(size: 9))
                        .foregroundColor(palette.tomato)
                }
                Text(schedule.name)
                    .font(.system(size: 12, weight: isActive ? .medium : .regular))
                Text("\(schedule.workIntervalLength)/\(schedule.shortRestIntervalLength)/\(schedule.longRestIntervalLength)")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundColor(isActive ? palette.primaryInk.opacity(0.7) : palette.dim2)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isActive ? palette.tomato : palette.panel2)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(isActive ? Color.clear : palette.border2, lineWidth: 1)
            )
            .foregroundColor(isActive ? palette.primaryInk : palette.text)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(NSLocalizedString("Cadence.schedule.rename", comment: "")) {
                timer.setActiveByName(schedule.name)
                onRequestRename()
            }
            Button(NSLocalizedString("Cadence.schedule.duplicate", comment: "")) {
                timer.setActiveByName(schedule.name)
                timer.duplicateActive()
            }
            if !isDefault {
                Button(NSLocalizedString("Cadence.schedule.setDefault", comment: "")) {
                    timer.setDefaultByName(schedule.name)
                }
                Divider()
                if timer.schedules.count > 1 {
                    Button(role: .destructive) {
                        timer.setActiveByName(schedule.name)
                        timer.deleteActive()
                    } label: {
                        Text(NSLocalizedString("Cadence.schedule.delete", comment: ""))
                    }
                }
            }
        }
    }
}

/// Lightweight name-only sheet shared by Create and Rename flows. Lengths
/// stay edited via the existing CKnob row — see decision #4 in the
/// schedules plan.
struct ScheduleNameSheet: View {
    let mode: ScheduleNameSheetMode
    let onSubmit: (String) -> Void
    @EnvironmentObject var timer: TBTimer
    @Environment(\.dismiss) private var dismiss
    @Environment(\.tbPalette) private var palette
    @State private var name: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(NSLocalizedString(titleKey, comment: ""))
                .font(.system(size: 14, weight: .semibold))
            TextField(
                NSLocalizedString("Cadence.schedule.namePlaceholder", comment: ""),
                text: $name
            )
            .textFieldStyle(.roundedBorder)
            HStack {
                Spacer()
                Button(NSLocalizedString("Cancel", comment: "")) { dismiss() }
                Button(NSLocalizedString("Save", comment: "")) {
                    onSubmit(name)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 320)
        .background(palette.bg)
        .onAppear {
            if case .rename(let current) = mode {
                name = current
            }
        }
    }

    private var titleKey: String {
        switch mode {
        case .create: return "Cadence.schedule.new"
        case .rename: return "Cadence.schedule.rename"
        }
    }
}
