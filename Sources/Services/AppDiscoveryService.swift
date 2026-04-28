import Foundation
import AppKit

final class AppDiscoveryService {
    static let shared = AppDiscoveryService()

    private let searchPaths: [String] = [
        "/Applications",
        ("~/Applications" as NSString).expandingTildeInPath,
        "/System/Applications",
        "/System/Applications/Utilities"
    ]

    func discoverApps() -> [AppEntry] {
        var apps: [AppEntry] = []
        var seen = Set<String>()

        for path in searchPaths {
            guard let contents = try? FileManager.default.contentsOfDirectory(
                at: URL(fileURLWithPath: path),
                includingPropertiesForKeys: nil,
                options: [.skipsHiddenFiles]
            ) else { 
                continue 
            }

            for url in contents where url.pathExtension == "app" {
                guard let bundle = Bundle(url: url),
                      let bundleID = bundle.bundleIdentifier,
                      !seen.contains(bundleID)
                else { continue }

                seen.insert(bundleID)

                // 尝试获取本地化的应用名称
                let localizedInfo = bundle.localizedInfoDictionary
                let name = (localizedInfo?["CFBundleDisplayName"] as? String)
                    ?? (localizedInfo?["CFBundleName"] as? String)
                    ?? (bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                    ?? (bundle.object(forInfoDictionaryKey: "CFBundleName") as? String)
                    ?? url.deletingPathExtension().lastPathComponent

                apps.append(AppEntry(
                    bundleIdentifier: bundleID,
                    displayName: name,
                    url: url
                ))
            }
        }

        return apps.sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }
}
