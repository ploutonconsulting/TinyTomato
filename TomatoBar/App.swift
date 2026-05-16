import SwiftData
import SwiftUI
import LaunchAtLogin

extension NSImage.Name {
    static let idle = Self("BarIconIdle")
    static let work = Self("BarIconWork")
    static let shortRest = Self("BarIconShortRest")
    static let longRest = Self("BarIconLongRest")
}

// MARK: - Design C palette

/// User-chosen Preferences appearance. `.auto` follows the OS appearance;
/// the explicit options pin the window to one palette regardless of system.
enum TBTheme: String, CaseIterable {
    case auto, light, dark

    /// The `ColorScheme` to feed into `.preferredColorScheme(_:)`. Returns
    /// `nil` for `.auto` so the window inherits whatever the OS reports.
    var preferredScheme: ColorScheme? {
        switch self {
        case .auto: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// Resolved Design C tokens for one appearance. The two themes share font
/// and geometry tokens; only colors swap.
struct TBPalette {
    let bg: Color
    let panel: Color
    let panel2: Color
    let border: Color
    let border2: Color
    let text: Color
    let dim: Color
    let dim2: Color
    let tomato: Color
    let tomatoDim: Color
    let tomatoGlow40: Color
    let tomatoGlow50: Color
    let green: Color
    let greenGlow: Color
    let track: Color
    let trackOff: Color
    let cycleShortFill: Color
    let inputBg: Color
    let keycapBg: Color
    let softWell: Color
    let knobInk: Color
    let primaryInk: Color

    static let dark = TBPalette(
        bg: Color(red: 0x0E / 255, green: 0x0E / 255, blue: 0x10 / 255),
        panel: Color(red: 0x15 / 255, green: 0x15 / 255, blue: 0x1A / 255),
        panel2: Color(red: 0x1C / 255, green: 0x1C / 255, blue: 0x22 / 255),
        border: Color.white.opacity(0.07),
        border2: Color.white.opacity(0.04),
        text: Color(red: 0xF5 / 255, green: 0xF2 / 255, blue: 0xEE / 255),
        dim: Color(red: 0x9A / 255, green: 0x95 / 255, blue: 0x8D / 255),
        dim2: Color(red: 0x5E / 255, green: 0x59 / 255, blue: 0x53 / 255),
        tomato: Color(red: 0xFF / 255, green: 0x5E / 255, blue: 0x47 / 255),
        tomatoDim: Color(red: 0xFF / 255, green: 0x5E / 255, blue: 0x47 / 255).opacity(0.18),
        tomatoGlow40: Color(red: 0xFF / 255, green: 0x5E / 255, blue: 0x47 / 255).opacity(0.40),
        tomatoGlow50: Color(red: 0xFF / 255, green: 0x5E / 255, blue: 0x47 / 255).opacity(0.50),
        green: Color(red: 0x62 / 255, green: 0xE2 / 255, blue: 0xA4 / 255),
        greenGlow: Color(red: 0x62 / 255, green: 0xE2 / 255, blue: 0xA4 / 255).opacity(0.50),
        track: Color.white.opacity(0.06),
        trackOff: Color.white.opacity(0.08),
        cycleShortFill: Color.white.opacity(0.18),
        inputBg: Color.white.opacity(0.04),
        keycapBg: Color.white.opacity(0.06),
        softWell: Color.white.opacity(0.03),
        knobInk: Color(red: 0x0E / 255, green: 0x0E / 255, blue: 0x10 / 255),
        primaryInk: Color(red: 0x0E / 255, green: 0x0E / 255, blue: 0x10 / 255)
    )

    static let light = TBPalette(
        bg: Color(red: 0xF4 / 255, green: 0xEF / 255, blue: 0xE7 / 255),
        panel: Color(red: 0xFF / 255, green: 0xFC / 255, blue: 0xF7 / 255),
        panel2: Color(red: 0xF8 / 255, green: 0xF3 / 255, blue: 0xEA / 255),
        border: Color(red: 0x1B / 255, green: 0x18 / 255, blue: 0x14 / 255).opacity(0.10),
        border2: Color(red: 0x1B / 255, green: 0x18 / 255, blue: 0x14 / 255).opacity(0.06),
        text: Color(red: 0x1B / 255, green: 0x18 / 255, blue: 0x14 / 255),
        dim: Color(red: 0x6E / 255, green: 0x66 / 255, blue: 0x5A / 255),
        dim2: Color(red: 0xA8 / 255, green: 0xA0 / 255, blue: 0x92 / 255),
        tomato: Color(red: 0xD2 / 255, green: 0x40 / 255, blue: 0x2B / 255),
        tomatoDim: Color(red: 0xD2 / 255, green: 0x40 / 255, blue: 0x2B / 255).opacity(0.12),
        tomatoGlow40: Color(red: 0xD2 / 255, green: 0x40 / 255, blue: 0x2B / 255).opacity(0.18),
        tomatoGlow50: Color(red: 0xD2 / 255, green: 0x40 / 255, blue: 0x2B / 255).opacity(0.22),
        green: Color(red: 0x2E / 255, green: 0x9E / 255, blue: 0x70 / 255),
        greenGlow: Color(red: 0x2E / 255, green: 0x9E / 255, blue: 0x70 / 255).opacity(0.22),
        track: Color(red: 0x1B / 255, green: 0x18 / 255, blue: 0x14 / 255).opacity(0.07),
        trackOff: Color(red: 0x1B / 255, green: 0x18 / 255, blue: 0x14 / 255).opacity(0.10),
        cycleShortFill: Color(red: 0x1B / 255, green: 0x18 / 255, blue: 0x14 / 255).opacity(0.16),
        inputBg: Color(red: 0x1B / 255, green: 0x18 / 255, blue: 0x14 / 255).opacity(0.04),
        keycapBg: Color(red: 0x1B / 255, green: 0x18 / 255, blue: 0x14 / 255).opacity(0.05),
        softWell: Color(red: 0x1B / 255, green: 0x18 / 255, blue: 0x14 / 255).opacity(0.03),
        knobInk: .white,
        primaryInk: .white
    )

    static func current(for scheme: ColorScheme) -> TBPalette {
        scheme == .dark ? .dark : .light
    }
}

private struct TBPaletteKey: EnvironmentKey {
    static let defaultValue = TBPalette.dark
}

extension EnvironmentValues {
    var tbPalette: TBPalette {
        get { self[TBPaletteKey.self] }
        set { self[TBPaletteKey.self] = newValue }
    }
}

extension Color {
    // Legacy aliases — Design A used these directly. Kept so the popover
    // and any non-Preferences chrome don't churn while Design C lands.
    static let tbTomato = Color(red: 0xE8 / 255.0, green: 0x4B / 255.0, blue: 0x36 / 255.0)
    static let tbLabelSub = Color(red: 0x86 / 255.0, green: 0x86 / 255.0, blue: 0x8B / 255.0)
}

private let digitFont = NSFont.monospacedDigitSystemFont(ofSize: 0, weight: .regular)

// MARK: - Sidebar nav

enum TBPrefSection: String, CaseIterable {
    case cadence, behavior, sound, history, about

    var labelKey: String {
        switch self {
        case .cadence: return "Cadence"
        case .behavior: return "Behavior"
        case .sound: return "Sound"
        case .history: return "TBPreferencesView.history.title"
        case .about: return "TBPreferencesView.about.title"
        }
    }

    var systemImage: String {
        switch self {
        case .cadence: return "clock"
        case .behavior: return "slider.horizontal.3"
        case .sound: return "speaker.wave.2"
        case .history: return "chart.bar"
        case .about: return "info.circle"
        }
    }

    var titleKey: String { "TBPreferencesView.section.\(rawValue).title" }
    var subtitleKey: String { "TBPreferencesView.section.\(rawValue).subtitle" }
}

// MARK: - Preferences root

struct TBPreferencesView: View {
    @EnvironmentObject var timer: TBTimer
    @State private var selection: TBPrefSection = .cadence
    @Environment(\.colorScheme) private var systemScheme

    private var theme: TBTheme {
        TBTheme(rawValue: timer.themeModeRaw) ?? .auto
    }

    private var resolvedScheme: ColorScheme {
        theme.preferredScheme ?? systemScheme
    }

    private var palette: TBPalette {
        TBPalette.current(for: resolvedScheme)
    }

    var body: some View {
        HStack(spacing: 0) {
            Sidebar(selection: $selection)
                .frame(width: 200)
                .background(palette.panel)
            MainColumn(selection: selection)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(palette.bg)
        }
        .frame(minWidth: 720, minHeight: 540)
        .preferredColorScheme(theme.preferredScheme)
        .environment(\.tbPalette, palette)
        .foregroundColor(palette.text)
        .onReceive(NotificationCenter.default.publisher(for: .tbPrefsJumpToCadence)) { _ in
            selection = .cadence
        }
    }
}

// MARK: - Sidebar

private struct Sidebar: View {
    @Binding var selection: TBPrefSection
    @EnvironmentObject var timer: TBTimer
    @Environment(\.tbPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            BrandChip()
                .padding(.horizontal, 12)
                .padding(.top, 14)

            sectionHeader("Configure")
            CSidebarItem(section: .cadence, selection: $selection,
                         badge: "\(timer.activeSchedule?.workIntervalLength ?? 25)/\(timer.activeSchedule?.shortRestIntervalLength ?? 5)")
            CSidebarItem(section: .behavior, selection: $selection)
            CSidebarItem(section: .sound, selection: $selection)

            sectionHeader("Insight").padding(.top, 4)
            CSidebarItem(section: .history, selection: $selection)
            CSidebarItem(section: .about, selection: $selection)

            Spacer()

            TodaySidebarWidget()
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
        }
        .overlay(alignment: .trailing) {
            Rectangle().fill(palette.border2).frame(width: 1)
        }
    }

    private func sectionHeader(_ key: String) -> some View {
        Text(NSLocalizedString(key, comment: ""))
            .font(.system(size: 10, weight: .medium))
            .tracking(1.5)
            .textCase(.uppercase)
            .foregroundColor(palette.dim2)
            .padding(.horizontal, 16)
    }
}

private struct BrandChip: View {
    @Environment(\.tbPalette) private var palette

    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 6)
                .fill(LinearGradient(
                    colors: [palette.tomato, palette.tomato.opacity(0.7)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ))
                .frame(width: 22, height: 22)
                .shadow(color: palette.tomatoGlow40, radius: 6)
            VStack(alignment: .leading, spacing: 1) {
                Text("Tiny Tomato")
                    .font(.system(size: 12.5, weight: .semibold))
                Text("v3.2 · idle")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(palette.dim2)
            }
            Spacer()
        }
    }
}

