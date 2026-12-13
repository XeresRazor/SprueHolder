import Testing
import Cadova
@testable import SprueHolderModels

/// A page build that takes much longer than this is too slow for a browser. The budget is
/// provisional: native wall time stands in for the browser, which is not timed yet. Each build takes
/// under a second on its own, but the full suite runs these beside many other geometry tests, so
/// the budget leaves room for that contention.
struct BuildTimeTests {
    static let budget = 60.0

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

    @Test func `a jaw with the most grooves builds within the budget`() async throws {
        var i = SprueHolderInput.defaults
        i.width = 160
        i.verticalGrooves = 30
        i.horizontalGrooves = 20
        i.grooveWidth = 0.4
        i.jawHeight = 32
        let design = SprueHolderDesign(i)
        #expect(design.input.verticalGrooves == 30)
        let r = try await measure(Union { design.jaw.backbone(); design.jaw.face() })
        print("BUILD TIME grooved jaw: \(r.seconds) s")
        #expect(r.volume > 0, "the grooved jaw is empty")
        #expect(r.seconds < Self.budget, "grooved jaw took \(r.seconds) s")
    }
}
