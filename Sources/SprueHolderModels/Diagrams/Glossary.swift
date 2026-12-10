import Foundation

/// A part of the holder, with the one name every document, diagram and parameter help uses for it.
/// The numbers are the callout numbers on the overview diagram.
public enum HolderPart: Int, CaseIterable, Sendable {
    case base = 1, halfA, halfB, spine, arm, guideGap, reliefGap, pad
    case spring, run, turn, foldGap
    case jawHead, leg, bridge, backWall, ledge, pocket, plugSlot, hookRoom, exitShaft
    case jawInsert, backbone, face, groove, plug, prong, hook, neck, reliefSlot
    case squeezeAxis, clampGap, openingTravel

    /// The five groups of the glossary.
    public enum Group: CaseIterable, Sendable {
        case base, spring, jawHead, jawInsert, motion

        public var title: String {
            switch self {
            case .base: "Base (PETG)"
            case .spring: "Spring (one per arm)"
            case .jawHead: "Jaw head (one per half)"
            case .jawInsert: "Jaw insert (PLA with a TPU face)"
            case .motion: "Motion"
            }
        }
    }

    public var number: Int { rawValue }

    public var group: Group {
        switch self {
        case .base, .halfA, .halfB, .spine, .arm, .guideGap, .reliefGap, .pad: .base
        case .spring, .run, .turn, .foldGap: .spring
        case .jawHead, .leg, .bridge, .backWall, .ledge, .pocket, .plugSlot, .hookRoom, .exitShaft: .jawHead
        case .jawInsert, .backbone, .face, .groove, .plug, .prong, .hook, .neck, .reliefSlot: .jawInsert
        case .squeezeAxis, .clampGap, .openingTravel: .motion
        }
    }

    /// The canonical display name.
    public var name: String {
        switch self {
        case .base: "Base"
        case .halfA: "Half A"
        case .halfB: "Half B"
        case .spine: "Spine"
        case .arm: "Arm"
        case .guideGap: "Guide gap"
        case .reliefGap: "Relief gap"
        case .pad: "Pad"
        case .spring: "Spring"
        case .run: "Run"
        case .turn: "Turn"
        case .foldGap: "Fold gap"
        case .jawHead: "Jaw head"
        case .leg: "Leg"
        case .bridge: "Bridge"
        case .backWall: "Back wall"
        case .ledge: "Ledge"
        case .pocket: "Pocket"
        case .plugSlot: "Plug slot"
        case .hookRoom: "Hook room"
        case .exitShaft: "Exit shaft"
        case .jawInsert: "Jaw insert"
        case .backbone: "Backbone"
        case .face: "Face"
        case .groove: "Groove"
        case .plug: "Plug"
        case .prong: "Prong"
        case .hook: "Hook"
        case .neck: "Neck"
        case .reliefSlot: "Relief slot"
        case .squeezeAxis: "Squeeze axis"
        case .clampGap: "Clamp gap"
        case .openingTravel: "Opening travel"
        }
    }

    /// The type, property or layout member the part corresponds to.
    public var codeName: String {
        switch self {
        case .base: "BaseDesign.geometry(squeezed:)"
        case .halfA: "Half.a"
        case .halfB: "Half.b"
        case .spine: "SprueHolderLayout.spineY(of:)"
        case .arm: "SprueHolderLayout.slots, armY(of:)"
        case .guideGap: "SprueHolderInput.guideClearance"
        case .reliefGap: "SprueHolderInput.reliefClearance"
        case .pad: "SprueHolderLayout.padX(of:), padY(of:)"
        case .spring: "SpringDesign"
        case .run: "SpringDesign.runY(_:)"
        case .turn: "SpringDesign.profile()"
        case .foldGap: "SpringDesign.gap, SprueHolderInput.folds"
        case .jawHead: "SprueHolderLayout.headX(of:), headY(of:)"
        case .leg: "SprueHolderLayout.legSlots(of:)"
        case .bridge: "SprueHolderLayout.headX(of:) between the legs"
        case .backWall: "SprueHolderLayout.backY(of:), SprueHolderInput.headWall"
        case .ledge: "SprueHolderLayout.ledgeTopZ, SprueHolderInput.ledgeThickness"
        case .pocket: "SprueHolderLayout.pocketX, pocketY(of:)"
        case .plugSlot: "BaseDesign.slotWidth"
        case .hookRoom: "SprueHolderLayout.hookRoom"
        case .exitShaft: "BaseDesign.exitShaft(of:)"
        case .jawInsert: "JawInsertDesign"
        case .backbone: "JawInsertDesign.backbone()"
        case .face: "JawInsertDesign.face()"
        case .groove: "SprueHolderInput.verticalGrooves, horizontalGrooves"
        case .plug: "JawInsertDesign.plug()"
        case .prong: "SprueHolderInput.prongThickness, prongGap"
        case .hook: "JawInsertDesign.hook(side:from:)"
        case .neck: "SprueHolderInput.neckThickness"
        case .reliefSlot: "SprueHolderInput.reliefDepth"
        case .squeezeAxis: "Y axis of SprueHolderLayout"
        case .clampGap: "SprueHolderLayout.faceY(of:)"
        case .openingTravel: "SprueHolderInput.openingTravel"
        }
    }

