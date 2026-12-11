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
public struct RearProfile: Sendable {
    /// The keys run along X from this far in from each side: the ribbon without keys runs the
    /// full width, the keys run from `keyEndWall` to `width - keyEndWall`.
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

    public init(_ layout: SprueHolderLayout) {
        padFront = layout.padFront(of: .a)
        crestZ = layout.crestZ
        skinThickness = layout.input.skinThickness
        keyDepth = layout.input.keyDepth
        skinKeys = layout.input.skinKeys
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
    private var cumulative: [Double] {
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

    // MARK: Teeth

    /// The arc lengths of the tooth centers: `skinKeys` equal steps with a step of margin at both
    /// ends, so no tooth sits at either end of the curve.
    public var toothArcLengths: [Double] {
        let step = arcLength / Double(skinKeys + 1)
        return (1...skinKeys).map { Double($0) * step }
    }

    private var toothParameters: [Double] {
        let table = cumulative
        return toothArcLengths.map { parameter(atArcLength: $0, table: table) }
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
        toothParameters.map { t in
            let n = outwardNormal(at: t)
            return Self.tooth(center: offsetPoint(at: t), along: unitTangent(at: t),
                              inward: ProfilePoint(y: -n.y, z: -n.z), keyDepth: keyDepth)
        }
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
