import Foundation
import Cadova

/// The sprue holder: the base (the PETG core with its springs and the TPU rear skins), the jaw, and
/// the same jaw seated in both halves, squeezed open for the preview.
///
/// Squeezing moves each half `squeezed / 2` toward the other: half A up in Y, half B down. The
/// jaws move with their halves. At rest the faces overlap by the preload, so at a squeeze of the
/// preload they just touch, and every millimeter beyond opens the clamp gap by a millimeter. The
/// pad front of each half sits `openingTravel + preload` short of the back of the other half's
/// jaw bar at rest, so the squeeze stops at `preload + openingTravel`, where the pad meets the bar.
public struct SprueHolderDesign: Sendable {
    public let layout: SprueHolderLayout
    public let frame: BaseDesign
    public let skin: RearSkinDesign
    public let jaw: JawDesign

    public init(_ input: SprueHolderInput) {
        self.init(layout: SprueHolderLayout(input.validated()))
    }

    /// A design over a layout used as given, without validation.
    init(layout: SprueHolderLayout) {
        self.layout = layout
        frame = BaseDesign(layout: layout)
        skin = RearSkinDesign(frame: frame)
        jaw = JawDesign(layout: layout)
    }

    public var input: SprueHolderInput { layout.input }

    /// The base at its printed position, or squeezed by `squeezed`, split by material: the core
    /// (both frame bodies and the springs, PETG) and the rear skins (TPU).
    public func base(squeezed: Double = 0) -> (core: any Geometry3D, skin: any Geometry3D) {
        (frame.geometry(squeezed: squeezed), skin.all(squeezed: squeezed))
    }

    /// How far the assembly preview is squeezed open when no opening is given: half of the opening
    /// travel.
    public static let defaultPreviewOpening = 0.5

    /// How far the assembly is squeezed at an opening: the preload plus the opening travel times
    /// `opening`, which is limited to 0...1. At 0 the jaw faces just touch, which is the installed
    /// state. At 1 the pad front of each half meets the back of the other half's jaw bar.
    public func assemblySqueeze(opening: Double = SprueHolderDesign.defaultPreviewOpening) -> Double {
        input.preload + input.openingTravel * min(max(opening, 0), 1)
    }

    /// Where a jaw-local geometry goes in `half`: seated by `JawDesign.installed(_:for:)` (half
    /// A's jaw faces -Y at `faceY(.a)`, half B's is the same jaw turned 180 degrees about Z, the
    /// tab end `tabRecess` above the arm bottom), then moved with its half by `squeezed / 2`.
    public func placed(jaw geometry: any Geometry3D, in half: Half, squeezed: Double) -> any Geometry3D {
        jaw.installed(geometry, for: half)
            .translated(y: half == .a ? squeezed / 2 : -squeezed / 2)
    }

    public func installedBackbone(of half: Half, squeezed: Double = 0) -> any Geometry3D {
        placed(jaw: jaw.backbone(), in: half, squeezed: squeezed)
    }

    public func installedFace(of half: Half, squeezed: Double = 0) -> any Geometry3D {
        placed(jaw: jaw.face(), in: half, squeezed: squeezed)
    }

    /// The base squeezed open by `assemblySqueeze(opening:)`, with both jaws seated and moved with
    /// their halves, split by material: the core (both frame bodies and the springs), the skins,
    /// the backbones and the faces. This is a preview, not a part to print.
    public func assembly(
        opening: Double = SprueHolderDesign.defaultPreviewOpening
    ) -> (core: any Geometry3D, skin: any Geometry3D, backbones: any Geometry3D, faces: any Geometry3D) {
        let squeezed = assemblySqueeze(opening: opening)
        let base = base(squeezed: squeezed)
        return (
            base.core,
            base.skin,
            Union {
                installedBackbone(of: .a, squeezed: squeezed)
                installedBackbone(of: .b, squeezed: squeezed)
            },
            Union {
                installedFace(of: .a, squeezed: squeezed)
                installedFace(of: .b, squeezed: squeezed)
            }
        )
    }

    // MARK: The page models

    /// The Base model: the base in print position. With `multiMaterial` on it has a part for each
    /// material, Core (PETG) and Skin (TPU). Off, the core and the skins, which touch, are fused
    /// into one solid part named Base in the core color.
    public func coloredBase() -> any Geometry3D {
        let base = base()
        if input.multiMaterial {
            return Union {
                base.core.inPart(name: "Core", color: input.coreColor)
                base.skin.inPart(name: "Skin", color: input.skinColor)
            }
        }
        return Union { base.core; base.skin }.inPart(name: "Base", color: input.coreColor)
    }

