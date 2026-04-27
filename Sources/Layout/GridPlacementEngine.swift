import Foundation

struct GridPlacementEngine {
    let columns: Int
    let rows: Int

    struct Placement {
        let column: Int
        let row: Int
    }

    struct PageResult {
        let placements: [UUID: Placement]
        let placedIDs: [UUID]
        let overflow: [AnyGridPlacable]
    }

    func paginate(items: [AnyGridPlacable]) -> [PageResult] {
        var remaining = items
        var pages: [PageResult] = []

        while !remaining.isEmpty {
            let result = place(items: remaining)
            pages.append(result)
            let placedSet = Set(result.placedIDs)
            remaining = remaining.filter { !placedSet.contains($0.id) }
        }

        return pages
    }

    func place(items: [AnyGridPlacable]) -> PageResult {
        var occupancy = Array(repeating: Array(repeating: false, count: columns), count: rows)
        var result: [UUID: Placement] = [:]
        var placedIDs: [UUID] = []
        var overflow: [AnyGridPlacable] = []

        for item in items {
            if let origin = findSlot(
                colSpan: item.columnSpan,
                rowSpan: item.rowSpan,
                occupancy: occupancy
            ) {
                result[item.id] = Placement(column: origin.col, row: origin.row)
                placedIDs.append(item.id)
                markOccupied(origin: origin, colSpan: item.columnSpan, rowSpan: item.rowSpan, occupancy: &occupancy)
            } else {
                overflow.append(item)
            }
        }

        return PageResult(placements: result, placedIDs: placedIDs, overflow: overflow)
    }

    private func findSlot(colSpan: Int, rowSpan: Int, occupancy: [[Bool]]) -> (col: Int, row: Int)? {
        guard colSpan <= columns, rowSpan <= rows else { return nil }

        for row in 0...(rows - rowSpan) {
            for col in 0...(columns - colSpan) {
                if canPlace(at: (col, row), colSpan: colSpan, rowSpan: rowSpan, occupancy: occupancy) {
                    return (col, row)
                }
            }
        }
        return nil
    }

    private func canPlace(at origin: (col: Int, row: Int), colSpan: Int, rowSpan: Int, occupancy: [[Bool]]) -> Bool {
        for r in origin.row..<(origin.row + rowSpan) {
            for c in origin.col..<(origin.col + colSpan) {
                if occupancy[r][c] { return false }
            }
        }
        return true
    }

    private func markOccupied(origin: (col: Int, row: Int), colSpan: Int, rowSpan: Int, occupancy: inout [[Bool]]) {
        for r in origin.row..<(origin.row + rowSpan) {
            for c in origin.col..<(origin.col + colSpan) {
                occupancy[r][c] = true
            }
        }
    }
}
