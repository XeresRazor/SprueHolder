import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The placement of the jaw pads. The circular pads: circles of the pad diameter, `spacing` apart
/// edge to edge, as many as fit along each axis of the face (at most the rows asked for), centered
/// so the margins are equal and at least half the spacing. The square arrangement is a square grid
/// with the pitch `diameter + spacing`; the diamond arrangement is the same grid turned 45 degrees.
/// The rectangular pads of the Square and Rounded styles: the rows asked for, stacked `spacing`
/// apart with no margin when the face is just high enough, in as many columns as fit across, the
/// block centered.
struct PadLayoutTests {
    typealias Face = (width: Double, height: Double, diameter: Double, spacing: Double)

    /// Faces of the default jaw, of a tall and a wide jaw, of small and large pads, and of very large faces.
    static let faces: [Face] = [
        (47.35, 11.6, 5, 2.5), (47.35, 11.6, 3, 2.5), (47.35, 11.6, 2, 0.4), (47.35, 31.6, 12, 3), (47.35, 7.6, 4.6, 3),
        (65.9, 31.4, 4, 1.2), (85, 7.4, 2, 1), (40, 7.4, 4.4, 3), (160, 31.6, 2, 0.4), (1000, 800, 7, 2),
        (10, 10, 2.5, 2.5),
    ]

    static let arrangements = PadArrangement.allCases

    /// The edge to edge gaps from each circle to the face edges: left, right, bottom, top.
    static func margins(_ centers: [Vector2D], _ face: Face) -> (left: Double, right: Double, bottom: Double, top: Double) {
        let r = face.diameter / 2
        return (centers.map(\.x).min()! - r, face.width - centers.map(\.x).max()! - r,
                centers.map(\.y).min()! - r, face.height - centers.map(\.y).max()! - r)
    }

    static func distance(_ a: Vector2D, _ b: Vector2D) -> Double { (a - b).magnitude }

    @Test(arguments: arrangements)
    func `the pattern is centered with equal margins of at least half the spacing`(_ arrangement: PadArrangement) {
        for face in Self.faces {
            let centers = PadLayout.circles(faceWidth: face.width, faceHeight: face.height, diameter: face.diameter,
                                            spacing: face.spacing, arrangement: arrangement)
            #expect(!centers.isEmpty, "\(face)")
            guard !centers.isEmpty else { continue }
            let m = Self.margins(centers, face)
            #expect(abs(m.left - m.right) < 1e-9 && abs(m.bottom - m.top) < 1e-9, "\(arrangement) \(face): \(m)")
            // Every circle inside the face with at least half the spacing to each edge
            for margin in [m.left, m.right, m.bottom, m.top] {
                #expect(margin >= face.spacing / 2 - 1e-9, "\(arrangement) \(face): \(m)")
            }
        }
    }

    @Test(arguments: arrangements)
    func `no two circles are closer than the spacing, edge to edge`(_ arrangement: PadArrangement) {
        for face in Self.faces where face.width * face.height < 1e5 {
            let centers = PadLayout.circles(faceWidth: face.width, faceHeight: face.height, diameter: face.diameter,
                                            spacing: face.spacing, arrangement: arrangement)
            let pitch = face.diameter + face.spacing
            var nearest = Double.infinity
            for i in centers.indices {
                for j in centers.indices where j > i {
                    nearest = min(nearest, Self.distance(centers[i], centers[j]))
                }
            }
            #expect(centers.count == 1 || nearest >= pitch - 1e-9, "\(arrangement) \(face): \(nearest)")
            // No center is listed twice
            #expect(Set(centers.map { "\(SVG.num($0.x * 100)),\(SVG.num($0.y * 100))" }).count == centers.count)
        }
    }

