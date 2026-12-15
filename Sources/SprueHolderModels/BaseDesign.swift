import Foundation
import Cadova

/// A box over three intervals.
func box(_ x: Interval, _ y: Interval, _ z: Interval) -> any Geometry3D {
    Box(x: x.length, y: y.length, z: z.length).translated(x: x.lower, y: y.lower, z: z.lower)
}

/// The frame of the base: two interleaved E-shaped halves joined by serpentine springs.
/// Each half has a spine, its working arms with a tab slot each, one solid end arm and the pad
/// core, which runs the full width with the rear curve on top. The rear skin (a separate part)
/// covers the core from the crest down to half the base height; below that the core forms the
/// rear surface down to the bed.
///
/// Nothing of a half hangs over an arm of the other half except the pad core, which is cut away
/// below the jaw bar bottom (`height + zClearance`) over every lane of the other half's working
/// arms, so it bridges each lane between two of its own arms. The other half's end arm reaches
/// under the pad only when the base is squeezed, at the open outer side of the base, so the pad
/// there has a relief with a 45 degree roof instead of a bridge (`RearProfile.endRelief`). The
/// roof keeps `SprueHolderInput.keyWall` of core under the skin; where it could not, the relief
/// starts further forward and the end arms are shorter (`SprueHolderLayout.endArmY(of:)`).
public struct BaseDesign: Sendable {
    public let layout: SprueHolderLayout

    public init(_ input: SprueHolderInput) {
        self.init(layout: SprueHolderLayout(input.validated()))
    }

    /// A frame over a layout used as given, without validation. The test pieces use it.
    init(layout: SprueHolderLayout) {
        self.layout = layout
        profile = RearProfile(layout)
        labelSlots = layout.input.labelSlots ? LabelSlots(profile: profile, clearance: layout.input.labelClearance) : nil
    }

    var input: SprueHolderInput { layout.input }
    /// The rear profile of the layout.
    let profile: RearProfile
    /// The label slot of the spines at the Label clearance, the same at every slot center
    /// (`SprueHolderLayout.labelSlotCenters`); nil with Label slots off.
    let labelSlots: LabelSlots?
    var fullHeight: Interval { Interval(0, input.height) }

    // MARK: Halves

    /// One half without its springs: spine, working arms with their smooth tab slots, end arm and
    /// the pad core with its key slots, shaped at the back by the rear curve. Its rear corners are
    /// rounded by the core corner cutters: above the start of the skin a skin thickness inside the
    /// outer corners, with the skin filling the band between (`cornerBand(of:)`), so the rounded
    /// corner faces are TPU there; below it with the rear radius itself, so they are PETG.
    ///
    /// With Label slots on, the core of each spine also takes the label strip of each slot (out to
    /// the rear curve, its key slots filled) and loses the label groove and its dimples
    /// (`LabelSlots`), at the slot centers of `SprueHolderLayout.labelSlotCenters`; half B's
    /// strips and grooves are half A's turned about the center, like the rest of the half.
    public func body(of half: Half) -> any Geometry3D {
        guard labelSlots != nil else {
            return squareBody(of: half).subtracting { coreCorners(of: half) }
        }
        return squareBody(of: half)
            .adding { labelStrips(of: half) }
            .subtracting {
                coreCorners(of: half)
                labelGrooves(of: half)
            }
    }

    // MARK: Label slots

    /// The label strips of the spine of `half`, empty with Label slots off: the skin ribbon and its
    /// key teeth over the strip width of each slot, from the start of the skin up to the skin's end
    /// face at the strip top. The core takes them and the skin loses them.
    func labelStrips(of half: Half) -> any Geometry3D {
        Union {
            if let slots = labelSlots {
                placed(Union { for x in layout.labelSlotCenters { slots.strip(at: x) } }, for: half)
            }
        }
    }

    /// The label grooves of the spine of `half` with their dimples, empty with Label slots off. They
    /// cut the core and the skin.
    func labelGrooves(of half: Half) -> any Geometry3D {
        Union {
            if let slots = labelSlots {
                placed(Union { for x in layout.labelSlotCenters { slots.groove(at: x) } }, for: half)
            }
        }
    }