private struct CSidebarItem: View {
    let section: TBPrefSection
    @Binding var selection: TBPrefSection
    var badge: String?
    @Environment(\.tbPalette) private var palette

    private var isActive: Bool { selection == section }

    var body: some View {
        Button {
            selection = section
        } label: {
            HStack(spacing: 8) {
                if isActive {
                    Rectangle()
                        .fill(palette.tomato)
                        .frame(width: 2, height: 16)
                } else {
                    Color.clear.frame(width: 2, height: 16)
                }
                Image(systemName: section.systemImage)
                    .font(.system(size: 12))
                    .frame(width: 16)
                Text(NSLocalizedString(section.labelKey, comment: ""))
                    .font(.system(size: 12.5, weight: isActive ? .medium : .regular))
                Spacer()
                if let badge {
                    Text(badge)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(palette.dim)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 4).fill(palette.inputBg)
                        )
                }
            }
            .padding(.vertical, 6)
            .padding(.trailing, 12)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isActive ? palette.panel2 : Color.clear)
                    .padding(.leading, 4)
            )
            .foregroundColor(palette.text)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 8)
    }
}

private struct TodaySidebarWidget: View {
    @Environment(\.tbPalette) private var palette
    @EnvironmentObject var timer: TBTimer

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(NSLocalizedString("Today", comment: ""))
                .font(.system(size: 9, weight: .semibold))
                .tracking(1.5)
                .textCase(.uppercase)
                .foregroundColor(palette.dim2)
            Text("2h 30m")
                .font(.system(size: 16, design: .monospaced))
                .foregroundColor(palette.text)
            Text("3 of 4 sets")
                .font(.system(size: 10))
                .foregroundColor(palette.dim)
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(palette.track)
                        .frame(height: 4)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(palette.tomato)
                        .frame(width: proxy.size.width * 0.75, height: 4)
                }
            }
            .frame(height: 4)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 6).fill(palette.panel2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6).stroke(palette.border2, lineWidth: 1)
        )
    }
}

