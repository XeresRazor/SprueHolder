import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The pad, its rear skin and the relief over the other half's end arm across the page ranges:
/// depth, thumbrest height, height, Z clearance and skin thickness at the ends of their ranges.
///
/// The pure-number checks read `RearProfile` and `SprueHolderLayout`: the core under the skin
/// (the offset curve, the same 32 chords the frame cuts) keeps `keyWall` over the lanes under the
/// pad and over the 45 degree roof of the end relief, and the other half's end arm never reaches
/// past the start of the relief at the full squeeze while it still covers the side of the spring
/// next to it. The geometry checks are one Boolean per case for the skin against everything of the
/// other half (its body at rest and at the full squeeze, the lanes, the springs at rest and at the
/// full squeeze), and one for the skin against its own core.
/// The cases run one at a time, so the 48 Boolean builds do not crowd out the build time tests
/// running beside them.
@Suite(.serialized)
struct PadMatrixTests {
    static let depths = [30.0, 57, 120]
    static let thumbrests = [3.0, 15]
    static let heights = [4.0, 15]
    static let zClearances = [0.15, 0.6]
    static let skins = [0.8, 3.0]

    /// Every combination, as indices into the lists above.
    static let cases: [Int] = Array(0..<(depths.count * thumbrests.count * heights.count * zClearances.count * skins.count))

    static func input(_ index: Int) -> SprueHolderInput {
        var i = index
        func next<T>(_ list: [T]) -> T { defer { i /= list.count }; return list[i % list.count] }
        var input = SprueHolderInput.defaults
        input.depth = next(depths)
        input.thumbrestHeight = next(thumbrests)
        input.height = next(heights)
        input.zClearance = next(zClearances)
        input.skinThickness = next(skins)
        return input
    }

    /// The core top (the offset curve) as a function of Y, by linear interpolation of its chords,
    /// or nil outside the curve.
    static func coreTop(_ points: [ProfilePoint], at y: Double) -> Double? {
        for (a, b) in zip(points, points.dropFirst()) where min(a.y, b.y) - 1e-12 <= y && y <= max(a.y, b.y) + 1e-12 {
            guard abs(b.y - a.y) > 1e-12 else { return max(a.z, b.z) }
            return a.z + (y - a.y) / (b.y - a.y) * (b.z - a.z)
        }
        return nil
    }

    @Test(arguments: cases)
    func `the core keeps 1 mm over the lanes and the relief roof, and the end arms stay clear`(_ index: Int) throws {
        let v = Self.input(index).validated()
        let layout = SprueHolderLayout(v), p = RearProfile(layout)
        let wall = SprueHolderInput.keyWall, top = layout.jawBottomZ, front = layout.padFront(of: .a)
        let core = p.offsetCurve()
        let name = "depth \(v.depth) thumbrest \(v.thumbrestHeight) height \(v.height) z \(v.zClearance) skin \(v.skinThickness)"
        // Over the lanes, from the spine to the pad front: the chord vertices and the spine edge
        let laneYs = core.map(\.y).filter { $0 >= v.spineThickness && $0 <= front } + [v.spineThickness]
        for y in laneYs {
            let z = try #require(Self.coreTop(core, at: y), "\(name) at \(y)")
            #expect(z >= top + wall - 1e-6, "\(name): core over the lane at y \(y) is \(z - top) mm")
        }
        // Over the relief roof, which rises at 45 degrees from the relief start
        let start = p.reliefStart
        #expect(start >= layout.endReliefStart - 1e-12, "\(name)")
        if start < front {
            for y in core.map(\.y).filter({ $0 >= start && $0 <= front }) + [start, front] {
                let z = try #require(Self.coreTop(core, at: y), "\(name) at \(y)")
                #expect(z - (top + y - start) >= wall - 1e-6, "\(name): core over the roof at y \(y) is \(z - top - y + start) mm")
            }
        }
        // The skin's bottom face, at half the base height, lies over the spine, so the core under it
        // is clear of the lanes and the relief, which start at the spine face or further forward
        let skin = p.skinStart
        #expect(skin.inner.y < v.spineThickness && p.reliefStart >= v.spineThickness, "\(name): skin starts at y \(skin.inner.y)")
        #expect(skin.outer.z == v.height / 2 && skin.outer.y > 0, "\(name)")
        // The other half's end arm: past the relief start at the full squeeze, beside the spring at rest
        let squeeze = v.preload + v.openingTravel
        let endB = layout.endArmY(of: .b), endA = layout.endArmY(of: .a)
        #expect(endB.lower - squeeze >= start + SprueHolderLayout.endReliefMargin - 1e-9, "\(name)")
        #expect(abs((v.depth - endA.upper) - endB.lower) < 1e-9, "\(name): the end arms mirror each other")
        #expect(endB.lower <= layout.springY(of: .a).lower + 1e-9, "\(name): the end arm covers the spring")
        #expect(endB.upper == layout.armY(of: .b).upper && endA.lower == layout.armY(of: .a).lower)
    }

