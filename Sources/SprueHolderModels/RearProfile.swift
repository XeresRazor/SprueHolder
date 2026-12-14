import Foundation

/// A point in the YZ plane: `y` along the depth of the holder, `z` up from the bed.
public struct ProfilePoint: Sendable, Equatable {
    public var y: Double
    public var z: Double

    public init(y: Double, z: Double) {
        self.y = y
        self.z = z
    }
}

/// The rear profile of half A's pad, in the YZ plane, as plain numbers. Half B's profile is the
/// same one turned 180 degrees about Z.
///
/// One cubic Bezier runs from the crest `(curveFront, crestZ)` with a horizontal tangent to the
/// bed at the back `(0, 0)` with a vertical tangent, so the back of the spine has no overhang.
/// `curveFront` is the pad front, unless the pad is so long or the crest so low that the curve
/// would come within `SprueHolderInput.keyWall` of the lanes under the pad: then it is the longest
/// curve that keeps that core, and the crest runs flat from it to the pad front. The skin covers
/// the curve from the crest down to `skinStartZ`, half the base height, where its bottom face is
/// horizontal (`skinStart`). Under the skin the core follows the curve offset inward by the skin
/// thickness; below `skinStartZ` the core reaches out to the curve itself, so the skin's bottom
/// face rests on core (`coreSurface`). The skin carries dovetail keys that reach into the core.
///
/// The core is cut away under the pad: the lane of the other half's working arms (`lane`) and the
/// relief over the other half's end arm (`endRelief`). The keys sit only where their slots keep
/// at least `SprueHolderInput.keyWall` of core to those cuts, to the start of the skin and to the
/// pad front (`keyRanges(keyDepth:)`).
public struct RearProfile: Sendable {
    /// The keys run along X from at least this far in from each side: the ribbon without keys runs
    /// the full width, the keys over `SprueHolderLayout.keyX`, which also keeps them clear of the
    /// rounded rear corners.
    public static let keyEndWall = 2.0

    /// A tooth is a trapezoid: `neckFactor * keyDepth` wide where it joins the ribbon.
    public static let neckFactor = 1.0
    /// A tooth is `innerFactor * keyDepth` wide at its inner end, wider than the neck, so it
    /// cannot pull out along the normal.
    public static let innerFactor = 1.4

    public let padFront: Double
    public let crestZ: Double
    public let skinThickness: Double
    public let keyDepth: Double
    public let skinKeys: Int
    /// The back of the lane under the pad: the inner face of the spine.
    public let spineThickness: Double
    /// The top of the lane under the pad: the jaw bar bottom.
    public let laneTopZ: Double
    /// Where the relief over the other half's end arm starts: `SprueHolderLayout.endReliefStart`,
    /// or further forward when the 45 degree roof would leave less than
    /// `SprueHolderInput.keyWall` of core under the skin. The other half's end arm then stops
    /// short to match (`SprueHolderLayout.endArmY(of:)`).
    public let reliefStart: Double
    /// Where the curve leaves the flat crest: the pad front, or nearer the back for a long pad or
    /// a low crest.
    public let curveFront: Double
    /// Where the skin starts above the bed: `SprueHolderLayout.skinStartZ`.
    public let skinStartZ: Double

    public init(_ layout: SprueHolderLayout) {
        padFront = layout.padFront(of: .a)
        crestZ = layout.crestZ
        skinStartZ = layout.skinStartZ
        skinThickness = layout.input.skinThickness
        keyDepth = layout.input.keyDepth
        skinKeys = layout.input.skinKeys
        spineThickness = layout.input.spineThickness
        laneTopZ = layout.jawBottomZ
        (curveFront, reliefStart) = Self.shape(layout)
        cumulative = []
        toothArcLengths = []
        cumulative = cumulativeTable()
        toothArcLengths = spread(skinKeys, ranges: keyRanges(keyDepth: keyDepth))
    }

    // MARK: The cuts under the pad

    /// The lane of the other half's working arms under the pad: from the spine to the pad front,
    /// up to the jaw bar bottom. `BaseDesign` cuts it over each such lane in X.
    public var lane: [ProfilePoint] {
        [ProfilePoint(y: spineThickness, z: 0), ProfilePoint(y: padFront, z: 0),
         ProfilePoint(y: padFront, z: laneTopZ), ProfilePoint(y: spineThickness, z: laneTopZ)]
    }

