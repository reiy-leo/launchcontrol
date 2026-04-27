import AppKit

final class IconCacheService {
    static let shared = IconCacheService()
    private var cache: [String: NSImage] = [:]
    private let lock = NSLock()

    func icon(for url: URL, size: CGFloat = 90) -> NSImage {
        let key = url.path + "@\(Int(size))"

        lock.lock()
        if let cached = cache[key] {
            lock.unlock()
            return cached
        }
        lock.unlock()

        let icon = NSWorkspace.shared.icon(forFile: url.path)
        let resized = resizeImage(icon, to: NSSize(width: size, height: size))

        lock.lock()
        cache[key] = resized
        lock.unlock()

        return resized
    }

    private func resizeImage(_ image: NSImage, to size: NSSize) -> NSImage {
        let resized = NSImage(size: size)
        resized.lockFocus()
        image.draw(in: NSRect(origin: .zero, size: size),
                   from: NSRect(origin: .zero, size: image.size),
                   operation: .copy,
                   fraction: 1.0)
        resized.unlockFocus()
        return resized
    }

    func clearCache() {
        lock.lock()
        cache.removeAll()
        lock.unlock()
    }
}
