import SwiftUI
import AppKit
import ServiceManagement

// MARK: - Swipe-aware NSPanel

final class LaunchpadPanel: NSPanel {
    var onSwipeLeft: (() -> Void)?
    var onSwipeRight: (() -> Void)?
    private var swipeAccumulator: CGFloat = 0
    private let swipeThreshold: CGFloat = 50   // 增大阈值，防止一次滑动触发两次
    private var lastSwipeTime: TimeInterval = 0
    private let swipeCooldown: TimeInterval = 0.8 // 延长冷却时间

    override func scrollWheel(with event: NSEvent) {
        let currentTime = Date().timeIntervalSince1970
        if currentTime - lastSwipeTime < swipeCooldown { return }

        // 检测水平滑动（支持触控板和妙控鼠标）
        // scrollingDeltaX：左滑为负，右滑为正
        if abs(event.scrollingDeltaX) > abs(event.scrollingDeltaY) * 0.5 {
            swipeAccumulator += event.scrollingDeltaX

            // 左滑 → 上一页
            if swipeAccumulator < -swipeThreshold {
                swipeAccumulator = 0
                lastSwipeTime = currentTime
                onSwipeLeft?()
            }
            // 右滑 → 下一页
            else if swipeAccumulator > swipeThreshold {
                swipeAccumulator = 0
                lastSwipeTime = currentTime
                onSwipeRight?()
            }
        }

        // 手势结束后重置累加器
        let phase = event.phase
        let momentum = event.momentumPhase
        if phase == .ended || phase == .cancelled || momentum == .ended || momentum == .cancelled {
            swipeAccumulator = 0
        }
    }
}

// MARK: - Window Controller

final class LaunchpadWindowController {
    static let shared = LaunchpadWindowController()
    private var panel: LaunchpadPanel?
    private var eventMonitor: Any?
    private var hostingView: NSHostingView<LaunchpadView>?
    let state = LaunchpadState()
    private var isChangingPage = false
    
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

        // 反转滑动方向：左滑=上一页，右滑=下一页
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
        // 防止动画期间重复触发
        guard !isChangingPage else { return }
        isChangingPage = true

        let engine = GridPlacementEngine(
            columns: state.gridConfig.columns,
            rows: state.gridConfig.rows
        )
        let pages = engine.paginate(items: state.filteredItems)
        let next = state.currentPage + direction
        guard next >= 0, next < pages.count else {
            isChangingPage = false
            return
        }

        withAnimation(.easeInOut(duration: 0.2)) {
            state.currentPage = next
        }

        // 动画结束后重置标志
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            self.isChangingPage = false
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
    private var launchAtLoginMenuItem: NSMenuItem!
    private var shortcutsWindow: NSWindow?
    private var contextMenu: NSMenu!

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 确保应用以菜单栏助手模式运行
        NSApp.setActivationPolicy(.accessory)
        print("DEBUG: applicationDidFinishLaunching called")
        
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        
        if let button = item.button {
            print("DEBUG: Status item button created successfully")
            // 使用 bundle 中的 AppIcon.icns 作为菜单栏图标
            if let image = NSImage(named: "AppIcon") {
                image.isTemplate = false
                button.image = image
                print("DEBUG: Image set successfully from bundle")
            } else {
                // 备用方案：使用系统符号
                if let image = NSImage(systemSymbolName: "rocket", accessibilityDescription: "LaunchControl") {
                    image.isTemplate = true
                    button.image = image
                    print("DEBUG: Image set successfully from system symbol")
                } else {
                    print("ERROR: Failed to create image from both bundle and system symbol")
                }
            }
            button.image?.size = NSSize(width: 18, height: 18)
            button.action = #selector(toggle)
            button.target = self
            // 同时接收左键和右键事件
            button.sendAction(on: [.leftMouseDown, .rightMouseDown])
            print("DEBUG: Button action set")
        } else {
            print("ERROR: Failed to get status item button")
        }
        
        statusItem = item
        setupMenu()
        print("DEBUG: Menu setup completed")
        
