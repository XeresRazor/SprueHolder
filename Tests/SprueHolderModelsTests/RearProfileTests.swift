import Foundation
import Testing
@testable import SprueHolderModels

struct RearProfileTests {
    /// The keyed input, with three keys (`SprueHolderInput.keyed`).
    let input = SprueHolderInput.keyed
    var layout: SprueHolderLayout { SprueHolderLayout(input) }
    var profile: RearProfile { RearProfile(layout) }

    /// Shoelace area, absolute value.
    private func area(_ p: [ProfilePoint]) -> Double {
        var sum = 0.0
        for i in p.indices {
            let a = p[i], b = p[(i + 1) % p.count]
            sum += a.y * b.z - b.y * a.z
        }
        return abs(sum) / 2
    }

    private func distance(_ a: ProfilePoint, _ b: ProfilePoint) -> Double {
        ((a.y - b.y) * (a.y - b.y) + (a.z - b.z) * (a.z - b.z)).squareRoot()
    }

    @Test func `the curve runs from the crest to the bed`() {
        let c = profile.curve()
        #expect(c.count == 33 + (profile.hasFlatCrest ? 1 : 0))
        #expect(abs(c.first!.y - layout.padFront(of: .a)) < 1e-9)
        #expect(abs(c.first!.z - layout.crestZ) < 1e-9)
        #expect(abs(c.last!.y) < 1e-9 && abs(c.last!.z) < 1e-9)
    }

    @Test func `z never rises as y falls`() {
        let c = profile.curve(samples: 64)
        for i in 1..<c.count {
            #expect(c[i].z <= c[i - 1].z + 1e-12)
            #expect(c[i].y <= c[i - 1].y + 1e-12)
        }
    }

    @Test func `the curve meets the bed with a vertical tangent`() {
        let c = profile.curve()
        let dy = c[c.count - 1].y - c[c.count - 2].y
        let dz = c[c.count - 1].z - c[c.count - 2].z
        let fromVertical = atan2(abs(dy), abs(dz)) * 180 / .pi
        #expect(fromVertical < 5)
        // and horizontal at the crest
        let hy = c[1].y - c[0].y, hz = c[1].z - c[0].z
        #expect(atan2(abs(hz), abs(hy)) * 180 / .pi < 15)
    }

    @Test func `the offset curve is the skin thickness from the curve`() {
        let c = profile.curve(), o = profile.offsetCurve()
        #expect(c.count == o.count)
        for i in c.indices {
            #expect(abs(distance(c[i], o[i]) - input.skinThickness) < 1e-6)
        }
        // the offset lies inside: below and in front of the curve
        #expect(o.allSatisfy { $0.z <= c[0].z })
        #expect(abs(o.last!.y - input.skinThickness) < 1e-6)
    }

    @Test func `core and ribbon fill the area under the curve`() {
        let p = profile
        let c = p.curve()
        // area under the curve down to the bed, closed by the front face
        let under = area(c + [ProfilePoint(y: c[0].y, z: 0)])
        #expect(area(p.coreOutline) > 0 && area(p.plainRibbon) > 0)
        let sum = area(p.coreOutline) + area(p.plainRibbon)
        #expect(abs(sum - under) / under < 0.001)
    }

    @Test func `teeth are wider at the inner end than at the neck`() {
        let p = profile
        #expect(p.teeth.count == input.skinKeys)
        for t in p.teeth {
            #expect(t.count == 4)
            let neck = distance(t[0], t[3]), inner = distance(t[1], t[2])
            #expect(abs(neck - input.keyDepth) < 1e-9)
            #expect(abs(inner - 1.4 * input.keyDepth) < 1e-9)
            #expect(inner > neck)
        }
    }