    /// One sentence that says what the part is.
    public var summary: String {
        switch self {
        case .base: "The whole PETG print, one piece."
        case .halfA: "One E-shaped half, spine at the front edge (low Y)."
        case .halfB: "The other E-shaped half, spine at the back edge (high Y)."
        case .spine: "The bar that joins the arms of a half."
        case .arm: "One of the fingers of a half; the arms of the two halves interleave."
        case .guideGap: "The tight gap beside an arm that holds the halves in line along X."
        case .reliefGap: "The wider gap on the other side of an arm."
        case .pad: "The raised thumbrest block on a half's central arm; it also stops the squeeze against the other half's jaw head."
        case .spring: "The serpentine flexure between an arm tip and the opposite spine."
        case .run: "One straight run of the serpentine, along X."
        case .turn: "The round U-turn joining two runs."
        case .foldGap: "The gap between two neighbouring runs; it closes as the base is squeezed."
        case .jawHead: "The raised bracket that holds a jaw insert."
        case .leg: "The end of a jaw head that stands on an arm of its own half."
        case .bridge: "The part of a jaw head that spans over the opposing arm."
        case .backWall: "The wall of a jaw head behind the insert; the opposite pad stops against it."
        case .ledge: "The floor of the pocket; the plug passes through it and the hooks lock under it."
        case .pocket: "The space in a jaw head where the insert seats, open at the top and the front."
        case .plugSlot: "The slot in the ledge that the plug passes through."
        case .hookRoom: "The clearance under a jaw head for the plug's hooks."
        case .exitShaft: "The shaft through the arms under the plug slot, so a broken plug stub can fall out."
        case .jawInsert: "One clamping jaw; two identical inserts per holder."
        case .backbone: "The PLA body of the insert."
        case .face: "The soft TPU clamping layer on the insert."
        case .groove: "A vertical or horizontal groove in the face."
        case .plug: "The snap fastener at the bottom of the insert."
        case .prong: "One of the two flexible arms of the plug."
        case .hook: "The barb at the end of a prong that locks under the ledge."
        case .neck: "The thin section where an overloaded insert breaks."
        case .reliefSlot: "The slot beside a prong that lets it flex."
        case .squeezeAxis: "The Y direction along which the halves move together."
        case .clampGap: "The gap between the two jaw faces; squeezing opens it."
        case .openingTravel: "How far the clamp gap can open when the base is squeezed."
        }
    }

    public static func parts(in group: Group) -> [HolderPart] {
        allCases.filter { $0.group == group }
    }
}

/// The glossary as a Markdown document.
public enum Glossary {
    public static let note = "This file is generated by `swift run sprue-holder-diagrams` and must not be edited by hand."

    public static func markdown() -> String {
        var lines = [note, "", "# Parts glossary", ""]
        lines.append("| Number | Name | Group | Code name | Summary |")
        lines.append("|---|---|---|---|---|")
        for part in HolderPart.allCases {
            lines.append("| \(part.number) | \(part.name) | \(part.group.title) | `\(part.codeName)` | \(part.summary) |")
        }
        return lines.joined(separator: "\n") + "\n"
    }
}
