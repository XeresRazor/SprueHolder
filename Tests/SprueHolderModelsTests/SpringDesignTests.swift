import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

struct SpringDesignTests {
    static let width = 10.275

    func spring(
        thickness: Double = 0.84, length: Double = 14, folds: Int = 6, height: Double = 8
    ) -> SpringDesign {
        SpringDesign(thickness: thickness, length: length, width: Self.width, folds: folds, height: height)
    }

    /// The volume of the spring inside a small box around (x, y), divided by the box volume: 1 where
    /// the spring is solid, 0 where it is empty.
    func fill(_ design: SpringDesign, x: Double, y: Double, size: Double = 0.1) async throws -> Double {
        let probe = box(
            Interval(center: x, length: size), Interval(center: y, length: size), Interval(0, design.height)
        )
        return try await measure(Intersection { design.geometry(); probe }).volume / (size * size * design.height)
    }

    /// The length of the spring's solid along a thin line at constant x over a y range.
    func chordAlongY(_ design: SpringDesign, x: Double, y: Interval) async throws -> Double {
        let probe = box(Interval(center: x, length: 0.05), y, Interval(0, design.height))
        return try await measure(Intersection { design.geometry(); probe }).volume / (0.05 * design.height)
    }

    /// The length of the spring's solid along a thin line at constant y over an x range.
    func chordAlongX(_ design: SpringDesign, y: Double, x: Interval) async throws -> Double {
        let probe = box(x, Interval(center: y, length: 0.05), Interval(0, design.height))
        return try await measure(Intersection { design.geometry(); probe }).volume / (0.05 * design.height)
    }

    @Test func `the spring is one solid`() async throws {
        #expect(try await solidVolumes(spring().geometry()).count == 1)
    }

    @Test func `the spring spans its width, length and height`() async throws {
        let bounds = try #require(try await measure(spring().geometry()).bounds)
        #expect(abs(bounds.size.x - Self.width) < 1e-3)
        #expect(abs(bounds.minimum.x + bounds.maximum.x) < 1e-3)
        #expect(abs(bounds.minimum.z) < 1e-9)
        #expect(abs(bounds.maximum.z - 8) < 1e-9)
        // The ends fuse 0.02 mm into the arm tip and the spine
        #expect(abs(bounds.minimum.y - (-0.02)) < 1e-6)
        #expect(abs(bounds.maximum.y - 14.02) < 1e-6)
    }

    @Test func `the gap between runs follows from the length and the fold count`() {
        let d = spring()
        #expect(abs(d.gap - (14 - 6 * 0.84) / 5) < 1e-12)
        #expect(abs(d.gap - 1.792) < 1e-9)
        #expect(abs(d.pitch - (0.84 + d.gap)) < 1e-12)
        #expect(abs(d.runY(0).lower) < 1e-12 && abs(d.runY(5).upper - 14) < 1e-9)
    }

    @Test func `there are as many runs as folds and one gap fewer between them`() async throws {
        for folds in [3, 4, 6, 9] {
            let d = spring(length: 14, folds: folds)
            for i in 0..<folds {
                #expect(try await fill(d, x: 0, y: d.runY(i).center, size: 0.1) > 0.99, "run \(i) of \(folds)")
            }
            for i in 0..<(folds - 1) {
                let gapMid = (d.runY(i).upper + d.runY(i + 1).lower) / 2
                #expect(try await fill(d, x: 0, y: gapMid) < 1e-9, "gap \(i) of \(folds)")
            }
        }
    }

    @Test func `the runs are as thick as asked and the ends reach the fuse`() async throws {
        let d = spring()
        // The middle runs are exactly one thickness thick
        for i in 1..<5 {
            let chord = try await chordAlongY(d, x: 0, y: Interval(d.runY(i).center - d.pitch / 2, d.runY(i).center + d.pitch / 2))
            #expect(abs(chord - 0.84) < 0.01, "run \(i): \(chord)")
        }
        // The first and last runs are 0.02 mm longer toward the arm tip and the spine
        let first = try await chordAlongY(d, x: -Self.width / 4, y: Interval(-0.5, d.runY(0).upper + d.gap / 2))
        let last = try await chordAlongY(d, x: -Self.width / 4, y: Interval(d.runY(5).lower - d.gap / 2, 14.5))
        #expect(abs(first - 0.86) < 0.01, "\(first)")
        #expect(abs(last - 0.86) < 0.01, "\(last)")
    }

