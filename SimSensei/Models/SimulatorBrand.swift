import Foundation

enum SimulatorBrand: String, CaseIterable, Identifiable, Codable {
    case uneekor = "Uneekor"
    case trackman = "TrackMan"
    case xgolf = "X-Golf"
    case golfzon = "GOLFZON"
    case trugolf = "TruGolf"
    case autoDetect = "Auto-detect"

    var id: String { rawValue }

    var isSupported: Bool {
        switch self {
        case .uneekor, .autoDetect:
            return true
        default:
            return false
        }
    }

    var description: String {
        switch self {
        case .uneekor:
            return "Uneekor QED / EYE XO / EYE XO2"
        case .trackman:
            return "TrackMan 4 / TrackMan iO"
        case .xgolf:
            return "X-Golf Simulator"
        case .golfzon:
            return "GOLFZON TWOVision / VISION"
        case .trugolf:
            return "TruGolf APOGEE / E6"
        case .autoDetect:
            return "Automatically detect simulator brand"
        }
    }
}
