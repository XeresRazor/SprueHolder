import Foundation
import Cadova

/// The label slot test piece: a section of the rear of a spine with one label slot per clearance,
/// a raised clearance label on the crest above each slot, and one test label printed beside it to
/// try in the slots.
///
/// The section is the cross-section of the rear profile of the page's layout (the rear curve over
/// the crest down to the back of the spine at the bed, the flat bed and the pad front) extruded along
/// X, in PETG only: the core follows the rear curve itself, without the TPU skin, since the groove
/// walls are PETG in the real base too (the label strip). Each slot is the groove, the ledge and the
/// dimples of `LabelSlots` at its clearance, `slotSweepStart` plus the index times the step, left to
/// right at `pitch`. The piece prints like the base, bottom on the bed, in half A's frame: X along
/// the piece from 0, the back of the spine at y = 0, the pad front at the far end.
///
/// The test label is a Character label of `testCharacter` in the inset style, in print orientation,
/// in front of the pad front.
public struct LabelSlotTestDesign: Sendable {
    public let input: SprueHolderInput

    public init(_ input: SprueHolderInput) {
        self.input = input.validated()
    }

    public var layout: SprueHolderLayout { SprueHolderLayout(input) }
    public var profile: RearProfile { RearProfile(layout) }

    // MARK: Dimensions

    /// The least distance between slot centers along X, in mm.
    public static let minimumPitch = 12.0
    /// The least wall between two grooves and between a groove and an end of the piece, in mm.
    public static let wall = 2.5
    /// How far each end of the piece reaches past half a pitch beyond the outer slot centers, in mm.
    public static let endMargin = 6.0
    /// How far the clearance labels rise above the crest, in mm: the height of the slot sweep labels.
    public static var labelHeight: Double { SlotSweepDesign.labelHeight }
    /// How far a clearance label keeps from the pad front, in mm.
    public static let labelMargin = 0.8
    /// The depth along Y of the band of the crest that holds the clearance labels, in mm.
    public static let labelDepth = 3.0
    /// The least distance along X between two clearance labels, in mm.
    public static let labelSpacing = 1.0
    /// The gap between the pad front and the test label on the bed, in mm.
    public static let testLabelGap = 5.0
    /// The character of the test label.
    public static let testCharacter = "G"

    /// The clearances of the slots, left to right: the start plus the index times the step.
    public var clearances: [Double] {
        (0..<input.labelSlotSweepSlots).map {
            ((input.labelSlotSweepStart + Double($0) * input.labelSlotSweepStep) * 1e9).rounded() / 1e9
        }
    }

    /// The slot of each clearance.
    public var slots: [LabelSlots] {
        let profile = profile
        return clearances.map { LabelSlots(profile: profile, clearance: $0) }
    }

    /// The distance between slot centers: 12 mm, or the widest groove floor plus the wall when that
    /// is more.
    public var pitch: Double {
        max(Self.minimumPitch, LabelSlots(profile: profile, clearance: clearances.max()!).floorWidth + Self.wall)
    }

    /// The length of the piece along X: a pitch per slot and the end margin at each end.
    public var length: Double { Double(clearances.count) * pitch + 2 * Self.endMargin }

    /// The X of the center of slot `i`.
    public func slotCenter(_ i: Int) -> Double {
        Self.endMargin + (Double(i) + 0.5) * pitch
    }

    /// The depth of the piece along Y: the pad of half A, from the back of the spine to the pad front.
    public var depth: Double { profile.padFront }

    /// The height of the piece: the crest.
    public var height: Double { profile.crestZ }

    // MARK: The section

    /// The cross-section in the YZ plane: the bed from the back to the pad front, the pad front up
    /// to the crest and the rear curve down to the back at the bed, with the samples the label back
    /// follows.
    var section: [ProfilePoint] {
        [ProfilePoint(y: 0, z: 0), ProfilePoint(y: depth, z: 0)]
            + profile.curve(samples: LabelDesign.curveSamples).dropLast()
    }

    /// The section without slots along the whole piece.
    func blank() -> any Geometry3D {
        LabelSlots.alongX(Polygon(section.map { Vector2D($0.y, $0.z) }), over: Interval(0, length))
    }

    /// The PETG section with every slot cut.
    public func core() -> any Geometry3D {
        blank()
            .subtracting {
                for (i, slot) in slots.enumerated() {
                    slot.groove(at: slotCenter(i))
                }
            }
    }

    // MARK: Clearance labels

    /// The clearance of slot `i` with two decimals: `0.35`.
    public func labelText(_ i: Int) -> String { String(format: "%.2f", clearances[i]) }

    /// Where the label of slot `i` lies on the crest: its pitch less half the label spacing on each
    /// side along X, and the band `labelMargin` behind the pad front along Y.
    public func labelRegion(_ i: Int) -> (x: Interval, y: Interval) {
        let front = depth - Self.labelMargin
        return (Interval(center: slotCenter(i), length: pitch - Self.labelSpacing),
                Interval(front - Self.labelDepth, front))
    }

    /// The raised clearance labels on the crest, reading along X: each fitted to its region, from
    /// the crest surface up to `labelHeight` above the crest top, so it touches the core without
    /// overlapping it.
    public func labels() -> any Geometry3D {
        let crest = height, drop = 2.0
        return Union {
            for i in clearances.indices {
                SlotSweepDesign.fittedLabel(labelText(i), weight: LabelText.weight, in: labelRegion(i),
                                            z: crest, sink: drop)
            }
        }
        .subtracting { blank() }
    }

    /// The section and its labels fused into one solid.
    public func fused() -> any Geometry3D {
        Union {
            core()
            labels()
        }
    }

    // MARK: The test label

    /// The test label: a Character label of `testCharacter`, inset.
    public var testLabel: LabelDesign {
        LabelDesign(profile: profile, text: Self.testCharacter, style: .inset)
    }

    /// Where the test label lies on the bed: in print orientation, centered on the piece along X,
    /// `testLabelGap` in front of the pad front.
    public func onBed(_ part: any Geometry3D) -> any Geometry3D {
        let label = testLabel
        return label.printOrientation(part)
            .translated(x: length / 2, y: depth + Self.testLabelGap + label.plateHeight / 2)
    }

    /// The test label seated in slot `i`, as its body and its text fill.
    public func seatedLabel(_ i: Int) -> (body: any Geometry3D, text: any Geometry3D) {
        let label = testLabel
        return (label.seated(label.body(), at: slotCenter(i)), label.seated(label.textPart(), at: slotCenter(i)))
    }

    // MARK: The model

    /// The Test: label slots model. With `multiMaterial` on: Label slot core, the PETG section in
    /// the core color; Label slot text, the raised clearance labels in the backbone color; Test
    /// label, the plate and the tail in the backbone color; and Test label text, the fill of the
    /// inset text in the face color. The clearance labels start at the crest, so a slicer keeps them
    /// with the section as one object. Off: Label slot section, the section and its labels fused,
    /// in the core color, and Test label, the plate and the tail with the text cavities open, in the
    /// backbone color.
    public func colored() -> any Geometry3D {
        let label = testLabel
        if input.multiMaterial {
            return Union {
                core().inPart(name: "Label slot core", color: input.coreColor)
                labels().inPart(name: "Label slot text", color: input.backboneColor)
                onBed(label.body()).inPart(name: "Test label", color: input.backboneColor)
                onBed(label.textPart()).inPart(name: "Test label text", color: input.faceColor)
            }
        }
        return Union {
            fused().inPart(name: "Label slot section", color: input.coreColor)
            onBed(label.fused()).inPart(name: "Test label", color: input.backboneColor)
        }
    }
}
