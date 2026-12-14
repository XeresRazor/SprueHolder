import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The spring sections of the release page: a section count sets the arms per half and the width,
/// derived so that every working arm keeps the default arm width. The springs, their strain and the
/// fits then do not change with the count.
struct SpringSectionsTests {
    static let sections = Array(SprueHolderLimits.springSections)

    /// The defaults with `n` spring sections, as the release page sets them.
    static func input(sections n: Int) -> SprueHolderInput {
        var i = SprueHolderInput.defaults
        i.armsPerHalf = n
        i.width = SprueHolderInput.width(forSections: n)
        return i
    }

    static var defaultArmWidth: Double { SprueHolderLayout(.defaults).armWidth }

    // MARK: The width

    @Test func `the range is 2 to 4 sections and starts at the default arm count`() {
        #expect(SprueHolderLimits.springSections == 2...4)
        #expect(SprueHolderLimits.springSections.lowerBound == SprueHolderInput.defaults.armsPerHalf)
        #expect(SprueHolderLimits.armsPerHalf.contains(SprueHolderLimits.springSections.upperBound))
    }

    @Test func `the width at 2 sections is the default width`() {
        #expect(SprueHolderInput.width(forSections: 2) == SprueHolderInput.defaults.width)
        #expect(SprueHolderInput.width(forSections: 2) == 47.35)
        #expect(abs(Self.defaultArmWidth - 8.75) < 1e-9)
        // The default holder is the 2-section holder, bit for bit
        let two = Self.input(sections: 2)
        #expect(two.width == SprueHolderInput.defaults.width && two.armsPerHalf == SprueHolderInput.defaults.armsPerHalf)
    }

    @Test(arguments: sections)
    func `every working arm keeps the default arm width`(_ n: Int) {
        let layout = SprueHolderLayout(Self.input(sections: n))
        #expect(abs(layout.armWidth - Self.defaultArmWidth) < 1e-9, "\(n): \(layout.armWidth)")
        // The width is whole hundredths of a millimetre, as the page shows it
        let w = SprueHolderInput.width(forSections: n)
        #expect(abs(w * 100 - (w * 100).rounded()) < 1e-9)
        // The working arms, the end arms and the gaps fill the width
        #expect(abs(layout.slots.last!.upper - w) < 1e-9)
    }

    @Test func `the widths at 2, 3 and 4 sections`() {
        #expect(Self.sections.map { SprueHolderInput.width(forSections: $0) } == [47.35, 65.9, 85])
        // Control: more sections make a wider base
        #expect(SprueHolderInput.width(forSections: 3) < SprueHolderInput.width(forSections: 4))
    }

    @Test(arguments: sections)
    func `the gaps follow the symmetric pattern`(_ n: Int) {
        let i = Self.input(sections: n)
        let gaps = SprueHolderLayout(i).gaps
        let r = i.reliefClearance, g = i.guideClearance
        #expect(gaps.count == 2 * n + 1)
        #expect(gaps == gaps.reversed())
        #expect(gaps.first == r && gaps.last == r)
        // Counted from the nearer end: relief, then guide, guide, relief, relief, guide, ...
        let pattern = [r, g, g, r, r, g, g]
        for (k, gap) in gaps.enumerated() {
            #expect(gap == pattern[min(k, gaps.count - 1 - k)], "\(n): gap \(k)")
        }
        // The arm next to the outer working arm of each end lies between two guide gaps
        #expect(gaps[1] == g && gaps[2] == g && gaps[gaps.count - 2] == g && gaps[gaps.count - 3] == g)
    }

    // MARK: Validation

    @Test(arguments: sections)
    func `validated leaves each section input unchanged`(_ n: Int) {
        let asked = Self.input(sections: n)
        let v = asked.validated()
        #expect(v.width == asked.width, "\(n): width \(v.width)")
        #expect(v.armsPerHalf == n)
        #expect(v.depth == asked.depth, "\(n): depth \(v.depth)")
        #expect(v.endArmWidth == asked.endArmWidth && v.tabWidth == asked.tabWidth)
        #expect(v.skinThickness == asked.skinThickness && v.thumbrestHeight == asked.thumbrestHeight)
        #expect(v.skinKeys == asked.skinKeys && v.keyDepth == asked.keyDepth)
        #expect(v.springLength == asked.springLength && v.folds == asked.folds)
        #expect(v.springMargin == asked.springMargin && v.beamThickness == asked.beamThickness)
        #expect(v.pocketCornerRadius == asked.pocketCornerRadius && v.armTipRadius == asked.armTipRadius)
        #expect(v.springRootFillet == asked.springRootFillet)
        #expect(v.padRows == asked.padRows && v.padColumns == asked.padColumns && v.jawHeight == asked.jawHeight)
        #expect(v.springGridMinLines == asked.springGridMinLines && v.springGridMaxLines == asked.springGridMaxLines)
        // The rules hold: the width gives each arm its tab slot, the depth keeps the slot walls
        let layout = SprueHolderLayout(v)
        #expect(layout.isFeasible, "\(n): \(layout.failedChecks)")
        #expect(layout.armWidth >= SprueHolderInput.slotArmNeed(tabWidth: v.tabWidth, slotClearance: v.slotClearance) - 1e-9)
        #expect(layout.minimumDepth <= v.depth)
        #expect(RearProfile(layout).skinFits)
        #expect(RearProfile(layout).maximumKeys(keyDepth: v.keyDepth) >= v.skinKeys)
    }

    @Test func `the depth is the default depth at every section count`() {
        #expect(Self.sections.map { Self.input(sections: $0).validated().depth } == [64.35, 64.35, 64.35])
    }

