import Foundation
import SwiftUI

enum BackgroundStyle: String, CaseIterable, Codable {
    case frostedGlass = "Frosted Glass"
    case liquidGlass = "Liquid Glass"
}

final class LaunchpadState: ObservableObject {
    @Published var apps: [AppEntry] = []
    @Published var folders: [Folder] = []
    @Published var gridConfig = GridLayoutConfig()
    @Published var searchQuery: String = ""
    @Published var currentPage: Int = 0
    @Published var expandedFolder: Folder?
    @Published var isEditing: Bool = false
    @Published var backgroundStyle: BackgroundStyle = .frostedGlass

    // Computed: all grid items in order (folders + apps)
    var allItems: [AnyGridPlacable] {
        folders.map { AnyGridPlacable($0) } + apps.map { AnyGridPlacable($0) }
    }

    // Computed: filtered items matching search
    var filteredItems: [AnyGridPlacable] {
        if searchQuery.isEmpty { return allItems }
        return allItems.filter {
            $0.displayName.localizedCaseInsensitiveContains(searchQuery)
        }
    }

    // MARK: - Persistence

    func load() {
        guard let config = ConfigStore.shared.load() else { return }

        gridConfig = config.gridConfig
        backgroundStyle = config.backgroundStyle

        // Restore apps from system, match by bundleIdentifier
        let discovered = AppDiscoveryService.shared.discoverApps()
        let discoveredByID = Dictionary(uniqueKeysWithValues: discovered.map { ($0.bundleIdentifier, $0) })

        if !config.appOrder.isEmpty {
            // Use saved order
            apps = config.appOrder.compactMap { discoveredByID[$0] }
            // Append any new apps not in saved order
            let orderedIDs = Set(config.appOrder)
            let newApps = discovered.filter { !orderedIDs.contains($0.bundleIdentifier) }
            apps.append(contentsOf: newApps)
        } else {
            apps = discovered
        }

        // Restore folders
        folders = config.folders
    }

    func save() {
        let config = ConfigData(
            gridConfig: gridConfig,
            folders: folders,
            backgroundStyle: backgroundStyle,
            appOrder: apps.map(\.bundleIdentifier)
        )
        ConfigStore.shared.save(config)
    }

    func createFolder(name: String, folderType: FolderType, items: [AppEntry]) {
        let folder = Folder(displayName: name, folderType: folderType, items: items)
        folders.append(folder)
        let itemIDs = Set(items.map(\.id))
        apps.removeAll { itemIDs.contains($0.id) }
        save()
    }

    func addAppToFolder(app: AppEntry, folderID: UUID) {
        guard let index = folders.firstIndex(where: { $0.id == folderID }) else { return }
        var folder = folders[index]
        folder.items.append(app)
        folders[index] = folder  // 重新赋值以触发 @Published
        apps.removeAll { $0.id == app.id }
        save()
    }

    func dissolveFolder(_ folder: Folder) {
        apps.append(contentsOf: folder.items)
        folders.removeAll { $0.id == folder.id }
        save()
    }

    func shuffleFolder(_ folderID: UUID) {
        guard let index = folders.firstIndex(where: { $0.id == folderID }) else { return }
        var folder = folders[index]
        folder.items.shuffle()
        folders[index] = folder  // 重新赋值以触发 @Published
        save()
    }

    func resizeStripFolder(folderID: UUID, newLength: Int) {
        guard let index = folders.firstIndex(where: { $0.id == folderID }) else { return }
        let clamped = max(1, min(gridConfig.columns, newLength))
        var folder = folders[index]
        switch folder.folderType {
        case .strip(let orientation, _):
            folder.folderType = .strip(orientation: orientation, length: clamped)
            folders[index] = folder  // 重新赋值以触发 @Published
        default: break
        }
        save()
    }

    func toggleStripOrientation(folderID: UUID) {
        guard let index = folders.firstIndex(where: { $0.id == folderID }) else { return }
        var folder = folders[index]
        switch folder.folderType {
        case .strip(let orientation, let length):
            let newOrientation: StripOrientation = orientation == .horizontal ? .vertical : .horizontal
            folder.folderType = .strip(orientation: newOrientation, length: length)
            folders[index] = folder  // 重新赋值以触发 @Published
        default: break
        }
        save()
    }

    func reorderItem(draggedID: UUID, onto targetID: UUID) {
        guard draggedID != targetID else { return }
        let draggedIsFolder = folders.contains(where: { $0.id == draggedID })
        let targetIsFolder = folders.contains(where: { $0.id == targetID })

        if draggedIsFolder, targetIsFolder,
           let fromIdx = folders.firstIndex(where: { $0.id == draggedID }),
           let toIdx = folders.firstIndex(where: { $0.id == targetID }) {
            let folder = folders.remove(at: fromIdx)
            folders.insert(folder, at: toIdx)
            save()
        } else if !draggedIsFolder, !targetIsFolder,
                  let fromIdx = apps.firstIndex(where: { $0.id == draggedID }),
                  let toIdx = apps.firstIndex(where: { $0.id == targetID }) {
            let app = apps.remove(at: fromIdx)
            apps.insert(app, at: toIdx)
            save()
        }
        // Cross-type reordering (folder↔app) skipped — folders always precede apps
    }

    /// Re-scan Applications directories and update app list while preserving order
    func refreshApps() {
        let discovered = AppDiscoveryService.shared.discoverApps()
        let discoveredByID = Dictionary(uniqueKeysWithValues: discovered.map { ($0.bundleIdentifier, $0) })
        let currentIDs = Set(apps.map(\.bundleIdentifier))
        let newIDs = Set(discovered.map(\.bundleIdentifier))

        guard currentIDs != newIDs else { return }

        // Preserve existing order, update URLs, remove uninstalled
        var updated: [AppEntry] = []
        var used = Set<String>()
        for app in apps {
            if let fresh = discoveredByID[app.bundleIdentifier] {
                updated.append(fresh)
                used.insert(app.bundleIdentifier)
            }
        }
        // Append newly installed apps
        for app in discovered where !used.contains(app.bundleIdentifier) {
            updated.append(app)
        }

        apps = updated
        save()
    }
}
