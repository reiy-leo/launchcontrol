import SwiftUI
import UniformTypeIdentifiers

struct StripFolderCellView: View {
    let folder: Folder
    let cellSize: CGFloat
    let totalWidth: CGFloat
    let totalHeight: CGFloat
    let cellSpacing: CGFloat
    var onDrop: ((UUID) -> Void)? = nil
    var onResize: ((Int) -> Void)? = nil
    var onFolderTap: (() -> Void)? = nil

    @State private var isHovered = false
    @State private var isDropTarget = false

    private var isHorizontal: Bool {
        if case .strip(.horizontal, _) = folder.folderType { return true }
        return false
    }

    private var currentLength: Int {
        if case .strip(_, let len) = folder.folderType { return len }
        return 3
    }

    var body: some View {
        let iconSize = cellSize * 0.8
        let items = folder.items
        let pad = cellSpacing / 2
        let availableWidth = totalWidth - pad * 2

        // Auto-overlap: compute spacing to fit all icons within available space
        let computedSpacing: CGFloat = {
            if items.count <= 1 { return 0 }
            let totalIconWidth = iconSize * CGFloat(items.count)
            if totalIconWidth <= availableWidth {
                return 8
            }
            return (availableWidth - totalIconWidth) / CGFloat(items.count - 1)
        }()

        VStack(spacing: 4) {
            ZStack(alignment: .topTrailing) {
                Group {
                    if isHorizontal {
                        HStack(spacing: isHovered ? 8 : computedSpacing) {
                            ForEach(items) { item in
                                iconView(item, size: iconSize)
                            }
                        }
                        .frame(height: iconSize)
                    } else {
                        VStack(spacing: isHovered ? 8 : computedSpacing) {
                            ForEach(items) { item in
                                iconView(item, size: iconSize)
                            }
                        }
                        .frame(width: iconSize)
                    }
                }
                .padding(pad)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: cellSpacing / 2 + 2))
                .overlay(
                    RoundedRectangle(cornerRadius: cellSpacing / 2 + 2)
                        .strokeBorder(Color.accentColor, lineWidth: isDropTarget ? 3 : 0)
                )
                .animation(.spring(duration: 0.4, bounce: 0.3), value: isHovered)

                // Resize handle — visible on hover
                if isHovered, onResize != nil {
                    resizeHandle
                }
            }
            .onTapGesture {
                onFolderTap?()
            }

            if !isHovered {
                Text(folder.displayName)
                    .font(.system(size: 11))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .foregroundStyle(.white)
                    .shadow(radius: 2)
            }
        }
        .frame(width: totalWidth, height: totalHeight)
        .scaleEffect(isHovered ? 1.05 : 1.0)
        .animation(.easeOut(duration: 0.12), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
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

    // MARK: - Resize Handle

    @ViewBuilder
    private var resizeHandle: some View {
        Image(systemName: "arrow.left.and.right.circle.fill")
            .font(.system(size: 16))
            .foregroundStyle(.white.opacity(0.8))
            .background(
                Circle().fill(.black.opacity(0.3)).frame(width: 22, height: 22)
            )
            .offset(x: -4, y: 4)
            .gesture(
                DragGesture()
                    .onEnded { value in
                        let step = cellSize + cellSpacing
                        let currentPixels = cellSize * CGFloat(currentLength) + cellSpacing * CGFloat(currentLength - 1)
                        let newLen = max(1, Int(round((currentPixels + value.translation.width) / step)))
                        if newLen != currentLength {
                            onResize?(newLen)
                        }
                    }
            )
    }

    // MARK: - Icon

    private func iconView(_ item: AppEntry, size: CGFloat) -> some View {
        Image(nsImage: IconCacheService.shared.icon(for: item.url, size: size))
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.2))
    }
}
