import AppKit

final class AppLauncherService {
    static let shared = AppLauncherService()

    func launch(app: AppEntry, withoutBounce: Bool = false) {
        if withoutBounce {
            NSWorkspace.shared.open(app.url, configuration: NSWorkspace.OpenConfiguration())
        } else {
            NSWorkspace.shared.open(app.url)
        }
    }
}