    @Test(arguments: cases)
    func `the skin meets nothing of the other half and does not overlap its core`(_ index: Int) async throws {
        let v = Self.input(index).validated()
        let skin = RearSkinDesign(v), frame = skin.frame, layout = frame.layout
        let s = v.preload + v.openingTravel
        let mine = skin.geometry(of: .a)
        // In half A's frame: the other half at rest and at the full squeeze, its lanes, the springs
        let other = Union {
            frame.body(of: .b)
            frame.body(of: .b).translated(y: -s)
            frame.springs()
            frame.springs(squeezed: s).translated(y: -s / 2)
            for k in layout.workingSlots(of: .b) {
                box(Interval(layout.slots[k - 1].upper, layout.slots[k + 1].lower), frame.bridgeY(of: .a), Interval(0, layout.jawBottomZ))
            }
        }
        let name = "depth \(v.depth) thumbrest \(v.thumbrestHeight) height \(v.height) z \(v.zClearance) skin \(v.skinThickness)"
        // 1e-5 mm^3 absorbs the Boolean arithmetic on the long pads (up to 2e-6 mm^3 measured)
        #expect(try await overlapVolume(mine, other) < 1e-5, "\(name): skin meets the other half")
        #expect(try await overlapVolume(mine, frame.body(of: .a)) < 1e-5, "\(name): skin overlaps the core")
    }

    @Test(arguments: [(57.0, 6.0), (120, 6), (57, 3), (120, 15), (30, 3)])
    func `the halves never meet up to the full squeeze`(_ depth: Double, _ thumbrest: Double) async throws {
        var input = SprueHolderInput.defaults
        input.depth = depth
        input.thumbrestHeight = thumbrest
        let frame = BaseDesign(input), v = frame.layout.input
        let s = v.preload + v.openingTravel
        let a = frame.body(of: .a).translated(y: s / 2), b = frame.body(of: .b).translated(y: -s / 2)
        #expect(try await overlapVolume(a, b) < 1e-6, "depth \(depth) thumbrest \(thumbrest)")
    }

    @Test func `the low crest of the defaults moves the curve, the relief and the end arms`() {
        // At the defaults the 4 mm thumbrest over the 1.7 mm skin is low for the pad, so the rules
        // above start the curve behind the pad front with a flat crest in front of it, start the
        // relief further forward and shorten the end arms to match
        let d = SprueHolderInput.defaults.validated()
        let layout = SprueHolderLayout(d), p = RearProfile(layout)
        #expect(p.curveFront > d.spineThickness && p.curveFront < layout.padFront(of: .a))
        #expect(p.reliefStart > layout.endReliefStart && p.reliefStart < layout.padFront(of: .a))
        #expect(layout.endArmY(of: .a).upper < layout.armY(of: .a).upper && layout.endArmY(of: .b).lower > layout.armY(of: .b).lower)
        // With a 6 mm thumbrest and a 1.2 mm skin the relief and the end arms are as the layout gives them
        let keyed = SprueHolderLayout(SprueHolderInput.keyed.validated()), k = RearProfile(keyed)
        #expect(k.reliefStart == keyed.endReliefStart)
        #expect(keyed.endArmY(of: .a) == keyed.armY(of: .a) && keyed.endArmY(of: .b) == keyed.armY(of: .b))
    }

    @Test func `a long pad and a low crest need the rules`() {
        // Positive control: with the curve scaled to the whole pad and the relief starting where the
        // end arm tip reaches at the full squeeze, these inputs would cut through the core
        var deep = SprueHolderInput.defaults
        deep.depth = 120
        let d = SprueHolderLayout(deep.validated()), pd = RearProfile(d)
        #expect(pd.curveFront < d.padFront(of: .a))
        #expect(pd.reliefStart > d.endReliefStart)
        #expect(d.endArmY(of: .b).lower > d.armY(of: .b).lower)
        var low = SprueHolderInput.defaults
        low.thumbrestHeight = 3
        let l = SprueHolderLayout(low.validated()), pl = RearProfile(l)
        #expect(pl.reliefStart > l.endReliefStart)
        // A crest too low for the skin and 1 mm of core is raised
        var thick = SprueHolderInput.defaults
        thick.thumbrestHeight = 3
        thick.skinThickness = 3
        #expect(thick.validated().thumbrestHeight >= 3 + SprueHolderInput.keyWall - 1e-9)
    }
}
