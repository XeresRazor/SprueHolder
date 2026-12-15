import Testing
import Cadova
@testable import SprueHolderModels

/// The steps that make the spring settings consistent, in the order `validated()` applies them:
/// (a) raise the folds, (b) lower the spring length, (c) lower the margin, (d) lower the beam.
struct SpringFitTests {
    let squeeze = 7.5

    func fit(
        armWidth: Double, margin: Double = 0.5, beam: Double = 0.84, length: Double = 14, folds: Int = 6
    ) -> (margin: Double, beam: Double, length: Double, folds: Int) {
        SprueHolderInput.fitSpring(
            armWidth: armWidth, margin: margin, beam: beam, length: length, folds: folds, squeeze: squeeze
        )
    }

    @Test func `step a raises the folds to the smallest count with a flush turn`() {
        let armWidth = 11.275, span = armWidth - 1
        let r = fit(armWidth: armWidth, length: 40, folds: 4)
        let expected = Int(((40 + span - 2 * 0.84) / (span - 0.84) - 1e-9).rounded(.up))
        #expect(expected == 6)
        #expect(r.folds == expected)
        #expect(r.length == 40 && r.margin == 0.5 && r.beam == 0.84)
        #expect(SpringDesign.fits(thickness: 0.84, length: 40, folds: r.folds, span: span))
        // Positive control: the requested 4 folds do not fit
        #expect(!SpringDesign.fits(thickness: 0.84, length: 40, folds: 4, span: span))
        // And one fold fewer than the result does not either
        #expect(!SpringDesign.fits(thickness: 0.84, length: 40, folds: r.folds - 1, span: span))
    }

    @Test func `step b lowers the spring length to where the largest fit holds`() {
        // Span 5.8, beam 2.4: the folds cannot reach the rule at 40 mm without bottoming
        let armWidth = 6.8, span = 5.8, t = 2.4
        #expect(SpringDesign.minFolds(thickness: t, length: 40, span: span) > SpringDesign.maxFolds(thickness: t, length: 40, squeeze: squeeze))
        let r = fit(armWidth: armWidth, beam: t, length: 40, folds: 4)
        // At n = 12 folds the rule holds with equality: L = n t + (n - 1) (W - 2 t)
        let expected = 12 * t + 11 * (span - 2 * t)
        #expect(abs(expected - 39.8) < 1e-9)
        #expect(abs(r.length - expected) < 1e-9)
        #expect(r.folds == 12)
        #expect(r.margin == 0.5 && r.beam == t)
        #expect(SpringDesign.fits(thickness: t, length: r.length, folds: r.folds, span: span))
        #expect(r.folds <= SpringDesign.maxFolds(thickness: t, length: r.length, squeeze: squeeze))
        // It never goes below the squeeze rules
        #expect(r.length >= squeeze / 0.6 && r.length >= Double(r.folds) * t + squeeze + Double(r.folds - 1) * 0.2 - 1e-9)
    }

    @Test func `step c lowers the margin by the least that makes the turns fit`() {
        let armWidth = 11.275
        let r = fit(armWidth: armWidth, margin: 3.0, beam: 1.5, length: 14, folds: 6)
        #expect(r.margin < 3.0 && r.margin > 0.2)
        #expect(r.beam == 1.5)
        let span = armWidth - 2 * r.margin
        #expect(SpringDesign.fits(thickness: 1.5, length: r.length, folds: r.folds, span: span))
        // Positive control: the requested margin does not fit at any length or fold count
        #expect(SprueHolderInput.fitSpringLength(armWidth: armWidth, margin: 3.0, beam: 1.5, length: 14, folds: 6, squeeze: squeeze) == nil)
        // And 0.01 mm less margin does not fit either: this is the least change
        #expect(SprueHolderInput.fitSpringLength(armWidth: armWidth, margin: r.margin + 0.01, beam: 1.5, length: 14, folds: 6, squeeze: squeeze) == nil)
    }

    @Test func `step d lowers the beam when even the smallest margin does not fit`() {
        let armWidth = 6.8
        let r = fit(armWidth: armWidth, margin: 0.5, beam: 3, length: 40, folds: 4)
        #expect(r.margin == 0.2)
        #expect(r.beam < 3 && r.beam >= 0.6)
        let span = armWidth - 0.4
        #expect(SpringDesign.fits(thickness: r.beam, length: r.length, folds: r.folds, span: span))
        // The span less two beams leaves at least 0.5 mm
        #expect(span - 2 * r.beam >= 0.5 - 1e-9)
        // Positive control: the requested beam does not fit, and 0.01 mm more does not either
        #expect(SprueHolderInput.fitSpringLength(armWidth: armWidth, margin: 0.2, beam: 3, length: 40, folds: 4, squeeze: squeeze) == nil)
        #expect(SprueHolderInput.fitSpringLength(armWidth: armWidth, margin: 0.2, beam: r.beam + 0.01, length: 40, folds: 4, squeeze: squeeze) == nil)
    }

