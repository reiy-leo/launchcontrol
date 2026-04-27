import SwiftUI
import UniformTypeIdentifiers

struct NineGridFolderCellView: View {
    let folder: Folder
    let areaWidth: CGFloat
    let areaHeight: CGFloat
    let cellSpacing: CGFloat
    var onDrop: ((UUID) -> Void)? = nil
    var onAppLaunch: ((AppEntry) -> Void)? = nil
    var onFolderTap: (() -> Void)? = nil

    @State private var isDropTarget = false
    @State private var isHovered = false

    var body: some View {
        // 可视区域占满整个 2x2 图标范围，只留少量边距
        let iconSize = min(areaWidth, areaHeight) - 8
        let cornerRadius = iconSize * 0.10
        let miniIconSize = (iconSize - 12) / 3
        let items = Array(folder.items.prefix(12))

        ZStack(alignment: .bottom) {
            // 居中的文件夹可视区域（占满 2x2 范围）
            VStack(spacing: 2) {
                ForEach(0..<3, id: \.self) { row in
                    HStack(spacing: 2) {
                        ForEach(0..<3, id: \.self) { col in
                            let index = row * 3 + col
                            cellView(at: index, items: items, miniIconSize: miniIconSize)
                        }
                    }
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

            // 文件夹名称（在可视区域下方，紧贴底部）
            Text(folder.displayName)
                .font(.system(size: 11))
                .lineLimit(1)
                .truncationMode(.tail)
                .foregroundStyle(.white)
                .shadow(radius: 2)
                .padding(.bottom, 4)
        }
        .frame(width: areaWidth, height: areaHeight)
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
    private func cellView(at index: Int, items: [AppEntry], miniIconSize: CGFloat) -> some View {
        if index < 8 {
            if index < items.count {
                Image(nsImage: IconCacheService.shared.icon(for: items[index].url, size: miniIconSize))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: miniIconSize, height: miniIconSize)
                    .clipShape(RoundedRectangle(cornerRadius: miniIconSize * 0.2))
                    .onTapGesture {
                        onAppLaunch?(items[index])
                    }
            } else {
                Color.clear.frame(width: miniIconSize, height: miniIconSize)
            }
        } else {
            let stackedSize = miniIconSize * 0.45
            VStack(spacing: 1) {
                HStack(spacing: 1) {
                    miniIcon(at: 8, items: items, size: stackedSize)
                    miniIcon(at: 9, items: items, size: stackedSize)
                }
                HStack(spacing: 1) {
                    miniIcon(at: 10, items: items, size: stackedSize)
                    miniIcon(at: 11, items: items, size: stackedSize)
                }
            }
            .frame(width: miniIconSize, height: miniIconSize)
            .contentShape(Rectangle())
            .onTapGesture {
                onFolderTap?()
            }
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