    /// The relief over the other half's end arm: from `reliefStart` to past the pad front, up to
    /// the jaw bar bottom at its back wall and rising at 45 degrees toward the front, so its roof
    /// prints without support. `BaseDesign` cuts it over the other half's end arm lane in X.
    public var endRelief: [ProfilePoint] {
        let y0 = reliefStart, end = padFront + 1, z0 = laneTopZ
        return [ProfilePoint(y: y0, z: 0), ProfilePoint(y: end, z: 0),
                ProfilePoint(y: end, z: z0 + end - y0), ProfilePoint(y: y0, z: z0)]
    }

    /// Everything a key slot keeps core to: the lane, the end relief, the region below the start
    /// of the skin (which holds the bed) and the space in front of the pad.
    var keyObstacles: [[ProfilePoint]] {
        let far = padFront + crestZ + 10
        return [lane, endRelief,
                [ProfilePoint(y: -far, z: -far), ProfilePoint(y: far, z: -far), ProfilePoint(y: far, z: skinStartZ), ProfilePoint(y: -far, z: skinStartZ)],
                [ProfilePoint(y: padFront, z: -far), ProfilePoint(y: far, z: -far), ProfilePoint(y: far, z: far), ProfilePoint(y: padFront, z: far)]]
    }

    // MARK: The curve

    /// The Bezier control points of a curve from `(front, crest)` to the bed at the back.
    private static func controls(front: Double, crest: Double) -> [ProfilePoint] {
        [ProfilePoint(y: front, z: crest),
         ProfilePoint(y: front - 0.6 * front, z: crest),
         ProfilePoint(y: 0, z: 0.6 * crest),
         ProfilePoint(y: 0, z: 0)]
    }

    private var controls: [ProfilePoint] { Self.controls(front: curveFront, crest: crestZ) }

    private static func point(at t: Double, _ p: [ProfilePoint]) -> ProfilePoint {
        let u = 1 - t
        let a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t
        return ProfilePoint(y: a * p[0].y + b * p[1].y + c * p[2].y + d * p[3].y,
                            z: a * p[0].z + b * p[1].z + c * p[2].z + d * p[3].z)
    }

    /// The unit tangent in the direction of travel, crest to bed.
    private static func unitTangent(at t: Double, _ p: [ProfilePoint]) -> ProfilePoint {
        let u = 1 - t
        let a = 3 * u * u, b = 6 * u * t, c = 3 * t * t
        let d = ProfilePoint(
            y: a * (p[1].y - p[0].y) + b * (p[2].y - p[1].y) + c * (p[3].y - p[2].y),
            z: a * (p[1].z - p[0].z) + b * (p[2].z - p[1].z) + c * (p[3].z - p[2].z))
        let n = (d.y * d.y + d.z * d.z).squareRoot()
        return ProfilePoint(y: d.y / n, z: d.z / n)
    }

    /// The point of the curve offset inward by `skin` along the normal at `t`.
    private static func offsetPoint(at t: Double, _ p: [ProfilePoint], skin: Double) -> ProfilePoint {
        let c = point(at: t, p), d = unitTangent(at: t, p)
        // The outward normal is (d.z, -d.y)
        return ProfilePoint(y: c.y - skin * d.z, z: c.z + skin * d.y)
    }

    private func point(at t: Double) -> ProfilePoint { Self.point(at: t, controls) }

    private func unitTangent(at t: Double) -> ProfilePoint { Self.unitTangent(at: t, controls) }

    /// The unit normal pointing out of the pad (up and toward the back). The core lies on the
    /// opposite side.
    private func outwardNormal(at t: Double) -> ProfilePoint {
        let d = unitTangent(at: t)
        return ProfilePoint(y: d.z, z: -d.y)
    }

    private func offsetPoint(at t: Double) -> ProfilePoint { Self.offsetPoint(at: t, controls, skin: skinThickness) }

    /// Whether the crest runs flat from `curveFront` to the pad front.
    var hasFlatCrest: Bool { curveFront < padFront - 1e-9 }

    /// The rear surface from the pad front to the bed: the flat crest from the pad front when there
    /// is one, then `samples + 1` points of the Bezier at equal parameter steps.
    public func curve(samples: Int = 32) -> [ProfilePoint] {
        (hasFlatCrest ? [ProfilePoint(y: padFront, z: crestZ)] : []) + bezierCurve(samples: samples)
    }

