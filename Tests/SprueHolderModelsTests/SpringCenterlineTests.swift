import Testing
import Cadova
@testable import SprueHolderModels

struct SpringCenterlineTests {
    static let foldCounts = [2, 3, 4, 6, 16]

    func spring(folds: Int) -> SpringDesign {
        SpringDesign(thickness: 0.84, length: 14 + Double(folds), width: 10.275, folds: folds, height: 8)
    }

    @Test(arguments: foldCounts)
    func `the centerline starts and ends on the run ends and stays within the span`(folds: Int) {
        let s = spring(folds: folds)
        let steps = 12
        let line = s.centerline(arcSteps: steps)
        #expect(line.count == 2 + (folds - 1) * (steps + 1))
        #expect(abs(line.first!.x + s.width / 2) < 1e-9)
        #expect(abs(line.first!.y - s.thickness / 2) < 1e-9)
        #expect(abs(line.last!.y - (s.length - s.thickness / 2)) < 1e-6)
        func within(_ halfSpan: Double) -> Bool { line.allSatisfy { abs($0.x) <= halfSpan + 1e-9 } }
        #expect(within(s.width / 2))
        // Control: the centerline reaches the run ends, so a narrower span is violated
        #expect(!within(s.width / 2 - 0.5))
    }

    @Test(arguments: foldCounts)
    func `the turns alternate sides and join consecutive runs`(folds: Int) {
        let s = spring(folds: folds)
        for i in 0..<(folds - 1) {
            let center = s.turnCenter(i)
            #expect(abs(center.y - (s.runCenterY(i) + s.pitch / 2)) < 1e-9)
            #expect(abs(abs(center.x) - abs(s.turnCenterX)) < 1e-9)
            #expect(s.turnIsRight(i) != s.turnIsRight(i + 1))
            if folds > 2 {
                // Three or more folds have turns on both sides of the middle, alternating
                #expect(center.x != 0)
                #expect((center.x > 0) == s.turnIsRight(i), "turn \(i)")
            } else {
                // Two folds have a single turn, at the right
                #expect(s.turnIsRight(0) && abs(center.x - s.turnCenterX) < 1e-9)
            }
        }
        // Control: runs are one pitch apart, so a wrong centerY would not pass
        #expect(abs(s.runCenterY(1) - s.runCenterY(0) - s.pitch) < 1e-9)
        #expect(abs(s.runCenterY(1) - s.runCenterY(0) - 2 * s.pitch) > 1e-3)
    }

    @Test(arguments: foldCounts)
    func `every run has ends on the centerline`(folds: Int) {
        let s = spring(folds: folds)
        let line = s.centerline(arcSteps: 12)
        func onLine(_ x: Double, _ y: Double) -> Bool {
            zip(line, line.dropFirst()).contains { a, b in
                let dx = b.x - a.x, dy = b.y - a.y
                let l2 = dx * dx + dy * dy
                let t = l2 == 0 ? 0 : max(0, min(1, ((x - a.x) * dx + (y - a.y) * dy) / l2))
                let px = a.x + t * dx - x, py = a.y + t * dy - y
                return (px * px + py * py).squareRoot() < 1e-6
            }
        }
        for i in 0..<folds {
            let run = s.runCenterline(i)
            #expect(onLine(run.x0, run.y), "run \(i) start")
            #expect(onLine(run.x1, run.y), "run \(i) end")
            #expect(onLine((run.x0 + run.x1) / 2, run.y), "run \(i) middle")
        }
        // Control: a point off the line is rejected
        #expect(!onLine(0, s.runCenterY(0) + s.pitch / 2 + s.thickness))
    }

    /// The volume and bounds of the 2D profile extruded 8 mm, as computed by the implementation
    /// before the centerline API existed (the previous `profile()` kept next to the new one and
    /// measured with `measure`; width 10.275 mm, beam 0.84 mm): the two matched exactly.
    static let previous: [(folds: Int, length: Double, volume: Double, minY: Double, maxY: Double)] = [
        (6, 14.0, 439.15155234080765, -0.02, 14.02),
        (2, 8.0, 161.86799950435366, -0.02, 8.02),
        (3, 10.0, 233.33575818730262, -0.02, 10.02),
        (16, 30.0, 1134.4828476290022, -0.02, 30.02),
    ]

    @Test(arguments: previous.indices)
    func `the spring geometry is unchanged by the centerline API`(index: Int) async throws {
        let expected = Self.previous[index]
        let s = SpringDesign(thickness: 0.84, length: expected.length, width: 10.275, folds: expected.folds, height: 8)
        let measured = try await measure(s.geometry())
        #expect(abs(measured.volume - expected.volume) < 1e-6, "\(expected.folds) folds")
        let bounds = try #require(measured.bounds)
        #expect(abs(bounds.minimum.x + 10.275 / 2) < 1e-6 && abs(bounds.maximum.x - 10.275 / 2) < 1e-6)
        #expect(abs(bounds.minimum.y - expected.minY) < 1e-6 && abs(bounds.maximum.y - expected.maxY) < 1e-6)
        #expect(abs(bounds.maximum.z - 8) < 1e-9)
        // Control: a different spring does not match the recorded volume
        let other = SpringDesign(thickness: 0.9, length: expected.length, width: 10.275, folds: expected.folds, height: 8)
        let otherVolume = try await measure(other.geometry()).volume
        #expect(abs(otherVolume - expected.volume) > 1)
    }
}
