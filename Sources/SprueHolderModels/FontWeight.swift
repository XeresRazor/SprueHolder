import Foundation
import Cadova
import SprueHolderResources

/// The weights of the Orbitron font the spring grid labels can use. Each weight is a static font
/// file at the root of the package resources, because the web customizer finds resources only
/// without a subdirectory.
public enum FontWeight: String, CaseIterable, Sendable, ParameterChoice {
    case regular
    case medium
    case semiBold
    case bold
    case extraBold
    case black

    /// The family name that every weight is selected by. It is the typographic family (name ID 16)
    /// of the static fonts; Cadova matches it together with `styleName`.
    public static let family = "Orbitron"

    public var displayName: String {
        switch self {
        case .regular: "Regular"
        case .medium: "Medium"
        case .semiBold: "SemiBold"
        case .bold: "Bold"
        case .extraBold: "ExtraBold"
        case .black: "Black"
        }
    }

    /// The resource name without its extension.
    public var fileName: String { "Orbitron-\(displayName)" }

    /// The font's style as `withFont(_:style:from:)` needs it: the typographic style of the font
    /// (name ID 17), or its subfamily (name ID 2) for Regular and Bold, which have no ID 17.
    public var styleName: String { displayName }

    /// The font file in the package resources, or nil if it is missing.
    var fileURL: URL? { SprueHolderResources.url(forResource: fileName, withExtension: "ttf") }
}
