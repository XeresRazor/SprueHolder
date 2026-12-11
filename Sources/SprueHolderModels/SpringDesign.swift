import Foundation
import Cadova

/// A serpentine spring: `folds` straight runs of constant thickness along X, stacked along Y with
/// equal gaps, joined alternately at the right and the left end by half-ring U-turns. Squeezing it
/// along Y closes the gaps, so each run bends a little and the whole spring travels far with a
/// low strain. The wall is `thickness` across its path everywhere, so a one-line wall is one printed
/// line.
///
/// The run pitch is `thickness + gap`. A turn is a half ring whose centerline radius is half the
/// pitch, so its inner radius is `gap / 2` and its outer radius `gap / 2 + thickness`, and its outer
/// edge is flush with the run ends at `x = +-width / 2`.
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

    /// The space between two neighbouring runs.
    public var gap: Double { (length - Double(folds) * thickness) / Double(folds - 1) }

    /// The distance from one run to the next.
    public var pitch: Double { thickness + gap }

    /// The Y range of run `i`, counted from the arm tip.
    public func runY(_ i: Int) -> Interval {
        Interval(Double(i) * pitch, Double(i) * pitch + thickness)
    }

    /// The largest fold count that keeps a 0.2 mm gap between runs at the full squeeze:
    /// `n * thickness + squeeze + (n - 1) * 0.2 <= length`. At least 2.
    public static func maxFolds(thickness: Double, length: Double, squeeze: Double) -> Int {
        max(2, Int(((length - squeeze + 0.2) / (thickness + 0.2) + 1e-9).rounded(.down)))
    }

    /// The smallest fold count at which a flush U-turn fits: the turn's outer radius `gap / 2 +
    /// thickness` is at most half the run `span`, which gives `n >= (L + W - 2t) / (W - t)`.
    /// At least 2, and `Int.max` when the span is not wider than the thickness.
    public static func minFolds(thickness: Double, length: Double, span: Double) -> Int {
        guard span > thickness else { return Int.max }
        return max(2, Int(((length + span - 2 * thickness) / (span - thickness) - 1e-9).rounded(.up)))
    }

    /// Whether the turns are flush with the run ends: `gap / 2 + thickness <= span / 2`.
    public static func fits(thickness: Double, length: Double, folds: Int, span: Double) -> Bool {
        let gap = (length - Double(folds) * thickness) / Double(folds - 1)
        return gap / 2 + thickness <= span / 2 + 1e-9
    }

    /// Bounds on the peak strain in the runs at the full squeeze. Each run is a beam held at
    /// both ends by the turns. The squeeze is shared by the `folds - 1` gaps, so the two ends of a
    /// run move against each other by `delta = squeeze / (folds - 1)`. For a beam of thickness
    /// `t` and free length `span` with its ends held parallel, the peak strain is
    /// `epsilon = 3 * t * delta / span^2`. The span is somewhere between the full run width `W`,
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

    // MARK: Centerline

    /// The X of the turn centers: a turn's outer edge is flush with the run ends at `+-width / 2`.
    public var turnCenterX: Double {
        max(width / 2 - thickness - gap / 2, folds > 2 ? 0 : -width / 2)
    }

    /// The centerline radius of a turn, half the pitch.
    public var turnRadius: Double { pitch / 2 }

    /// The Y of the centerline of run `i`.
    public func runCenterY(_ i: Int) -> Double { thickness / 2 + Double(i) * pitch }

    /// Whether turn `i`, which joins run `i` and run `i + 1`, is at the right end. Turns alternate,
    /// starting at the right.
    public func turnIsRight(_ i: Int) -> Bool { i % 2 == 0 }

    /// The center of the circle of turn `i`, which lies in the middle of the gap it closes.
    public func turnCenter(_ i: Int) -> (x: Double, y: Double) {
        (turnIsRight(i) ? turnCenterX : -turnCenterX, runCenterY(i) + pitch / 2)
    }

    /// Where run `i` starts and ends along X, and its centerline Y. The first run starts at the left
    /// end, the last run ends at the far end, and the others run from one turn center to the next.
    public func runCenterline(_ i: Int) -> (x0: Double, x1: Double, y: Double) {
        let x0 = i == 0 ? -width / 2 : turnCenter(i - 1).x
        let x1 = i == folds - 1 ? ((folds - 1) % 2 == 0 ? width / 2 : -width / 2) : turnCenter(i).x
        return (x0, x1, runCenterY(i))
    }

    /// The centerline from the left end of the first run to the far end of the last run, with each
    /// half circle sampled in `arcSteps` steps. A point is `(x, y)` in the local frame.
    public func centerline(arcSteps: Int = 32) -> [(x: Double, y: Double)] {
        let r = turnRadius
        var path: [(x: Double, y: Double)] = [(-width / 2, thickness / 2)]
        for i in 0..<(folds - 1) {
            let center = turnCenter(i)
            let right = turnIsRight(i)
            for k in 0...arcSteps {
                let angle = Double.pi * Double(k) / Double(arcSteps)
                // From the bottom of the circle, round the right side up, or the left side up
                let dx = right ? Foundation.sin(angle) : -Foundation.sin(angle)
                path.append((center.x + r * dx, center.y - r * Foundation.cos(angle)))
            }
        }
        path.append((runCenterline(folds - 1).x1, runCenterY(folds - 1)))
        return path
    }

    /// The beam's outline in the XY plane: the centerline, with the half circles sampled, stroked
    /// with butt ends and round joins, plus the fuse rectangles of the first and the last run.
    func profile() -> any Geometry2D {
        let n = folds
        let turnX = turnCenterX
        let points = centerline(arcSteps: 32).map { Vector2D($0.x, $0.y) }
        let lastRight = (n - 1) % 2 == 0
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

    // MARK: Root fillets

    /// How one end of the spring meets the face its end run stands on.
    public struct Root: Sendable {
        /// The rounded corner of an arm tip beside the free end of the end run: the side of the
        /// arm is `margin` past the run's end, and the tip corner is rounded with `radius`.
        public struct Corner: Sendable {
            public let margin: Double
            public let radius: Double

            public init(margin: Double, radius: Double) {
                self.margin = margin
                self.radius = radius
            }
        }

        /// The radius of the fillet between the free end of the end run and the face.
        public let radius: Double
        /// The radius of the fillet between the outer curve of the turn that leaves the face and
        /// the face.
        public let liftRadius: Double
        /// The arm tip corner beside the free end, or nil when the face runs on (a spine).
        public let corner: Corner?

        public init(radius: Double, liftRadius: Double, corner: Corner? = nil) {
            self.radius = radius
            self.liftRadius = liftRadius
            self.corner = corner
        }

        var isEmpty: Bool { radius <= 0 && liftRadius <= 0 }
    }

    /// The fillets in plan where the first run meets the face at y = 0 and the last run meets the
    /// face at y = `length`. Each end run lies along its face, so it meets the face at its two ends:
    /// - at the free end, a fillet of `radius` fills the inside corner between the run's end and
    ///   the face. On a flat face it is a quarter circle; where the face is an arm tip whose corner
    ///   is rounded closer to the run than the radius, the fillet blends into that rounded corner.
    /// - where the turn leaves the face, a fillet of `liftRadius` fills the wedge between the turn's
    ///   outer curve and the face, tangent to both.
    /// Each fillet reaches `fuse` into the face and into the beam, as the runs do into the face, so
    /// they fuse into one solid.
    func rootFillets(start: Root, end: Root) -> any Geometry2D {
        let n = folds
        let lastRight = (n - 1) % 2 == 0
        return Union {
            if !start.isEmpty {
                endFillets(butt: -width / 2, outward: -1, turn: turnCenter(0).x, side: turnIsRight(0) ? 1 : -1, root: start)
            }
            if !end.isEmpty {
                endFillets(butt: lastRight ? width / 2 : -width / 2, outward: lastRight ? 1 : -1,
                           turn: turnCenter(n - 2).x, side: turnIsRight(n - 2) ? 1 : -1, root: end)
                    .flipped(along: .y)
                    .translated(y: length)
            }
        }
    }

    /// The fillets of one end in the frame of the start: the face at y = 0 with the base below it
    /// and the end run on it. The free end of the run is at `butt`, with the face running on
    /// toward `outward`; the turn that leaves the face is centered at `turn` and bends toward `side`.
    func endFillets(butt: Double, outward: Double, turn: Double, side: Double, root: Root) -> any Geometry2D {
        let fuse = Self.fuse
        let outer = gap / 2 + thickness
        return Union {
            if root.radius > 0 {
                buttFillet(at: butt, outward: outward, radius: root.radius, corner: root.corner)
            }
            if root.liftRadius > 0 {
                // The fillet circle touches the face and the turn's outer circle, which touches the
                // face at `turn`
                let f = root.liftRadius
                let reach = turn + side * 2 * (outer * f).squareRoot()
                Polygon([Vector2D(turn, outer), Vector2D(turn, -fuse), Vector2D(reach, -fuse), Vector2D(reach, f)])
                    .subtracting {
                        Circle(radius: outer - fuse).translated(x: turn, y: outer)
                        Circle(radius: f).translated(x: reach, y: f)
                    }
            }
        }
    }

    /// The fillet between the free end of an end run at `butt` and the face, in the frame of the
    /// start. Beside an arm tip corner rounded closer than `radius` from the run's end, the fillet
    /// circle touches the run's end and the rounded corner, so the tip, the corner and the fillet
    /// make one smooth curve. Like the run, the fillet reaches `fuse` into the arm.
    func buttFillet(at butt: Double, outward s: Double, radius f: Double, corner: Root.Corner?) -> any Geometry2D {
        let fuse = Self.fuse
        if let corner, corner.radius > 0, f > corner.margin - corner.radius {
            let r = corner.radius
            // The center of the rounded corner, and the center of the fillet circle
            let arc = Vector2D(butt + s * (corner.margin - r), -r)
            let apart = f + r - corner.margin
            let height = -r + ((r + f) * (r + f) - apart * apart).squareRoot()
            let center = Vector2D(butt + s * f, height)
            // Bounded by the fillet circle, the run's end, and the arm a `fuse` inside its outline
            let inside = Vector2D(min(arc.x, butt - s * fuse), -r - fuse)
            let outside = Vector2D(max(arc.x, butt - s * fuse), -fuse)
            return Polygon([arc, center, Vector2D(butt - s * fuse, height), Vector2D(butt - s * fuse, -r)])
                .subtracting {
                    Circle(radius: f).translated(center)
                    Rectangle(x: outside.x - inside.x, y: outside.y - inside.y).translated(inside)
                    if r > fuse {
                        Circle(radius: r - fuse).translated(arc)
                    }
                }
        }
        return Rectangle(x: f + fuse, y: f + fuse)
            .translated(x: s < 0 ? butt - f : butt - fuse, y: -fuse)
            .subtracting { Circle(radius: f).translated(x: butt + s * f, y: f) }
    }
}