    @Test func `the defaults are still unchanged by validation`() {
        let d = SprueHolderInput.defaults, v = d.validated()
        #expect(v.width == d.width && v.depth == d.depth && v.armsPerHalf == d.armsPerHalf)
        #expect(v.skinThickness == d.skinThickness && v.skinKeys == d.skinKeys && v.keyDepth == d.keyDepth)
    }

    // MARK: The springs

    @Test(arguments: sections)
    func `the strain estimate is the same at every section count`(_ n: Int) {
        func strain(_ i: SprueHolderInput) -> (lower: Double, upper: Double) {
            let v = i.validated()
            return SpringDesign.estimatedStrain(
                thickness: v.beamThickness, span: SprueHolderLayout(v).armWidth - 2 * v.springMargin,
                length: v.springLength, folds: v.folds, squeeze: v.openingTravel + v.preload)
        }
        let two = strain(.defaults), this = strain(Self.input(sections: n))
        #expect(abs(this.lower - two.lower) < 1e-12 && abs(this.upper - two.upper) < 1e-12, "\(n): \(this) vs \(two)")
        // Control: 3 arms per half on a wider base have wider arms and another strain
        var wide = SprueHolderInput.defaults
        wide.armsPerHalf = 3
        wide.width = 75
        #expect(abs(strain(wide).lower - two.lower) > 1e-3)
    }

    @Test(arguments: sections)
    func `the spring is the same at every section count`(_ n: Int) {
        let d = SprueHolderDesign(.defaults), s = SprueHolderDesign(Self.input(sections: n))
        #expect(abs(ParameterDiagrams.springOf(s.input, s.layout).width - ParameterDiagrams.springOf(d.input, d.layout).width) < 1e-9)
        #expect(s.input.folds == d.input.folds && s.input.springLength == d.input.springLength)
    }

    // MARK: Geometry at 3 and 4 sections

    @Test(arguments: [3, 4])
    func `the base is one solid and the halves only meet through the springs`(_ n: Int) async throws {
        let base = BaseDesign(Self.input(sections: n))
        #expect(try await solidVolumes(base.geometry()).count == 1)
        #expect(try await overlapVolume(base.body(of: .a), base.body(of: .b)) < 1e-9)
        for half in Half.allCases {
            #expect(try await solidVolumes(base.body(of: half)).count == 1, "\(n) half \(half)")
        }
        #expect(try await solidVolumes(base.springs()).count == 2 * n)
    }

    @Test(arguments: [3, 4])
    func `every guide gap is the guide clearance in the geometry`(_ n: Int) async throws {
        let frame = BaseDesign(Self.input(sections: n))
        let layout = frame.layout, i = layout.input
        let slots = layout.slots
        let overlapY = layout.armY(of: .a).intersection(layout.armY(of: .b))!.expanded(by: -1)
        let both = Union { frame.body(of: .a); frame.body(of: .b) }
        let z = Interval(0, i.height)
        let guides = layout.gaps.indices.filter { abs(layout.gaps[$0] - i.guideClearance) < 1e-9 }
        #expect(guides.count == 4)
        for k in guides {
            let gap = Interval(slots[k].upper, slots[k + 1].lower)
            #expect(abs(gap.length - i.guideClearance) < 1e-9)
            #expect(try await overlapVolume(box(gap, overlapY, z), both) < 1e-9, "\(n): gap \(k)")
            let left = Interval(gap.lower - 0.01, gap.lower), right = Interval(gap.upper, gap.upper + 0.01)
            #expect(try await overlapVolume(box(left, overlapY, z), both) > 1e-4, "\(n): gap \(k) left")
            #expect(try await overlapVolume(box(right, overlapY, z), both) > 1e-4, "\(n): gap \(k) right")
        }
    }

    @Test(arguments: [3, 4])
    func `the jaws meet nothing of the base across the squeeze`(_ n: Int) async throws {
        let design = SprueHolderDesign(Self.input(sections: n))
        let checks = SprueHolderDesignTests()
        for opening in SprueHolderDesignTests.openings {
            try await checks.expectNoCollisions(design, squeezed: checks.squeeze(opening, design.input), "\(n) sections, opening \(opening)")
        }
    }

    @Test(arguments: [3, 4])
    func `the skin part starts at half the height and the core part at the bed`(_ n: Int) async throws {
        let v = Self.input(sections: n).validated()
        for model in [SkinStartTests.Model.base, .assembly] {
            let z = try await SkinStartTests.lowest(model, v)
            #expect(abs(z.core) < 1e-9, "\(n) \(model): core at \(z.core)")
            #expect(abs(z.skin - v.height / 2) < 1e-9, "\(n) \(model): skin at \(z.skin)")
        }
    }

    @Test(arguments: [3, 4])
    func `the base and the jaw span the derived width and the default depth`(_ n: Int) async throws {
        let design = SprueHolderDesign(Self.input(sections: n))
        let i = design.input, w = SprueHolderInput.width(forSections: n)
        let base = design.base()
        let whole = try #require(try await measure(Union { base.core; base.skin }).bounds)
        #expect(abs(whole.minimum.x) < 1e-6 && abs(whole.maximum.x - w) < 1e-6, "\(n): \(whole)")
        #expect(abs(whole.minimum.y) < 1e-6 && abs(whole.maximum.y - i.depth) < 1e-6, "\(n): \(whole)")
        #expect(abs(whole.minimum.z) < 1e-6 && abs(whole.maximum.z - design.layout.crestZ) < 1e-6, "\(n): \(whole)")
        let jaw = try #require(try await measure(design.jaw.backbone()).bounds)
        #expect(abs(jaw.size.x - w) < 1e-6, "\(n): jaw \(jaw)")
        #expect(design.jaw.tabCenters.count == n)
    }
}
