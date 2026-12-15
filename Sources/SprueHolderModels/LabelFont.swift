import Foundation
import Cadova
import SprueHolderResources

/// The fonts of the Labels tab: the text of Letters, Numbers, Character and Label. Each is a static
/// Bold font file at the root of the package resources, with its license file beside it, because
/// the web customizer finds resources only without a subdirectory. The jaw code, the slot sweep, the
/// spring grid and the Test: label slots keep Orbitron (`FontWeight`), whatever this setting is.
public enum LabelFont: String, CaseIterable, Sendable, ParameterChoice {
    /// Orbitron Bold, the default: wide, geometric capitals; Latin only.
    case orbitron
    /// Noto Sans Bold: Latin, Greek and Cyrillic, with a serifed I that reads apart from l and 1.
    case notoSans
    /// Inter Bold: Latin, Greek and Cyrillic, and arrows.
    case inter
    /// Liberation Mono Bold: one advance for every character, Latin, Greek and Cyrillic.
    case liberationMono

    public var displayName: String {
        switch self {
        case .orbitron: "Orbitron"
        case .notoSans: "Noto Sans"
        case .inter: "Inter"
        case .liberationMono: "Liberation Mono"
        }
    }

    /// The family name `withFont(_:style:from:)` selects the face by.
    public var family: String { displayName }

    /// The style of the face: every label font is Bold.
    public var styleName: String { "Bold" }

    /// The resource name of the font file without its extension.
    public var fileName: String {
        switch self {
        case .orbitron: FontWeight.bold.fileName
        case .notoSans: "NotoSans-Bold"
        case .inter: "Inter-Bold"
        case .liberationMono: "LiberationMono-Bold"
        }
    }

    /// The resource name of the license file that travels with the font, without its extension.
    public var licenseFileName: String {
        switch self {
        case .orbitron: "Orbitron-OFL"
        case .notoSans: "NotoSans-OFL"
        case .inter: "Inter-OFL"
        case .liberationMono: "LiberationMono-License"
        }
    }

    /// The font file in the package resources, or nil if it is missing.
    var fileURL: URL? { SprueHolderResources.url(forResource: fileName, withExtension: "ttf") }

    /// The license file in the package resources, or nil if it is missing.
    var licenseURL: URL? { SprueHolderResources.url(forResource: licenseFileName, withExtension: "txt") }
}