    /// The curve moved `skinThickness` inward along the normal, point for point with
    /// `curve(samples:)`: the flat crest a skin thickness lower, then
    /// `curve(i) - skinThickness * normal(i)` along the Bezier.
    public func offsetCurve(samples: Int = 32) -> [ProfilePoint] {
        (hasFlatCrest ? [ProfilePoint(y: padFront, z: crestZ - skinThickness)] : []) + bezierOffset(samples: samples)
    }

    private func bezierCurve(samples: Int) -> [ProfilePoint] {
        (0...samples).map { point(at: Double($0) / Double(samples)) }
    }

    private func bezierOffset(samples: Int) -> [ProfilePoint] {
        (0...samples).map { offsetPoint(at: Double($0) / Double(samples)) }
    }

    // MARK: The curve and the relief across the page ranges

    /// The core top (`offsetCurve()`, with its 32 chords as the frame cuts it) for a curve from
    /// `front` and a pad front at `padFront`.
    private static func coreTop(front: Double, padFront: Double, crest: Double, skin: Double) -> [ProfilePoint] {
        let p = controls(front: front, crest: crest)
        let flat = front < padFront - 1e-9 ? [ProfilePoint(y: padFront, z: crest - skin)] : []
        return flat + (0...32).map { offsetPoint(at: Double($0) / 32, p, skin: skin) }
    }

    /// The least height of a polyline above a line `z = base + slope * (y - from)` over
    /// `[from, to]`: at its vertices in that range and at both ends (the least lies at one of them).
    private static func clearance(_ line: [ProfilePoint], from: Double, to: Double, base: Double, slope: Double) -> Double {
        var least = Double.infinity
        func check(_ y: Double, _ z: Double) { least = min(least, z - (base + slope * (y - from))) }
        for (a, b) in zip(line, line.dropFirst()) {
            let lo = min(a.y, b.y), hi = max(a.y, b.y)
            if a.y >= from && a.y <= to { check(a.y, a.z) }
            for y in [from, to] where y >= lo && y <= hi && hi - lo > 1e-12 {
                check(y, a.z + (y - a.y) / (b.y - a.y) * (b.z - a.z))
            }
        }
        if let last = line.last, last.y >= from && last.y <= to { check(last.y, last.z) }
        return least
    }

    /// Where the curve leaves the flat crest and where the end relief starts, for a layout. The
    /// curve runs from the pad front when its core keeps `keyWall` over the lanes (from the spine
    /// to the pad front, up to the jaw bar bottom); otherwise from the longest front that does, found
    /// by bisection. The relief starts at `endReliefStart` when its roof leaves `keyWall` of core;
    /// otherwise at the nearest start to it that does. At the defaults both are as the layout gives
    /// them. `validated()` keeps the thumbrest height at least the skin thickness plus `keyWall`, so
    /// a flat crest over the lanes and a relief ending at the pad front always keep the core.
    static func shape(_ layout: SprueHolderLayout) -> (curveFront: Double, reliefStart: Double) {
        let front = layout.padFront(of: .a), crest = layout.crestZ, skin = layout.input.skinThickness
        let top = layout.jawBottomZ, wall = SprueHolderInput.keyWall, spine = layout.input.spineThickness
        func lanesClear(_ curveFront: Double) -> Bool {
            let core = coreTop(front: curveFront, padFront: front, crest: crest, skin: skin)
            return clearance(core, from: spine, to: front, base: top, slope: 0) >= wall - 1e-9
        }
        var curveFront = front
        if !lanesClear(front) {
            var (bad, good) = (front, min(spine, front))
            for _ in 0..<50 {
                let mid = (bad + good) / 2
                if lanesClear(mid) { good = mid } else { bad = mid }
            }
            curveFront = good
        }
        let core = coreTop(front: curveFront, padFront: front, crest: crest, skin: skin)
        func roofClear(_ start: Double) -> Bool {
            start >= front || clearance(core, from: start, to: front, base: top, slope: 1) >= wall - 1e-9
        }
        var start = layout.endReliefStart
        if !roofClear(start) {
            var (bad, good) = (start, front)
            for _ in 0..<50 {
                let mid = (bad + good) / 2
                if roofClear(mid) { good = mid } else { bad = mid }
            }
            start = good
        }
        return (curveFront, start)
    }

    // MARK: Whether the skin fits

