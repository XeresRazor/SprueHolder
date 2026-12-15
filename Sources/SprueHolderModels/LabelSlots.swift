import Foundation
import Cadova

/// The label slot of a spine at one Label clearance: a vertical dovetail groove cut straight down
/// into the rear curve, its slot ledge, the detent dimples in its flanks and the label strip around
/// it, in half A's frame (the back of the spine at y = 0, y running into the base, the bed at
/// z = 0). Everything here is plain numbers or a cutter at a given X center; `BaseDesign` and the
/// label slot test piece apply them.
///
/// The tail of a label (`LabelDesign`) has a fixed size, so the groove is the tail grown by half the
/// clearance on every face: the floor is a plane at `tipY + clearance / 2`, the flanks lie half the
/// clearance out from the tail flanks, and each dimple is the detent bump grown by half the
/// clearance about the same center. The groove starts at the slot ledge and is open at the top,
/// where its floor runs out through the rear curve.
///
/// The label strip is the band of the skin around the slot, `stripWidth` wide, from the start of the
/// skin to the point of the rear curve at y = spine thickness, where the skin ends in a face along
/// the curve normal. Inside the strip the core reaches out to the rear curve and fills the key slots
/// of the skin keys it cuts, so the groove walls are PETG over their whole length.
public struct LabelSlots: Sendable {
    public let profile: RearProfile
    public let clearance: Double

    public init(profile: RearProfile, clearance: Double) {
        self.profile = profile
        self.clearance = clearance
    }

    typealias L = SprueHolderLimits

    // MARK: The tail and the groove in plan

    /// The flank angle from the Y axis, in radians.
    static var flank: Double { L.labelFlankAngle * .pi / 180 }

    /// How far behind the back of the base the tail and groove sections reach, so they pass
    /// through the rear curve everywhere.
    static let behind = -2.0

    /// Half the width of the tail at depth `y`: half the tip at the tip, narrowing toward the back.
    public static func tailHalfWidth(atY y: Double) -> Double {
        L.labelTipWidth / 2 - (L.labelTipY - y) * tan(flank)
    }

    /// The tail in plan, centered on x = 0, from the tip back to behind the base.
    static var tailSection: [Vector2D] {
        let tip = L.labelTipY, back = behind
        let h = L.labelTipWidth / 2, b = tailHalfWidth(atY: back)
        return [Vector2D(-h, tip), Vector2D(h, tip), Vector2D(b, back), Vector2D(-b, back)]
    }

    /// The groove floor: the tail tip plus half the clearance.
    public var floorY: Double { L.labelTipY + clearance / 2 }

    /// Half the width of the groove at depth `y`: the tail flank moved out by half the clearance
    /// along its normal.
    public func grooveHalfWidth(atY y: Double) -> Double {
        Self.tailHalfWidth(atY: y) + clearance / 2 / cos(Self.flank)
    }

    /// The width of the groove at its floor.
    public var floorWidth: Double { 2 * grooveHalfWidth(atY: floorY) }

    /// The groove in plan, centered on x = 0: the tail grown by half the clearance on its tip and
    /// its flanks.
    var grooveSection: [Vector2D] {
        let f = floorY, back = Self.behind
        let h = grooveHalfWidth(atY: f), b = grooveHalfWidth(atY: back)
        return [Vector2D(-h, f), Vector2D(h, f), Vector2D(b, back), Vector2D(-b, back)]
    }

    /// Where the groove floor runs out through the rear curve: the top of the groove.
    public var runoutZ: Double { profile.section(atY: floorY).point.z }

    // MARK: The detent

    /// The unit outward normal of the flank on the side `side` (1 for +X, -1 for -X), in plan:
    /// the flanks face outward and a little toward the back, so they hold the tail.
    static func flankNormal(side: Double) -> Vector2D {
        Vector2D(side * cos(flank), -sin(flank))
    }

    /// The center of the bump's cap on the flank of the side `side`, seated: `labelBumpBehindTip`
    /// in front of the tip and `labelBumpAboveLedge` above the ledge.
    public static func bumpFoot(side: Double) -> Vector3D {
        let y = L.labelTipY - L.labelBumpBehindTip
        return Vector3D(side * tailHalfWidth(atY: y), y, L.labelLedgeZ + L.labelBumpAboveLedge)
    }

