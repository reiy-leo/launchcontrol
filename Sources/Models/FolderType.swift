import Foundation

enum StripOrientation: Codable, Hashable {
    case horizontal
    case vertical
}

enum FolderType: Codable, Hashable {
    case normal
    case nineGrid
    case fourGrid(orientation: StripOrientation)
    case strip(orientation: StripOrientation, length: Int)

    private enum CodingKeys: String, CodingKey {
        case type, orientation, length
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .normal:
            try container.encode("normal", forKey: .type)
        case .nineGrid:
            try container.encode("nineGrid", forKey: .type)
        case .fourGrid(let orientation):
            try container.encode("fourGrid", forKey: .type)
            try container.encode(orientation, forKey: .orientation)
        case .strip(let orientation, let length):
            try container.encode("strip", forKey: .type)
            try container.encode(orientation, forKey: .orientation)
            try container.encode(length, forKey: .length)
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        switch type {
        case "normal":
            self = .normal
        case "nineGrid":
            self = .nineGrid
        case "fourGrid":
            let orientation = try container.decode(StripOrientation.self, forKey: .orientation)
            self = .fourGrid(orientation: orientation)
        case "strip":
            let orientation = try container.decode(StripOrientation.self, forKey: .orientation)
            let length = try container.decode(Int.self, forKey: .length)
            self = .strip(orientation: orientation, length: length)
        default:
            self = .normal
        }
    }
}