// MARK: - Main column

private struct MainColumn: View {
    let selection: TBPrefSection
    @EnvironmentObject var timer: TBTimer

    var body: some View {
        VStack(spacing: 0) {
            MainHeader(section: selection)
            Divider()
            ScrollView {
                Group {
                    switch selection {
                    case .cadence: CadenceView()
                    case .behavior: BehaviorView()
                    case .sound: SoundsView().environmentObject(timer.player)
                    case .history: PlaceholderPanel(section: .history)
                    case .about: PlaceholderPanel(section: .about)
                    }
                }
                .padding(20)
            }
        }
    }
}

private struct MainHeader: View {
    let section: TBPrefSection
    @EnvironmentObject var timer: TBTimer
    @Environment(\.tbPalette) private var palette

    private var isRunning: Bool { timer.timer != nil }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(NSLocalizedString(section.titleKey, comment: ""))
                    .font(.system(size: 18, weight: .semibold))
                    .tracking(-0.3)
                Text(NSLocalizedString(section.subtitleKey, comment: ""))
                    .font(.system(size: 12))
                    .foregroundColor(palette.dim)
            }
            Spacer()
            Button(NSLocalizedString("Reset", comment: "")) {}
                .buttonStyle(.plain)
                .font(.system(size: 11.5))
                .foregroundColor(palette.dim)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 6).stroke(palette.border, lineWidth: 1)
                )
            Button {
                timer.startStop()
            } label: {
                Text(NSLocalizedString(isRunning ? "PauseSession" : "StartSession", comment: ""))
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(palette.primaryInk)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 6).fill(palette.tomato)
                    )
                    .shadow(color: palette.tomatoGlow50, radius: 9)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 20)
        .frame(height: 60)
    }
}

