import Foundation

struct AppEntry: Identifiable, Hashable, Codable {
    let id: UUID
    let bundleIdentifier: String
    let displayName: String
    let url: URL

    init(id: UUID = UUID(), bundleIdentifier: String, displayName: String, url: URL) {
        self.id = id
        self.bundleIdentifier = bundleIdentifier
        self.displayName = displayName
        self.url = url
    }

    static func == (lhs: AppEntry, rhs: AppEntry) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
