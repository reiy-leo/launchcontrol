import Foundation

protocol GridPlacable: Identifiable, Hashable {
    var id: UUID { get }
    var displayName: String { get }
    var columnSpan: Int { get }
    var rowSpan: Int { get }
}

struct Folder: GridPlacable, Codable {
    let id: UUID
    var displayName: String
    var folderType: FolderType
    var items: [AppEntry]

    init(id: UUID = UUID(), displayName: String, folderType: FolderType, items: [AppEntry]) {
        self.id = id
        self.displayName = displayName
        self.folderType = folderType
        self.items = items
    }

    var columnSpan: Int {
        switch folderType {
        case .normal: return 1
        case .nineGrid: return 2
        case .fourGrid(.horizontal): return 2
        case .fourGrid(.vertical): return 1
        case .strip(.horizontal, let len): return len
        case .strip(.vertical, _): return 1
        }
    }

    var rowSpan: Int {
        switch folderType {
        case .normal: return 1
        case .nineGrid: return 2
        case .fourGrid(.horizontal): return 1
        case .fourGrid(.vertical): return 2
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