    @Test func `the square arrangement is a grid with the pitch of the diameter plus the spacing, as many as fit`() {
        for face in Self.faces {
            let layout = PadLayout(faceWidth: face.width, faceHeight: face.height, diameter: face.diameter,
                                   spacing: face.spacing, arrangement: .square)
            let pitch = face.diameter + face.spacing
            // The most that fit: n circles and n - 1 spaces with half a space at each edge
            let columns = Int((face.width / pitch + 1e-9).rounded(.down)), rows = Int((face.height / pitch + 1e-9).rounded(.down))
            #expect(layout.columns == columns && layout.rows == rows, "\(face)")
            #expect(Double(columns) * pitch <= face.width + 1e-9 && Double(columns + 1) * pitch > face.width, "\(face)")
            #expect(layout.centers.count == columns * rows)
            // The columns and the rows a pitch apart
            let xs = Set(layout.centers.map { ($0.x * 1e6).rounded() }).sorted().map { $0 / 1e6 }
            let zs = Set(layout.centers.map { ($0.y * 1e6).rounded() }).sorted().map { $0 / 1e6 }
            #expect(xs.count == columns && zs.count == rows)
            for (a, b) in zip(xs, xs.dropFirst()) { #expect(abs(b - a - pitch) < 1e-6) }
            for (a, b) in zip(zs, zs.dropFirst()) { #expect(abs(b - a - pitch) < 1e-6) }
        }
        // The default jaw: 6 pads of 5 mm in one row, 2.43 mm from the ends and 3.3 mm from the edges
        let d = PadLayout(faceWidth: 47.35, faceHeight: 11.6, diameter: 5, spacing: 2.5, arrangement: .square)
        #expect(d.centers.count == 6 && d.rows == 1)
        let m = Self.margins(d.centers, (47.35, 11.6, 5, 2.5))
        #expect(abs(m.left - 2.425) < 1e-9 && abs(m.bottom - 3.3) < 1e-9)
    }

    @Test func `the diamond arrangement is the square grid turned 45 degrees`() {
        for face in Self.faces where face.width * face.height < 1e5 {
            let layout = PadLayout(faceWidth: face.width, faceHeight: face.height, diameter: face.diameter,
                                   spacing: face.spacing, arrangement: .diamond)
            let pitch = face.diameter + face.spacing, half = pitch / 2.0.squareRoot()
            let centers = layout.centers
            // Rows half a pitch times the square root of 2 apart, each with a horizontal pitch of
            // the pitch times the square root of 2
            let rows = Dictionary(grouping: centers) { ($0.y * 1e6).rounded() }.sorted { $0.key < $1.key }.map { $0.value.map(\.x).sorted() }
            for row in rows {
                for (a, b) in zip(row, row.dropFirst()) { #expect(abs(b - a - 2 * half) < 1e-6, "\(face)") }
            }
            let rowZs = Set(centers.map { ($0.y * 1e6).rounded() }).sorted().map { $0 / 1e6 }
            for (a, b) in zip(rowZs, rowZs.dropFirst()) {
                // Next rows are half a turned pitch apart, unless the face holds a single column
                #expect(abs(b - a - half) < 1e-6 || (layout.columns == 1 && abs(b - a - 2 * half) < 1e-6), "\(face)")
            }
            // Alternate rows are offset by half the horizontal pitch
            if rows.count >= 2, layout.columns >= 2 {
                for (a, b) in zip(rows, rows.dropFirst()) {
                    let offset = abs(b[0] - a[0])
                    #expect(abs(offset - half) < 1e-6, "\(face): \(offset)")
                }
                // Each inner circle has its nearest neighbours on the diagonals, a pitch away
                let inner = centers.filter { c in centers.filter { abs(Self.distance($0, c) - pitch) < 1e-6 }.count == 4 }
                if layout.columns >= 3 && layout.rows >= 3 { #expect(!inner.isEmpty, "\(face)") }
                for c in inner {
                    let neighbours = centers.filter { abs(Self.distance($0, c) - pitch) < 1e-6 }
                    for n in neighbours {
                        #expect(abs(abs(n.x - c.x) - half) < 1e-6 && abs(abs(n.y - c.y) - half) < 1e-6)
                    }
                }
            }
            // As many lattice places as fit: the next column or row would leave less than half a
            // spacing at the edges
            #expect(Double(layout.columns - 1) * half + pitch <= face.width + 1e-9 && Double(layout.columns) * half + pitch > face.width)
            #expect(Double(layout.rows - 1) * half + pitch <= face.height + 1e-9 && Double(layout.rows) * half + pitch > face.height)
            // The circles are the checkerboard of those places: half of them, the larger half
            if layout.rows >= 2 && layout.columns >= 2 {
                #expect(centers.count == (layout.columns * layout.rows + 1) / 2, "\(face)")
            }
        }
        // 3 mm pads on the default jaw: two rows of 6 and 5 on an 11 by 2 lattice
        let d = PadLayout(faceWidth: 47.35, faceHeight: 11.6, diameter: 3, spacing: 2.5, arrangement: .diamond)
        #expect(d.columns == 11 && d.rows == 2 && d.centers.count == 11)
        // The default 5 mm pads take one row of the diamond: 4 pads a turned pitch apart
        let one = PadLayout(faceWidth: 47.35, faceHeight: 11.6, diameter: 5, spacing: 2.5, arrangement: .diamond)
        #expect(one.rows == 1 && one.centers.count == 4)
    }

    @Test func `the diamond has the density of the square grid`() {
        // Each pad of either arrangement takes one pitch squared of an unbounded face, so on a very
        // large face the counts agree within the edges
        let face: Face = (1000, 800, 7, 2)
        let square = PadLayout.circles(faceWidth: face.width, faceHeight: face.height, diameter: face.diameter,
                                       spacing: face.spacing, arrangement: .square).count
        let diamond = PadLayout.circles(faceWidth: face.width, faceHeight: face.height, diameter: face.diameter,
                                        spacing: face.spacing, arrangement: .diamond).count
        let area = face.width * face.height / pow(face.diameter + face.spacing, 2)
        #expect(abs(Double(square) / area - 1) < 0.03 && abs(Double(diamond) / area - 1) < 0.03, "\(square) \(diamond) \(area)")
    }

    @Test(arguments: arrangements)
    func `a face that holds one pad gets one, centered, and a face that holds none gets none`(_ arrangement: PadArrangement) {
        // Exactly one pitch: one pad in the middle
        let one = PadLayout.circles(faceWidth: 7.5, faceHeight: 7.5, diameter: 5, spacing: 2.5, arrangement: arrangement)
        #expect(one.count == 1)
        #expect(abs(one[0].x - 3.75) < 1e-9 && abs(one[0].y - 3.75) < 1e-9)
        // Narrower than a pitch: none, which `validated()` prevents for the jaw
        #expect(PadLayout.circles(faceWidth: 7.4, faceHeight: 20, diameter: 5, spacing: 2.5, arrangement: arrangement).isEmpty)
        #expect(PadLayout.circles(faceWidth: 20, faceHeight: 7.4, diameter: 5, spacing: 2.5, arrangement: arrangement).isEmpty)
        // A single row or column of the diamond is centered too
        for (w, h) in [(30.0, 8.0), (8.0, 30.0)] {
            let line = PadLayout.circles(faceWidth: w, faceHeight: h, diameter: 5, spacing: 2.5, arrangement: arrangement)
            let m = Self.margins(line, (w, h, 5, 2.5))
            #expect(abs(m.left - m.right) < 1e-9 && abs(m.bottom - m.top) < 1e-9, "\(arrangement) \(w) \(h)")
        }
    }

    @Test func `the arrangements are Square and Diamond`() {
        #expect(PadArrangement.allCases.map(\.displayName) == ["Square", "Diamond"])
        for arrangement in PadArrangement.allCases {
            #expect(PadArrangement(parameterString: arrangement.parameterString) == arrangement)
        }
    }

    // MARK: Rows of round pads

    @Test(arguments: arrangements)
    func `the round pads keep to the rows asked for, centered on a taller face`(_ arrangement: PadArrangement) {
        for rows in 1...6 {
            for (d, sp) in [(5.0, 2.5), (2.0, 0.4), (12.0, 3.0)] {
                let tall = 200.0
                let layout = PadLayout(faceWidth: 47.35, faceHeight: tall, diameter: d, spacing: sp, arrangement: arrangement, rows: rows)
                #expect(layout.rows == rows, "\(arrangement) \(rows) \(d)")
                let ys = Set(layout.centers.map { ($0.y * 1e6).rounded() })
                #expect(ys.count == rows)
                // Centered: as far from the bottom as from the top
                let m = Self.margins(layout.centers, (47.35, tall, d, sp))
                #expect(abs(m.bottom - m.top) < 1e-9)
                // The least face for the rows holds exactly them, with half a spacing above and below
                let least = PadLayout.minimumFaceHeight(forRows: rows, diameter: d, spacing: sp, arrangement: arrangement)
                let exact = PadLayout(faceWidth: 47.35, faceHeight: least, diameter: d, spacing: sp, arrangement: arrangement, rows: rows)
                #expect(exact.rows == rows)
                let e = Self.margins(exact.centers, (47.35, least, d, sp))
                #expect(abs(e.bottom - sp / 2) < 1e-9 && abs(e.top - sp / 2) < 1e-9, "\(arrangement) \(rows) \(d): \(e)")
                // A face a little lower holds one row less
                let lower = PadLayout(faceWidth: 47.35, faceHeight: least - 0.01, diameter: d, spacing: sp, arrangement: arrangement, rows: rows)
                #expect(lower.rows == rows - 1)
            }
        }
        // Without a row count the face takes as many rows as fit
        let free = PadLayout(faceWidth: 47.35, faceHeight: 31.6, diameter: 5, spacing: 2.5, arrangement: arrangement)
        #expect(free.rows == (arrangement == .square ? 4 : 5))
    }

    // MARK: Rectangular pads

    @Test func `the columns are the most pads and grooves that fit across, within 1e-6 mm`() {
        // floor((W + g) / (w + g)): 6 columns of 5.8 mm with 2.5 mm grooves on the default 47.35 mm
        #expect(PadLayout.fittingCount(length: 47.35, size: 5.8, spacing: 2.5) == 6)
        for (length, size, spacing) in [(47.35, 5.8, 2.5), (40.0, 2.0, 0.4), (160.0, 20.0, 3.0), (47.35, 20.0, 3.0), (65.9, 7.3, 1.1)] {
            let n = PadLayout.fittingCount(length: length, size: size, spacing: spacing)
            #expect(n == Int(((length + spacing) / (size + spacing) + 1e-9).rounded(.down)), "\(length) \(size) \(spacing)")
            #expect(Double(n) * size + Double(n - 1) * spacing <= length + 1e-6)
            #expect(Double(n + 1) * size + Double(n) * spacing > length + 1e-6)
        }
        // Exactly n pads and n - 1 grooves fit n; 1e-7 mm short still does, 1e-3 mm short does not
        let exact = 6 * 5.8 + 5 * 2.5
        #expect(PadLayout.fittingCount(length: exact, size: 5.8, spacing: 2.5) == 6)
        #expect(PadLayout.fittingCount(length: exact - 1e-7, size: 5.8, spacing: 2.5) == 6)
        #expect(PadLayout.fittingCount(length: exact - 1e-3, size: 5.8, spacing: 2.5) == 5)
        // A length shorter than one pad holds none
        #expect(PadLayout.fittingCount(length: 1.9, size: 2, spacing: 0.4) == 0)
        #expect(PadLayout.fittingCount(length: 2, size: 2, spacing: 0.4) == 1)
    }

    @Test func `the rows stack the pad length a spacing apart with no margin`() {
        #expect(PadLayout.rectangleFaceHeight(rows: 2, padLength: 4.55, spacing: 2.5) == 2 * 4.55 + 2.5)
        for rows in 1...6 {
            for (h, g) in [(4.55, 2.5), (2.0, 0.4), (20.0, 3.0)] {
                let height = PadLayout.rectangleFaceHeight(rows: rows, padLength: h, spacing: g)
                #expect(abs(height - (Double(rows) * h + Double(rows - 1) * g)) < 1e-12)
                let cells = PadLayout.rectangles(faceWidth: 47.35, faceHeight: height, columns: 6, padLength: h, spacing: g, rows: rows)
                let w = (47.35 - 5 * g) / 6
                let ys = Set(cells.map(\.z.lower)).sorted()
                #expect(ys.count == rows, "\(rows) \(h)")
                // The bottom row on the bottom edge, the top row on the top edge
                #expect(abs(ys[0]) < 1e-9 && abs(ys.last! + h - height) < 1e-9)
                for (a, b) in zip(ys, ys.dropFirst()) { #expect(abs(b - a - (h + g)) < 1e-9) }
                for cell in cells { #expect(abs(cell.z.length - h) < 1e-12 && abs(cell.x.length - w) < 1e-9) }
            }
        }
    }

    @Test func `the columns fill the face from edge to edge and the rows are centered on it`() {
        // The defaults: 6 columns of (47.35 - 5 * 2.5) / 6 mm, the outer pads on the ends of the face
        let cells = PadLayout.rectangles(faceWidth: 47.35, faceHeight: 11.6, columns: 6, padLength: 4.55, spacing: 2.5, rows: 2)
        #expect(cells.count == 12)
        let xs = Set(cells.map(\.x.lower)).sorted()
        let w = (47.35 - 12.5) / 6
        #expect(xs.count == 6 && abs(w - 5.808333333333334) < 1e-12)
        #expect(xs[0] == 0 && cells.map(\.x.upper).max()! == 47.35)
        for (a, b) in zip(xs, xs.dropFirst()) { #expect(abs(b - a - (w + 2.5)) < 1e-9) }
        for cell in cells { #expect(abs(cell.x.length - w) < 1e-9) }
        // Column by column from the left, and from the bottom up in each
        #expect(cells[0].x == cells[1].x && cells[0].z.lower < cells[1].z.lower && cells[2].x.lower > cells[0].x.lower)
        // Any face and columns: the columns fill the width, and a taller face centers the rows
        for (columns, h, g, rows, height, width) in [(6, 4.55, 2.5, 1, 7.6, 47.35), (11, 2.0, 0.4, 2, 7.6, 47.35), (1, 20.0, 3.0, 1, 31.6, 85.0),
                                                     (24, 3.0, 1.0, 3, 20.0, 85.0), (3, 3.0, 2.5, 2, 9.0, 65.9)] {
            let cells = PadLayout.rectangles(faceWidth: width, faceHeight: height, columns: columns, padLength: h, spacing: g, rows: rows)
            let x0 = cells.map(\.x.lower).min()!, x1 = cells.map(\.x.upper).max()!
            let y0 = cells.map(\.z.lower).min()!, y1 = cells.map(\.z.upper).max()!
            #expect(abs(x0) < 1e-6 && abs(x1 - width) < 1e-6 && abs(y0 - (height - y1)) < 1e-9, "\(columns) \(h)")
            #expect(Set(cells.map(\.z.lower)).count == rows)
            #expect(Set(cells.map(\.x.lower)).count == columns)
            let pw = SprueHolderInput.padWidth(faceWidth: width, columns: columns, spacing: g)
            #expect(cells.allSatisfy { abs($0.x.length - pw) < 1e-9 })
        }
        // A face too low for the rows holds only the rows that fit, and none below one pad
        #expect(Set(PadLayout.rectangles(faceWidth: 47.35, faceHeight: 11.6, columns: 6, padLength: 4.55, spacing: 2.5, rows: 3)
            .map(\.z.lower)).count == 2)
        #expect(PadLayout.rectangles(faceWidth: 47.35, faceHeight: 4, columns: 6, padLength: 4.55, spacing: 2.5, rows: 2).isEmpty)
        // No column, or columns whose grooves leave no pad, hold no pad
        #expect(PadLayout.rectangles(faceWidth: 5, faceHeight: 11.6, columns: 0, padLength: 4.55, spacing: 2.5, rows: 2).isEmpty)
        #expect(PadLayout.rectangles(faceWidth: 5, faceHeight: 11.6, columns: 3, padLength: 4.55, spacing: 2.5, rows: 2).isEmpty)
    }
}
