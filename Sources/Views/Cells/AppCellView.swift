import SwiftUI
import UniformTypeIdentifiers

struct AppCellView: View {
    let app: AppEntry
    let appID: UUID
    let cellSize: CGFloat
    let onLaunch: () -> Void
    var onDropOnto: ((UUID) -> Void)? = nil
    var onDropOntoForFolder: ((UUID) -> Void)? = nil

    @State private var isDropTarget = false
    @State private var isHovering = false
    @State private var isShaking = false
    @State private var dropTimerTask: Task<Void, Never>?
    @State private var wasOptionPressedOnDrag = false

    var body: some View {
        VStack(spacing: 6) {
            Image(nsImage: IconCacheService.shared.icon(for: app.url, size: cellSize * 0.8))
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: cellSize * 0.8, height: cellSize * 0.8)
                .clipShape(RoundedRectangle(cornerRadius: cellSize * 0.18))
                .overlay(
                    RoundedRectangle(cornerRadius: cellSize * 0.18)
                        .strokeBorder(isDropTarget ? (wasOptionPressedOnDrag ? Color.accentColor : Color.blue) : .clear, lineWidth: isDropTarget ? 3 : 0)
                        .animation(.easeInOut(duration: 0.15), value: isDropTarget)
                )
                .shakeEffect(amount: 4, isActive: isShaking)

            Text(app.displayName)
                .font(.system(size: 13))
                .lineLimit(1)
                .truncationMode(.tail)
                .foregroundStyle(.white)
                .shadow(radius: 2)
        }
        .frame(width: cellSize, height: cellSize)
        .scaleEffect(isHovering ? 1.05 : 1.0)
        .animation(.easeOut(duration: 0.12), value: isHovering)
        .onTapGesture {
            isShaking = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                isShaking = false
            }
            onLaunch()
        }
        .onHover { hovering in
            isHovering = hovering
        }
        .onDrag {
            wasOptionPressedOnDrag = NSEvent.modifierFlags.contains(.option)
            return NSItemProvider(object: appID.uuidString as NSString)
        }
        .onDrop(of: [UTType.text], isTargeted: $isDropTarget) { providers in
            guard let provider = providers.first else { return false }
            provider.loadItem(forTypeIdentifier: UTType.text.identifier) { data, _ in
                let uuidStr: String?
                if let data = data as? Data {
                    uuidStr = String(data: data, encoding: .utf8)
                } else if let str = data as? String {
                    uuidStr = str
                } else if let str = data as? NSString {
                    uuidStr = str as String
                } else {
                    uuidStr = nil
                }
                if let uuidStr, let droppedID = UUID(uuidString: uuidStr), droppedID != appID {
                    DispatchQueue.main.async {
                        if wasOptionPressedOnDrag {
                            onDropOntoForFolder?(droppedID)
                        } else {
                            onDropOnto?(droppedID)
                        }
                    }
                }
            }
            return true
        }
    }
}