    /// Whether the skin fits the pad: the core surface under it, `offsetCurve()` with the chords
    /// the frame cuts, runs without a loop (no two of its chords cross; a loop forms where the
    /// curve turns more tightly than the skin is thick) and keeps `SprueHolderInput.keyWall` of core
    /// over the lanes under the pad, from the spine to the pad front. `validated()` keeps it true.
    public var skinFits: Bool {
        let core = offsetCurve()
        func side(_ a: ProfilePoint, _ b: ProfilePoint, _ c: ProfilePoint) -> Double {
            (b.y - a.y) * (c.z - a.z) - (b.z - a.z) * (c.y - a.y)
        }
        for i in 0..<(core.count - 1) {
            for j in (i + 2)..<max(i + 2, core.count - 1) {
                let a = core[i], b = core[i + 1], c = core[j], d = core[j + 1]
                if side(a, b, c) * side(a, b, d) < 0 && side(c, d, a) * side(c, d, b) < 0 { return false }
            }
        }
        return Self.clearance(core, from: spineThickness, to: padFront, base: laneTopZ, slope: 0)
            >= SprueHolderInput.keyWall - 1e-9
    }

    /// The thickest skin, in 0.1 mm steps down from `limit` (the thickest skin of the page if nil)
    /// to the thinnest, that fits the pad of `input` (`skinFits`), with the thumbrest at least the
    /// skin plus `SprueHolderInput.keyWall` as `validated()` keeps it. The thinnest skin of the page
    /// when none fits. `validated()` lowers the skin to it.
    public static func maximumSkinThickness(for input: SprueHolderInput, upTo limit: Double? = nil) -> Double {
        let range = SprueHolderLimits.skinThickness
        var skin = clamp(limit ?? range.upperBound, range)
        func fits(_ t: Double) -> Bool {
            var trial = input
            trial.skinThickness = t
            trial.thumbrestHeight = max(input.thumbrestHeight, t + SprueHolderInput.keyWall)
            return RearProfile(SprueHolderLayout(trial)).skinFits
        }
        while !fits(skin) && skin > range.lowerBound + 1e-9 {
            skin = max(range.lowerBound, ((skin - 0.1) * 10 + 1e-6).rounded(.down) / 10)
        }
        return skin
    }

    // MARK: Arc length

    private static let dense = 4000

    /// The cumulative arc length at each of `dense + 1` equal parameter steps.
    private var cumulative: [Double]

    private func cumulativeTable() -> [Double] {
        var total = [0.0]
        var previous = point(at: 0)
        for i in 1...Self.dense {
            let p = point(at: Double(i) / Double(Self.dense))
            total.append(total[i - 1] + ((p.y - previous.y) * (p.y - previous.y)
                + (p.z - previous.z) * (p.z - previous.z)).squareRoot())
            previous = p
        }
        return total
    }

    /// The length of the curve.
    public var arcLength: Double { cumulative.last! }

    /// The length of the curve the skin covers: from the crest down to `skinStartZ`.
    public var skinArcLength: Double {
        let n = Self.dense
        guard let i = (1...n).first(where: { point(at: Double($0) / Double(n)).z <= skinStartZ }) else { return arcLength }
        let a = point(at: Double(i - 1) / Double(n)), b = point(at: Double(i) / Double(n))
        let f = (a.z - skinStartZ) / (a.z - b.z)
        return cumulative[i - 1] + f * (cumulative[i] - cumulative[i - 1])
    }

    /// The parameter t at arc length `s`, found by interpolating the dense table.
    private func parameter(atArcLength s: Double, table: [Double]) -> Double {
        var lo = 0, hi = table.count - 1
        while hi - lo > 1 {
            let mid = (lo + hi) / 2
            if table[mid] <= s { lo = mid } else { hi = mid }
        }
        let span = table[hi] - table[lo]
        let f = span > 0 ? (s - table[lo]) / span : 0
        return (Double(lo) + f) / Double(Self.dense)
    }

    // MARK: Where the keys go

    /// The tooth of `depth` at the curve parameter `t`.
    private func tooth(at t: Double, depth: Double) -> [ProfilePoint] {
        let n = outwardNormal(at: t)
        return Self.tooth(center: offsetPoint(at: t), along: unitTangent(at: t),
                          inward: ProfilePoint(y: -n.y, z: -n.z), keyDepth: depth)
    }

