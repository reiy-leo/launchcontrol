import Foundation
import SwiftUI

enum BackgroundStyle: String, CaseIterable, Codable {
    case frostedGlass = "Frosted Glass"
    case liquidGlass = "Liquid Glass"
}

final class LaunchpadState: ObservableObject {
    @Published var apps: [AppEntry] = [] {
        didSet { invalidateCache() }
    }
    @Published var folders: [Folder] = [] {
        didSet { invalidateCache() }
    }
    @Published var gridConfig = GridLayoutConfig()
    @Published var searchQuery: String = "" {
        didSet { invalidateCache() }
    }
    @Published var currentPage: Int = 0
    @Published var expandedFolder: Folder?
    @Published var isEditing: Bool = false
    @Published var backgroundStyle: BackgroundStyle = .frostedGlass
    var manualOrder: [GridItemID] = [] { // 手动排序顺序（folders + apps）
        didSet { invalidateCache() }
    }
    
    // 缓存：避免重复计算
    private var cachedAllItems: [AnyGridPlacable]?
    private var cachedFilteredItems: [AnyGridPlacable]?
    private var cachedPages: [GridPlacementEngine.PageResult]?
    
    func invalidateCache() {
        cachedAllItems = nil
        cachedFilteredItems = nil
        cachedPages = nil
    }
    
    // Computed: all grid items in order (folders + apps)
    var allItems: [AnyGridPlacable] {
        if let cached = cachedAllItems { return cached }
        let items: [AnyGridPlacable] = {
            if !manualOrder.isEmpty {
                // 使用 manualOrder 自定义顺序
                let folderMap = Dictionary(uniqueKeysWithValues: folders.map { ($0.id, $0) })
                let appMap = Dictionary(uniqueKeysWithValues: apps.map { ($0.bundleIdentifier, $0) })
                let result = manualOrder.compactMap { id in
                    switch id {
                    case .folder(let uuid):
                        if let folder = folderMap[uuid] {
                            return AnyGridPlacable(folder)
                        }
                    case .app(let bundleID):
                        if let app = appMap[bundleID] {
                            return AnyGridPlacable(app)
                        }
                    }
                    return nil
                }
                // 如果所有项目都被过滤掉了（manualOrder 无效），回退到默认顺序
                if !result.isEmpty {
                    return result
                }
            }
            // 默认顺序：folders 在前，apps 在后
            return folders.map { AnyGridPlacable($0) } + apps.map { AnyGridPlacable($0) }
        }()
        cachedAllItems = items
        cachedFilteredItems = nil // 使 filteredItems 缓存失效
        return items
    }
    
    // Computed: filtered items matching search
    var filteredItems: [AnyGridPlacable] {
        if let cached = cachedFilteredItems { return cached }
        let items: [AnyGridPlacable] = {
            if searchQuery.isEmpty { return allItems }
            return allItems.filter {
                $0.displayName.localizedCaseInsensitiveContains(searchQuery)
            }
        }()
        cachedFilteredItems = items
        cachedPages = nil // 使 pages 缓存失效
        return items
    }
    
    // MARK: - Persistence

    func load() {
        // Always discover apps from system
        let discovered = AppDiscoveryService.shared.discoverApps()
        
        guard let config = ConfigStore.shared.load() else {
            // No config exists, use discovered apps and default settings
            apps = discovered
            folders = []
            manualOrder = []
            return
        }

        gridConfig = config.gridConfig
        backgroundStyle = config.backgroundStyle

        // Restore apps from system, match by bundleIdentifier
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
        
        // 初始化 manualOrder
        if config.manualOrder.isEmpty {
            // 旧配置没有 manualOrder，创建新的
            manualOrder = folders.map { GridItemID.folder($0.id) } + apps.map { GridItemID.app($0.bundleIdentifier) }
        } else {
            // 验证 config.manualOrder，只保留有效的 ID
            let folderIDSet = Set(folders.map(\.id))
            let appIDSet = Set(apps.map(\.bundleIdentifier))
            
            var validatedOrder: [GridItemID] = []
            for itemID in config.manualOrder {
                switch itemID {
                case .folder(let uuid):
                    if folderIDSet.contains(uuid) {
                        validatedOrder.append(itemID)
                    }
                case .app(let bundleID):
                    if appIDSet.contains(bundleID) {
                        validatedOrder.append(itemID)
                    }
                }
            }
            
            // 添加新增的文件夹和应用
            let validatedSet = Set(validatedOrder)
            for folder in folders where !validatedSet.contains(.folder(folder.id)) {
                validatedOrder.append(.folder(folder.id))
            }
            for app in apps where !validatedSet.contains(.app(app.bundleIdentifier)) {
                validatedOrder.append(.app(app.bundleIdentifier))
            }
            
            manualOrder = validatedOrder
        }
    }