    @Test func `tooth centers take equal steps over the free ranges and never sit at the curve ends`() {
        let p = profile
        let s = p.toothArcLengths
        let ranges = p.keyRanges(keyDepth: input.keyDepth)
        let usable = p.usableLength(keyDepth: input.keyDepth)
        #expect(s.count == input.skinKeys)
        // The curve starts behind the pad front, under a flat crest, so a key may sit at its start
        #expect(p.hasFlatCrest && p.curveFront < p.padFront)
        #expect(s.first! >= 0 && s.last! < p.arcLength)
        // Every center lies in a free range
        for x in s { #expect(ranges.contains { $0.lower - 1e-9 <= x && x <= $0.upper + 1e-9 }, "\(x)") }
        // Taken end to end, the free ranges hold the keys at equal steps from the start of the
        // first range to the end of the last
        func virtual(_ x: Double) -> Double {
            ranges.reduce(0) { $0 + max(0, min(x, $1.upper) - $1.lower) }
        }
        let step = usable / Double(s.count - 1)
        for (k, x) in s.enumerated() { #expect(abs(virtual(x) - Double(k) * step) < 1e-6) }
        #expect(abs(s.first! - ranges.first!.lower) < 1e-9 && abs(s.last! - ranges.last!.upper) < 1e-9)
        // Along the curve neighbors are at least a step apart
        for i in 1..<s.count { #expect(s[i] - s[i - 1] >= step - 1e-6) }
        // On this pad the flat crest keeps the curve behind the corner of the lane under the pad,
        // so one free range runs from the start of the curve
        #expect(ranges.count == 1, "\(ranges)")
        // the neck centers lie on the offset curve at those arc lengths
        #expect(p.toothCenters.count == s.count)
    }

    // MARK: Core around the key slots

    /// The distance between two polygons: 0 when they overlap, else the least vertex to edge distance.
    static func gap(_ a: [ProfilePoint], _ b: [ProfilePoint]) -> Double {
        func segments(_ p: [ProfilePoint]) -> [(ProfilePoint, ProfilePoint)] { p.indices.map { (p[$0], p[($0 + 1) % p.count]) } }
        func pointToSegment(_ p: ProfilePoint, _ s: (ProfilePoint, ProfilePoint)) -> Double {
            let (u, v) = s, dy = v.y - u.y, dz = v.z - u.z
            let f = max(0, min(1, ((p.y - u.y) * dy + (p.z - u.z) * dz) / (dy * dy + dz * dz)))
            return hypot(p.y - u.y - f * dy, p.z - u.z - f * dz)
        }
        func contains(_ polygon: [ProfilePoint], _ p: ProfilePoint) -> Bool {
            var winding = false
            for (u, v) in segments(polygon) where (u.z > p.z) != (v.z > p.z) {
                if p.y < u.y + (p.z - u.z) * (v.y - u.y) / (v.z - u.z) { winding.toggle() }
            }
            return winding
        }
        func crosses(_ s: (ProfilePoint, ProfilePoint), _ t: (ProfilePoint, ProfilePoint)) -> Bool {
            func o(_ a: ProfilePoint, _ b: ProfilePoint, _ c: ProfilePoint) -> Double { (b.y - a.y) * (c.z - a.z) - (b.z - a.z) * (c.y - a.y) }
            return o(s.0, s.1, t.0) * o(s.0, s.1, t.1) < 0 && o(t.0, t.1, s.0) * o(t.0, t.1, s.1) < 0
        }
        if a.contains(where: { contains(b, $0) }) || b.contains(where: { contains(a, $0) }) { return 0 }
        if segments(a).contains(where: { s in segments(b).contains { crosses(s, $0) } }) { return 0 }
        return min(a.map { p in segments(b).map { pointToSegment(p, $0) }.min()! }.min()!,
                   b.map { p in segments(a).map { pointToSegment(p, $0) }.min()! }.min()!)
    }

    /// The least core around the key slots of a validated input: to the lane and the relief cut
    /// under the pad (as `BaseDesign` cuts them), to the bed, to the pad front, to the neighbor
    /// slots, and along X to the sides and the rounded rear corners.
    static func leastCore(_ v: SprueHolderInput) -> Double {
        let layout = SprueHolderLayout(v), frame = BaseDesign(layout: layout), p = RearProfile(layout)
        let front = layout.padFront(of: .a), far = 1000.0
        let lane = [ProfilePoint(y: v.spineThickness, z: 0), ProfilePoint(y: front, z: 0),
                    ProfilePoint(y: front, z: layout.jawBottomZ), ProfilePoint(y: v.spineThickness, z: layout.jawBottomZ)]
        let bed = [ProfilePoint(y: -far, z: -far), ProfilePoint(y: far, z: -far), ProfilePoint(y: far, z: 0), ProfilePoint(y: -far, z: 0)]
        let ahead = [ProfilePoint(y: front, z: -far), ProfilePoint(y: far, z: -far), ProfilePoint(y: far, z: far), ProfilePoint(y: front, z: far)]
        var least = Double.infinity
        for (i, slot) in p.teeth.enumerated() {
            for cut in [lane, frame.profile.endRelief, bed, ahead] { least = min(least, gap(slot, cut)) }
            if i > 0 { least = min(least, gap(slot, p.teeth[i - 1])) }
        }
        // Along X: the corner cutters lie within the rear radius of each side
        least = min(least, layout.keyX.lower - layout.rearCornerRadius, layout.keyX.lower)
        return least
    }

    static let coreInputs: [(String, @Sendable (inout SprueHolderInput) -> Void)] =
        (2...12).map { n in ("skinKeys \(n)", { $0.skinKeys = n }) }
        + stride(from: 0.0, through: 12, by: 2).map { r in ("rearRadius \(r)", { $0.rearRadius = r }) }
        + [("height 4", { $0.height = 4 }), ("height 15", { $0.height = 15 }),
           ("thumbrest 3", { $0.thumbrestHeight = 3 }), ("thumbrest 15", { $0.thumbrestHeight = 15 }),
           ("low and short", { $0.height = 4; $0.thumbrestHeight = 3; $0.zClearance = 0.15 }),
           ("thin skin, deep keys", { $0.skinThickness = 0.8; $0.keyDepth = 3; $0.skinKeys = 12 }),
           ("thick skin, deep keys", { $0.skinThickness = 3; $0.keyDepth = 3; $0.skinKeys = 12 }),
           ("thin spine", { $0.spineThickness = 3 }), ("thick spine", { $0.spineThickness = 15 }),
           ("deep base", { $0.depth = 120; $0.skinKeys = 12 }), ("shallow keys", { $0.keyDepth = 0.6; $0.skinKeys = 12 }),
           ("long spring", { $0.springLength = 30; $0.skinKeys = 12 })]

    @Test(arguments: coreInputs.indices)
    func `every key slot keeps at least 1 mm of core around it`(_ index: Int) {
        let (name, edit) = Self.coreInputs[index]
        var input = SprueHolderInput.keyed
        edit(&input)
        let v = input.validated()
        #expect(v.skinKeys >= SprueHolderLimits.skinKeys.lowerBound, "\(name)")
        #expect(RearProfile(SprueHolderLayout(v)).teeth.count == v.skinKeys, "\(name)")
        let least = Self.leastCore(v)
        #expect(least >= SprueHolderInput.keyWall - 1e-6, "\(name): \(least) mm")
    }

    @Test func `equal steps over the whole curve would leave less than 1 mm of core at the lane`() throws {
        // Positive control for the test above: the rule has work to do at the defaults
        let layout = SprueHolderLayout(input), p = RearProfile(layout)
        let c = p.curve(samples: 2000), o = p.offsetCurve(samples: 2000)
        var length = [0.0]
        for i in 1..<c.count { length.append(length[i - 1] + distance(c[i], c[i - 1])) }
        let lane = [ProfilePoint(y: input.spineThickness, z: 0), ProfilePoint(y: layout.padFront(of: .a), z: 0),
                    ProfilePoint(y: layout.padFront(of: .a), z: layout.jawBottomZ), ProfilePoint(y: input.spineThickness, z: layout.jawBottomZ)]
        let step = length.last! / Double(input.skinKeys + 1)
        let gaps = try (1...input.skinKeys).map { k -> Double in
            let i = try #require(length.firstIndex { $0 >= Double(k) * step })
            let d = distance(c[i + 1], c[i - 1])
            let along = ProfilePoint(y: (c[i + 1].y - c[i - 1].y) / d, z: (c[i + 1].z - c[i - 1].z) / d)
            let tooth = RearProfile.tooth(center: o[i], along: along, inward: ProfilePoint(y: -along.z, z: along.y), keyDepth: input.keyDepth)
            return Self.gap(tooth, lane)
        }
        #expect(gaps.min()! < 0.6, "\(gaps)")
        // The keys as placed keep the wall
        #expect(Self.leastCore(input.validated()) >= 1 - 1e-6)
    }

    @Test func `a tooth reaches the key depth inward`() {
        let p = profile
        for (t, center) in zip(p.teeth, p.toothCenters) {
            let mid = ProfilePoint(y: (t[1].y + t[2].y) / 2, z: (t[1].z + t[2].z) / 2)
            #expect(abs(distance(mid, center) - input.keyDepth) < 1e-9)
        }
    }

    @Test func `the ribbon with teeth is larger than the plain ribbon`() {
        let p = profile
        let extra = area(p.skinRibbon) - area(p.plainRibbon)
        let teeth = Double(input.skinKeys) * 1.2 * input.keyDepth * input.keyDepth
        // Each tooth is a trapezoid of area 1.2 d^2; the rest is the chord samples the teeth
        // replace under their necks (0.071 mm^2 at the defaults)
        #expect(abs(extra - teeth) < 0.1, "\(extra) vs \(teeth)")
    }

    @Test func `the keys keep a wall at each end of X and clear the rounded rear corners`() {
        #expect(RearProfile.keyEndWall == 2.0)
        // At the defaults the keys start 1 mm past the 4 mm rear corners
        #expect(layout.keyX == Interval(5, input.width - 5))
        var square = input
        square.rearRadius = 0
        #expect(SprueHolderLayout(square).keyX == Interval(2, input.width - 2))
    }

    @Test func `key depth is limited by the core thickness`() {
        var i = SprueHolderInput()
        i.height = SprueHolderLimits.height.lowerBound
        i.thumbrestHeight = SprueHolderLimits.thumbrestHeight.lowerBound
        i.keyDepth = 3
        i.skinThickness = 3
        let v = i.validated()
        #expect(v.keyDepth <= (v.height + v.zClearance + v.thumbrestHeight) * 0.4 + 1e-12)
        #expect(SprueHolderInput.keyed.validated().keyDepth == SprueHolderInput.keyed.keyDepth)
        #expect(SprueHolderInput.defaults.validated().keyDepth == SprueHolderInput.defaults.keyDepth)
    }
}

