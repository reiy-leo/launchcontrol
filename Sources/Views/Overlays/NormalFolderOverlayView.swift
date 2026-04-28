import SwiftUI

struct NormalFolderOverlayView: View {
    let folder: Folder
    let cellSize: CGFloat
    let state: LaunchpadState
    let onDismiss: () -> Void
    var onAppDragOut: ((UUID, AppEntry) -> Void)? = nil

    /// 动态解析文件夹（处理 shuffle 等操作后数据更新）
    private var resolvedFolder: Folder {
        state.folders.first { $0.id == folder.id } ?? folder
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .onTapGesture {
                    onDismiss()
                }

            VStack(spacing: 16) {
                // Header with title and action buttons
                HStack {
                    Text(resolvedFolder.displayName)
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    Spacer()
                    HStack(spacing: 12) {
                        // Shuffle
                        Button {
                            state.shuffleFolder(folder.id)
                        } label: {
                            Image(systemName: "shuffle")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(.white)
                                .padding(6)
                                .background(.white.opacity(0.15))
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)

                        // Dissolve
                        Button {
                            onDismiss()
                            state.dissolveFolder(resolvedFolder)
                        } label: {
                            Image(systemName: "folder.badge.minus")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(.white)
                                .padding(6)
                                .background(.white.opacity(0.15))
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)

                // App icons at same size as grid
                let iconSize = cellSize * 0.8
                let columns = Array(repeating: GridItem(.fixed(iconSize + 12), spacing: 8), count: 5)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(resolvedFolder.items) { item in
                        VStack(spacing: 6) {
                            Image(nsImage: IconCacheService.shared.icon(for: item.url, size: iconSize))
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: iconSize, height: iconSize)
                                .clipShape(RoundedRectangle(cornerRadius: iconSize * 0.18))
                                .onDrag {
                                    // 通知父视图拖拽开始
                                    onAppDragOut?(folder.id, item)
                                    // 编码拖拽数据
                                    let dragData = "\(folder.id.uuidString):\(item.id.uuidString)"
                                    return NSItemProvider(object: dragData as NSString)
                                }

                            Text(item.displayName)
                                .font(.system(size: 13))
                                .lineLimit(1)
                                .truncationMode(.tail)
                                .foregroundStyle(.white)
                        }
                        .onTapGesture {
                            AppLauncherService.shared.launch(app: item, withoutBounce: true)
                            onDismiss()
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
            }
            .background(backgroundMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .frame(maxWidth: cellSize * 6)
            .overlay(
                DragLeaveDetector {
                    // 拖拽离开弹窗边界，立即隐藏
                    onDismiss()
                }
            )
            .transition(.scale.combined(with: .opacity))
        }
        .animation(.spring(duration: 0.3), value: resolvedFolder.id)
    }

    @ViewBuilder
    private var backgroundMaterial: some View {
        switch state.backgroundStyle {
        case .frostedGlass:
            Rectangle().fill(.ultraThinMaterial)
        case .liquidGlass:
            Color.black.opacity(0.35)
        }
    }
}
