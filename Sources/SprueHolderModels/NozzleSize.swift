import Cadova

/// The printer's nozzle diameter, which sets how thin a wall can be and how wall thickness steps.
public enum NozzleSize: String, CaseIterable, Sendable, ParameterChoice {
    case mm02 = "0.2"
    case mm04 = "0.4"
    case mm06 = "0.6"
    case mm08 = "0.8"

    public var diameter: Double {
        switch self {
        case .mm02: 0.2
        case .mm04: 0.4
        case .mm06: 0.6
        case .mm08: 0.8
        }
    }

    public var displayName: String { "\(rawValue) mm" }
}
