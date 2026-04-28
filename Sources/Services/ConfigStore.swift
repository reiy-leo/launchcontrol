import Foundation

// GridItemID 用于 manualOrder 中标识项目（文件夹用 UUID，应用用 bundleIdentifier）
enum GridItemID: Codable, Hashable {
    case folder(UUID)
    case app(String)  // bundleIdentifier
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let string = try container.decode(String.self)
        if string.hasPrefix("folder:") {
            let uuidString = String(string.dropFirst(7))
            if let uuid = UUID(uuidString: uuidString) {
                self = .folder(uuid)
                return
            }
        } else if string.hasPrefix("app:") {
            let bundleID = String(string.dropFirst(4))
            self = .app(bundleID)
            return
        }
        // 兼容旧格式：尝试解析为 UUID（旧版 manualOrder 可能直接存 UUID）
        if let uuid = UUID(uuidString: string) {
            self = .folder(uuid)  // 假设是文件夹 ID
            return
        }
        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid GridItemID: \(string)")
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .folder(let uuid):
            try container.encode("folder:\(uuid.uuidString)")
        case .app(let bundleID):
            try container.encode("app:\(bundleID)")
        }
    }
}

struct ConfigData: Codable {
    var gridConfig: GridLayoutConfig
    var folders: [Folder]
    var backgroundStyle: BackgroundStyle
    var appOrder: [String] // bundleIdentifiers in display order
    var manualOrder: [GridItemID] = [] // 手动排序顺序（folders + apps）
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
