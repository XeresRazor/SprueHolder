import Cadova

/// The TPU rear skin of the base: a layer of constant thickness over each pad and the
/// back of its spine, along the rear curve and across the full width, locked to the core by
/// dovetail keys that fill the core's key slots.
///
/// Each half's skin is the plain ribbon of `RearProfile` (between the rear curve and the curve
/// offset inward by the skin thickness) extruded across the full width, plus the teeth extruded
/// over `SprueHolderLayout.keyX`. The teeth are the same trapezoids the frame cuts as key slots,
/// and the ribbon's inner edge is the same chord polygon the frame's rear cutter uses, so skin and
/// core meet at their surfaces with no overlap and no air gap. (`skinRibbon` splices the teeth
/// into the chords and so differs from the core by a sliver at each neck; it is not extruded
/// here.) The rear corners are rounded in plan by the frame's outer corner cutters, and the skin
/// wraps each rounded corner: the frame rounds its core a skin thickness further in, and the skin
/// takes the band between (`BaseDesign.cornerBand(of:)`), so a rounded corner face is all TPU.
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
        return Union {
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
        .translated(y: half == .a ? squeezed / 2 : -squeezed / 2)
    }

    /// Both skins, each moved with its half.
    public func all(squeezed: Double = 0) -> any Geometry3D {
        Union {
            geometry(of: .a, squeezed: squeezed)
            geometry(of: .b, squeezed: squeezed)
        }
    }
}