    /// The center of the bump's sphere: inside the tail, the radius less the bump height from the
    /// flank, so the cap stands `labelBumpHeight` proud of it.
    public static func bumpCenter(side: Double) -> Vector3D {
        let foot = bumpFoot(side: side), n = flankNormal(side: side)
        let inset = L.labelBumpRadius - L.labelBumpHeight
        return Vector3D(foot.x - inset * n.x, foot.y - inset * n.y, foot.z)
    }

    /// The radius of a dimple: the bump grown by half the clearance.
    public var dimpleRadius: Double { L.labelBumpRadius + clearance / 2 }

    /// The samples of the arc of a cap from its rim to its pole.
    static let capSamples = 24
    /// The segments of a cap around its axis.
    static let capSegments = 48

    /// A cap of the sphere of `radius` about the bump center of `side`: the part beyond `start`
    /// along the flank normal from the center, revolved about that normal. The arc has a vertex
    /// where it crosses `wall`, the plane of the flank it meets, and every vertex lies on the
    /// sphere, so no facet leans further from the flank than the sphere does.
    static func cap(side: Double, radius: Double, from start: Double, wall: Double) -> any Geometry3D {
        let c = bumpCenter(side: side), n = flankNormal(side: side)
        func angle(at u: Double) -> Double { acos(min(1, u / radius)) }
        let rim = angle(at: start), edge = angle(at: wall)
        let arc = [rim] + (0...capSamples).map { edge * (1 - Double($0) / Double(capSamples)) }
        let profile = [Vector2D(0, start)] + arc.map { Vector2D(radius * sin($0), radius * cos($0)) }
        return Polygon(profile)
            .revolved()
            .withSegmentation(count: capSegments)
            .rotated(y: 90°)
            .rotated(z: Angle(degrees: Foundation.atan2(n.y, n.x) * 180 / .pi))
            .translated(x: c.x, y: c.y, z: c.z)
    }

    /// How far a bump reaches into its tail, so the two are one solid.
    static let bumpRoot = 0.1

    /// The detent bump of the flank of `side`, seated, at x = 0: the cap of a sphere of the bump
    /// radius beyond the flank plane, rooted a little into the tail.
    static func bump(side: Double) -> any Geometry3D {
        let flank = L.labelBumpRadius - L.labelBumpHeight
        return cap(side: side, radius: L.labelBumpRadius, from: flank - bumpRoot, wall: flank)
    }

    /// Both bumps of a tail at x = 0.
    public static func bumps() -> any Geometry3D {
        Union {
            bump(side: 1)
            bump(side: -1)
        }
    }

    /// The dimple of the flank of `side` at x = 0: the bump's sphere grown by half the clearance,
    /// beyond the tail flank plane, so it recesses the groove flank and nothing else.
    func dimple(side: Double) -> any Geometry3D {
        let flank = L.labelBumpRadius - L.labelBumpHeight
        return Self.cap(side: side, radius: dimpleRadius, from: flank, wall: flank + clearance / 2)
    }

    /// How far each bump presses into a plain groove flank while the label slides down to its
    /// dimples, pressed toward the base as a thumb on the face presses it: the bump height less the
    /// flank gap. The flank gap is half the clearance plus what the pressed tail gains, its travel
    /// toward the base times `sin(flank)`; the tail travels until its tip meets the floor (half the
    /// clearance) or the plate back meets the rear curve (the back gap), whichever comes first. Below
    /// 0 the bumps pass without touching. 0.143 mm at the default clearance, gone from about 0.51.
    public static func insertionInterference(clearance c: Double) -> Double {
        L.labelBumpHeight - c / 2 - min(c / 2, L.labelBackGap) * sin(flank)
    }

    // MARK: Cutters

    /// The groove of this slot at the X center `x`, from the ledge to above the crest, with its two
    /// dimples: the cutter for the core (and the skin, which it does not reach inside the strip).
    public func groove(at x: Double) -> any Geometry3D {
        let top = profile.crestZ + 1
        return Polygon(grooveSection)
            .extruded(height: top - L.labelLedgeZ)
            .translated(z: L.labelLedgeZ)
            .adding {
                dimple(side: 1)
                dimple(side: -1)
            }
            .translated(x: x)
    }

