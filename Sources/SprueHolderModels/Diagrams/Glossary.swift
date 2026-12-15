import Foundation

/// A part of the holder, with the one name every document, diagram and parameter help uses for it.
/// The numbers are the callout numbers on the overview diagram.
public enum HolderPart: Int, CaseIterable, Sendable {
    case base = 1, halfA, halfB, spine, arm, endArm, tabSlot, guideGap, reliefGap, pad, crest, rearCurve
    case rearSkin, skinKey, keySlot
    case spring, run, turn, foldGap
    case jaw, jawBar, backbone, face, groove, tab
    case squeezeAxis, clampGap, openingTravel
    case labelSlot, labelStrip, slotLedge, detentDimple
    case label, labelPlate, tail, detentBump, labelText, textHull, border

    /// The seven groups of the glossary.
    public enum Group: CaseIterable, Sendable {
        case base, rearSkin, spring, jaw, motion, labelSlot, label

        public var title: String {
            switch self {
            case .base: "Base (PETG core)"
            case .rearSkin: "Rear skin (TPU)"
            case .spring: "Spring"
            case .jaw: "Jaw (backbone plus TPU face)"
            case .motion: "Motion"
            case .labelSlot: "Label slot (PETG core)"
            case .label: "Label"
            }
        }
    }

    public var number: Int { rawValue }

    public var group: Group {
        switch self {
        case .base, .halfA, .halfB, .spine, .arm, .endArm, .tabSlot, .guideGap, .reliefGap, .pad, .crest, .rearCurve: .base
        case .rearSkin, .skinKey, .keySlot: .rearSkin
        case .spring, .run, .turn, .foldGap: .spring
        case .jaw, .jawBar, .backbone, .face, .groove, .tab: .jaw
        case .squeezeAxis, .clampGap, .openingTravel: .motion
        case .labelSlot, .labelStrip, .slotLedge, .detentDimple: .labelSlot
        case .label, .labelPlate, .tail, .detentBump, .labelText, .textHull, .border: .label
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
        case .endArm: "End arm"
        case .tabSlot: "Tab slot"
        case .guideGap: "Guide gap"
        case .reliefGap: "Relief gap"
        case .pad: "Pad"
        case .crest: "Crest"
        case .rearCurve: "Rear curve"
        case .rearSkin: "Rear skin"
        case .skinKey: "Skin key"
        case .keySlot: "Key slot"
        case .spring: "Spring"
        case .run: "Run"
        case .turn: "Turn"
        case .foldGap: "Fold gap"
        case .jaw: "Jaw"
        case .jawBar: "Jaw bar"
        case .backbone: "Backbone"
        case .face: "Face"
        case .groove: "Groove"
        case .tab: "Tab"
        case .squeezeAxis: "Squeeze axis"
        case .clampGap: "Clamp gap"
        case .openingTravel: "Opening travel"
        case .labelSlot: "Label slot"
        case .labelStrip: "Label strip"
        case .slotLedge: "Slot ledge"
        case .detentDimple: "Detent dimple"
        case .label: "Label"
        case .labelPlate: "Label plate"
        case .tail: "Tail"
        case .detentBump: "Detent bump"
        case .labelText: "Label text"
        case .textHull: "Text hull"
        case .border: "Border"
        }
    }

    /// The type, property or layout member the part corresponds to.
    public var codeName: String {
        switch self {
        case .base: "SprueHolderDesign.base(squeezed:)"
        case .halfA: "Half.a"
        case .halfB: "Half.b"
        case .spine: "SprueHolderLayout.spineY(of:)"
        case .arm: "SprueHolderLayout.workingSlots(of:), slots, armY(of:)"
        case .endArm: "SprueHolderLayout.endSlot(of:), SprueHolderInput.endArmWidth"
        case .tabSlot: "SprueHolderLayout.slotX(slot:), slotY(of:)"
        case .guideGap: "SprueHolderInput.guideClearance, SprueHolderLayout.gaps"
        case .reliefGap: "SprueHolderInput.reliefClearance, SprueHolderLayout.gaps"
        case .pad: "SprueHolderLayout.padY(of:), RearProfile.coreOutline"
        case .crest: "SprueHolderLayout.crestZ"
        case .rearCurve: "RearProfile.curve(samples:)"
        case .rearSkin: "RearSkinDesign"
        case .skinKey: "RearProfile.teeth"
        case .keySlot: "BaseDesign.body(of:), RearProfile.teeth"
        case .spring: "SpringDesign"
        case .run: "SpringDesign.runY(_:)"
        case .turn: "SpringDesign.profile()"
        case .foldGap: "SpringDesign.gap, SprueHolderInput.folds"
        case .jaw: "JawDesign"
        case .jawBar: "JawDesign.barZ"
        case .backbone: "JawDesign.backbone()"
        case .face: "JawDesign.face()"
        case .groove: "SprueHolderInput.grooveWidth, padHeight, padHeightStep"
        case .tab: "JawDesign.tabCenters, SprueHolderLayout.tabY(of:)"
        case .squeezeAxis: "Y axis of SprueHolderLayout"
        case .clampGap: "SprueHolderLayout.faceY(of:)"
        case .openingTravel: "SprueHolderInput.openingTravel"
        case .labelSlot: "LabelSlots.groove(at:), SprueHolderLayout.labelSlotCenters"
        case .labelStrip: "LabelSlots.strip(at:), stripSlab(at:)"
        case .slotLedge: "LabelSlots.groove(at:)"
        case .detentDimple: "LabelSlots.dimple(side:), dimpleWidth"
        case .label: "LabelDesign"
        case .labelPlate: "LabelDesign.plateOutline, front"
        case .tail: "LabelSlots.tailSection, LabelDesign.plateAndTail()"
        case .detentBump: "LabelSlots.bumps()"
        case .labelText: "LabelDesign.textPart(), LabelText"
        case .textHull: "LabelDesign.hullHeight"
        case .border: "LabelDesign.borderWidth"
        }
    }

