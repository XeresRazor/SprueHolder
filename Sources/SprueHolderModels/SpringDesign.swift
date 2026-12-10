import Foundation
import Cadova

/// A serpentine spring: `folds` straight strokes of constant thickness along X, stacked along Y with
/// equal gaps, joined alternately at the right and the left end by half-ring U-turns. Squeezing it
/// along Y closes the gaps, so each stroke bends a little and the whole spring travels far with a
/// low strain. The wall is `thickness` across its path everywhere, so a one-line wall is one printed
/// line.
///
/// The stroke pitch is `thickness + gap`. A turn is a half ring whose centerline radius is half the
/// pitch, so its inner radius is `gap / 2` and its outer radius `gap / 2 + thickness`, and its outer
/// edge is flush with the stroke ends at `x = +-width / 2`.
///
/// Local frame: centered on x = 0, running from y = 0 to y = `length`, z from 0 to `height`.
public struct SpringDesign: Sendable {
    public let thickness: Double
    public let length: Double
    public let width: Double
    public let folds: Int
    public let height: Double

    /// How far the ends reach past y = 0 and y = length, to fuse into the arm tip and the spine.
    public static let fuse = 0.02

    public init(thickness: Double, length: Double, width: Double, folds: Int, height: Double) {
        self.thickness = thickness
        self.length = length
        self.width = width
        self.folds = max(2, folds)
        self.height = height
    }

    /// The space between two neighbouring strokes.
    public var gap: Double { (length - Double(folds) * thickness) / Double(folds - 1) }

    /// The distance from one stroke to the next.
    public var pitch: Double { thickness + gap }

    /// The Y range of stroke `i`, counted from the arm tip.
    public func strokeY(_ i: Int) -> Interval {
        Interval(Double(i) * pitch, Double(i) * pitch + thickness)
    }

    /// The largest fold count that keeps a 0.2 mm gap between strokes at the full squeeze:
    /// `n * thickness + squeeze + (n - 1) * 0.2 <= length`. At least 2.
    public static func maxFolds(thickness: Double, length: Double, squeeze: Double) -> Int {
        max(2, Int(((length - squeeze + 0.2) / (thickness + 0.2) + 1e-9).rounded(.down)))
    }

    /// The smallest fold count at which a flush U-turn fits: the turn's outer radius `gap / 2 +
    /// thickness` is at most half the stroke `span`, which gives `n >= (L + W - 2t) / (W - t)`.
    /// At least 2, and `Int.max` when the span is not wider than the thickness.
    public static func minFolds(thickness: Double, length: Double, span: Double) -> Int {
        guard span > thickness else { return Int.max }
        return max(2, Int(((length + span - 2 * thickness) / (span - thickness) - 1e-9).rounded(.up)))
    }

    /// Whether the turns are flush with the stroke ends: `gap / 2 + thickness <= span / 2`.
    public static func fits(thickness: Double, length: Double, folds: Int, span: Double) -> Bool {
        let gap = (length - Double(folds) * thickness) / Double(folds - 1)
        return gap / 2 + thickness <= span / 2 + 1e-9
    }

    /// Bounds on the peak strain in the strokes at the full squeeze. Each stroke is a beam held at
    /// both ends by the turns. The squeeze is shared by the `folds - 1` gaps, so the two ends of a
    /// stroke move against each other by `delta = squeeze / (folds - 1)`. For a beam of thickness
    /// `t` and free length `span` with its ends held parallel, the peak strain is
    /// `epsilon = 3 * t * delta / span^2`. The span is somewhere between the full stroke width `W`,
    /// which is where the turns stop being stiff (lower strain), and the straight run between the
    /// turn centers, `W - 2t - gap` at rest (higher strain), so the true value lies between the two.
    /// The spring grid decides the real limit.
    public static func estimatedStrain(
        thickness: Double, span: Double, length: Double, folds: Int, squeeze: Double
    ) -> (lower: Double, upper: Double) {
        let n = Double(max(2, folds))
        let delta = squeeze / (n - 1)
        let gap = (length - n * thickness) / (n - 1)
        let run = max(span - 2 * thickness - gap, 1e-6)
        return (3 * thickness * delta / (span * span), 3 * thickness * delta / (run * run))
    }

    /// The beam's outline in the XY plane: the centerline, with the half circles sampled, stroked
    /// with butt ends and round joins, plus the fuse rectangles of the first and the last stroke.
    func profile() -> any Geometry2D {
        let n = folds
        let p = pitch, r = p / 2
        // Where the turns' circles are centered, and where the strokes begin and end
        let turnX = max(width / 2 - thickness - gap / 2, n > 2 ? 0 : -width / 2)
        let arcSteps = 32
        var path: [Vector2D] = [Vector2D(-width / 2, thickness / 2)]
        for i in 0..<(n - 1) {
            let right = i % 2 == 0
            let centerX = right ? turnX : -turnX
            let centerY = thickness / 2 + Double(i) * p + r
            for k in 0...arcSteps {
                let angle = Double.pi * Double(k) / Double(arcSteps)
                // From the bottom of the circle, round the right side up, or the left side up
                let dx = right ? Foundation.sin(angle) : -Foundation.sin(angle)
                path.append(Vector2D(centerX + r * dx, centerY - r * Foundation.cos(angle)))
            }
        }
        // The last stroke runs to the far end
        let lastRight = (n - 1) % 2 == 0
        path.append(Vector2D(lastRight ? width / 2 : -width / 2, thickness / 2 + Double(n - 1) * p))
        // The first point is the left end of stroke 0, which is where it starts
        let points = path
        let first = Rectangle([turnX + width / 2, thickness / 2 + Self.fuse])
            .translated(x: -width / 2, y: -Self.fuse)
        let lastX0 = lastRight ? -turnX : -width / 2
        let lastX1 = lastRight ? width / 2 : turnX
        let last = Rectangle([lastX1 - lastX0, thickness / 2 + Self.fuse])
            .translated(x: lastX0, y: length - thickness / 2)
        return Union {
            BezierPath2D(linesBetween: points).stroked(width: thickness, alignment: .centered, style: .round)
            first
            last
        }
    }

    public func geometry() -> any Geometry3D {
        profile().extruded(height: height)
    }
}
