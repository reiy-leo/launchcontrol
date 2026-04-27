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
        let _ = print("[StripFolder] name=\(folder.displayName) totalWidth=\(totalWidth) cellSpacing=\(cellSpacing) iconSize=\(iconSize) items.count=\(items.count)")

        VStack(spacing: 4) {
            ZStack {
                // Main content — 显示所有图标，不截断
                Group {
                    if isHorizontal {
                        horizontalIconStrip(iconSize: iconSize, items: items)
                    } else {
                        verticalIconStrip(iconSize: iconSize, items: items)
                    }
                }
                .padding(pad)
                .background(.ultraThinMaterial)
                .background(Color.red.opacity(0.2)) // 调试：红色背景显示ZStack范围
                .clipShape(RoundedRectangle(cornerRadius: iconSize * 0.2))
                .overlay(
                    RoundedRectangle(cornerRadius: iconSize * 0.2)
                        .strokeBorder(Color.accentColor, lineWidth: isDropTarget ? 3 : 0)
                )

                // Top-right controls — visible on hover
                if isHovered {
                    HStack(spacing: 8) {
                        // Orientation toggle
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

    // MARK: - Horizontal Icon Strip
    @ViewBuilder
    private func horizontalIconStrip(iconSize: CGFloat, items: [AppEntry]) -> some View {
        let totalCount = items.count
        let availableSpace = totalWidth - cellSpacing
        
        // 计算重叠间距：让所有图标在可用空间内均匀分布
        let overlapSpacing: CGFloat = totalCount > 1 ? -(iconSize - availableSpace / CGFloat(totalCount - 1)) : 0
        let effectiveSpacing = max(-iconSize * 0.8, overlapSpacing) // 限制最大重叠为80%
        
        HStack(spacing: effectiveSpacing) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                Image(nsImage: IconCacheService.shared.icon(for: item.url, size: iconSize))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: iconSize, height: iconSize)
                    .clipShape(RoundedRectangle(cornerRadius: iconSize * 0.2))
                    .zIndex(Double(totalCount - index)) // 确保第一个图标在最上层
                    .onTapGesture {
                        onAppLaunch?(item)
                    }
                    .onHover { hovering in
                        if hovering {
                            hoveredItemIndex = index
                        } else if hoveredItemIndex == index {
                            hoveredItemIndex = nil
                        }
                    }
            }
        }
        .frame(width: availableSpace, alignment: .leading)
        .frame(height: iconSize)
    }

    // MARK: - Vertical Icon Strip
    @ViewBuilder
    private func verticalIconStrip(iconSize: CGFloat, items: [AppEntry]) -> some View {
        let totalCount = items.count
        let availableSpace = totalHeight - cellSpacing

        // 计算重叠间距：让所有图标在可用空间内均匀分布
        let overlapSpacing: CGFloat = totalCount > 1 ? -(iconSize - availableSpace / CGFloat(totalCount - 1)) : 0
        let effectiveSpacing = max(-iconSize * 0.8, overlapSpacing) // 限制最大重叠为80%

        VStack(spacing: effectiveSpacing) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                Image(nsImage: IconCacheService.shared.icon(for: item.url, size: iconSize))
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: iconSize, height: iconSize)
                    .clipShape(RoundedRectangle(cornerRadius: iconSize * 0.2))
                    .zIndex(Double(totalCount - index)) // 确保第一个图标在最上层
                    .onTapGesture {
                        onAppLaunch?(item)
                    }
                    .onHover { hovering in
                        if hovering {
                            hoveredItemIndex = index
                        } else if hoveredItemIndex == index {
                            hoveredItemIndex = nil
                        }
                    }
            }
        }
        .frame(width: iconSize, alignment: .top)
        .frame(maxHeight: availableSpace)
    }

    // 计算每个图标的 offset，使得图标均匀分布并填满整个应用条
    // availableSpace：横向时为可用宽度，纵向时为可用高度
    private func computedOffset(for index: Int, totalCount: Int, iconSize: CGFloat, availableSpace: CGFloat) -> CGFloat {
        if totalCount <= 1 { return 0 }

        // 简化计算：第一个图标在位置 0，最后一个图标在位置 availableSpace - iconSize
        // 所以间距 = (availableSpace - iconSize) / (totalCount - 1)
        let spacing = (availableSpace - iconSize) / CGFloat(totalCount - 1)

        // 调试输出
        let _ = print("[computedOffset] index=\(index)/\(totalCount) iconSize=\(iconSize) availableSpace=\(availableSpace) spacing=\(spacing) result=\(CGFloat(index) * spacing)")

        // 无 hover：直接返回均匀 offset
        guard let hIdx = hoveredItemIndex else {
            return CGFloat(index) * spacing
        }

        // 有 hover：被 hover 的图标及其相邻图标展开（减少重叠）
        var total: CGFloat = 0
        for i in 0..<index {
            let distToHovered_i = abs(i - hIdx)
            let distToHovered_i1 = abs(i + 1 - hIdx)
            let s: CGFloat = {
                if distToHovered_i == 0 || distToHovered_i1 == 0 {
                    // hover 的图标对：轻微重叠（10%）
                    return -iconSize * 0.1
                } else {
                    let minDist = min(distToHovered_i, distToHovered_i1)
                    // 按距离梯度展开，但不超过默认间距
                    let expanded = spacing + iconSize * 0.15 * CGFloat(minDist)
                    return max(spacing, expanded) - iconSize
                }
            }()
            total += iconSize + s
        }
        return total
    }
}