private struct PlaceholderPanel: View {
    let section: TBPrefSection
    @Environment(\.tbPalette) private var palette

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: section.systemImage)
                .font(.system(size: 32))
                .foregroundColor(palette.dim2)
            Text(NSLocalizedString("ComingSoon", comment: ""))
                .font(.system(size: 13))
                .foregroundColor(palette.dim)
        }
        .frame(maxWidth: .infinity, minHeight: 200)
    }
}

// MARK: - Reusable Design C controls

/// Compact 32×18 toggle styled to Design C. Accepts an explicit accent so
/// rows like "On end" can render in green while the rest stay tomato.
struct CToggle: View {
    @Binding var isOn: Bool
    var accent: Color?
    @Environment(\.tbPalette) private var palette

    var body: some View {
        let glow = (accent ?? palette.tomato).opacity(0.4)
        Button {
            withAnimation(.easeInOut(duration: 0.15)) { isOn.toggle() }
        } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule()
                    .fill(isOn ? (accent ?? palette.tomato) : palette.trackOff)
                    .frame(width: 32, height: 18)
                    .shadow(color: isOn ? glow : .clear, radius: 6)
                Circle()
                    .fill(palette.knobInk)
                    .frame(width: 14, height: 14)
                    .padding(.horizontal, 2)
            }
        }
        .buttonStyle(.plain)
    }
}

