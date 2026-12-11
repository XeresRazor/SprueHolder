import Foundation
import Cadova

/// A box over three intervals.
func box(_ x: Interval, _ y: Interval, _ z: Interval) -> any Geometry3D {
    Box(x: x.length, y: y.length, z: z.length).translated(x: x.lower, y: y.lower, z: z.lower)
}

/// The frame of the base: two interleaved E-shaped halves joined by serpentine springs.
/// Each half has a spine, its working arms with a tab slot each, one solid end arm and the pad
/// core, which runs the full width with the rear curve on top. The rear skin (a separate part)
/// covers the core.
///
/// Nothing of a half hangs over an arm of the other half except the pad core, which is cut away
/// below the jaw bar bottom (`height + zClearance`) over every lane of the other half's working
/// arms, so it bridges each lane between two of its own arms. The other half's end arm reaches
/// under the pad only when the base is squeezed, at the open outer side of the base, so the pad
/// there has a relief with a 45 degree roof instead of a bridge.
public struct BaseDesign: Sendable {
    public let layout: SprueHolderLayout

    /// How far the end arm relief reaches past the end arm tip at the full squeeze, along Y.
    static let endReliefMargin = SprueHolderLayout.endReliefMargin

    public init(_ input: SprueHolderInput) {
        self.init(layout: SprueHolderLayout(input.validated()))
    }

    /// A frame over a layout used as given, without validation. The test pieces use it.
    init(layout: SprueHolderLayout) {
        self.layout = layout
        profile = RearProfile(layout)
    }

    var input: SprueHolderInput { layout.input }
    /// The rear profile of the layout.
    let profile: RearProfile
    var fullHeight: Interval { Interval(0, input.height) }

    // MARK: Halves

    /// One half without its springs: spine, working arms with their tab slots, end arm and the
    /// pad core with its key slots, shaped at the back by the rear curve. In detent mode the slot
    /// side walls carry the dimples; in friction mode the slots are smooth.
    public func body(of half: Half) -> any Geometry3D {
        switch input.retention {
        case .friction: plainBody(of: half)
        case .detent: plainBody(of: half).subtracting { dimples(of: half) }
        }
    }

    /// The half with smooth slots, before any dimple is cut. Its rear corners are rounded by the
    /// core corner cutters, a skin thickness inside the outer corners, and the skin fills the band
    /// between (`cornerBand(of:)`), so the rounded corner faces are all TPU.
    func plainBody(of half: Half) -> any Geometry3D {
        squareBody(of: half).subtracting { coreCorners(of: half) }
    }

