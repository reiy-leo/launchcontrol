import SwiftUI

struct GridLayoutConfig: Equatable, Codable {
    var columns: Int = 7
    var rows: Int = 5
    var cellSize: CGFloat = 90
    var cellSpacing: CGFloat = 24
}
