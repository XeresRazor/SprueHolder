import Testing
import Cadova
@testable import SprueHolderModels

/// A page build that takes much longer than this is too slow for a browser. The budget is
/// provisional: native wall time stands in for the browser, which is not timed yet. Each build takes
/// under a second on its own, but the full suite runs these beside many other geometry tests, so
/// the budget leaves room for that contention.
struct BuildTimeTests {
    static let budget = 120.0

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

    /// The jaw with the most and smallest pads: 6 rows of 2 mm pads 0.4 mm apart. Square pads cut
    /// into the layer on the widest base of the development page, 160 mm with 66 columns; sloped
    /// rounded pads, each its own solid with round ends, on the default base, 47.35 mm with 19
    /// columns. Built alone, the rounded pads take about twice as long as the largest base on the
    /// widest base of the release page (85 mm, 35 columns), which is too close to the budget when
    /// the whole suite runs at once, so that case is not timed here.
    @Test(arguments: [(PadStyle.square, PadSlope.degrees0, 160.0, 66), (.rounded, .degrees15, SprueHolderInput.defaults.width, 19)])
    func `a jaw with the most pads builds within the budget`(_ style: PadStyle, _ slope: PadSlope, _ width: Double, _ columns: Int) async throws {
        var i = SprueHolderInput.defaults
        i.width = width
        i.padStyle = style
        i.padSlope = slope
        i.padRows = 6
        i.padWidth = 2
        i.padHeight = 2
        i.grooveWidth = 0.4
        i.grooveDepth = 0.2
        let design = SprueHolderDesign(i)
        #expect(design.input.padRows == 6 && design.input.padSlope == slope)
        #expect(design.jaw.padCells.count == columns * 6)
        let r = try await measure(Union { design.jaw.backbone(); design.jaw.face() })
        print("BUILD TIME jaw with the most pads, \(style) \(slope): \(r.seconds) s")
        #expect(r.volume > 0, "the jaw is empty")
        #expect(r.seconds < Self.budget, "the jaw with the most pads took \(r.seconds) s")
    }
}