/// Knob card for the Cadence tab — small-caps label, big mono value, 3px
/// progress track, and stacked +/− buttons in the top-right.
struct CKnob: View {
    let titleKey: String
    @Binding var value: Int
    let unitKey: String
    let accent: Color
    let range: ClosedRange<Int>
    var step: Int = 1
    @Environment(\.tbPalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(NSLocalizedString(titleKey, comment: ""))
                    .font(.system(size: 10, weight: .medium))
                    .tracking(1.5)
                    .textCase(.uppercase)
                    .foregroundColor(palette.dim2)
                Spacer()
                VStack(spacing: 0) {
                    Button { bump(+step) } label: {
                        Text("+").font(.system(size: 11, design: .monospaced))
                            .foregroundColor(palette.dim)
                    }.buttonStyle(.plain)
                    Button { bump(-step) } label: {
                        Text("−").font(.system(size: 11, design: .monospaced))
                            .foregroundColor(palette.dim)
                    }.buttonStyle(.plain)
                }
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(value)")
                    .font(.system(size: 24, design: .monospaced))
                    .tracking(-0.5)
                Text(NSLocalizedString(unitKey, comment: ""))
                    .font(.system(size: 11))
                    .foregroundColor(palette.dim)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.track).frame(height: 3)
                    Capsule().fill(accent)
                        .frame(width: proxy.size.width * fillFraction, height: 3)
                }
            }
            .frame(height: 3)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8).fill(palette.panel2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8).stroke(palette.border2, lineWidth: 1)
        )
    }

    private var fillFraction: CGFloat {
        let span = CGFloat(range.upperBound - range.lowerBound)
        guard span > 0 else { return 0 }
        return CGFloat(value - range.lowerBound) / span
    }

    private func bump(_ delta: Int) {
        value = min(max(value + delta, range.lowerBound), range.upperBound)
    }
}

/// Mono keycap chip — used by the global-shortcut card.
struct CKey: View {
    let text: String
    @Environment(\.tbPalette) private var palette

    var body: some View {
        Text(text)
            .font(.system(size: 11, design: .monospaced))
            .frame(minWidth: 20, minHeight: 22)
            .padding(.horizontal, 4)
            .background(
                RoundedRectangle(cornerRadius: 4).fill(palette.keycapBg)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 4).stroke(palette.border, lineWidth: 1)
            )
    }
}

// MARK: - App entry

@main
struct TBApp: App {
    @NSApplicationDelegateAdaptor(TBStatusItem.self) var appDelegate

    init() {
        TBStatusItem.shared = appDelegate
        Self.bootstrapSchedules()
        logger.append(event: TBLogEventAppStart())
    }

    /// Loads the SwiftData store, seeds bundled presets on first launch,
    /// migrates the legacy global `workIntervalsInSet` onto every seeded
    /// schedule, and hands the resulting context + default preset to
    /// `TBTimer.shared`. Active is always forced to default at launch
    /// (decision #2 in the schedules plan).
    private static func bootstrapSchedules() {
        do {
            let container = try ModelContainer(for: TBSchedule.self)
            let context = ModelContext(container)
            try TBSchedule.seedDefaultsIfNeeded(in: context)
            try migrateLegacyWorkIntervalsInSet(in: context)
            TBTimer.shared.modelContext = context
            TBTimer.shared.refreshSchedules()
            resolveDefaultScheduleName()
            TBTimer.shared.activeScheduleName = TBTimer.shared.defaultScheduleName
        } catch {
            print("TBSchedule bootstrap failed: \(error)")
        }
    }

