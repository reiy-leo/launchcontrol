import Foundation

struct ConfigData: Codable {
    var gridConfig: GridLayoutConfig
    var folders: [Folder]
    var backgroundStyle: BackgroundStyle
    var appOrder: [String] // bundleIdentifiers in display order
}

final class ConfigStore {
    static let shared = ConfigStore()

    private let bundleID = "app.reigh.launch-control"

    private var supportDir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent(bundleID, isDirectory: true)
    }

    private var configFile: URL {
        supportDir.appendingPathComponent("config.json")
    }

    func load() -> ConfigData? {
        guard FileManager.default.fileExists(atPath: configFile.path) else { return nil }
        guard let data = try? Data(contentsOf: configFile) else { return nil }
        return try? JSONDecoder().decode(ConfigData.self, from: data)
    }

    func save(_ config: ConfigData) {
        ensureDirectory()
        guard let data = try? JSONEncoder().encode(config) else { return }
        try? data.write(to: configFile, options: .atomic)
    }

    private func ensureDirectory() {
        try? FileManager.default.createDirectory(at: supportDir, withIntermediateDirectories: true)
    }

    var directoryPath: String { supportDir.path }
}