    /// The half with smooth slots and square rear corners.
    func squareBody(of half: Half) -> any Geometry3D {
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
                placed(extrudedProfile(endRelief, x: endLane(of: half.other)), for: half)
                // Key slots
                for tooth in profile.teeth {
                    placed(extrudedProfile(tooth, x: l.keyX), for: half)
                }
            }
    }

    /// The dimple centers of `half` in the base's (x, z): two per working arm, one in each slot
    /// side wall, at the center of the seated jaw's bump. Built for either mode; `body(of:)` cuts
    /// them only in detent mode.
    func dimpleCenters(of half: Half) -> [Vector2D] {
        let jaw = JawDesign(layout: layout)
        let offset = input.tabWidth / 2 - jaw.bumpInset, z = layout.tabBottomZ + jaw.bumpCenterZ
        return layout.workingSlots(of: half).flatMap { k in
            let c = layout.slotX(slot: k).center
            return [Vector2D(c - offset, z), Vector2D(c + offset, z)]
        }
    }

    /// The dimple cutters of `half`: a cylinder of the dimple radius along Y over the slot's Y
    /// range at each dimple center. Inside the slot they cut nothing; in the side wall they leave
    /// the dimple.
    func dimples(of half: Half) -> any Geometry3D {
        let radius = JawDesign(layout: layout).dimpleRadius, samples = 64
        let y = layout.slotY(of: half)
        return Union {
            for c in dimpleCenters(of: half) {
                // A polygon with a vertex on each X extreme, so the dimple depth is exact
                extrudedXZ(Polygon((0..<samples).map { n in
                    let a = 2 * Double.pi * Double(n) / Double(samples)
                    return Vector2D(c.x + radius * cos(a), c.y + radius * sin(a))
                }), y: y)
            }
        }
    }

    /// A working arm with its tab slot cut through its full height.
    func workingArm(slot k: Int, of half: Half) -> any Geometry3D {
        box(layout.slots[k], layout.armY(of: half), fullHeight)
            .subtracting {
                box(layout.slotX(slot: k), layout.slotY(of: half), fullHeight)
            }
    }

    /// The end arm, solid, with its tip rounded in plan by the rear radius, at most half the end
    /// arm width.
    func endArm(of half: Half) -> any Geometry3D {
        let x = layout.slots[layout.endSlot(of: half)], y = layout.armY(of: half)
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

    /// The region behind and above the core surface, from behind the back of the base to the pad
    /// front.
    var rearCutter: [ProfilePoint] {
        let top = layout.crestZ + 1, front = layout.padFront(of: .a)
        return profile.offsetCurve()
            + [ProfilePoint(y: -1, z: 0), ProfilePoint(y: -1, z: top), ProfilePoint(y: front, z: top)]
    }

    /// The Y (in half A's frame) where the other half's end arm tip is at the full squeeze, less
    /// the relief margin. Never inside the spine.
    var endReliefStart: Double { layout.endReliefStart }

    /// The relief over the other half's end arm: from `endReliefStart` to past the pad front, up
    /// to the jaw bar bottom at its back wall and rising at 45 degrees toward the front, so its
    /// roof prints without support.
    var endRelief: [ProfilePoint] { profile.endRelief }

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

    /// The cutters that round the two rear corners of the core of `half`: the same squares, keeping
    /// a quarter circle of the rear radius less the skin thickness about the same centers. With a
    /// rear radius no larger than the skin thickness they take the whole square, which holds no
    /// core, since the core starts a skin thickness in from the back.
    func coreCorners(of half: Half) -> any Geometry3D {
        corners(of: half, keeping: layout.rearCornerRadius - input.skinThickness)
    }

    /// The part of the square-cornered half between the core corners and the outer corners: a
    /// band one skin thickness wide around each rounded corner, which the skin takes.
    func cornerBand(of half: Half) -> any Geometry3D {
        squareBody(of: half).intersecting {
            coreCorners(of: half).subtracting { rearCorners(of: half) }
        }
    }

    /// The two corner cutters of `half`, each a square of the rear radius in a rear corner of the
    /// base less a quarter circle of radius `keep` about the square's inner corner, up to the crest.
    func corners(of half: Half, keeping keep: Double) -> any Geometry3D {
        let r = layout.rearCornerRadius
        let back = half == .a ? 0.0 : input.depth, inward = half == .a ? 1.0 : -1.0
        return Union {
            if r > 0 {
                cornerCutter(at: Vector2D(0, back), inward: Vector2D(1, inward), radius: r, keep: keep)
                cornerCutter(at: Vector2D(input.width, back), inward: Vector2D(-1, inward), radius: r, keep: keep)
            }
        }
        .extruded(height: layout.crestZ)
    }

    /// The material outside a quarter circle of `keep` (by default `radius`) about the inner
    /// corner of a square of `radius` at `corner`, with the square reaching in the direction of
    /// `inward` (each component 1 or -1). With `keep` at 0 or less it is the whole square.
    func cornerCutter(at corner: Vector2D, inward: Vector2D, radius: Double, keep: Double? = nil) -> any Geometry2D {
        let k = keep ?? radius
        return Rectangle(radius)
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
    /// is `squeezed` shorter.
    public func springs(squeezed: Double = 0) -> any Geometry3D {
        let l = layout
        let spring = SpringDesign(
            thickness: input.beamThickness, length: input.springLength - squeezed,
            width: l.armWidth - 2 * input.springMargin, folds: input.folds, height: input.height
        )
        return Union {
            for half in Half.allCases {
                for k in l.workingSlots(of: half) {
                    spring.geometry().translated(x: l.slots[k].center, y: l.springY(of: half).lower + squeezed / 2)
                }
            }
        }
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
