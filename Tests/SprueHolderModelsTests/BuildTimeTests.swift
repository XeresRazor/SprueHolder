import Testing
import Cadova
@testable import SprueHolderModels

/// A page build that takes much longer than this is too slow for a browser. The budget is
/// provisional: native wall time stands in for the browser, which is not timed yet. Each build takes
/// under a second on its own, but the full suite runs these beside hundreds of other geometry tests
/// and a build then takes 100 to 200 times longer, so the budget leaves room for that contention while
/// still catching a build that has become pathological. The worst release jaw is also checked
/// against a reference build made under the same load.
struct BuildTimeTests {
    static let budget = 240.0

    /// Evaluates the geometry and returns the wall time in seconds and the measured volume.
    func measure(_ geometry: any Geometry3D) async throws -> (seconds: Double, volume: Double) {
        var volume = 0.0
        let elapsed = try await ContinuousClock().measure {
            volume = try await ModelFileGenerator.evaluate { e in
                await e.measurements(of: geometry).volume
            }
        }
        let parts = elapsed.components
        return (Double(parts.seconds) + Double(parts.attoseconds) / 1e18, volume)
    }

    @Test func `the default base builds within the budget`() async throws {
        let base = SprueHolderDesign(SprueHolderInput.defaults).base()
        let r = try await measure(Union { base.core; base.skin })
        print("BUILD TIME default base: \(r.seconds) s")
        #expect(r.volume > 0, "the default base is empty")
        #expect(r.seconds < Self.budget, "default base took \(r.seconds) s")
    }

    @Test func `the largest base in range builds within the budget`() async throws {
        var i = SprueHolderInput.defaults
        i.width = 160
        i.depth = 120
        i.armsPerHalf = 5
        i.folds = 16
        let base = SprueHolderDesign(i).base()
        let r = try await measure(Union { base.core; base.skin })
        print("BUILD TIME largest base: \(r.seconds) s")
        #expect(r.volume > 0, "the largest base is empty")
        #expect(r.seconds < Self.budget, "largest base took \(r.seconds) s")
    }

    /// The jaw with the most and smallest pads at the default width: 6 rows of 19 pads 2 mm long,
    /// 2.11 mm wide and 0.4 mm apart, 114 pads under the cap of 120, as square pads cut into the layer and as
    /// sloped rounded pads, each its own solid with round ends.
    @Test(arguments: [(PadStyle.square, PadSlope.degrees0), (.rounded, .degrees15)])
    func `a jaw with the most pads builds within the budget`(_ style: PadStyle, _ slope: PadSlope) async throws {
        let design = SprueHolderDesign(Self.smallPads(style, slope, sections: 2))
        #expect(design.input.padRows == 6 && design.input.padSlope == slope)
        #expect(design.jaw.padCells.count == 19 * 6)
        let r = try await measure(Union { design.jaw.backbone(); design.jaw.face() })
        print("BUILD TIME jaw with the most pads, \(style) \(slope): \(r.seconds) s")
        #expect(r.volume > 0, "the jaw is empty")
        #expect(r.seconds < Self.budget, "the jaw with the most pads took \(r.seconds) s")
    }

    /// 6 rows of 2 mm long pads 0.4 mm apart, 0.2 mm deep, in the most columns, on a base of
    /// `sections` spring sections.
    static func smallPads(_ style: PadStyle, _ slope: PadSlope, sections: Int) -> SprueHolderInput {
        var i = SprueHolderInput.defaults
        i.armsPerHalf = sections
        i.width = SprueHolderInput.width(forSections: sections)
        i.padStyle = style
        i.padSlope = slope
        i.padRows = 6
        i.padColumns = SprueHolderLimits.padColumns.upperBound
        i.padLength = 2
        i.grooveWidth = 0.4
        i.padHeight = 0.2
        return i
    }

    /// The budget of the worst jaw of the release page: 10 s on a quiet machine, or the same build
    /// within `worstJawRatio` times a reference jaw built just before it under the same load. The full
    /// suite runs many geometry tests at once, which slows every build by the same factor, so the ratio
    /// is what stays meaningful there.
    static let worstJawBudget = 10.0
    static let worstJawRatio = 25.0

    /// The worst jaw of the release page at the pad cap: the widest base, 4 spring sections or
    /// 85 mm, with sloped rounded pads 2 mm long, whose 24 columns, the most, keep 5 rows, 120
    /// pads. Built alone it takes about half a second natively.
    @Test func `the worst jaw of the release page at the pad cap builds within its budget`() async throws {
        let design = SprueHolderDesign(Self.smallPads(.rounded, .degrees15, sections: SprueHolderLimits.springSections.upperBound))
        #expect(design.input.width == 85 && design.input.padRows == 5 && design.jaw.padCells.count == 120)
        let reference = SprueHolderDesign(.defaults)
        let base = try await measure(Union { reference.jaw.backbone(); reference.jaw.face() })
        let r = try await measure(Union { design.jaw.backbone(); design.jaw.face() })
        print("BUILD TIME worst release jaw: \(r.seconds) s (default jaw \(base.seconds) s)")
        #expect(r.volume > 0, "the jaw is empty")
        #expect(r.seconds < Self.worstJawBudget || r.seconds < Self.worstJawRatio * max(base.seconds, 0.05),
                "the worst release jaw took \(r.seconds) s against the default jaw's \(base.seconds) s")
    }
}