        // 启动时自动显示启动台
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            LaunchpadWindowController.shared.show()
        }
    }

    private func setupMenu() {
        contextMenu = NSMenu()

        // Show Launchpad
        let showItem = NSMenuItem(title: L("menubar.show_launchpad"), action: #selector(toggle), keyEquivalent: "")
        showItem.image = NSImage(systemSymbolName: "square.grid.3x3", accessibilityDescription: nil)
        contextMenu.addItem(showItem)

        contextMenu.addItem(NSMenuItem.separator())

        // Launch at Login
        launchAtLoginMenuItem = NSMenuItem(title: L("menubar.launch_at_login"), action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        launchAtLoginMenuItem.state = isLaunchAtLoginEnabled() ? .on : .off
        launchAtLoginMenuItem.image = NSImage(systemSymbolName: "power", accessibilityDescription: nil)
        contextMenu.addItem(launchAtLoginMenuItem)

        contextMenu.addItem(NSMenuItem.separator())

        // Keyboard Shortcuts
        let shortcutsItem = NSMenuItem(title: L("menubar.keyboard_shortcuts"), action: #selector(showKeyboardShortcuts), keyEquivalent: "")
        shortcutsItem.image = NSImage(systemSymbolName: "keyboard", accessibilityDescription: nil)
        contextMenu.addItem(shortcutsItem)

        contextMenu.addItem(NSMenuItem.separator())

        // Settings
        let settingsItem = NSMenuItem(title: L("menubar.settings"), action: #selector(showSettings), keyEquivalent: ",")
        settingsItem.image = NSImage(systemSymbolName: "gear", accessibilityDescription: nil)
        contextMenu.addItem(settingsItem)

        // About
        let aboutItem = NSMenuItem(title: L("menubar.about"), action: #selector(showAbout), keyEquivalent: "")
        aboutItem.image = NSImage(systemSymbolName: "info.circle", accessibilityDescription: nil)
        contextMenu.addItem(aboutItem)

        contextMenu.addItem(NSMenuItem.separator())

        // Quit
        let quitItem = NSMenuItem(title: L("menubar.quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quitItem.image = NSImage(systemSymbolName: "power", accessibilityDescription: nil)
        contextMenu.addItem(quitItem)
    }
    
    private func showContextMenu() {
        if let button = statusItem.button {
            // 获取按钮在屏幕上的绝对坐标
            let buttonGlobalPoint = button.window?.convertPoint(toScreen: NSPoint(x: 0, y: button.frame.origin.y)) ?? .zero
            
            // 在按钮正下方显示菜单（macOS 标准行为）
            let menuLocation = NSPoint(x: buttonGlobalPoint.x, y: buttonGlobalPoint.y)
            contextMenu.popUp(positioning: nil, at: menuLocation, in: nil)
        }
    }

    @objc private func toggle() {
        // 检查是哪个鼠标按钮被点击
        let event = NSApp.currentEvent
        if event?.type == .rightMouseDown {
            // 右键：显示上下文菜单
            showContextMenu()
        } else {
            // 左键：切换启动台显示/隐藏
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

    @objc private func showSettings() {
        let settingsWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 200),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        settingsWindow.title = L("settings.title")
        settingsWindow.center()

        let settingsView = SettingsView(onClose: {
            settingsWindow.close()
        })
        let hostingView = NSHostingView(rootView: settingsView)
        settingsWindow.contentView = hostingView

        settingsWindow.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        statusItem.menu?.cancelTracking()
    }

    @objc private func showAbout() {
        let aboutWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 260),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        aboutWindow.title = L("menubar.about")
        aboutWindow.center()
        
        let aboutView = AboutView(onClose: {
            aboutWindow.close()
        })
        let hostingView = NSHostingView(rootView: aboutView)
        aboutWindow.contentView = hostingView
        
        aboutWindow.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        
        statusItem.menu?.cancelTracking()
    }

    @objc private func toggleLaunchAtLogin() {
        let isEnabled = isLaunchAtLoginEnabled()
        if isEnabled {
            removeLaunchAtLogin()
            launchAtLoginMenuItem.state = .off
        } else {
            addLaunchAtLogin()
            launchAtLoginMenuItem.state = .on
        }
        statusItem.menu?.cancelTracking()
    }

    @objc private func showKeyboardShortcuts() {
        if shortcutsWindow == nil {
            let view = KeyboardShortcutsView(onClose: { [weak self] in
                self?.shortcutsWindow?.close()
                self?.shortcutsWindow = nil
            })
            let hostingView = NSHostingView(rootView: view)
            hostingView.frame = NSRect(x: 0, y: 0, width: 400, height: 300)

            shortcutsWindow = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            shortcutsWindow?.title = L("menubar.keyboard_shortcuts")
            shortcutsWindow?.contentView = hostingView
            shortcutsWindow?.center()
        }
        shortcutsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        statusItem.menu?.cancelTracking()
    }

    // MARK: - Launch at Login

    private func isLaunchAtLoginEnabled() -> Bool {
        let service = SMAppService.mainApp
        return service.status == .enabled
    }

    private func addLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            try service.register()
        } catch {
            print("Failed to register launch at login: \(error)")
        }
    }

    private func removeLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            try service.unregister()
        } catch {
            print("Failed to unregister launch at login: \(error)")
        }
    }
}
