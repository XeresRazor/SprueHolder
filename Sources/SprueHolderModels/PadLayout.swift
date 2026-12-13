import Foundation
import Cadova

/// Where the circular pads of the jaw face go: circles of a diameter, a spacing apart edge to edge,
/// on a face `faceWidth` by `faceHeight` with its lower left corner at the origin (x across the
/// face, y up it).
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
/// The pattern is centered on the face, so the margins at opposite edges are equal. A face shorter
/// than a pitch along either axis holds no pad; `SprueHolderInput.validated()` keeps the pad
/// diameter small enough for one.
public struct PadLayout: Sendable {
    /// The places of the lattice across and up the face. For the square arrangement every place
    /// has a pad.
    public let columns: Int
    public let rows: Int
    /// The distance between two neighbour places of the lattice, across and up.
    public let step: Double
    /// The centers of the pads, row by row from the bottom and from the left in each row.
    public let centers: [Vector2D]

    public init(faceWidth: Double, faceHeight: Double, diameter: Double, spacing: Double, arrangement: PadArrangement) {
        let pitch = diameter + spacing
        let step = arrangement == .square ? pitch : pitch / 2.0.squareRoot()
        // The first place takes a whole pitch (the pad and half a spacing at each side), each next one a step
        func fitting(_ length: Double) -> Int {
            guard pitch > 0, length >= pitch - 1e-9 else { return 0 }
            return Int(((length - pitch) / step + 1e-9).rounded(.down)) + 1
        }
        let columns = fitting(faceWidth), rows = fitting(faceHeight)
        var places: [(Int, Int)] = []
        for j in 0..<rows {
            for i in 0..<columns where arrangement == .square || (i + j) % 2 == 0 {
                places.append((i, j))
            }
        }
        // Centered: the middle of the used places on the middle of the face
        let used = (x: places.map(\.0), y: places.map(\.1))
        let middle = (x: Double((used.x.min() ?? 0) + (used.x.max() ?? 0)) / 2, y: Double((used.y.min() ?? 0) + (used.y.max() ?? 0)) / 2)
        self.columns = columns
        self.rows = rows
        self.step = step
        self.centers = places.map { i, j in
            Vector2D(faceWidth / 2 + (Double(i) - middle.x) * step, faceHeight / 2 + (Double(j) - middle.y) * step)
        }
    }

    /// The centers of the pads (see `PadLayout`).
    public static func circles(faceWidth: Double, faceHeight: Double, diameter: Double, spacing: Double,
                               arrangement: PadArrangement) -> [Vector2D] {
        PadLayout(faceWidth: faceWidth, faceHeight: faceHeight, diameter: diameter, spacing: spacing, arrangement: arrangement).centers
    }
}