    /// One sentence that says what the part is.
    public var summary: String {
        switch self {
        case .base: "The whole base print: the PETG core with its springs and the TPU rear skin, one multi-material job."
        case .halfA: "One E-shaped half, spine at the front edge (low Y), with its end arm at the right edge."
        case .halfB: "The other E-shaped half, spine at the back edge (high Y), with its end arm at the left edge."
        case .spine: "The bar along X that joins the arms of a half."
        case .arm: "A working arm of a half; the working arms of the two halves interleave, and each carries a tab slot and a spring."
        case .endArm: "The narrow solid arm at the outer side of a half, with no slot and no spring, that covers the side of the other half's outer spring."
        case .tabSlot: "The rectangular hole through the full height of a working arm that a jaw tab passes through."
        case .guideGap: "The tight gap between two arms; at each end one arm lies between two guide gaps, which keeps the halves in line along X."
        case .reliefGap: "The wider gap between two arms: beside each end arm and between the pairs of guide gaps."
        case .pad: "The full-width thumbrest of a half over its spine and arm roots; its front face stops the squeeze against the other half's jaw bar."
        case .crest: "The top of a pad at its front edge, where the rear curve starts; it stands the thumbrest height above the bottom of the jaw bars."
        case .rearCurve: "The smooth curve of a pad from the crest over the back of the spine down to the bed, vertical where it meets the bed."
        case .rearSkin: "The TPU layer of constant thickness over the rear curve of each pad from the crest down to half the base height, printed with the core, which forms the rear curve below it."
        case .skinKey: "A dovetail key along X on the inside of the skin that locks it to the core."
        case .keySlot: "The dovetail slot in the rear surface of the core that a skin key fills."
        case .spring: "The serpentine flexure between a working arm tip and the opposite spine."
        case .run: "One straight run of the serpentine, along X."
        case .turn: "The round U-turn joining two runs."
        case .foldGap: "The gap between two neighbouring runs; it closes as the base is squeezed."
        case .jaw: "One full-width clamping jaw; two identical jaws per holder, one seated in each half."
        case .jawBar: "The full-width bar of a jaw above its tabs, standing upright and floating the Z clearance above the arms."
        case .backbone: "The stiff body of a jaw, the bar and its tabs, in PLA, PETG or a similar plastic."
        case .face: "The soft TPU clamping layer on the bar, with its raised pads in rows that step down toward the tabs."
        case .groove: "The gap between two neighbour pads of the face, between two columns or two rows."
        case .tab: "A tab below the bar, one per working arm of the half, that seats the jaw in a tab slot."
        case .squeezeAxis: "The Y direction along which the halves move together."
        case .clampGap: "The gap between the two jaw faces; squeezing opens it."
        case .openingTravel: "How far the clamp gap can open when the base is squeezed."
        case .labelSlot: "The vertical dovetail groove in the rear curve of a spine that a label tail slides into; three per spine."
        case .labelStrip: "The 9 mm band of core around a label slot that reaches out to the rear curve, where the skin is cut away."
        case .slotLedge: "The 1 mm of PETG at the bottom of a label slot that the tail stands on."
        case .detentDimple: "The shallow octagonal recess in each flank of a label slot that a detent bump clicks into."
        case .label: "One label print: plate, text and tails."
        case .labelPlate: "The plate: the face leaning 30 degrees and the back that follows the rear curve."
        case .tail: "The dovetail on the back of a label that slides into a label slot."
        case .detentBump: "The low octagonal bump with a flat square top on each flank of a label tail."
        case .labelText: "The text, inset into the face or raised on it."
        case .textHull: "Raised form: the layer under the text whose outline is the convex hull of the text."
        case .border: "Raised form: the rim of the plate that reaches the face plane of the text."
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