    @Test func `validated applies the steps through the page values`() {
        var i = SprueHolderInput.defaults
        i.springLength = 40
        i.folds = 4
        let v = i.validated()
        let span = SprueHolderLayout(v).armWidth - 2 * v.springMargin
        #expect(v.folds == SpringDesign.minFolds(thickness: 0.84, length: 40, span: span))
        #expect(v.springLength == 40 && v.springMargin == 0.5 && v.beamThickness == 0.84)
        #expect(SprueHolderLayout(v).isFeasible)
    }

    @Test func `the rule holds after validated over a sweep of spring settings`() {
        var count = 0
        for length in stride(from: 8.0, through: 40.0, by: 4.0) {
            for folds in [2, 3, 5, 8, 16] {
                for arms in 2...5 {
                    for margin in [0.2, 0.5, 1.5, 3.0] {
                        for beam in [0.4, 0.84, 1.5, 2.4, 3.0] {
                            var i = SprueHolderInput.defaults
                            i.springLength = length
                            i.folds = folds
                            i.armsPerHalf = arms
                            i.springMargin = margin
                            i.beamThickness = beam
                            let v = i.validated()
                            let armWidth = SprueHolderLayout(v).armWidth
                            let span = armWidth - 2 * v.springMargin
                            let gap = (v.springLength - Double(v.folds) * v.beamThickness) / Double(v.folds - 1)
                            let label = "L \(length) n \(folds) arms \(arms) m \(margin) t \(beam) -> \(v.springLength) \(v.folds) \(v.springMargin) \(v.beamThickness)"
                            #expect(gap / 2 + v.beamThickness <= span / 2 + 1e-9, "\(label)")
                            // The turns do not overshoot the run ends: the straight length is not negative
                            #expect(span - 2 * v.beamThickness - gap >= -1e-9, "\(label)")
                            // No bottoming at the full squeeze
                            #expect(Double(v.folds) * v.beamThickness + v.openingTravel + v.preload + Double(v.folds - 1) * 0.2 <= v.springLength + 1e-9, "\(label)")
                            #expect(SprueHolderLimits.springLength.contains(v.springLength), "\(label)")
                            count += 1
                        }
                    }
                }
            }
        }
        #expect(count == 9 * 5 * 4 * 4 * 5)
    }

    @Test func `the worst reachable springs stay inside their slot and are one solid`() async throws {
        var worst: [(SprueHolderInput, String)] = []
        for (length, folds, arms, margin, beam) in [
            (40.0, 4, 2, 0.5, 0.84), (40.0, 2, 5, 0.5, 3.0), (30.0, 3, 5, 3.0, 2.4), (14.0, 6, 5, 3.0, 1.5), (40.0, 16, 2, 0.2, 3.0),
        ] {
            var i = SprueHolderInput.defaults
            i.springLength = length; i.folds = folds; i.armsPerHalf = arms; i.springMargin = margin; i.beamThickness = beam
            worst.append((i, "L \(length) n \(folds) arms \(arms) m \(margin) t \(beam)"))
        }
        for (input, label) in worst {
            let v = input.validated()
            let armWidth = SprueHolderLayout(v).armWidth
            let span = armWidth - 2 * v.springMargin
            let design = SpringDesign(thickness: v.beamThickness, length: v.springLength, width: span, folds: v.folds, height: v.height)
            #expect(try await solidVolumes(design.geometry()).count == 1, "\(label)")
            let bounds = try #require(try await measure(design.geometry()).bounds)
            #expect(bounds.size.x <= span + 1e-6, "\(label): \(bounds.size.x) vs \(span)")
            // Positive control: the runs do reach the span, so the check is not vacuous
            #expect(bounds.size.x > span - 1e-3, "\(label)")
        }
    }

    @Test func `without the fix the requested spring overshoots its run span`() async throws {
        // Positive control for the check above: spring length 40 with 4 folds, unvalidated
        let armWidth = SprueHolderLayout(SprueHolderInput.defaults.validated()).armWidth
        let span = armWidth - 1
        let raw = SpringDesign(thickness: 0.84, length: 40, width: span, folds: 4, height: 8)
        let bounds = try #require(try await measure(raw.geometry()).bounds)
        #expect(bounds.size.x > span + 1.0, "\(bounds.size.x) vs \(span)")
    }
}
