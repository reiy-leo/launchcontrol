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
    var onToggleOrientation: (() -> Void)? = nil
    var onAppLaunch: ((AppEntry) -> Void)? = nil
    var onAppDragOut: ((UUID, AppEntry) -> Void)? = nil  // (folderID, app)

    @State private var isHovered = false
    @State private var hoveredItemIndex: Int? = nil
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

        VStack(spacing: 4) {
            ZStack {
                // Main content — ZStack 逐个定位图标
                Group {
                    if isHorizontal {
                        horizontalIconStrip(iconSize: iconSize, items: items)
                    } else {
                        verticalIconStrip(iconSize: iconSize, items: items)
                    }
                }
                .padding(pad)
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: iconSize * 0.2))
                .overlay(
                    RoundedRectangle(cornerRadius: iconSize * 0.2)
                        .strokeBorder(Color.accentColor, lineWidth: isDropTarget ? 3 : 0)
                )
                .clipped() // overflow 直接 hide

                // Top-right controls — visible on hover
                if isHovered {
                    HStack(spacing: 8) {
                        if onToggleOrientation != nil {
                            Button {
                                onToggleOrientation?()
                            } label: {
                                Image(systemName: "repeat")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.8))
                                    .padding(4)
                                    .background(Circle().fill(.black.opacity(0.3)))
                                    .rotationEffect(isHorizontal ? .zero : Angle(degrees: 270))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .offset(x: -4, y: 4)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                }
            }
            .onTapGesture {
                onFolderTap?()
            }

            Text(folder.displayName)
                .font(.system(size: 11))
                .lineLimit(1)
                .truncationMode(.tail)
                .foregroundStyle(.white)
                .shadow(radius: 2)
        }
        .frame(width: totalWidth, height: totalHeight)
        .onHover { hovering in
            isHovered = hovering
            if !hovering { hoveredItemIndex = nil }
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

    // MARK: - Horizontal Icon Strip (ZStack + 逐个 offset)
    @ViewBuilder
    private func horizontalIconStrip(iconSize: CGFloat, items: [AppEntry]) -> some View {
        let totalCount = items.count
        let availableSpace = totalWidth - cellSpacing

        // 默认间距：均匀分布填满 availableSpace
        let defaultSpacing = totalCount > 1
            ? (availableSpace - iconSize) / CGFloat(totalCount - 1) - iconSize
            : 0
        // 限制最大重叠 80%
        let clampedSpacing = max(-iconSize * 0.8, defaultSpacing)

        ZStack(alignment: .topLeading) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                Image(nsImage: IconCacheService.shared.icon(for: item.url, size: iconSize))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: iconSize, height: iconSize)
                    .clipShape(RoundedRectangle(cornerRadius: iconSize * 0.2))
                    .saturation(hoveredItemIndex == nil || hoveredItemIndex == index ? 1.0 : 0.3)
                    .animation(.spring(response: 0.4, dampingFraction: 0.7), value: hoveredItemIndex)
                    .offset(x: horizontalOffset(
                        for: index,
                        totalCount: totalCount,
                        iconSize: iconSize,
                        spacing: clampedSpacing
                    ))
                    .zIndex(hoveredItemIndex == index ? 1000 : Double(totalCount - index))
                    .onTapGesture {
                        onAppLaunch?(item)
                    }
                    .onHover { hovering in
                        hoveredItemIndex = hovering ? index : nil
                    }
                    .onDrag {
                        onAppDragOut?(folder.id, item)
                        let dragData = "\(folder.id.uuidString):\(item.id.uuidString)"
                        return NSItemProvider(object: dragData as NSString)
                    }
            }
        }
        .frame(width: availableSpace, height: iconSize, alignment: .topLeading)
    }

    // 计算横向每个图标的 x offset
    private func horizontalOffset(
        for index: Int,
        totalCount: Int,
        iconSize: CGFloat,
        spacing: CGFloat
    ) -> CGFloat {
        guard index > 0 else { return 0 }

        var total: CGFloat = 0
        for i in 0..<index {
            let pairSpacing = effectiveSpacing(
                between: i,
                and: i + 1,
                hoveredIndex: hoveredItemIndex,
                defaultSpacing: spacing,
                iconSize: iconSize
            )
            total += iconSize + pairSpacing
        }
        return total
    }

    // MARK: - Vertical Icon Strip (ZStack + 逐个 offset)
    @ViewBuilder
    private func verticalIconStrip(iconSize: CGFloat, items: [AppEntry]) -> some View {
        let totalCount = items.count
        let availableSpace = totalHeight - cellSpacing

        let defaultSpacing = totalCount > 1
            ? (availableSpace - iconSize) / CGFloat(totalCount - 1) - iconSize
            : 0
        let clampedSpacing = max(-iconSize * 0.8, defaultSpacing)

        ZStack(alignment: .topLeading) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                Image(nsImage: IconCacheService.shared.icon(for: item.url, size: iconSize))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: iconSize, height: iconSize)
                    .clipShape(RoundedRectangle(cornerRadius: iconSize * 0.2))
                    .saturation(hoveredItemIndex == nil || hoveredItemIndex == index ? 1.0 : 0.3)
                    .animation(.spring(response: 0.4, dampingFraction: 0.7), value: hoveredItemIndex)
                    .offset(y: verticalOffset(
                        for: index,
                        totalCount: totalCount,
                        iconSize: iconSize,
                        spacing: clampedSpacing
                    ))
                    .zIndex(hoveredItemIndex == index ? 1000 : Double(totalCount - index))
                    .onTapGesture {
                        onAppLaunch?(item)
                    }
                    .onHover { hovering in
                        hoveredItemIndex = hovering ? index : nil
                    }
                    .onDrag {
                        onAppDragOut?(folder.id, item)
                        let dragData = "\(folder.id.uuidString):\(item.id.uuidString)"
                        return NSItemProvider(object: dragData as NSString)
                    }
            }
        }
        .frame(width: iconSize, height: availableSpace, alignment: .topLeading)
    }

    // 计算纵向每个图标的 y offset
    private func verticalOffset(
        for index: Int,
        totalCount: Int,
        iconSize: CGFloat,
        spacing: CGFloat
    ) -> CGFloat {
        guard index > 0 else { return 0 }

        var total: CGFloat = 0
        for i in 0..<index {
            let pairSpacing = effectiveSpacing(
                between: i,
                and: i + 1,
                hoveredIndex: hoveredItemIndex,
                defaultSpacing: spacing,
                iconSize: iconSize
            )
            total += iconSize + pairSpacing
        }
        return total
    }

    // 计算图标对 (i, i+1) 之间的有效间距
    // 如果 i 或 i+1 是被 hover 的图标 → 重叠减少 30%（spacing * 0.7，更不重叠）
    // 且默认重叠率超过 50% 才触发
    private func effectiveSpacing(
        between i: Int,
        and j: Int,
        hoveredIndex: Int?,
        defaultSpacing: CGFloat,
        iconSize: CGFloat
    ) -> CGFloat {
        let overlapPercent = abs(defaultSpacing) / iconSize
        guard overlapPercent > 0.5 else { return defaultSpacing }

        if let hIdx = hoveredIndex, hIdx == i || hIdx == j {
            // 减少 30% 重叠 = spacing * 0.7（负值变小，更不重叠）
            return defaultSpacing * 0.7
        }
        return defaultSpacing
    }
}