    @Test func `a turn is as thick across its path as a run`() async throws {
        let d = spring()
        let w = Self.width
        // Turn 0 is on the right, turn 1 on the left: across the path at the middle of the turn is a
        // horizontal chord of one thickness
        for (i, side) in [(0, 1.0), (1, -1.0), (2, 1.0)] {
            let y = (d.runY(i).upper + d.runY(i + 1).lower) / 2
            let x = side > 0 ? Interval(0, w) : Interval(-w, 0)
            let chord = try await chordAlongX(d, y: y, x: x)
            #expect(abs(chord - 0.84) < 0.01, "turn \(i): \(chord)")
            // Positive control: the chord on the other side of that gap is empty
            let other = side > 0 ? Interval(-w, 0) : Interval(0, w)
            #expect(try await chordAlongX(d, y: y, x: other) < 1e-9, "other side of turn \(i)")
        }
    }

    @Test func `the turns alternate between the right and the left end`() async throws {
        let d = spring()
        let edge = Self.width / 2 - 0.42
        for i in 0..<5 {
            let y = (d.runY(i).upper + d.runY(i + 1).lower) / 2
            let right = try await fill(d, x: edge, y: y), left = try await fill(d, x: -edge, y: y)
            if i % 2 == 0 {
                #expect(right > 0.99 && left < 1e-9, "turn \(i)")
            } else {
                #expect(left > 0.99 && right < 1e-9, "turn \(i)")
            }
        }
    }

    /// The centerline of a serpentine is `folds` runs between turn centers, with the two end
    /// runs reaching the flat ends, and `folds - 1` half circles of radius `pitch / 2`. The turn
    /// centers are `width / 2 - thickness - gap / 2` from the middle, so the runs between turns
    /// are `width - 2 * thickness - gap` long and the two end runs reach to the edge.
    func centerlineLength(_ d: SpringDesign) -> Double {
        let n = Double(d.folds)
        let middle = Self.width - 2 * d.thickness - d.gap
        let end = Self.width / 2 + (Self.width / 2 - d.thickness - d.gap / 2)
        return (n - 2) * middle + 2 * end + (n - 1) * Double.pi * d.pitch / 2
    }

    @Test func `the volume is the centerline length times thickness times height`() async throws {
        for (thickness, folds) in [(0.84, 6), (0.42, 8), (1.26, 4)] {
            let d = spring(thickness: thickness, folds: folds)
            let volume = try await measure(d.geometry()).volume
            // The fuse adds 0.02 mm to each end run
            let expected = (centerlineLength(d) * thickness + 2 * 0.02 * Self.width / 2) * 8
            #expect(abs(volume / expected - 1) < 0.05, "\(thickness) \(folds): \(volume) vs \(expected)")
        }
        // Positive control: a spring with one fold fewer is clearly different from the estimate
        let six = spring(folds: 6)
        let five = try await measure(spring(folds: 5).geometry()).volume
        #expect(abs(five / ((centerlineLength(six) * 0.84) * 8) - 1) > 0.05)
    }

    @Test func `two folds make one turn and a thick beam with four folds is one solid`() async throws {
        let two = spring(folds: 2)
        #expect(try await solidVolumes(two.geometry()).count == 1)
        let y = (two.runY(0).upper + two.runY(1).lower) / 2
        #expect(try await fill(two, x: Self.width / 2 - 0.42, y: y) > 0.99)
        #expect(try await fill(two, x: -Self.width / 2 + 0.42, y: y) < 1e-9)
        let thick = spring(thickness: 2.4, folds: 4)
        #expect(try await solidVolumes(thick.geometry()).count == 1)
        let bounds = try #require(try await measure(thick.geometry()).bounds)
        #expect(abs(bounds.size.x - Self.width) < 1e-3)
    }

    // MARK: No bottoming

