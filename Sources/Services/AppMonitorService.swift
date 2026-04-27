import Foundation
import CoreServices

final class AppMonitorService {
    static let shared = AppMonitorService()

    private var streamRef: FSEventStreamRef?
    private var onChange: (() -> Void)?
    private var debounceTimer: Timer?

    private let watchedPaths: [String] = [
        "/Applications",
        ("~/Applications" as NSString).expandingTildeInPath
    ]

    func start(onChange: @escaping () -> Void) {
        self.onChange = onChange
        stop()

        var context = FSEventStreamContext(
            version: 0,
            info: Unmanaged.passUnretained(self).toOpaque(),
            retain: nil,
            release: nil,
            copyDescription: nil
        )

        let callback: FSEventStreamCallback = { _, clientInfo, numEvents, eventPaths, _, _ in
            let monitor = Unmanaged<AppMonitorService>.fromOpaque(clientInfo!).takeUnretainedValue()
            monitor.handleEvents()
        }

        let stream = FSEventStreamCreate(
            kCFAllocatorDefault,
            callback,
            &context,
            watchedPaths as CFArray,
            FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
            2.0, // latency in seconds
            FSEventStreamCreateFlags(kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagNoDefer)
        )

        guard let stream else { return }
        streamRef = stream

        FSEventStreamSetDispatchQueue(stream, DispatchQueue.main)
        FSEventStreamStart(stream)
    }

    func stop() {
        debounceTimer?.invalidate()
        debounceTimer = nil
        if let stream = streamRef {
            FSEventStreamStop(stream)
            FSEventStreamInvalidate(stream)
            FSEventStreamRelease(stream)
            streamRef = nil
        }
    }

    private func handleEvents() {
        debounceTimer?.invalidate()
        debounceTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: false) { [weak self] _ in
            self?.onChange?()
        }
    }

    deinit {
        stop()
    }
}
