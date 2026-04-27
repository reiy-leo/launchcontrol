import SwiftUI
import UniformTypeIdentifiers

enum EdgeDirection {
    case left, right
}

struct EdgeDropZoneView: View {
    let direction: EdgeDirection
    let currentPage: Int
    let totalPages: Int
    let onSwitch: () -> Void

    @State private var isTargeted = false
    @State private var timerTask: Task<Void, Never>?

    private var canSwitch: Bool {
        switch direction {
        case .left: return currentPage > 0
        case .right: return currentPage < totalPages - 1
        }
    }

    var body: some View {
        Rectangle()
            .fill(isTargeted && canSwitch ? Color.white.opacity(0.08) : .clear)
            .frame(width: 80)
            .overlay(alignment: direction == .left ? .leading : .trailing) {
                if isTargeted && canSwitch {
                    Image(systemName: direction == .left ? "chevron.left" : "chevron.right")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(.white.opacity(0.5))
                        .padding(.horizontal, 20)
                }
            }
            .onDrop(of: [UTType.text], isTargeted: $isTargeted) { _ in
                timerTask?.cancel()
                return false
            }
            .onChange(of: isTargeted) { _, newValue in
                timerTask?.cancel()
                if newValue && canSwitch {
                    timerTask = Task {
                        try? await Task.sleep(for: .seconds(2))
                        guard !Task.isCancelled else { return }
                        await MainActor.run {
                            onSwitch()
                        }
                    }
                }
            }
    }
}