    /// The slabs of the label strips of the spine of `half` (`LabelSlots.stripSlab(at:)`), empty
    /// with Label slots off: in them the rear corners of the core are rounded with the rear radius
    /// itself, so a strip in a rounded corner forms the corner in PETG and the skin's corner band
    /// ends at the strip faces.
    func labelStripSlabs(of half: Half) -> any Geometry3D {
        Union {
            if let slots = labelSlots {
                placed(Union { for x in layout.labelSlotCenters { slots.stripSlab(at: x) } }, for: half)
            }
        }
    }

    /// The half with square rear corners, and with the pocket fillets at its arm roots.
    func squareBody(of half: Half) -> any Geometry3D {
        let body = unfilletedBody(of: half)
        guard layout.pocketCornerRadius > 0 else { return body }
        return body.adding { pocketFillets(of: half) }
    }

    /// The half with square rear corners and square arm roots.
    func unfilletedBody(of half: Half) -> any Geometry3D {
        let l = layout
        return box(Interval(0, input.width), l.spineY(of: half), fullHeight)
            .adding {
                for k in l.workingSlots(of: half) {
                    workingArm(slot: k, of: half)
                }
                endArm(of: half)
                placed(extrudedProfile(profile.coreOutline, x: Interval(0, input.width)), for: half)
            }
            .subtracting {
                // Everything behind the core surface of the rear curve
                placed(extrudedProfile(rearCutter, x: Interval(0, input.width)), for: half)
                // The lanes of the other half's working arms under the pad
                for k in l.workingSlots(of: half.other) {
                    box(Interval(l.slots[k - 1].upper, l.slots[k + 1].lower), bridgeY(of: half), Interval(0, l.jawBottomZ))
                }
                // The relief over the other half's end arm
                placed(extrudedProfile(profile.endRelief, x: endLane(of: half.other)), for: half)
                // Key slots
                for tooth in profile.teeth {
                    placed(extrudedProfile(tooth, x: l.keyX), for: half)
                }
            }
    }

    /// A working arm with its tab slot cut through its full height, and the two corners of its tip
    /// rounded in plan with the arm tip radius.
    func workingArm(slot k: Int, of half: Half) -> any Geometry3D {
        let x = layout.slots[k]
        let radius = layout.armTipRadius
        let tip = layout.armTipY(of: half)
        let inward = half == .a ? -1.0 : 1.0
        return box(x, layout.armY(of: half), fullHeight)
            .subtracting {
                box(layout.slotX(slot: k), layout.slotY(of: half), fullHeight)
                // The tip corners, cut from the box so the sides of the arm stay its own faces
                if radius > 0 {
                    Union {
                        cornerCutter(at: Vector2D(x.lower, tip), inward: Vector2D(1, inward), radius: radius)
                        cornerCutter(at: Vector2D(x.upper, tip), inward: Vector2D(-1, inward), radius: radius)
                    }
                    .extruded(height: input.height)
                }
            }
    }

    /// The pocket fillets of `half`: at every inside corner of its arm roots
    /// (`SprueHolderLayout.pocketCorners(of:)`) a quarter round of the pocket corner radius,
    /// tangent to the side of the arm and to the spine face, through the height of the arms.
    func pocketFillets(of half: Half) -> any Geometry3D {
        let y = layout.spineFaceY(of: half), into = half == .a ? 1.0 : -1.0
        let radius = layout.pocketCornerRadius
        return Union {
            for corner in layout.pocketCorners(of: half) {
                cornerCutter(at: Vector2D(corner.x, y), inward: Vector2D(corner.toward, into), radius: radius)
            }
        }
        .extruded(height: input.height)
    }

    /// The end arm, solid, with its tip rounded in plan by the rear radius, at most half the end
    /// arm width.
    func endArm(of half: Half) -> any Geometry3D {
        let x = layout.slots[layout.endSlot(of: half)], y = layout.endArmY(of: half)
        let radius = layout.endArmTipRadius
        let tip = half == .a ? y.upper : y.lower
        let inward = half == .a ? -1.0 : 1.0
        return Rectangle(x: x.length, y: y.length)
            .translated(x: x.lower, y: y.lower)
            .subtracting {
                if radius > 0 {
                    cornerCutter(at: Vector2D(x.lower, tip), inward: Vector2D(1, inward), radius: radius)
                    cornerCutter(at: Vector2D(x.upper, tip), inward: Vector2D(-1, inward), radius: radius)
                }
            }
            .extruded(height: input.height)
    }

