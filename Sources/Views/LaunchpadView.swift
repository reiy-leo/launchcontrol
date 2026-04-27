import SwiftUI

struct LaunchpadView: View {
    let screenSize: CGSize
    @ObservedObject var state: LaunchpadState
    let onDismiss: () -> Void
    @State private var folderCreationPair: (AppEntry, AppEntry)?
    @FocusState private var searchFieldFocus: Bool
    
    func focusSearch() {
        searchFieldFocus = true
    }

    private var dynamicCellSize: CGFloat {
        let paddingH: CGFloat = 80
        let paddingV: CGFloat = 160
        let cols = CGFloat(state.gridConfig.columns)
        let rows = CGFloat(state.gridConfig.rows)
        let spacing = state.gridConfig.cellSpacing

        let availW = screenSize.width - paddingH
        let availH = screenSize.height - paddingV

        return min(
            (availW - (cols - 1) * spacing) / cols,
            (availH - (rows - 1) * spacing) / rows
        )
    }

    private var dynamicGridConfig: GridLayoutConfig {
        var config = state.gridConfig
        config.cellSize = dynamicCellSize
        return config
    }

    private var pages: [GridPlacementEngine.PageResult] {
        GridPlacementEngine(
            columns: state.gridConfig.columns,
            rows: state.gridConfig.rows
        ).paginate(items: state.filteredItems)
    }

    var body: some View {
        ZStack {
            backgroundView

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    backgroundToggleButton
                }
                .padding(.horizontal, 30)
                .padding(.top, 20)

                SearchBarView(
                    query: Binding(
                        get: { state.searchQuery },
                        set: { state.searchQuery = $0 }
                    ),
                    isEditing: state.isEditing,
                    onToggleEdit: { state.isEditing.toggle() },
                    isFocused: $searchFieldFocus
                )
                .padding(.top, 12)
                .padding(.bottom, 20)

                let items = state.filteredItems
                let computedPages = pages

                if items.isEmpty {
                    Spacer()
                    Text(L("common.no_apps_found"))
                        .foregroundStyle(.secondary)
                        .font(.title2)
                    Spacer()
                } else {
                    let safePage = min(state.currentPage, max(0, computedPages.count - 1))
                    let page = computedPages[safePage]
                    let pageItems = page.placedIDs.compactMap { id in
                        items.first { $0.id == id }
                    }

                    GridContainerView(
                        items: pageItems,
                        gridConfig: dynamicGridConfig,
                        onAppLaunch: { app in
                            AppLauncherService.shared.launch(app: app, withoutBounce: true)
                            onDismiss()
                        },
                        onFolderTap: { folder in
                            withAnimation {
                                state.expandedFolder = folder
                            }
                        },
                        onFolderCreate: { draggedApp, targetApp in
                            folderCreationPair = (draggedApp, targetApp)
                        },
                        onAppDropOntoFolder: { droppedAppID, folder in
                            if let app = state.apps.first(where: { $0.id == droppedAppID }) {
                                state.addAppToFolder(app: app, folderID: folder.id)
                            }
                        },
                        onItemReorder: { draggedID, targetID in
                            state.reorderItem(draggedID: draggedID, onto: targetID)
                        },
                        onStripResize: { folderID, newLength in
                            state.resizeStripFolder(folderID: folderID, newLength: newLength)
                        },
                        onStripToggleOrientation: { folderID in
                            state.toggleStripOrientation(folderID: folderID)
                        }
                    )

                    if computedPages.count > 1 {
                        HStack(spacing: 8) {
                            ForEach(0..<computedPages.count, id: \.self) { index in
                                Circle()
                                    .fill(index == safePage ? Color.white : Color.white.opacity(0.4))
                                    .frame(width: 8, height: 8)
                                    .onTapGesture {
                                        withAnimation {
                                            state.currentPage = index
                                        }
                                    }
                            }
                        }
                        .padding(.top, 16)
                    }
                }

                Spacer()
            }
            .frame(width: screenSize.width, height: screenSize.height)

            // Edge drop zones for page switching while dragging
            if pages.count > 1 {
                HStack(spacing: 0) {
                    EdgeDropZoneView(direction: .left, currentPage: state.currentPage, totalPages: pages.count) {
                        changePage(-1, pages: pages)
                    }
                    Spacer()
                    EdgeDropZoneView(direction: .right, currentPage: state.currentPage, totalPages: pages.count) {
                        changePage(1, pages: pages)
                    }
                }
                .allowsHitTesting(true)
            }

            if let folder = state.expandedFolder {
                NormalFolderOverlayView(folder: folder, cellSize: dynamicCellSize, state: state) {
                    withAnimation {
                        state.expandedFolder = nil
                    }
                }
            }

            if let pair = folderCreationPair {
                CreateFolderSheetView(
                    app1: pair.0,
                    app2: pair.1,
                    state: state
                ) {
                    folderCreationPair = nil
                }
            }
        }
    }

    private func changePage(_ direction: Int, pages: [GridPlacementEngine.PageResult]) {
        let next = state.currentPage + direction
        if next >= 0 && next < pages.count {
            withAnimation(.easeInOut(duration: 0.25)) {
                state.currentPage = next
            }
        }
    }

    // MARK: - Background

    @ViewBuilder
    private var backgroundView: some View {
        ZStack {
            switch state.backgroundStyle {
            case .frostedGlass:
                VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                    .ignoresSafeArea()
                    .overlay(.black.opacity(0.3))
            case .liquidGlass:
                LiquidGlassBackgroundView()
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            onDismiss()
        }
    }

    private var backgroundToggleButton: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.3)) {
                let allCases = BackgroundStyle.allCases
                if let index = allCases.firstIndex(of: state.backgroundStyle) {
                    state.backgroundStyle = allCases[(index + 1) % allCases.count]
                    state.save()
                }
            }
        } label: {
            Image(systemName: state.backgroundStyle == .frostedGlass ? "sparkles" : "drop.fill")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white)
                .padding(8)
                .background(.ultraThinMaterial)
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
        .help(state.backgroundStyle == .frostedGlass ? L("background.switch_to_liquid") : L("background.switch_to_frosted"))
    }
}

// MARK: - Liquid Glass Background

struct LiquidGlassBackgroundView: View {
    @State private var phase: CGFloat = 0

    var body: some View {
        ZStack {
            Color.black.opacity(0.2)
                .ignoresSafeArea()

            LinearGradient(
                colors: [
                    .blue.opacity(0.08),
                    .clear,
                    .cyan.opacity(0.06),
                    .clear,
                    .blue.opacity(0.07)
                ],
                startPoint: .init(x: 0.3 + phase * 0.1, y: 0),
                endPoint: .init(x: 0.7 + phase * 0.1, y: 1)
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [.white.opacity(0.08), .clear],
                center: .init(x: 0.5 + sin(phase * .pi) * 0.2, y: 0.3),
                startRadius: 100,
                endRadius: 600
            )
            .ignoresSafeArea()
            .blendMode(.overlay)
        }
        .onAppear {
            withAnimation(.linear(duration: 6).repeatForever(autoreverses: true)) {
                phase = 1.0
            }
        }
    }
}

// MARK: - NSVisualEffectView Bridge

struct VisualEffectView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}
