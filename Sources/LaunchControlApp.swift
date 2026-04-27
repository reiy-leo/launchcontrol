import SwiftUI

// MARK: - Swipe-aware NSPanel

final class LaunchpadPanel: NSPanel {
    var onSwipeLeft: (() -> Void)?
    var onSwipeRight: (() -> Void)?
    private var swipeAccumulator: CGFloat = 0
    private let swipeThreshold: CGFloat = 20

    override func scrollWheel(with event: NSEvent) {
        if abs(event.scrollingDeltaX) > abs(event.scrollingDeltaY) * 0.5 {
            swipeAccumulator += event.scrollingDeltaX
            if swipeAccumulator < -swipeThreshold {
                swipeAccumulator = 0
                onSwipeLeft?()
            } else if swipeAccumulator > swipeThreshold {
                swipeAccumulator = 0
                onSwipeRight?()
            }
        }
        // Reset accumulator on momentum end or vertical scroll
        if event.phase == .ended || event.momentumPhase == .ended {
            swipeAccumulator = 0
        }
        super.scrollWheel(with: event)
    }
}

// MARK: - Window Controller

final class LaunchpadWindowController {
    static let shared = LaunchpadWindowController()
    private var panel: LaunchpadPanel?
    private var eventMonitor: Any?
    private var hostingView: NSHostingView<LaunchpadView>?
    let state = LaunchpadState()
    
    var isVisible: Bool {
        panel?.isVisible ?? false
    }

    func show() {
        state.load()

        guard let screen = NSScreen.main else { return }
        let screenFrame = screen.frame

        let panel = LaunchpadPanel(
            contentRect: screenFrame,
            styleMask: [.fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .statusBar + 1
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isMovableByWindowBackground = false
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = false

        panel.onSwipeLeft = { [weak self] in
            self?.changePage(-1)
        }
        panel.onSwipeRight = { [weak self] in
            self?.changePage(1)
        }

        let rootView = LaunchpadView(
            screenSize: screenFrame.size,
            state: state,
            onDismiss: { [weak self] in self?.hide() }
        )
        let hostingView = NSHostingView(rootView: rootView)
        hostingView.frame = screenFrame
        panel.contentView = hostingView
        self.hostingView = hostingView

        panel.makeKeyAndOrderFront(nil)
        self.panel = panel

        // Cmd+Q to dismiss, Cmd+F to focus search
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.modifierFlags.contains(.command) && event.charactersIgnoringModifiers == "q" {
                self?.hide()
                return nil
            }
            if event.modifierFlags.contains(.command) && event.charactersIgnoringModifiers == "f" {
                self?.hostingView?.rootView.focusSearch()
                return nil
            }
            // Arrow keys for page switching
            if event.keyCode == 123 { // left
                self?.changePage(-1)
                return nil
            }
            if event.keyCode == 124 { // right
                self?.changePage(1)
                return nil
            }
            return event
        }

        AppMonitorService.shared.start { [weak self] in
            DispatchQueue.main.async {
                self?.state.refreshApps()
            }
        }
    }

    func hide() {
        state.save()
        AppMonitorService.shared.stop()
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
        panel?.close()
        panel = nil
    }

    private func changePage(_ direction: Int) {
        let engine = GridPlacementEngine(
            columns: state.gridConfig.columns,
            rows: state.gridConfig.rows
        )
        let pages = engine.paginate(items: state.filteredItems)
        let next = state.currentPage + direction
        if next >= 0, next < pages.count {
            withAnimation(.easeInOut(duration: 0.25)) {
                state.currentPage = next
            }
        }
    }
}

// MARK: - App Entry

@main
struct LaunchControlApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate

    var body: some Scene {
        Settings {}
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            if let image = NSImage(systemSymbolName: "rocket", accessibilityDescription: "LaunchControl") {
                image.isTemplate = true
                button.image = image
            }
            button.action = #selector(toggle)
            button.target = self
            button.imagePosition = .imageOnly
        }
        statusItem = item
    }

    @objc private func toggle() {
        let wc = LaunchpadWindowController.shared
        if wc.state.currentPage >= 0 {
            if wc.isVisible {
                wc.hide()
            } else {
                wc.show()
            }
        } else {
            wc.show()
        }
    }
}