    /// The Y range over which the pad bridges the other half's lanes: from the spine to the pad
    /// front.
    func bridgeY(of half: Half) -> Interval {
        half == .a ? Interval(input.spineThickness, layout.padFront(of: .a))
                   : Interval(layout.padFront(of: .b), input.depth - input.spineThickness)
    }

    /// The X lane of the end arm of `half`: the end arm and the gap beside it, out to the side of
    /// the base.
    func endLane(of half: Half) -> Interval {
        let e = layout.endSlot(of: half)
        return e == 0 ? Interval(0, layout.slots[1].lower) : Interval(layout.slots[e - 1].upper, input.width)
    }

    // MARK: Profiles in the YZ plane (half A's, placed for each half)

    /// The region behind and above the core surface (`RearProfile.coreSurface`), from behind the
    /// back of the base to the pad front.
    var rearCutter: [ProfilePoint] {
        let top = layout.crestZ + 1, front = layout.padFront(of: .a)
        return profile.coreSurface
            + [ProfilePoint(y: -1, z: 0), ProfilePoint(y: -1, z: top), ProfilePoint(y: front, z: top)]
    }

    /// A closed YZ profile extruded along X over `x`.
    func extrudedProfile(_ points: [ProfilePoint], x: Interval) -> any Geometry3D {
        Polygon(points.map { Vector2D($0.y, $0.z) })
            .extruded(height: x.length)
            .rotated(x: 90°)
            .rotated(z: 90°)
            .translated(x: x.lower)
    }

    /// Geometry built in half A's frame placed for `half`. Half B's pad is half A's turned 180
    /// degrees about Z; for a shape whose X range is chosen per half this is a mirror in Y.
    func placed(_ geometry: any Geometry3D, for half: Half) -> any Geometry3D {
        half == .a ? geometry : geometry.flipped(along: .y).translated(y: input.depth)
    }

    // MARK: Plan corners

    /// The cutters that round the two rear corners of `half` in plan with the rear radius
    /// (`SprueHolderLayout.rearCornerRadius`): the outer surface of the half with its skin.
    func rearCorners(of half: Half) -> any Geometry3D {
        corners(of: half, keeping: layout.rearCornerRadius)
    }

    /// The cutters that round the two rear corners of the core of `half`. Above the start of the
    /// skin (`SprueHolderLayout.skinStartZ`) they are the same squares keeping a quarter circle of
    /// the rear radius less the skin thickness about the same centers, so the skin wraps the corner;
    /// with a rear radius no larger than the skin thickness they take the whole square, which holds
    /// no core there, since the core starts a skin thickness in from the back. Below the start they
    /// are the outer corner cutters, since the core carries the full rear outline there.
    ///
    /// With Label slots on, the upper cutters leave out the slabs of the label strips
    /// (`labelStripSlabs(of:)`), where the outer corner cutters round the core through its full
    /// height, since a strip takes the skin there.
    func coreCorners(of half: Half) -> any Geometry3D {
        let e = Self.cornerOvershoot, start = layout.skinStartZ
        guard labelSlots != nil else {
            return Union {
                corners(of: half, keeping: layout.rearCornerRadius - input.skinThickness, z: Interval(start, layout.crestZ + e))
                corners(of: half, keeping: layout.rearCornerRadius, z: Interval(-e, start))
            }
        }
        return Union {
            corners(of: half, keeping: layout.rearCornerRadius - input.skinThickness, z: Interval(start, layout.crestZ + e))
                .subtracting { labelStripSlabs(of: half) }
            corners(of: half, keeping: layout.rearCornerRadius)
        }
    }

    /// The part of the square-cornered half between the core corners and the outer corners: a
    /// band one skin thickness wide around each rounded corner, above the start of the skin, which
    /// the skin takes.
    func cornerBand(of half: Half) -> any Geometry3D {
        squareBody(of: half).intersecting {
            coreCorners(of: half).subtracting { rearCorners(of: half) }
        }
    }

