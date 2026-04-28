import Foundation

protocol GridPlacable: Identifiable, Hashable {
    var id: UUID { get }
    var displayName: String { get }
    var columnSpan: Int { get }
    var rowSpan: Int { get }
}

struct Folder: GridPlacable, Codable {
    let id: UUID
    private var localizedNames: [String: String] = [:]
    var folderType: FolderType
    var items: [AppEntry]

    init(id: UUID = UUID(), displayName: String, folderType: FolderType, items: [AppEntry]) {
        self.id = id
        self.folderType = folderType
        self.items = items
        // 设置当前语言的名称
        setLocalizedName(displayName)
    }
    
    // 获取当前语言的名称
    var displayName: String {
        let locale = NSLocale.current.languageCode ?? "en"
        let region = NSLocale.current.regionCode ?? ""
        let localeKey = "\(locale)-\(region)"  // 例如 "zh-CN"
        
        // 优先使用完整的语言-地区代码
        if let name = localizedNames[localeKey] {
            return name
        }
        // 然后使用语言代码
        if let name = localizedNames[locale] {
            return name
        }
        // 最后使用英文作为后备
        return localizedNames["en"] ?? "Folder"
    }
    
    // 设置当前语言的名称
    mutating func setLocalizedName(_ name: String) {
        let locale = NSLocale.current.languageCode ?? "en"
        let region = NSLocale.current.regionCode ?? ""
        let localeKey = "\(locale)-\(region)"  // 例如 "zh-CN"
        
        localizedNames[localeKey] = name
        
        // 如果是英文，也设置到 "en" 键
        if locale == "en" {
            localizedNames["en"] = name
        }
    }
    
    // 获取所有本地化名称
    func getAllLocalizedNames() -> [String: String] {
        return localizedNames
    }
    
    // 设置指定语言的名称
    mutating func setLocalizedName(_ name: String, forLanguage language: String) {
        localizedNames[language] = name
    }

    var columnSpan: Int {
        switch folderType {
        case .normal: return 1
        case .nineGrid: return 2
        case .fourGrid(_): return 2  // 四宫格始终占用2列
        case .strip(.horizontal, let len): return len
        case .strip(.vertical, _): return 1
        }
    }

    var rowSpan: Int {
        switch folderType {
        case .normal: return 1
        case .nineGrid: return 2
        case .fourGrid(_): return 2  // 四宫格始终占用2行（共4个图标位置）
        case .strip(.horizontal, _): return 1
        case .strip(.vertical, let len): return len
        }
    }
    
    var debugTypeInfo: String {
        switch folderType {
        case .normal: return "normal (1x1)"
        case .nineGrid: return "nineGrid (2x2)"
        case .fourGrid(let o): return "fourGrid (\(o == .horizontal ? "2x1" : "1x2"))"
        case .strip(let o, let len): return "strip (\(o == .horizontal ? "h" : "v")-\(len))"
        }
    }

    static func == (lhs: Folder, rhs: Folder) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// Type-erased wrapper for heterogeneous grid items
struct AnyGridPlacable: GridPlacable {
    let id: UUID
    let displayName: String
    let columnSpan: Int
    let rowSpan: Int
    let wrappedValue: Any

    init(_ item: AppEntry) {
        self.id = item.id
        self.displayName = item.displayName
        self.columnSpan = 1
        self.rowSpan = 1
        self.wrappedValue = item
    }

    init(_ item: Folder) {
        self.id = item.id
        self.displayName = item.displayName
        self.columnSpan = item.columnSpan
        self.rowSpan = item.rowSpan
        self.wrappedValue = item
    }

    static func == (lhs: AnyGridPlacable, rhs: AnyGridPlacable) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    var asApp: AppEntry? { wrappedValue as? AppEntry }
    var asFolder: Folder? { wrappedValue as? Folder }
}
