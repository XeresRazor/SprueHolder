import Cadova

/// The TPU rear skin of the base: a layer of constant thickness over each pad and the
/// back of its spine, along the rear curve from the crest down to half the base height
/// (`SprueHolderLayout.skinStartZ`) and across the full width, locked to the core by dovetail keys
/// that fill the core's key slots. Its bottom face is horizontal and rests on the core, which
/// forms the rear surface below it, so the skin's lowest point lies above the core's and a slicer
/// groups the core and the skin of the 3MF as one object.
///
/// Each half's skin is the plain ribbon of `RearProfile` (between the rear curve and the curve
/// offset inward by the skin thickness, down to the start of the skin) extruded across the full
/// width, plus the teeth extruded over `SprueHolderLayout.keyX`. The teeth are the same trapezoids
/// the frame cuts as key slots, and the ribbon's inner edge and bottom face are the same chord
/// polygon the frame's rear cutter uses (`RearProfile.coreSurface`), so skin and core meet at their
/// surfaces with no overlap and no air gap. (`skinRibbon` splices the teeth into the chords and so
/// differs from the core by a sliver at each neck; it is not extruded here.) The rear corners are
/// rounded in plan by the frame's outer corner cutters, and above the start of the skin the skin
/// wraps each rounded corner: the frame rounds its core a skin thickness further in there, and the
/// skin takes the band between (`BaseDesign.cornerBand(of:)`), so those corner faces are TPU.
///
/// With Label slots on, the label strips take the skin around each label slot
/// (`BaseDesign.labelStripSlabs(of:)`): the skin ends at the strip's side faces and at its end face
/// along the curve normal at the strip top, and its keys are cut through at the side faces. Above
/// the strip tops it runs on across the whole width, so each half's skin stays one piece, a band
/// along the crest with fingers down to the start of the skin between the strips.
///
/// The skin lies on the rear curve, above the pad core. `RearProfile` keeps at least
/// `SprueHolderInput.keyWall` of core between the skin and the lanes cut under the pad and the
/// roof of the relief over the other half's end arm, so the skin follows neither.
public struct RearSkinDesign: Sendable {
    public let frame: BaseDesign

    public init(_ input: SprueHolderInput) {
        frame = BaseDesign(input)
    }

    /// A skin over a frame used as given, without validation. The test pieces use it.
    init(frame: BaseDesign) {
        self.frame = frame
    }

    var input: SprueHolderInput { frame.layout.input }

    /// The skin of `half`. With `squeezed` > 0 the half has moved `squeezed / 2` toward the other,
    /// as in `BaseDesign.geometry(squeezed:)`.
    public func geometry(of half: Half, squeezed: Double = 0) -> any Geometry3D {
        let profile = frame.profile
        let keys = frame.layout.keyX
        // Half B's skin is half A's turned 180 degrees about Z. Every piece here runs the full
        // width or over an X range symmetric about the middle, so that is a mirror in Y.
        let skin = Union {
            frame.placed(
                Union {
                    frame.extrudedProfile(profile.plainRibbon, x: Interval(0, input.width))
                    for tooth in profile.teeth {
                        frame.extrudedProfile(tooth, x: keys)
                    }
                },
                for: half
            )
            .subtracting { frame.rearCorners(of: half) }
            // The band around each rounded rear corner, so the corner faces are all TPU
            frame.cornerBand(of: half)
        }
        // The label strips take the skin and its keys, which end at the strip faces. The skin is
        // cut by the slab of each strip, which holds nothing else of the skin and meets it only in
        // the strip faces, so no face of the rear curve is cut along itself
        let slotted: any Geometry3D = frame.labelSlots == nil ? skin : skin.subtracting {
            frame.labelStripSlabs(of: half)
        }
        return slotted.translated(y: half == .a ? squeezed / 2 : -squeezed / 2)
    }

    /// Both skins, each moved with its half.
    public func all(squeezed: Double = 0) -> any Geometry3D {
        Union {
            geometry(of: .a, squeezed: squeezed)
            geometry(of: .b, squeezed: squeezed)
        }
    }
}