    /// The parts of the curve, as arc length ranges from the crest, where the center of a key of
    /// `depth` may sit: its slot keeps at least `SprueHolderInput.keyWall` of core to the lane,
    /// the end relief, the start of the skin and the pad front, so every key lies on the skin at
    /// least `keyWall` above `skinStartZ`.
    public func keyRanges(keyDepth depth: Double) -> [Interval] {
        let table = cumulative, total = table.last!
        let wall = SprueHolderInput.keyWall, obstacles = keyObstacles
        func free(_ s: Double) -> Bool {
            let slot = tooth(at: parameter(atArcLength: s, table: table), depth: depth)
            return obstacles.allSatisfy { Self.distance(slot, $0) >= wall }
        }
        // Sample the curve, then find each edge of a free range by bisection
        func edge(_ a: Double, _ b: Double) -> Double {
            var (lo, hi) = (a, b)
            let freeAtLo = free(lo)
            for _ in 0..<16 {
                let mid = (lo + hi) / 2
                if free(mid) == freeAtLo { lo = mid } else { hi = mid }
            }
            return freeAtLo ? lo : hi
        }
        let count = max(8, Int(total / 0.1))
        let samples = (0...count).map { total * Double($0) / Double(count) }
        let flags = samples.map(free)
        var ranges: [Interval] = []
        var start: Double? = flags[0] ? samples[0] : nil
        for i in 1...count where flags[i] != flags[i - 1] {
            let e = edge(samples[i - 1], samples[i])
            if flags[i] { start = e } else if let s = start { ranges.append(Interval(s, e)); start = nil }
        }
        if let s = start { ranges.append(Interval(s, total)) }
        return ranges.filter { $0.length > 0 }
    }

    /// The total length of the curve where a key of `depth` may sit.
    func usableLength(keyDepth depth: Double) -> Double {
        keyRanges(keyDepth: depth).reduce(0) { $0 + $1.length }
    }

    /// The arc lengths of the tooth centers (`spread(_:keyDepth:)` of `skinKeys` keys).
    public private(set) var toothArcLengths: [Double]

    /// The arc lengths of the centers of `count` keys of `depth`: equal steps over the free ranges
    /// of `keyRanges(keyDepth:)` taken end to end, the first key at the start of the first range
    /// and the last at the end of the last, so the keys skip the parts of the curve where a slot
    /// would come too close to the cuts under the pad. One key sits in the middle. Without a free
    /// range the keys take equal steps over the whole curve with a step free at each end.
    public func spread(_ count: Int, keyDepth depth: Double) -> [Double] {
        spread(count, ranges: keyRanges(keyDepth: depth))
    }

    private func spread(_ count: Int, ranges: [Interval]) -> [Double] {
        guard count > 0 else { return [] }
        let usable = ranges.reduce(0) { $0 + $1.length }
        guard usable > 0 else {
            let step = arcLength / Double(count + 1)
            return (1...count).map { Double($0) * step }
        }
        let steps = (0..<count).map { count == 1 ? usable / 2 : Double($0) * usable / Double(count - 1) }
        return steps.map { step in
            var u = step
            for range in ranges {
                if u <= range.length + 1e-12 { return range.lower + min(u, range.length) }
                u -= range.length
            }
            return ranges.last!.upper
        }
    }

    /// The most keys of `depth` that fit the curve: each slot clear of the cuts under the pad as
    /// `keyRanges(keyDepth:)` asks, and every two neighbor slots at least
    /// `SprueHolderInput.keyWall` apart.
    public func maximumKeys(keyDepth depth: Double) -> Int {
        let ranges = keyRanges(keyDepth: depth)
        let usable = ranges.reduce(0) { $0 + $1.length }
        guard usable > 0 else { return 0 }
        var n = Int(usable / (Self.innerFactor * depth + SprueHolderInput.keyWall) + 1e-9) + 1
        let table = cumulative
        while n > 1 {
            let slots = spread(n, ranges: ranges).map { tooth(at: parameter(atArcLength: $0, table: table), depth: depth) }
            if zip(slots, slots.dropFirst()).allSatisfy({ Self.distance($0, $1) >= SprueHolderInput.keyWall - 1e-9 }) { return n }
            n -= 1
        }
        return n
    }

    private var toothParameters: [Double] {
        let table = cumulative
        return toothArcLengths.map { parameter(atArcLength: $0, table: table) }
    }

    // MARK: Distances between polygons

