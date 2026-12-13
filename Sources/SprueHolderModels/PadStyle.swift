import Foundation
import Cadova

/// The outline of the raised pads of the jaw face, the blocks between the grooves.
public enum PadStyle: String, CaseIterable, Sendable, ParameterChoice {
    /// Each pad is the rectangle between the grooves.
    case square
    /// Each pad is a capsule in the rectangle between the grooves: its corners are rounded with
    /// half the pad's smallest dimension, so a square pad is a circle.
    case rounded

    public var displayName: String {
        switch self {
        case .square: "Square"
        case .rounded: "Rounded"
        }
    }
}

/// How far the walls of the jaw pads lean inward from vertical, from the base of a pad to its top
/// on the face plane. Printed on its back the jaw has its face up, so a sloped pad narrows upward
/// and never overhangs.
public enum PadSlope: String, CaseIterable, Sendable, ParameterChoice {
    case degrees0 = "0"
    case degrees15 = "15"
    case degrees30 = "30"
    case degrees45 = "45"

    /// The angle of the walls from vertical, in degrees.
    public var degrees: Double { Double(rawValue)! }

    /// How far the top outline of a pad `depth` high is inset from its base outline.
    public func inset(depth: Double) -> Double {
        depth * tan(degrees * Double.pi / 180)
    }

    public var displayName: String { "\(rawValue)°" }
}