    // MARK: The label strip

    /// The X range of the strip of a slot at `x`.
    public static func stripX(at x: Double) -> Interval {
        Interval(center: x, length: L.labelStripWidth)
    }

    /// The top of the strip: the point of the rear curve at y = spine thickness and the point a skin
    /// thickness in along the curve normal, the two ends of the skin's end face there.
    public var stripTop: (outer: ProfilePoint, inner: ProfilePoint) {
        let s = profile.section(atY: profile.spineThickness)
        return (s.point, s.inner)
    }

    /// The bed side of the curve normal at the strip top, in the YZ plane: everything of the pad
    /// from the skin's end face at the strip top down to the bed.
    public var stripSide: any Geometry2D {
        let s = profile.section(atY: profile.spineThickness)
        let p = s.point, t = s.tangent, n = s.normal
        @Sendable func at(_ along: Double, _ out: Double) -> Vector2D {
            Vector2D(p.y + along * t.y + out * n.y, p.z + along * t.z + out * n.z)
        }
        let reach = profile.crestZ + profile.padFront + 10
        return Polygon([at(0, -reach), at(0, reach), at(reach, reach), at(reach, -reach)])
    }

    /// The part of the skin the strip takes, in the YZ plane: the skin ribbon and its key teeth on
    /// the bed side of the curve normal at the strip top, down to the start of the skin.
    public var stripRegion: any Geometry2D {
        Polygon(profile.plainRibbon.map { Vector2D($0.y, $0.z) })
            .adding {
                for tooth in profile.teeth {
                    Polygon(tooth.map { Vector2D($0.y, $0.z) })
                }
            }
            .intersecting {
                stripSide
            }
    }

    /// The slab of the half the strip of a slot at `x` lies in: the strip width along X, from the
    /// skin's end face at the strip top down to the bed. In it the rear corner rounding cuts the core
    /// with the rear radius itself, so a strip in a rounded corner forms the corner surface in PETG.
    public func stripSlab(at x: Double) -> any Geometry3D {
        Self.alongX(stripSide, over: Self.stripX(at: x))
    }

    /// The strip of a slot at `x`: the strip region across the strip width.
    public func strip(at x: Double) -> any Geometry3D {
        Self.alongX(stripRegion, over: Self.stripX(at: x))
    }

    /// A shape in the YZ plane extruded along X over `x`, as `BaseDesign.extrudedProfile` does.
    static func alongX(_ shape: any Geometry2D, over x: Interval) -> any Geometry3D {
        shape
            .extruded(height: x.length)
            .rotated(x: 90°)
            .rotated(z: 90°)
            .translated(x: x.lower)
    }

    /// A core and a skin of a spine pad in half A's frame with this slot at the X center `x`: the
    /// core takes the strip (out to the rear curve, its key slots filled) and loses the groove and
    /// the dimples; the skin loses the strip, so it ends at the strip faces and its keys are cut
    /// through there.
    public func cut(core: any Geometry3D, skin: any Geometry3D, at x: Double) -> (core: any Geometry3D, skin: any Geometry3D) {
        let strip = strip(at: x), groove = groove(at: x)
        return (
            core
                .adding { strip }
                .subtracting { groove },
            skin
                .subtracting {
                    strip
                    groove
                }
        )
    }

    // MARK: Whether the slots fit

    /// A reason the label slots do not fit a base. `validated()` turns the slots off for any of
    /// them, and the Base description names it.
    public enum Misfit: Sendable, Equatable, CaseIterable {
        /// The base is narrower than the three plates span, `2 * labelPitch + labelPlateWidth`.
        case narrow
        /// An outer groove would reach into a rounded rear corner at its floor.
        case corner
        /// The spine is too thin for the groove floor at the largest clearance to keep `keyWall`
        /// of core to the lanes of the other half.
        case spine
        /// The groove floor runs out less than `minimumTail` above the ledge, too short a tail for
        /// the detent.
        case tail
        /// The plate is shorter than the character height plus `plateMargin`.
        case plate
        /// The strip has no room on the rear curve: its top, the point of the curve at y = spine
        /// thickness, lies on the flat crest or no higher than the start of the skin, or the top of
        /// the groove floor keeps less than `keyWall` of core to the skin's end face.
        case strip