    /// The distance between two closed polygons in the YZ plane: 0 when they overlap, otherwise
    /// the least distance from a vertex of one to an edge of the other.
    static func distance(_ a: [ProfilePoint], _ b: [ProfilePoint]) -> Double {
        func side(_ p: ProfilePoint, _ q: ProfilePoint, _ r: ProfilePoint) -> Double {
            (q.y - p.y) * (r.z - p.z) - (q.z - p.z) * (r.y - p.y)
        }
        func inside(_ p: ProfilePoint, _ polygon: [ProfilePoint]) -> Bool {
            var result = false
            var j = polygon.count - 1
            for i in 0..<polygon.count {
                let u = polygon[j], v = polygon[i]
                if (u.z > p.z) != (v.z > p.z), p.y < u.y + (p.z - u.z) * (v.y - u.y) / (v.z - u.z) { result.toggle() }
                j = i
            }
            return result
        }
        func toSegment(_ p: ProfilePoint, _ u: ProfilePoint, _ v: ProfilePoint) -> Double {
            let dy = v.y - u.y, dz = v.z - u.z, l = dy * dy + dz * dz
            let f = l > 0 ? max(0, min(1, ((p.y - u.y) * dy + (p.z - u.z) * dz) / l)) : 0
            let ey = p.y - u.y - f * dy, ez = p.z - u.z - f * dz
            return (ey * ey + ez * ez).squareRoot()
        }
        for p in a where inside(p, b) { return 0 }
        for p in b where inside(p, a) { return 0 }
        var least = Double.infinity
        for i in 0..<a.count {
            let p = a[i], q = a[(i + 1) % a.count]
            for j in 0..<b.count {
                let r = b[j], t = b[(j + 1) % b.count]
                if side(p, q, r) * side(p, q, t) < 0 && side(r, t, p) * side(r, t, q) < 0 { return 0 }
                least = min(least, toSegment(p, r, t), toSegment(r, p, q))
            }
        }
        return least
    }

    /// Where each tooth joins the ribbon: the point of the offset curve at the tooth's arc length.
    var toothCenters: [ProfilePoint] { toothParameters.map(offsetPoint(at:)) }

    /// A dovetail tooth as a trapezoid, in the order neck start, inner start, inner end, neck end
    /// along the direction of travel.
    ///
    /// - Parameters:
    ///   - center: the middle of the neck, on the inner edge of the ribbon.
    ///   - along: the unit tangent, in the direction of travel.
    ///   - inward: the unit normal pointing into the core.
    ///   - keyDepth: how far the tooth reaches inward. The neck is `neckFactor * keyDepth` wide
    ///     and the inner end `innerFactor * keyDepth` wide.
    public static func tooth(center: ProfilePoint, along: ProfilePoint, inward: ProfilePoint,
                             keyDepth: Double) -> [ProfilePoint] {
        func at(_ half: Double, _ depth: Double) -> ProfilePoint {
            ProfilePoint(y: center.y + along.y * half + inward.y * depth,
                         z: center.z + along.z * half + inward.z * depth)
        }
        let neck = neckFactor * keyDepth / 2, inner = innerFactor * keyDepth / 2
        return [at(-neck, 0), at(-inner, keyDepth), at(inner, keyDepth), at(neck, 0)]
    }

    /// The teeth, in the direction of travel, each as the four points of `tooth(...)`.
    public var teeth: [[ProfilePoint]] {
        toothParameters.map { tooth(at: $0, depth: keyDepth) }
    }

    /// The teeth of `depth` centered at the arc lengths `s` from the crest.
    func teeth(atArcLengths s: [Double], keyDepth depth: Double) -> [[ProfilePoint]] {
        let table = cumulative
        return s.map { tooth(at: parameter(atArcLength: $0, table: table), depth: depth) }
    }

    // MARK: A point of the curve by its depth

    /// The point of the Bezier at depth `y` (a `y` at or beyond the curve front gives the front,
    /// one at or below 0 the bed), found by bisection, since `y` falls steadily from the crest to
    /// the bed. With it the unit tangent in the direction of travel, the unit outward normal and
    /// the point of the offset curve at the same parameter, a skin thickness in along the normal.
    /// The label slots use it for the top of the label strip and the runout of the groove floor.
    public func section(atY y: Double) -> (point: ProfilePoint, tangent: ProfilePoint, normal: ProfilePoint, inner: ProfilePoint) {
        var (lo, hi) = (0.0, 1.0)
        for _ in 0..<60 {
            let mid = (lo + hi) / 2
            if point(at: mid).y > y { lo = mid } else { hi = mid }
        }
        let t = (lo + hi) / 2
        return (point(at: t), unitTangent(at: t), outwardNormal(at: t), offsetPoint(at: t))
    }