    /// How far the rear corner cutters reach past the side, the back, the bed and the crest. None
    /// of their faces lies in a face of the half or the skin, so the cut leaves no face without
    /// volume behind on the side, the back or the bed.
    static let cornerOvershoot = 1.0

    /// The two corner cutters of `half`, each a square of the rear radius in a rear corner of the
    /// base less a quarter circle of radius `keep` about the square's inner corner, over `z` (by
    /// default from below the bed to above the crest), and grown out past the side and the back by
    /// `cornerOvershoot`.
    func corners(of half: Half, keeping keep: Double, z: Interval? = nil) -> any Geometry3D {
        let r = layout.rearCornerRadius, e = Self.cornerOvershoot
        let span = z ?? Interval(-e, layout.crestZ + e)
        let back = half == .a ? 0.0 : input.depth, inward = half == .a ? 1.0 : -1.0
        return Union {
            if r > 0 {
                cornerCutter(at: Vector2D(0, back), inward: Vector2D(1, inward), radius: r, keep: keep, overshoot: e)
                cornerCutter(at: Vector2D(input.width, back), inward: Vector2D(-1, inward), radius: r, keep: keep, overshoot: e)
            }
        }
        .extruded(height: span.length)
        .translated(z: span.lower)
    }

    /// The material outside a quarter circle of `keep` (by default `radius`) about the inner
    /// corner of a square of `radius` at `corner`, with the square reaching in the direction of
    /// `inward` (each component 1 or -1). With `keep` at 0 or less it is the whole square. With an
    /// `overshoot` the square also reaches that far out past `corner` on both sides.
    func cornerCutter(at corner: Vector2D, inward: Vector2D, radius: Double, keep: Double? = nil,
                      overshoot: Double = 0) -> any Geometry2D {
        let k = keep ?? radius
        return Rectangle(radius + overshoot)
            .translated(x: -overshoot, y: -overshoot)
            .subtracting {
                if k > 0 {
                    Circle(radius: k).translated(x: radius, y: radius)
                }
            }
            .scaled(inward)
            .translated(corner)
    }

    // MARK: Springs

    /// The springs under every working arm of both halves. With `squeezed` > 0 the base is
    /// squeezed by that much: each half has moved `squeezed / 2` toward the other, so each spring
    /// is `squeezed` shorter. The spring root fillets blend the end runs into the arm tip and the
    /// opposite spine (`rootFillets(of:half:)`); their radii are the layout's, at rest.
    public func springs(squeezed: Double = 0) -> any Geometry3D {
        let l = layout
        let spring = SpringDesign(
            thickness: input.beamThickness, length: input.springLength - squeezed,
            width: l.springSpan, folds: input.folds, height: input.height
        )
        return Union {
            for half in Half.allCases {
                let shape: any Geometry3D = l.springRootFillet > 0
                    ? spring.geometry().adding { rootFillets(of: spring, half: half).extruded(height: input.height) }
                    : spring.geometry()
                for k in l.workingSlots(of: half) {
                    shape.translated(x: l.slots[k].center, y: l.springY(of: half).lower + squeezed / 2)
                }
            }
        }
    }

    /// The root fillets of a spring of `half` in the spring's own frame. A spring of half A starts
    /// on its arm tip and ends on half B's spine; a spring of half B starts on half A's spine and
    /// ends on its arm tip. At an arm tip the free end of the run is the spring edge margin from
    /// the side of the arm, whose corner is rounded with the arm tip radius.
    func rootFillets(of spring: SpringDesign, half: Half) -> any Geometry2D {
        let l = layout
        let tip = SpringDesign.Root(
            radius: l.springTipRootFillet, liftRadius: l.springLiftFillet,
            corner: .init(margin: input.springMargin, radius: l.armTipRadius)
        )
        let spine = SpringDesign.Root(radius: l.springRootFillet, liftRadius: l.springLiftFillet)
        return half == .a ? spring.rootFillets(start: tip, end: spine) : spring.rootFillets(start: spine, end: tip)
    }

    /// Both halves and the springs. `squeezed` = 0 is the printed position.
    public func geometry(squeezed: Double = 0) -> any Geometry3D {
        Union {
            body(of: .a).translated(y: squeezed / 2)
            body(of: .b).translated(y: -squeezed / 2)
            springs(squeezed: squeezed)
        }
    }
}
