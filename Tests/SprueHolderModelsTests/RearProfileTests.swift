import Foundation
import Testing
@testable import SprueHolderModels

struct RearProfileTests {
    let input = SprueHolderInput.defaults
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
        #expect(c.count == 33)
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

    @Test func `tooth centers are at equal arc length and never at the ends`() {
        let p = profile
        let s = p.toothArcLengths
        let total = p.arcLength
        #expect(s.count == input.skinKeys)
        #expect(s.first! > 0 && s.last! < total)
        let step = s[1] - s[0]
        for i in 1..<s.count { #expect(abs((s[i] - s[i - 1]) - step) < 1e-9) }
        // the margins at both ends equal the spacing
        #expect(abs(s[0] - step) < 1e-9)
        #expect(abs((total - s.last!) - step) < 1e-9)
        // the neck centers lie on the offset curve at those arc lengths
        #expect(p.toothCenters.count == s.count)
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
        #expect(extra > 0.8 * teeth && extra < 1.2 * teeth)
    }

    @Test func `the keys keep a wall at each end of X`() {
        #expect(RearProfile.keyEndWall == 2.0)
    }

    @Test func `key depth is limited by the core thickness`() {
        var i = SprueHolderInput()
        i.height = SprueHolderLimits.height.lowerBound
        i.thumbrestHeight = SprueHolderLimits.thumbrestHeight.lowerBound
        i.keyDepth = 3
        i.skinThickness = 3
        let v = i.validated()
        #expect(v.keyDepth <= (v.height + v.zClearance + v.thumbrestHeight) * 0.4 + 1e-12)
        #expect(SprueHolderInput.defaults.validated().keyDepth == SprueHolderInput.defaults.keyDepth)
    }
}
