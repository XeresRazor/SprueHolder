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
/// One cubic Bezier runs from the front crest `(padFront, crestZ)` with a horizontal tangent to
/// the bed at the back `(0, 0)` with a vertical tangent, so the back of the spine has no
/// overhang. The core under the skin follows the curve offset inward by the skin thickness. The
/// skin carries dovetail keys that reach into the core.
///
/// The core is cut away under the pad: the lane of the other half's working arms (`lane`) and the
/// relief over the other half's end arm (`endRelief`). The keys sit only where their slots keep
/// at least `SprueHolderInput.keyWall` of core to those cuts, to the bed and to the pad front
/// (`keyRanges(keyDepth:)`).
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
    /// Where the relief over the other half's end arm starts.
    public let reliefStart: Double

    public init(_ layout: SprueHolderLayout) {
        padFront = layout.padFront(of: .a)
        crestZ = layout.crestZ
        skinThickness = layout.input.skinThickness
        keyDepth = layout.input.keyDepth
        skinKeys = layout.input.skinKeys
        spineThickness = layout.input.spineThickness
        laneTopZ = layout.jawBottomZ
        reliefStart = layout.endReliefStart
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

    /// Everything a key slot keeps core to: the lane, the end relief, the bed and the space in
    /// front of the pad.
    var keyObstacles: [[ProfilePoint]] {
        let far = padFront + crestZ + 10
        return [lane, endRelief,
                [ProfilePoint(y: -far, z: -far), ProfilePoint(y: far, z: -far), ProfilePoint(y: far, z: 0), ProfilePoint(y: -far, z: 0)],
                [ProfilePoint(y: padFront, z: -far), ProfilePoint(y: far, z: -far), ProfilePoint(y: far, z: far), ProfilePoint(y: padFront, z: far)]]
    }

    // MARK: The curve

    private var controls: [ProfilePoint] {
        [ProfilePoint(y: padFront, z: crestZ),
         ProfilePoint(y: padFront - 0.6 * padFront, z: crestZ),
         ProfilePoint(y: 0, z: 0.6 * crestZ),
         ProfilePoint(y: 0, z: 0)]
    }

    private func point(at t: Double) -> ProfilePoint {
        let p = controls, u = 1 - t
        let a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t
        return ProfilePoint(y: a * p[0].y + b * p[1].y + c * p[2].y + d * p[3].y,
                            z: a * p[0].z + b * p[1].z + c * p[2].z + d * p[3].z)
    }

    private func tangent(at t: Double) -> ProfilePoint {
        let p = controls, u = 1 - t
        let a = 3 * u * u, b = 6 * u * t, c = 3 * t * t
        return ProfilePoint(
            y: a * (p[1].y - p[0].y) + b * (p[2].y - p[1].y) + c * (p[3].y - p[2].y),
            z: a * (p[1].z - p[0].z) + b * (p[2].z - p[1].z) + c * (p[3].z - p[2].z))
    }

    /// The unit tangent in the direction of travel, crest to bed.
    private func unitTangent(at t: Double) -> ProfilePoint {
        let d = tangent(at: t), n = (d.y * d.y + d.z * d.z).squareRoot()
        return ProfilePoint(y: d.y / n, z: d.z / n)
    }

    /// The unit normal pointing out of the pad (up and toward the back). The core lies on the
    /// opposite side.
    private func outwardNormal(at t: Double) -> ProfilePoint {
        let d = unitTangent(at: t)
        return ProfilePoint(y: d.z, z: -d.y)
    }

    /// `samples + 1` points on the curve at equal parameter steps, from the crest to the bed.
    public func curve(samples: Int = 32) -> [ProfilePoint] {
        (0...samples).map { point(at: Double($0) / Double(samples)) }
    }

    /// The curve moved `skinThickness` inward along the normal, at the same parameters as
    /// `curve(samples:)`: `curve(i) - skinThickness * normal(i)`.
    public func offsetCurve(samples: Int = 32) -> [ProfilePoint] {
        (0...samples).map { offsetPoint(at: Double($0) / Double(samples)) }
    }

    private func offsetPoint(at t: Double) -> ProfilePoint {
        let c = point(at: t), n = outwardNormal(at: t)
        return ProfilePoint(y: c.y - skinThickness * n.y, z: c.z - skinThickness * n.z)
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
    /// the end relief, the bed and the pad front.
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
    public func usableLength(keyDepth depth: Double) -> Double {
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
    public var toothCenters: [ProfilePoint] { toothParameters.map(offsetPoint(at:)) }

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

    // MARK: Outlines

    /// The closed polygon of the core: the bed from the back to the front, the front face up to
    /// the underside of the skin at the crest, then the offset curve back to the bed.
    public var coreOutline: [ProfilePoint] {
        let o = offsetCurve()
        return [ProfilePoint(y: 0, z: 0), ProfilePoint(y: padFront, z: 0)] + o
    }

    /// The closed ribbon between the curve and the offset curve, without teeth.
    public var plainRibbon: [ProfilePoint] {
        curve() + offsetCurve().reversed()
    }

    /// The ribbon with the teeth spliced into its inner edge.
    public var skinRibbon: [ProfilePoint] {
        let samples = 32
        let o = offsetCurve(samples: samples)
        let table = cumulative
        let samplePoints = (0...samples).map { i -> (s: Double, p: ProfilePoint) in
            let t = Double(i) / Double(samples)
            return (table[Int((t * Double(Self.dense)).rounded())], o[i])
        }
        let half = Self.neckFactor * keyDepth / 2
        let centers = toothArcLengths
        let shapes = teeth
        var inner: [ProfilePoint] = []
        var next = 0
        for sample in samplePoints {
            // Teeth that start before this sample go first, in order
            while next < centers.count, centers[next] - half <= sample.s {
                inner += shapes[next]
                next += 1
            }
            // A sample inside a tooth's neck is covered by the tooth
            let covered = zip(centers, shapes.indices).contains { abs($0.0 - sample.s) < half }
            if !covered { inner.append(sample.p) }
        }
        while next < centers.count { inner += shapes[next]; next += 1 }
        return curve(samples: samples) + inner.reversed()
    }
}