    /// One-shot migration: read the old global `@AppStorage("workIntervalsInSet")`
    /// from `UserDefaults`, stamp it onto every seeded schedule that is
    /// still at the factory default of 4, then remove the legacy key so
    /// subsequent launches treat the field as schedule-owned.
    private static func migrateLegacyWorkIntervalsInSet(in context: ModelContext) throws {
        let key = "workIntervalsInSet"
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: key) != nil else { return }
        let legacy = defaults.integer(forKey: key)
        defaults.removeObject(forKey: key)
        guard legacy >= 1, legacy != 4 else { return }
        let schedules = try context.fetch(FetchDescriptor<TBSchedule>())
        for schedule in schedules where schedule.workIntervalsInSet == 4 {
            schedule.workIntervalsInSet = legacy
        }
        try context.save()
    }

    /// Picks a default schedule on first launch (or after a wipe). Prefers
    /// the canonical "Classic 25/5/15"; falls back to the first available
    /// preset. Subsequent launches with a user-chosen default are no-ops.
    private static func resolveDefaultScheduleName() {
        let timer = TBTimer.shared
        let names = timer.schedules.map(\.name)
        if !timer.defaultScheduleName.isEmpty, names.contains(timer.defaultScheduleName) {
            return
        }
        if names.contains(TBSchedule.startingDefaultName) {
            timer.defaultScheduleName = TBSchedule.startingDefaultName
        } else if let first = names.first {
            timer.defaultScheduleName = first
        }
    }

    var body: some Scene {
        Settings {}
    }
}

extension Notification.Name {
    /// Posted by BehaviorView's "Change" link to ask the Preferences root
    /// to switch the sidebar selection to Cadence. Decoupled via
    /// notification so BehaviorView does not need a binding to sidebar
    /// selection state.
    static let tbPrefsJumpToCadence = Notification.Name("tbPrefsJumpToCadence")
}

class TBStatusItem: NSObject, NSApplicationDelegate {
    private var popover = NSPopover()
    private var statusBarItem: NSStatusItem?
    private var preferencesWindow: NSWindow?
    static var shared: TBStatusItem!

    func applicationDidFinishLaunching(_: Notification) {
        let view = TBPopoverView()

        popover.behavior = .transient
        popover.contentViewController = NSViewController()
        popover.contentViewController?.view = NSHostingView(rootView: view)
        if let contentViewController = popover.contentViewController {
            popover.contentSize.height = contentViewController.view.intrinsicContentSize.height
            popover.contentSize.width = 240
        }

        statusBarItem = NSStatusBar.system.statusItem(
            withLength: NSStatusItem.variableLength
        )
        statusBarItem?.button?.imagePosition = .imageLeft
        setIcon(name: .idle)
        statusBarItem?.button?.action = #selector(TBStatusItem.togglePopover(_:))
    }

    func setTitle(title: String?) {
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineHeightMultiple = 0.9
        paragraphStyle.alignment = NSTextAlignment.center

        let attributedTitle = NSAttributedString(
            string: title != nil ? " \(title!)" : "",
            attributes: [
                NSAttributedString.Key.font: digitFont,
                NSAttributedString.Key.paragraphStyle: paragraphStyle
            ]
        )
        statusBarItem?.button?.attributedTitle = attributedTitle
    }

    func setIcon(name: NSImage.Name) {
        statusBarItem?.button?.image = NSImage(named: name)
    }

    func showPopover(_: AnyObject?) {
        if let button = statusBarItem?.button {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: NSRectEdge.minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    func closePopover(_ sender: AnyObject?) {
        popover.performClose(sender)
    }

    @objc func togglePopover(_ sender: AnyObject?) {
        if popover.isShown {
            closePopover(sender)
        } else {
            showPopover(sender)
        }
    }

    func showPreferences() {
        if preferencesWindow == nil {
            let hosting = NSHostingController(
                rootView: TBPreferencesView().environmentObject(TBTimer.shared)
            )
            let window = NSWindow(contentViewController: hosting)
            window.title = NSLocalizedString("TBPreferencesView.window.title",
                                             comment: "Preferences window title")
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            window.contentMinSize = NSSize(width: 720, height: 540)
            window.setContentSize(NSSize(width: 760, height: 600))
            window.setFrameAutosaveName("TBPreferencesWindow")
            window.isReleasedWhenClosed = false
            window.center()
            preferencesWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        preferencesWindow?.makeKeyAndOrderFront(nil)
    }
}