    /// The Jaw model: one jaw in print orientation. With `multiMaterial` on it has the parts
    /// Backbone (PLA) and Face (TPU). Off, the two are fused into one solid part named Jaw in the
    /// backbone color.
    public func coloredJaw() -> any Geometry3D {
        let backbone = jaw.printOrientation(jaw.backbone())
        let face = jaw.printOrientation(jaw.face())
        if input.multiMaterial {
            return Union {
                backbone.inPart(name: "Backbone", color: input.backboneColor)
                face.inPart(name: "Face", color: input.faceColor)
            }
        }
        return Union { backbone; face }.inPart(name: "Jaw", color: input.backboneColor)
    }

    /// The Assembly model: the preview of `assembly(opening:)`, in visual parts. With
    /// `multiMaterial` on the parts are Core, Skin, Backbones and Faces. Off, they are Base (the core
    /// and the skins fused, in the core color) and Jaws (the backbones and the faces fused, in the
    /// backbone color).
    public func coloredAssembly(opening: Double = SprueHolderDesign.defaultPreviewOpening) -> any Geometry3D {
        let parts = assembly(opening: opening)
        if input.multiMaterial {
            return Union {
                parts.core.inPart(name: "Core", semantic: .visual, color: input.coreColor)
                parts.skin.inPart(name: "Skin", semantic: .visual, color: input.skinColor)
                parts.backbones.inPart(name: "Backbones", semantic: .visual, color: input.backboneColor)
                parts.faces.inPart(name: "Faces", semantic: .visual, color: input.faceColor)
            }
        }
        return Union {
            Union { parts.core; parts.skin }.inPart(name: "Base", semantic: .visual, color: input.coreColor)
            Union { parts.backbones; parts.faces }.inPart(name: "Jaws", semantic: .visual, color: input.backboneColor)
        }
    }

    /// A length in mm as the descriptions write it: at most two decimals, without trailing zeros.
    static func mm(_ value: Double) -> String {
        var text = String(format: "%.2f", value)
        while text.hasSuffix("0") { text.removeLast() }
        if text.hasSuffix(".") { text.removeLast() }
        return text
    }

    /// The description of the Base model: what it is and how it prints, and its label slots.
    /// `labelSlotsRequested` is the page's Label slots setting: with it on and the slots left out
    /// by `validated()`, the text gives the reasons (`LabelSlots.misfits(_:)`), as the Jaw model
    /// says when its jaw code is left out.
    public func baseDescription(labelSlotsRequested: Bool) -> String {
        let mm = Self.mm
        let base = "The base in print position, \(mm(input.width)) x \(mm(input.depth)) x \(mm(layout.crestZ)) mm: "
            + "both halves and the springs in PETG and, with Multi-material on, the rear skin over the two pads in TPU "
            + "as a second part. Print it flat on the bed with no supports."
        let slots: String
        if input.labelSlots {
            slots = "Each spine has three label slots \(mm(SprueHolderLimits.labelPitch)) mm apart, centered on the width, "
                + "each a dovetail groove in a PETG strip, for the sprue labels: drop a label into a slot from above and "
                + "push it down until it clicks. The Label clearance is \(mm(input.labelClearance)) mm."
        } else if labelSlotsRequested {
            var on = input
            on.labelSlots = true
            let reasons = LabelSlots.misfits(SprueHolderLayout(on)).map(\.reason)
            let list = reasons.count > 1
                ? reasons.dropLast().joined(separator: ", ") + " and " + reasons.last!
                : reasons.first ?? "they do not fit this base"
            slots = "The label slots are left out: \(list)."
        } else {
            slots = "The spines have no label slots: the Label slots setting is off."
        }
        return base + " " + slots
    }

    /// The text the page shows under the title.
    public var description: String {
        let mm = Self.mm
        return "Base: \(mm(input.width)) x \(mm(input.depth)) x \(mm(input.height)) mm, " +
            "jaws up to \(mm(layout.jawTopZ)) mm, opening \(mm(input.openingTravel)) mm, " +
            "Spring wall: \(input.beamLines) lines x \(mm(input.effectiveLineWidth)) mm = \(mm(input.beamThickness)) mm"
    }
}
