import SwiftUI

struct CreateFolderSheetView: View {
    let app1: AppEntry
    let app2: AppEntry
    let state: LaunchpadState
    let onDismiss: () -> Void

    @State private var selectedType: FolderType = .normal
    @State private var folderName: String

    private let previewIconSize: CGFloat = 24

    init(app1: AppEntry, app2: AppEntry, state: LaunchpadState, onDismiss: @escaping () -> Void) {
        self.app1 = app1
        self.app2 = app2
        self.state = state
        self.onDismiss = onDismiss
        _folderName = State(initialValue: app1.displayName)
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }

            VStack(spacing: 0) {
                // Header with title and save button
                HStack {
                    Text(L("folder.create.title"))
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                    Spacer()
                    Button {
                        // app1 = dragged app, app2 = target app
                        // 目标应用 (app2) 在前，确保文件夹插入在目标位置
                        state.createFolder(
                            name: folderName,
                            folderType: selectedType,
                            items: [app2, app1]
                        )
                        onDismiss()
                    } label: {
                        Text(L("folder.create.save"))
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 6)
                            .background(Color.accentColor)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)
                .padding(.bottom, 16)

                // Folder name input
                TextField(L("folder.create.name_placeholder"), text: $folderName)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.white.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .padding(.horizontal, 24)
                    .padding(.bottom, 20)

                // 4 folder type options
                let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 2)
                LazyVGrid(columns: columns, spacing: 12) {
                    folderTypeCard(type: .normal, label: L("folder.type.normal")) {
                        normalPreview
                    }
                    folderTypeCard(type: .nineGrid, label: L("folder.type.nine_grid")) {
                        nineGridPreview
                    }
                    folderTypeCard(type: .strip(orientation: .horizontal, length: 3), label: L("folder.type.strip")) {
                        stripPreview
                    }
                    folderTypeCard(type: .fourGrid(orientation: .horizontal), label: L("folder.type.four_grid")) {
                        fourGridPreview
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
            }
            .frame(width: 420)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .transition(.scale.combined(with: .opacity))
        }
        .animation(.spring(duration: 0.3), value: true)
    }

    // MARK: - Folder Type Card

    private func folderTypeCard(type: FolderType, label: String, @ViewBuilder preview: () -> some View) -> some View {
        let isSelected: Bool = {
            switch (selectedType, type) {
            case (.normal, .normal): return true
            case (.nineGrid, .nineGrid): return true
            case (.fourGrid, .fourGrid): return true
            case (.strip, .strip): return true
            default: return false
            }
        }()

        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedType = type
            }
        } label: {
            VStack(spacing: 8) {
                preview()
                    .frame(height: 60)

                Text(label)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(isSelected ? Color.accentColor.opacity(0.3) : .white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Preview Icons

    private func miniIcon(for entry: AppEntry) -> some View {
        Image(nsImage: IconCacheService.shared.icon(for: entry.url, size: previewIconSize))
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: previewIconSize, height: previewIconSize)
            .clipShape(RoundedRectangle(cornerRadius: previewIconSize * 0.18))
    }

    // Normal: 3x3 mini grid, first 2 icons shown
    @ViewBuilder
    private var normalPreview: some View {
        let gridItem = GridItem(.fixed(18), spacing: 3)
        let columns = Array(repeating: gridItem, count: 3)
        LazyVGrid(columns: columns, spacing: 3) {
            miniIcon(for: app1)
            miniIcon(for: app2)
            ForEach(0..<7, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 3)
                    .fill(.white.opacity(0.1))
                    .frame(width: 18, height: 18)
            }
        }
        .padding(6)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    // 9-Grid: 3x3 with bottom-right stacked
    @ViewBuilder
    private var nineGridPreview: some View {
        let gridItem = GridItem(.fixed(18), spacing: 3)
        let columns = Array(repeating: gridItem, count: 3)
        LazyVGrid(columns: columns, spacing: 3) {
            miniIcon(for: app1)
            miniIcon(for: app2)
            ForEach(0..<6, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 3)
                    .fill(.white.opacity(0.1))
                    .frame(width: 18, height: 18)
            }
            // Stacked bottom-right
            ZStack {
                ForEach(0..<4, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(.white.opacity(0.15 - Double(i) * 0.03))
                        .frame(width: 18, height: 18)
                        .offset(x: CGFloat(i) * 2, y: CGFloat(i) * 2)
                }
            }
        }
        .padding(6)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    // Strip: overlapping horizontal icons
    @ViewBuilder
    private var stripPreview: some View {
        HStack(spacing: -previewIconSize * 0.4) {
            miniIcon(for: app1)
            miniIcon(for: app2)
            RoundedRectangle(cornerRadius: previewIconSize * 0.18)
                .fill(.white.opacity(0.1))
                .frame(width: previewIconSize, height: previewIconSize)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    // 4-Grid: 2x2
    @ViewBuilder
    private var fourGridPreview: some View {
        let gridItem = GridItem(.fixed(22), spacing: 4)
        let columns = Array(repeating: gridItem, count: 2)
        LazyVGrid(columns: columns, spacing: 4) {
            miniIcon(for: app1)
            miniIcon(for: app2)
            ForEach(0..<2, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 4)
                    .fill(.white.opacity(0.1))
                    .frame(width: 22, height: 22)
            }
        }
        .padding(6)
        .background(.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
