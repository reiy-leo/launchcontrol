import SwiftUI

struct LaunchpadGridLayout: Layout {
    let columns: Int
    let rows: Int
    let cellSize: CGFloat
    let spacing: CGFloat
    let placements: [UUID: GridPlacementEngine.Placement]
    let itemOrder: [UUID]
    let spans: [UUID: (colSpan: Int, rowSpan: Int)]

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let w = CGFloat(columns) * cellSize + CGFloat(columns - 1) * spacing
        let h = CGFloat(rows) * cellSize + CGFloat(rows - 1) * spacing
        return CGSize(width: w, height: h)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (index, subview) in subviews.enumerated() {
            guard index < itemOrder.count else { continue }
            let itemID = itemOrder[index]
            guard let placement = placements[itemID] else { continue }

            let span = spans[itemID] ?? (colSpan: 1, rowSpan: 1)
            let itemWidth = cellSize * CGFloat(span.colSpan) + spacing * CGFloat(span.colSpan - 1)
            let itemHeight = cellSize * CGFloat(span.rowSpan) + spacing * CGFloat(span.rowSpan - 1)

            let x = bounds.minX + CGFloat(placement.column) * (cellSize + spacing)
            let y = bounds.minY + CGFloat(placement.row) * (cellSize + spacing)

            subview.place(
                at: CGPoint(x: x, y: y),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: itemWidth, height: itemHeight)
            )
        }
    }
}
