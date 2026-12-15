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
/// clearance, every face moved out by it along its normal. The groove starts at the slot ledge and
/// is open at the top, where its floor runs out through the rear curve.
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

    /// The center of the bump on the flank of the side `side`, seated: `labelBumpBehindTip` in front
    /// of the tip and `labelBumpAboveLedge` above the ledge.
    public static func bumpFoot(side: Double) -> Vector3D {
        let y = L.labelTipY - L.labelBumpBehindTip
        return Vector3D(side * tailHalfWidth(atY: y), y, L.labelLedgeZ + L.labelBumpAboveLedge)
    }

    /// The detent is a low cone of eight flat facets: from a regular octagon in the flank plane,
    /// `labelBumpWidth` across the flats with two of them horizontal, up to a square top
    /// `labelBumpTop` on a side, `labelBumpHeight` proud of the flank. Facet `k` faces the direction
    /// `k` times 45 degrees in the flank plane, from along the flank toward the tip; the even ones
    /// run from a side of the octagon to a side of the square (trapezoids), the odd ones to a corner
    /// of the square (triangles). This is how far facet `k` runs in toward the center over the
    /// height.
    static func facetRun(_ k: Int) -> Double {
        let top = L.labelBumpTop / 2
        return L.labelBumpWidth / 2 - (k.isMultiple(of: 2) ? top : top * 2.0.squareRoot())
    }

    /// The distance from the bump's center line to facet `k` of the detent grown by `gap`, at the
    /// height `u` above the tail flank: the facet plane moved `gap` out along its normal.
    static func facetDistance(_ k: Int, gap: Double, at u: Double) -> Double {
        let h = L.labelBumpHeight, r = facetRun(k)
        return L.labelBumpWidth / 2 + (gap * (h * h + r * r).squareRoot() - r * u) / h
    }

    /// The section of the detent grown by `gap` at the height `u` above the tail flank, in the flank
    /// plane (x along the flank toward the tip, y up): an octagon, the corners where neighbor facets
    /// meet.
    static func octagon(gap: Double, at u: Double) -> [Vector2D] {
        (0..<8).map { k in
            let a = Double(k) * .pi / 4, b = Double(k + 1) * .pi / 4
            let p = facetDistance(k, gap: gap, at: u), q = facetDistance(k + 1, gap: gap, at: u)
            return Vector2D(p * sin(b) - q * sin(a), q * cos(a) - p * cos(b)) / sin(b - a)
        }
    }

    /// The square top of the detent grown by `gap`, `labelBumpHeight + gap` above the tail flank.
    static func square(gap: Double) -> [Vector2D] {
        let q = facetDistance(0, gap: gap, at: L.labelBumpHeight + gap)
        return [Vector2D(q, q), Vector2D(-q, q), Vector2D(-q, -q), Vector2D(q, -q)]
    }

    /// A point of the flank plane of `side`, `u` out from the tail flank, at the seated bump.
    static func onFlank(side: Double, _ p: Vector2D, out u: Double) -> Vector3D {
        let foot = bumpFoot(side: side), n = flankNormal(side: side)
        // Along the flank toward the tip, perpendicular to the normal in plan
        let along = Vector2D(side * sin(flank), cos(flank))
        return Vector3D(foot.x + p.x * along.x + u * n.x, foot.y + p.x * along.y + u * n.y, foot.z + p.y)
    }

    /// The detent grown by `gap` in the plan section through its center, of the flank of `side` at
    /// x = 0: a trapezoid from `u` out from the tail flank to the top, `labelBumpHeight + gap` out.
    public static func planSection(side: Double, gap: Double, from u: Double) -> [Vector2D] {
        let top = L.labelBumpHeight + gap
        let w0 = facetDistance(0, gap: gap, at: u), w1 = facetDistance(0, gap: gap, at: top)
        return [(-w0, u), (w0, u), (w1, top), (-w1, top)].map { p in
            let q = onFlank(side: side, Vector2D(p.0, 0), out: p.1)
            return Vector2D(q.x, q.y)
        }
    }

    /// How far a bump reaches into its tail, so the two are one solid.
    static let bumpRoot = 0.1

    /// The corners of the detent bump of the flank of `side`, seated, at x = 0: the square top and
    /// the section of the facets `bumpRoot` inside the tail, so the facets meet the flank in the
    /// regular octagon and the bump and the tail are one solid.
    static func bumpPoints(side: Double) -> [Vector3D] {
        octagon(gap: 0, at: -bumpRoot).map { onFlank(side: side, $0, out: -bumpRoot) }
            + square(gap: 0).map { onFlank(side: side, $0, out: L.labelBumpHeight) }
    }

    /// How far the corners of a bump, its root included, lie from its foot.
    public static var bumpReach: Double {
        let foot = bumpFoot(side: 1)
        return bumpPoints(side: 1).map { ($0 - foot).magnitude }.max()!
    }

    /// The detent bump of the flank of `side`, seated, at x = 0: the hull of its corners.
    static func bump(side: Double) -> any Geometry3D {
        bumpPoints(side: side).convexHull()
    }

    /// Both bumps of a tail at x = 0.
    public static func bumps() -> any Geometry3D {
        Union {
            bump(side: 1)
            bump(side: -1)
        }
    }

    /// Where the dimple cutter starts, inside the groove: halfway from the tail flank to the
    /// groove flank, so it breaks through the groove flank and stays clear of the floor corner.
    var dimpleStart: Double { clearance / 4 }

    /// The corners of the dimple of the flank of `side` at x = 0: the bump grown by half the
    /// clearance, every facet and the top moved out by it along their normals, from inside the
    /// groove: an octagon and a square.
    func dimplePoints(side: Double) -> [Vector3D] {
        let gap = clearance / 2
        return Self.octagon(gap: gap, at: dimpleStart).map { Self.onFlank(side: side, $0, out: dimpleStart) }
            + Self.square(gap: gap).map { Self.onFlank(side: side, $0, out: L.labelBumpHeight + gap) }
    }

    /// The dimple of the flank of `side` at x = 0, the hull of its corners: it recesses the groove
    /// flank and nothing else.
    func dimple(side: Double) -> any Geometry3D {
        dimplePoints(side: side).convexHull()
    }

    /// The width of a dimple on the groove flank, across its horizontal and vertical flats.
    public var dimpleWidth: Double { 2 * Self.facetDistance(0, gap: clearance / 2, at: clearance / 2) }

    /// The side of the square floor of a dimple, 0.3 mm into the groove flank.
    public var dimpleFloor: Double { 2 * Self.facetDistance(0, gap: clearance / 2, at: L.labelBumpHeight + clearance / 2) }

    /// The farthest point of a dimple of a slot at x = 0 from the slot center, along X.
    public var dimpleOuterX: Double { dimplePoints(side: 1).map(\.x).max()! }

    /// The overhang of the steepest part of a dimple's ceiling in the base, which prints with the
    /// groove flank vertical: the facet above the square, the same at every clearance, in degrees
    /// from vertical.
    public static var ceilingAngle: Double { Foundation.atan2(L.labelBumpHeight, facetRun(2)) * 180 / .pi }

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