    // MARK: The start of the skin

    /// Where a polyline running down from the crest first comes down to `z`: the index of the last
    /// point above it and the point on the following segment at `z`.
    private static func crossing(_ line: [ProfilePoint], atZ z: Double) -> (index: Int, point: ProfilePoint) {
        for i in 0..<(line.count - 1) where line[i].z > z && line[i + 1].z <= z {
            let a = line[i], b = line[i + 1], f = (a.z - z) / (a.z - b.z)
            return (i, ProfilePoint(y: a.y + f * (b.y - a.y), z: z))
        }
        let last = line.count - 1
        return (last, line[last])
    }

    /// The two ends of the skin's bottom face, a horizontal line at `skinStartZ`: on the curve
    /// (`outer`) and on the offset curve (`inner`), as the chords of `curve()` and `offsetCurve()`
    /// cross that height.
    public var skinStart: (outer: ProfilePoint, inner: ProfilePoint) {
        (Self.crossing(curve(), atZ: skinStartZ).point, Self.crossing(offsetCurve(), atZ: skinStartZ).point)
    }

    /// The rear surface of the core from the pad front to the bed: the offset curve down to the
    /// start of the skin, along the skin's bottom face to the curve, then the curve itself down to
    /// the back of the base at the bed. The core below `skinStartZ` thus carries the full rear
    /// outline, and the skin rests on it.
    public var coreSurface: [ProfilePoint] {
        let o = offsetCurve(), c = curve()
        let inner = Self.crossing(o, atZ: skinStartZ), outer = Self.crossing(c, atZ: skinStartZ)
        return Array(o[...inner.index]) + [inner.point, outer.point] + Array(c[(outer.index + 1)...])
    }

    // MARK: Outlines

    /// The closed polygon of the core: the bed from the back to the front, the front face up to
    /// the underside of the skin at the crest, then the core surface back to the bed
    /// (`coreSurface`).
    public var coreOutline: [ProfilePoint] {
        [ProfilePoint(y: 0, z: 0), ProfilePoint(y: padFront, z: 0)] + coreSurface.dropLast()
    }

    /// The closed ribbon between the curve and the offset curve, from the crest down to the start
    /// of the skin, without teeth.
    public var plainRibbon: [ProfilePoint] {
        let o = offsetCurve(), c = curve()
        let inner = Self.crossing(o, atZ: skinStartZ), outer = Self.crossing(c, atZ: skinStartZ)
        return Array(c[...outer.index]) + [outer.point, inner.point] + Array(o[...inner.index]).reversed()
    }

    /// The ribbon with the teeth spliced into its inner edge, from the crest down to the start of
    /// the skin.
    var skinRibbon: [ProfilePoint] {
        let samples = 32
        let o = bezierOffset(samples: samples)
        let table = cumulative
        let flat = hasFlatCrest ? [ProfilePoint(y: padFront, z: crestZ - skinThickness)] : []
        let inner = Self.crossing(flat + o, atZ: skinStartZ)
        let outer = Self.crossing(curve(samples: samples), atZ: skinStartZ)
        // The offset samples above the start of the skin, with their arc lengths
        let samplePoints = (0...samples).prefix(inner.index + 1 - flat.count).map { i -> (s: Double, p: ProfilePoint) in
            let t = Double(i) / Double(samples)
            return (table[Int((t * Double(Self.dense)).rounded())], o[i])
        }
        let half = Self.neckFactor * keyDepth / 2
        let centers = toothArcLengths
        let shapes = teeth
        var edge: [ProfilePoint] = []
        var next = 0
        for sample in samplePoints {
            // Teeth that start before this sample go first, in order
            while next < centers.count, centers[next] - half <= sample.s {
                edge += shapes[next]
                next += 1
            }
            // A sample inside a tooth's neck is covered by the tooth
            let covered = zip(centers, shapes.indices).contains { abs($0.0 - sample.s) < half }
            if !covered { edge.append(sample.p) }
        }
        while next < centers.count { edge += shapes[next]; next += 1 }
        let c = curve(samples: samples)
        return Array(c[...outer.index]) + [outer.point, inner.point] + edge.reversed() + flat
    }
}
