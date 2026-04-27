import SwiftUI
import UniformTypeIdentifiers

struct NormalFolderCellView: View {
    let folder: Folder
    let cellSize: CGFloat
    let cellSpacing: CGFloat
    let onTap: () -> Void
    var onDrop: ((UUID) -> Void)? = nil

    @State private var isDropTarget = false
    @State private var isHovered = false

    var body: some View {
        let iconSize = cellSize * 0.65  // 比普通应用图标小一些
        let cornerRadius = iconSize * 0.10
        let miniIconSize = (iconSize - 16) / 3  // 增加内边距，使内部图标更小
        let items = Array(folder.items.prefix(9))

        VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(.ultraThinMaterial)
                    .frame(width: iconSize, height: iconSize)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius)
                            .strokeBorder(Color.accentColor, lineWidth: isDropTarget ? 3 : 0)
                    )

                LazyVGrid(columns: Array(repeating: GridItem(.fixed(miniIconSize), spacing: 3), count: 3), spacing: 3) {
                    ForEach(0..<9, id: \.self) { index in
                        if index < items.count {
                            Image(nsImage: IconCacheService.shared.icon(for: items[index].url, size: miniIconSize))
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: miniIconSize, height: miniIconSize)
                                .clipShape(RoundedRectangle(cornerRadius: miniIconSize * 0.2))
                        } else {
                            Color.clear
                                .frame(width: miniIconSize, height: miniIconSize)
                        }
                    }
                }
                .frame(width: iconSize - 12, height: iconSize - 12)  // 增加内边距
            }

            Text(folder.displayName)
                .font(.system(size: 11))
                .lineLimit(1)
                .truncationMode(.tail)
                .foregroundStyle(.white)
                .shadow(radius: 2)
        }
        .frame(width: cellSize, height: cellSize)
        .scaleEffect(isHovered ? 1.05 : 1.0)
        .animation(.easeOut(duration: 0.12), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
        .onTapGesture {
            onTap()
        }
        .onDrag {
            NSItemProvider(object: folder.id.uuidString as NSString)
        }
        .onDrop(of: [UTType.text], isTargeted: $isDropTarget) { providers in
            guard let onDrop, let provider = providers.first else { return false }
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
                if let uuidStr, let droppedID = UUID(uuidString: uuidStr) {
                    DispatchQueue.main.async {
                        onDrop(droppedID)
                    }
                }
            }
            return true
        }
    }
}
