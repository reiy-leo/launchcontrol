import SwiftUI

struct GridContainerView: View {
    let items: [AnyGridPlacable]
    let gridConfig: GridLayoutConfig
    let onAppLaunch: (AppEntry) -> Void
    let onFolderTap: (Folder) -> Void
    var onFolderCreate: ((AppEntry, AppEntry) -> Void)? = nil
    var onAppDropOntoFolder: ((UUID, Folder) -> Void)? = nil
    var onItemReorder: ((UUID, UUID) -> Void)? = nil
    var onStripResize: ((UUID, Int) -> Void)? = nil
    var onStripToggleOrientation: ((UUID) -> Void)? = nil
    var onDropOntoForFolder: ((UUID, UUID) -> Void)? = nil
    var onAppDragOutFromFolder: ((UUID, UUID, UUID) -> Void)? = nil  // (folderID, appID, targetID)
    var onAppDragOut: ((UUID, AppEntry) -> Void)? = nil  // (folderID, app)

    private var pageResult: GridPlacementEngine.PageResult {
        let engine = GridPlacementEngine(columns: gridConfig.columns, rows: gridConfig.rows)
        return engine.place(items: items)
    }

    private var orderedIDs: [UUID] {
        pageResult.placedIDs
    }

    private var spans: [UUID: (colSpan: Int, rowSpan: Int)] {
        var result: [UUID: (colSpan: Int, rowSpan: Int)] = [:]
        for item in items {
            result[item.id] = (colSpan: item.columnSpan, rowSpan: item.rowSpan)
        }
        return result
    }

    var body: some View {
        LaunchpadGridLayout(
            columns: gridConfig.columns,
            rows: gridConfig.rows,
            cellSize: gridConfig.cellSize,
            spacing: gridConfig.cellSpacing,
            placements: pageResult.placements,
            itemOrder: orderedIDs,
            spans: spans
        ) {
            ForEach(orderedIDs, id: \.self) { itemID in
                if let item = items.first(where: { $0.id == itemID }) {
                    cellView(for: item)
                }
            }
        }
    }

    @ViewBuilder
    private func cellView(for item: AnyGridPlacable) -> some View {
        if let app = item.asApp {
            AppCellView(
                app: app,
                appID: app.id,
                cellSize: gridConfig.cellSize,
                onLaunch: { onAppLaunch(app) },
                onDropOnto: { droppedID in
                    if items.contains(where: { $0.id == droppedID }) {
                        onItemReorder?(droppedID, app.id)
                    }
                },
                onDropOntoForFolder: { droppedID in
                    if let droppedApp = items.first(where: { $0.id == droppedID })?.asApp {
                        onFolderCreate?(droppedApp, app)
                    }
                },
                onAppDragOutFromFolder: onAppDragOutFromFolder
            )
        } else if let folder = item.asFolder {
            folderCellView(folder)
        }
    }

    @ViewBuilder
    private func folderCellView(_ folder: Folder) -> some View {
        let spanW = gridConfig.cellSize * CGFloat(folder.columnSpan) + gridConfig.cellSpacing * CGFloat(folder.columnSpan - 1)
        let spanH = gridConfig.cellSize * CGFloat(folder.rowSpan) + gridConfig.cellSpacing * CGFloat(folder.rowSpan - 1)
        let dropHandler: ((UUID) -> Void)? = { droppedID in
            if items.first(where: { $0.id == droppedID })?.asApp != nil {
                onAppDropOntoFolder?(droppedID, folder)
            } else {
                onItemReorder?(droppedID, folder.id)
            }
        }

        switch folder.folderType {
        case .normal:
            NormalFolderCellView(folder: folder, cellSize: gridConfig.cellSize, cellSpacing: gridConfig.cellSpacing, onTap: {
                onFolderTap(folder)
            }, onDrop: dropHandler)
        case .nineGrid:
            NineGridFolderCellView(
                folder: folder,
                areaWidth: spanW,
                areaHeight: spanH,
                cellSpacing: gridConfig.cellSpacing,
                onDrop: dropHandler,
                onAppLaunch: { app in onAppLaunch(app) },
                onFolderTap: { onFolderTap(folder) }
            )
        case .fourGrid:
            FourGridFolderCellView(
                folder: folder,
                cellSize: gridConfig.cellSize,
                totalWidth: spanW,
                totalHeight: spanH,
                cellSpacing: gridConfig.cellSpacing,
                onDrop: dropHandler,
                onAppLaunch: { app in onAppLaunch(app) },
                onFolderTap: { onFolderTap(folder) }
            )
        case .strip:
            StripFolderCellView(
                folder: folder,
                cellSize: gridConfig.cellSize,
                totalWidth: spanW,
                totalHeight: spanH,
                cellSpacing: gridConfig.cellSpacing,
                onDrop: dropHandler,
                onResize: onStripResize.map { callback in
                    { newLength in callback(folder.id, newLength) }
                },
                onFolderTap: { onFolderTap(folder) },
                onToggleOrientation: onStripToggleOrientation.map { callback in
                    { callback(folder.id) }
                },
                onAppLaunch: { app in onAppLaunch(app) },
                onAppDragOut: onAppDragOut
            )
        }
    }
}