    @Test func `the largest fold count keeps a 0.2 mm gap at the full squeeze`() {
        // 6 folds of 0.84 mm: 5.04 + 7.5 + 5 * 0.2 = 13.54 <= 14, and 7 folds need 14.38
        #expect(SpringDesign.maxFolds(thickness: 0.84, length: 14, squeeze: 7.5) == 6)
        #expect(6 * 0.84 + 7.5 + 5 * 0.2 <= 14 && 7 * 0.84 + 7.5 + 6 * 0.2 > 14)
        // A beam too thick for two folds still gives 2
        #expect(SpringDesign.maxFolds(thickness: 3, length: 8, squeeze: 7.5) == 2)
    }

    @Test func `the smallest fold count for a flush turn follows from the gap rule`() {
        // g / 2 + t <= W / 2 with g = (L - n t) / (n - 1)
        for (t, length, span) in [(0.84, 40.0, 10.275), (0.84, 14.0, 10.275), (1.5, 30.0, 6.8)] {
            let n = SpringDesign.minFolds(thickness: t, length: length, span: span)
            #expect(SpringDesign.fits(thickness: t, length: length, folds: n, span: span))
            if n > 2 { #expect(!SpringDesign.fits(thickness: t, length: length, folds: n - 1, span: span)) }
        }
        #expect(SpringDesign.minFolds(thickness: 3, length: 14, span: 2.5) == Int.max)
    }

    @Test func `a spring squeezed by opening travel plus preload is one solid with open gaps`() async throws {
        let squeezed = 7.5
        let d = spring(length: 14 - squeezed)
        #expect(abs(d.gap - (14 - squeezed - 6 * 0.84) / 5) < 1e-12)
        #expect(try await solidVolumes(d.geometry()).count == 1)
        for i in 0..<5 {
            let y = (d.runY(i).upper + d.runY(i + 1).lower) / 2
            // The gap mid-point is empty, and the run beside it is solid
            #expect(try await fill(d, x: 0, y: y, size: 0.05) < 1e-9, "gap \(i)")
            #expect(try await fill(d, x: 0, y: d.runY(i).center, size: 0.05) > 0.99, "run \(i)")
        }
        // Positive control: a spring squeezed past the rule has runs that fuse, so its gaps are gone
        let fused = spring(length: 14 - squeezed - 2.5)
        #expect(fused.gap < 0)
        #expect(try await fill(fused, x: 0, y: (fused.runY(0).upper + fused.runY(1).lower) / 2, size: 0.05) > 0.99)
    }

    @Test func `the default springs keep at least 0.2 mm between folds at the full squeeze`() {
        let d = SprueHolderInput.defaults.validated()
        let spring = SpringDesign(thickness: d.beamThickness, length: d.springLength, width: 10, folds: d.folds, height: d.height)
        let squeeze = d.openingTravel + d.preload
        #expect(squeeze == 7)
        // The squeeze is shared by the folds - 1 gaps
        let remaining = spring.gap - squeeze / Double(d.folds - 1)
        #expect(remaining >= 0.2)
        #expect(abs(remaining - 1.592) < 1e-9)
    }

    // MARK: Strain

    @Test func `the default strain estimate lies between 5.9 and 37.2 percent`() {
        let d = SprueHolderInput.defaults.validated()
        let span = SprueHolderLayout(d).armWidth - 2 * d.springMargin
        let strain = SpringDesign.estimatedStrain(
            thickness: d.beamThickness, span: span, length: d.springLength, folds: d.folds, squeeze: d.openingTravel + d.preload
        )
        // The working arms are 8.75 mm wide at the defaults, so the run span is 7.75 mm
        #expect(abs(span - 7.75) < 1e-9)
        #expect(abs(strain.lower - 0.059) < 0.002)
        #expect(abs(strain.upper - 0.372) < 0.002)
        #expect(strain.lower <= strain.upper)
        // The two numbers come from the formula 3 t delta / span^2 with delta = squeeze / (folds - 1),
        // for the 7 mm squeeze of the 5 mm travel and the 2 mm preload
        #expect(abs(strain.lower - 3 * 0.84 * (7 / 5) / (span * span)) < 1e-12)
        let run = span - 2 * 0.84 - (20 - 6 * 0.84) / 5
        #expect(abs(strain.upper - 3 * 0.84 * (7 / 5) / (run * run)) < 1e-12)
    }
}