    func save() {
        let config = ConfigData(
            gridConfig: gridConfig,
            folders: folders,
            backgroundStyle: backgroundStyle,
            appOrder: apps.map(\.bundleIdentifier),
            manualOrder: manualOrder  // 已经是正确的 GridItemID 类型
        )
        ConfigStore.shared.save(config)
    }

    func createFolder(name: String, folderType: FolderType, items: [AppEntry]) {
        let folder = Folder(displayName: name, folderType: folderType, items: items)
        folders.append(folder)
        
        let itemBundleIDs = Set(items.map(\.bundleIdentifier))
        apps.removeAll { itemBundleIDs.contains($0.bundleIdentifier) }
        
        // Update manualOrder
        let folderItemID = GridItemID.folder(folder.id)
        
        if !manualOrder.isEmpty {
            var newManualOrder: [GridItemID] = []
            var folderInserted = false
            for itemID in manualOrder {
                if case .app(let bundleID) = itemID, itemBundleIDs.contains(bundleID) {
                    if !folderInserted {
                        newManualOrder.append(folderItemID)
                        folderInserted = true
                    }
                    // Skip the app - don't append it
                    continue
                }
                newManualOrder.append(itemID)
            }
            if !folderInserted {
                newManualOrder.append(folderItemID)
            }
            manualOrder = newManualOrder
        }
        
        save()
    }

    func addAppToFolder(app: AppEntry, folderID: UUID) {
        guard let index = folders.firstIndex(where: { $0.id == folderID }) else { return }
        var folder = folders[index]
        folder.items.append(app)
        folders[index] = folder  // 重新赋值以触发 @Published
        apps.removeAll { $0.bundleIdentifier == app.bundleIdentifier }
        
        // Update manualOrder - remove the app
        let appItemID = GridItemID.app(app.bundleIdentifier)
        manualOrder.removeAll { $0 == appItemID }
        
        save()
    }

    func dissolveFolder(_ folder: Folder) {
        let folderPosition = manualOrder.firstIndex { $0 == .folder(folder.id) }
        folders.removeAll { $0.id == folder.id }
        
        // Add apps back to manualOrder at the folder's position
        let appItemIDs = folder.items.map { GridItemID.app($0.bundleIdentifier) }
        if !manualOrder.isEmpty, let insertIndex = folderPosition {
            manualOrder.insert(contentsOf: appItemIDs, at: insertIndex)
        } else {
            manualOrder.append(contentsOf: appItemIDs)
        }
        
        apps.append(contentsOf: folder.items)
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
        
        // 确定 draggedID 和 targetID 是文件夹还是应用
        let folderIDSet = Set(folders.map(\.id))
        
        func toGridItemID(_ uuid: UUID) -> GridItemID {
            if folderIDSet.contains(uuid) {
                return .folder(uuid)
            } else {
                // 是应用，需要找到它的 bundleIdentifier
                if let app = apps.first(where: { $0.id == uuid }) {
                    return .app(app.bundleIdentifier)
                }
                // 找不到，返回 .folder(uuid) 作为 fallback
                return .folder(uuid)
            }
        }
        
        let draggedItemID = toGridItemID(draggedID)
        let targetItemID = toGridItemID(targetID)
        
        // 初始化 manualOrder 如果为空
        if manualOrder.isEmpty {
            manualOrder = folders.map { GridItemID.folder($0.id) } + apps.map { GridItemID.app($0.bundleIdentifier) }
        }
        
        guard let fromIdx = manualOrder.firstIndex(of: draggedItemID),
              let toIdx = manualOrder.firstIndex(of: targetItemID) else {
            // 如果找不到，重新初始化
            manualOrder = folders.map { GridItemID.folder($0.id) } + apps.map { GridItemID.app($0.bundleIdentifier) }
            return
        }
        
        // 从 manualOrder 中移除并插入
        manualOrder.remove(at: fromIdx)
        manualOrder.insert(draggedItemID, at: toIdx)
        
        // 同步到 folders 和 apps 数组
        let folderMap = Dictionary(uniqueKeysWithValues: folders.map { ($0.id, $0) })
        let appMap = Dictionary(uniqueKeysWithValues: apps.map { ($0.bundleIdentifier, $0) })
        
        var newFolders: [Folder] = []
        var newApps: [AppEntry] = []
        
        for itemID in manualOrder {
            switch itemID {
            case .folder(let uuid):
                if let folder = folderMap[uuid] {
                    newFolders.append(folder)
                }
            case .app(let bundleID):
                if let app = appMap[bundleID] {
                    newApps.append(app)
                }
            }
        }
        
        folders = newFolders
        apps = newApps
        
        save()
    }

    // 获取分页结果（带缓存）
    func getPages() -> [GridPlacementEngine.PageResult] {
        if let cached = cachedPages { return cached }
        let engine = GridPlacementEngine(
            columns: gridConfig.columns,
            rows: gridConfig.rows
        )
        let pages = engine.paginate(items: filteredItems)
        cachedPages = pages
        return pages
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
