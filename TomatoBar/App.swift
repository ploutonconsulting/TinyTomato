import SwiftUI
import LaunchAtLogin

extension NSImage.Name {
    static let idle = Self("BarIconIdle")
    static let work = Self("BarIconWork")
    static let shortRest = Self("BarIconShortRest")
    static let longRest = Self("BarIconLongRest")
}

extension Color {
    static let tbTomato = Color(red: 0xE8 / 255.0, green: 0x4B / 255.0, blue: 0x36 / 255.0)
    static let tbLabelSub = Color(red: 0x86 / 255.0, green: 0x86 / 255.0, blue: 0x8B / 255.0)
}

private let digitFont = NSFont.monospacedDigitSystemFont(ofSize: 0, weight: .regular)

struct TBPreferencesView: View {
    @EnvironmentObject var timer: TBTimer

    var body: some View {
        TabView {
            IntervalsView()
                .environmentObject(timer)
                .tabItem {
                    Label(
                        NSLocalizedString("TBPreferencesView.intervals.tab", comment: "Intervals tab"),
                        systemImage: "clock"
                    )
                }
            SettingsView()
                .environmentObject(timer)
                .tabItem {
                    Label(
                        NSLocalizedString("TBPreferencesView.settings.tab", comment: "Settings tab"),
                        systemImage: "gearshape"
                    )
                }
            SoundsView()
                .environmentObject(timer.player)
                .tabItem {
                    Label(
                        NSLocalizedString("TBPreferencesView.sounds.tab", comment: "Sounds tab"),
                        systemImage: "speaker.wave.2"
                    )
                }
        }
        .tint(.tbTomato)
        .padding(.top, 12)
        .frame(width: 540, height: 600)
    }
}

@main
struct TBApp: App {
    @NSApplicationDelegateAdaptor(TBStatusItem.self) var appDelegate

    init() {
        TBStatusItem.shared = appDelegate
        logger.append(event: TBLogEventAppStart())
    }

    var body: some Scene {
        Settings {}
    }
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
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.isReleasedWhenClosed = false
            window.center()
            preferencesWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        preferencesWindow?.makeKeyAndOrderFront(nil)
    }
}
