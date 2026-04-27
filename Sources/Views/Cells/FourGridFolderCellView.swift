import SwiftUI
import UniformTypeIdentifiers

struct FourGridFolderCellView: View {
    let folder: Folder
    let cellSize: CGFloat
    let totalWidth: CGFloat
    let totalHeight: CGFloat
    let cellSpacing: CGFloat
    var onDrop: ((UUID) -> Void)? = nil
    var onAppLaunch: ((AppEntry) -> Void)? = nil
    var onFolderTap: (() -> Void)? = nil

    @State private var isDropTarget = false
    @State private var isHovered = false

    private var isHorizontal: Bool {
        if case .fourGrid(.horizontal) = folder.folderType { return true }
        return false
    }

    var body: some View {
        // 可视区域占满整个 2x2 图标范围，只留少量边距给文件夹名称
        let iconSize = min(totalWidth, totalHeight) - 8
        let cornerRadius = iconSize * 0.10
        let previewSize = (iconSize - 12) / 2
        let items = Array(folder.items.prefix(6))

        ZStack(alignment: .bottom) {
            // 居中的文件夹可视区域（占满 2x2 范围）
            VStack(spacing: 2) {
                HStack(spacing: 2) {
                    iconCell(items, index: 0, iconSize: previewSize)
                    iconCell(items, index: 1, iconSize: previewSize)
                }
                HStack(spacing: 2) {
                    iconCell(items, index: 2, iconSize: previewSize)
                    previewCell(items: items, iconSize: previewSize)
                }
            }
            .padding(4)
            .frame(width: iconSize, height: iconSize)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(Color.accentColor, lineWidth: isDropTarget ? 3 : 0)
            )

            Text(folder.displayName)
                .font(.system(size: 11))
                .lineLimit(1)
                .truncationMode(.tail)
                .foregroundStyle(.white)
                .shadow(radius: 2)
                .padding(.bottom, 4)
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

    @ViewBuilder
    private func iconCell(_ items: [AppEntry], index: Int, iconSize: CGFloat) -> some View {
        if index < items.count {
            Image(nsImage: IconCacheService.shared.icon(for: items[index].url, size: iconSize))
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: iconSize, height: iconSize)
                .clipShape(RoundedRectangle(cornerRadius: iconSize * 0.2))
                .onTapGesture {
                    onAppLaunch?(items[index])
                }
        } else {
            Color.clear.frame(width: iconSize, height: iconSize)
        }
    }

    @ViewBuilder
    private func previewCell(items: [AppEntry], iconSize: CGFloat) -> some View {
        let stackedSize = iconSize * 0.45
        VStack(spacing: 1) {
            HStack(spacing: 1) {
                miniIcon(at: 3, items: items, size: stackedSize)
                miniIcon(at: 4, items: items, size: stackedSize)
            }
            HStack(spacing: 1) {
                miniIcon(at: 5, items: items, size: stackedSize)
                Color.clear.frame(width: stackedSize, height: stackedSize)
            }
        }
        .frame(width: iconSize, height: iconSize)
        .contentShape(Rectangle())
        .onTapGesture {
            onFolderTap?()
        }
    }

    @ViewBuilder
    private func miniIcon(at index: Int, items: [AppEntry], size: CGFloat) -> some View {
        if index < items.count {
            Image(nsImage: IconCacheService.shared.icon(for: items[index].url, size: size))
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.2))
        } else {
            Color.clear.frame(width: size, height: size)
        }
    }
}
