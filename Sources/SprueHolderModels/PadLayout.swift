import Foundation
import Cadova

/// Where the pads of the jaw face go, on a face `faceWidth` by `faceHeight` with its lower left
/// corner at the origin (x across the face, y up it).
///
/// The Square and Rounded pads are rectangles (`rectangles(...)`): a number of rows of pads
/// `padWidth` by `padLength`, a spacing apart, stacked with no margin at the top and the bottom,
/// and as many columns as fit across the face. The pattern is centered, so any face left over is
/// split evenly between opposite edges.
///
/// The Circular pads are circles of a diameter, a spacing apart edge to edge, placed by this type:
///
/// The pitch is `diameter + spacing`, the distance between the centers of two neighbour pads.
/// - **Square:** a square grid with that pitch. Along each axis the count is the most that fit
///   with at least half a spacing to the edges: `floor(length / pitch)`.
/// - **Diamond:** the same grid turned 45 degrees. The centers are the checkerboard of a square
///   lattice with the step `pitch / sqrt(2)`, so the nearest neighbours lie on the diagonals a pitch
///   apart, each row has a horizontal pitch of `pitch * sqrt(2)`, and alternate rows are offset by
///   half of it. The lattice has as many columns and rows as fit with at least half a spacing to
///   the edges, and the pattern uses the larger half of its places.
///
/// The rows are at most `rows` when it is given. The pattern is centered on the face, so the
/// margins at opposite edges are equal. A face shorter than a pitch along either axis holds no
/// pad; `SprueHolderInput.validated()` keeps the pad diameter small enough for one. A face needs
/// `minimumFaceHeight(forRows:...)` for a number of rows, and `validated()` derives the jaw
/// height from it, so the face holds the pad rows.
public struct PadLayout: Sendable {
    /// The places of the lattice across and up the face. For the square arrangement every place
    /// has a pad.
    public let columns: Int
    public let rows: Int
    /// The distance between two neighbour places of the lattice, across and up.
    public let step: Double
    /// The centers of the pads, row by row from the bottom and from the left in each row.
    public let centers: [Vector2D]

    public init(faceWidth: Double, faceHeight: Double, diameter: Double, spacing: Double, arrangement: PadArrangement,
                rows maximumRows: Int? = nil) {
        let pitch = diameter + spacing
        let step = Self.step(pitch: pitch, arrangement: arrangement)
        // The first place takes a whole pitch (the pad and half a spacing at each side), each next one a step
        func fitting(_ length: Double) -> Int {
            guard pitch > 0, length >= pitch - Self.tolerance else { return 0 }
            return Int(((length - pitch + Self.tolerance) / step).rounded(.down)) + 1
        }
        let columns = fitting(faceWidth), rows = min(fitting(faceHeight), maximumRows ?? .max)
        var places: [(Int, Int)] = []
        for j in 0..<rows {
            for i in 0..<columns where arrangement == .square || (i + j) % 2 == 0 {
                places.append((i, j))
            }
        }
        // Centered: the middle of the used places on the middle of the face
        let used = (x: places.map(\.0), y: places.map(\.1))
        let middle = (x: Double((used.x.min() ?? 0) + (used.x.max() ?? 0)) / 2,
                      y: Double((used.y.min() ?? 0) + (used.y.max() ?? 0)) / 2)
        self.columns = columns
        self.rows = rows
        self.step = step
        self.centers = places.map { i, j in
            Vector2D(faceWidth / 2 + (Double(i) - middle.x) * step, faceHeight / 2 + (Double(j) - middle.y) * step)
        }
    }

    /// The distance between two neighbour places of the lattice for a pitch: the pitch for the
    /// square grid, the pitch divided by the square root of 2 for the diamond.
    static func step(pitch: Double, arrangement: PadArrangement) -> Double {
        arrangement == .square ? pitch : pitch / 2.0.squareRoot()
    }

    /// The least face height that holds `rows` rows of round pads: a pitch for the first row (the
    /// pad and half a spacing above and below it) and one step for each next row. For the diamond
    /// the rows alternate, so a face of two rows needs at least two columns, which every jaw width
    /// has.
    public static func minimumFaceHeight(forRows rows: Int, diameter: Double, spacing: Double,
                                         arrangement: PadArrangement) -> Double {
        let pitch = diameter + spacing
        return pitch + Double(max(rows, 1) - 1) * step(pitch: pitch, arrangement: arrangement)
    }

    /// The centers of the pads (see `PadLayout`).
    public static func circles(faceWidth: Double, faceHeight: Double, diameter: Double, spacing: Double,
                               arrangement: PadArrangement, rows: Int? = nil) -> [Vector2D] {
        PadLayout(faceWidth: faceWidth, faceHeight: faceHeight, diameter: diameter, spacing: spacing, arrangement: arrangement,
                  rows: rows).centers
    }

    // MARK: Rectangular pads

    /// The slack of the rectangle counts: a row or a column that misses the face by less than this
    /// still fits.
    static let tolerance = 1e-6


    /// How many pads `size` long, `spacing` apart, fit along `length`: the most `n` with
    /// `n * size + (n - 1) * spacing` at most the length, so `floor((length + spacing) / (size + spacing))`.
    public static func fittingCount(length: Double, size: Double, spacing: Double) -> Int {
        guard size > 0, length + tolerance >= size else { return 0 }
        return Int(((length + spacing + tolerance) / (size + spacing)).rounded(.down))
    }

    /// The face height of `rows` rows of rectangular pads `padLength` long up the face, `spacing`
    /// apart, with no margin above the top row or below the bottom one.
    public static func rectangleFaceHeight(rows: Int, padLength: Double, spacing: Double) -> Double {
        let n = Double(max(rows, 1))
        return n * padLength + (n - 1) * spacing
    }

    /// The rectangular pads on the face: `rows` rows (fewer only when the face is too low for them)
    /// of pads `padWidth` by `padLength`, `spacing` apart, in as many columns as fit across the
    /// face (`fittingCount`). The block of pads is centered on the face. Column by column from the
    /// left, and from the bottom up in each column.
    public static func rectangles(faceWidth: Double, faceHeight: Double, padWidth: Double, padLength: Double,
                                  spacing: Double, rows: Int) -> [PadCell] {
        let columns = fittingCount(length: faceWidth, size: padWidth, spacing: spacing)
        let rows = min(max(rows, 0), fittingCount(length: faceHeight, size: padLength, spacing: spacing))
        guard columns > 0, rows > 0 else { return [] }
        func starts(_ count: Int, _ size: Double, _ length: Double) -> [Double] {
            let used = Double(count) * size + Double(count - 1) * spacing
            let first = (length - used) / 2
            return (0..<count).map { first + Double($0) * (size + spacing) }
        }
        let xs = starts(columns, padWidth, faceWidth), ys = starts(rows, padLength, faceHeight)
        return xs.flatMap { x in ys.map { y in PadCell(x: Interval(x, x + padWidth), z: Interval(y, y + padLength)) } }
    }
}

/// The rectangle of one Square or Rounded pad on the face: `x` across it and `z` up it. `PadLayout`
/// gives it from the lower left corner of the face, `JawDesign.padCells` in the jaw-local frame.
public struct PadCell: Sendable, Equatable, CustomStringConvertible {
    public let x: Interval
    public let z: Interval

    public init(x: Interval, z: Interval) {
        self.x = x
        self.z = z
    }

    public var description: String { "x \(x.lower)...\(x.upper), z \(z.lower)...\(z.upper)" }
}