        /// The reason, as the Base description says it.
        public var reason: String {
            switch self {
            case .narrow: "the base is narrower than the 46 mm the three label plates span"
            case .corner: "the outer slots would reach into the rounded rear corners"
            case .spine: "the spine is thinner than the 4 mm a slot needs to keep 1 mm of core to the other half's arms"
            case .tail: "the rear curve is too low for a label tail 6 mm long"
            case .plate: "the crest is too low for a label plate that holds an 11 mm character"
            case .strip: "the rear curve at the back of the spine leaves no room for the PETG strip around a slot"
            }
        }
    }

    /// The shortest tail a slot holds: the groove floor runs out at least this far above the ledge.
    public static let minimumTail = 6.0
    /// How much taller than the character height a plate is at the least.
    public static let plateMargin = 2.0

    /// The span of the three plates of a spine along X: two pitches and a plate.
    public static var slotSpan: Double { 2 * L.labelPitch + L.labelPlateWidth }

    /// The reasons the label slots do not fit the base of `layout` at its Label clearance, in the
    /// order of `Misfit`, whether or not its Label slots setting is on; empty when they fit. Plain
    /// numbers, no geometry: the width against the plates, the outer grooves against the rear
    /// corners, the spine against the floor at the largest clearance, the floor runout against the
    /// shortest tail, the plate against the character height, and the strip against the curve.
    public static func misfits(_ layout: SprueHolderLayout) -> [Misfit] {
        let input = layout.input, profile = RearProfile(layout)
        let slot = LabelSlots(profile: profile, clearance: input.labelClearance)
        let wall = SprueHolderInput.keyWall
        var result: [Misfit] = []
        if input.width < slotSpan - 1e-9 { result.append(.narrow) }
        if input.width / 2 - L.labelPitch - slot.floorWidth / 2 < layout.rearCornerRadius - 1e-9 { result.append(.corner) }
        let widest = LabelSlots(profile: profile, clearance: L.labelClearance.upperBound)
        if input.spineThickness - widest.floorY < wall - 1e-9 { result.append(.spine) }
        if slot.runoutZ - L.labelLedgeZ < minimumTail - 1e-9 { result.append(.tail) }
        let lean = L.labelLean * .pi / 180
        if (profile.crestZ - L.labelCrestMargin - L.labelBedMargin) / cos(lean) < LabelText.capHeight + plateMargin - 1e-9 {
            result.append(.plate)
        }
        if !slot.stripHoldsGroove { result.append(.strip) }
        return result
    }

    /// Whether the label slots fit the base of `layout`: `misfits(_:)` is empty.
    public static func fits(_ layout: SprueHolderLayout) -> Bool { misfits(layout).isEmpty }

    /// Whether the strip has room on the curve and holds the groove: its top lies behind the curve
    /// front, so on the curve and not on the flat crest, and above the start of the skin, and the
    /// top of the groove floor lies on the bed side of the skin's end face, at least `keyWall` from
    /// it.
    var stripHoldsGroove: Bool {
        guard profile.curveFront > max(profile.spineThickness, floorY) + 1e-9 else { return false }
        let top = stripTop, t = profile.section(atY: profile.spineThickness).tangent
        guard top.inner.z > profile.skinStartZ + 1e-9 else { return false }
        let f = ProfilePoint(y: floorY, z: runoutZ)
        guard (f.y - top.outer.y) * t.y + (f.z - top.outer.z) * t.z > 0 else { return false }
        // The distance from the floor top to the end face, the segment from the curve to the core
        let dy = top.inner.y - top.outer.y, dz = top.inner.z - top.outer.z, l = dy * dy + dz * dz
        let u = max(0, min(1, ((f.y - top.outer.y) * dy + (f.z - top.outer.z) * dz) / l))
        let ey = f.y - top.outer.y - u * dy, ez = f.z - top.outer.z - u * dz
        return (ey * ey + ez * ez).squareRoot() >= SprueHolderInput.keyWall - 1e-9
    }
}
