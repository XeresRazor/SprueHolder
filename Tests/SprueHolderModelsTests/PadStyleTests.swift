import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The raised pads of the jaw face: rectangles of the pad width and height in the pad rows, as many
/// columns as fit across, as high as the groove depth on a base layer of the face layer less the
/// groove depth. `Pad style` Square keeps each pad its rectangle, Rounded makes it a capsule in
/// that rectangle, and `Pad slope`
/// leans every pad wall inward from its base to the face plane, so the top outline is the base
/// outline inset by `depth * tan(slope)`.
struct PadStyleTests {
    static func jaw(_ style: PadStyle = .square, _ slope: PadSlope = .degrees0,
                    _ change: (inout SprueHolderInput) -> Void = { _ in }) -> JawDesign {
        var input = SprueHolderInput.defaults
        input.padStyle = style
        input.padSlope = slope
        change(&input)
        return JawDesign(input)
    }

    /// The volume, bounds and mesh counts of a geometry.
    static func mesh(_ geometry: any Geometry3D) async throws
        -> (volume: Double, bounds: BoundingBox3D, points: Int, triangles: Int, edges: Int) {
        try await ModelFileGenerator.evaluate { e in
            let m = await e.measurements(of: geometry)
            return (await m.volume, await e.bounds(of: geometry)!, m.pointCount, m.triangleCount, m.edgeCount)
        }
    }

    /// The pads alone: the face above the base layer, as solids with their bounds, sorted by their
    /// lower X and then their lower Z.
    static func pads(_ jaw: JawDesign) async throws -> [(volume: Double, bounds: BoundingBox3D)] {
        let input = jaw.layout.input
        let layer = box(Interval(-1, input.width + 1), Interval(-jaw.grooveDepth, 1), Interval(-1, jaw.barZ.upper + 1))
        let geometry = Intersection { jaw.face(); layer }
        return try await ModelFileGenerator.evaluate { e in
            var result: [(volume: Double, bounds: BoundingBox3D)] = []
            for part in await e.components(of: geometry) {
                let volume = await e.measurements(of: part).volume
                if volume > 1e-6, let b = await e.bounds(of: part) { result.append((volume, b)) }
            }
            return result.sorted { abs($0.bounds.minimum.x - $1.bounds.minimum.x) > 1e-6
                ? $0.bounds.minimum.x < $1.bounds.minimum.x : $0.bounds.minimum.z < $1.bounds.minimum.z }
        }
    }

    /// Whether a pad cell stays clear of the rounded top corners, so its pad is not cut by them.
    static func clearOfCorners(_ jaw: JawDesign, _ cell: JawDesign.PadCell) -> Bool {
        let r = jaw.cornerRadius, input = jaw.layout.input
        return cell.z.upper <= jaw.barZ.upper - r + 1e-9 || (cell.x.lower >= r - 1e-9 && cell.x.upper <= input.width - r + 1e-9)
    }

    /// The overlap of a geometry with a small cube around a point.
    static func probe(_ geometry: any Geometry3D, x: Double, y: Double, z: Double, size: Double = 0.01) async throws -> Double {
        try await overlapVolume(geometry, box(Interval(center: x, length: size), Interval(center: y, length: size),
                                              Interval(center: z, length: size)))
    }

    /// A pad outline's area, perimeter and the coefficient of the square term of its inset area:
    /// inset by s, the area is `area - perimeter * s + k * s^2` (4 for a rectangle, pi for a capsule).
    static func outline(_ style: PadStyle, _ cell: JawDesign.PadCell) -> (area: Double, perimeter: Double, k: Double) {
        let w = cell.x.length, h = cell.z.length
        switch style {
        case .square:
            return (w * h, 2 * (w + h), 4)
        case .rounded, .circular:
            let r = min(w, h) / 2
            return (w * h - (4 - Double.pi) * r * r, 2 * (w + h) - (8 - 2 * Double.pi) * r, Double.pi)
        }
    }

    // MARK: Defaults

    @Test func `the defaults are square pads with vertical walls`() {
        #expect(SprueHolderInput.defaults.padStyle == .square)
        #expect(SprueHolderInput.defaults.padSlope == .degrees0)
        #expect(SprueHolderInput.defaults.validated().padSlope == .degrees0)
    }

    /// The face at the defaults, against the face these defaults replace. That face had 5 vertical
    /// grooves at a pitch of 9.47 mm and one horizontal groove: 6 columns of pads 4.55 mm high in 2
    /// rows, an end strip of 3.485 mm at each end and 6.97 mm pads between (5.8083 mm on average),
    /// with the pads on the ends of the face; it measured a volume of 1404.0494696653225 mm^3 and
    /// 224 points. The default face now has 6 equal columns of 5.8 mm pads, so its 5 grooves of
    /// 2.5 mm leave 0.025 mm of base layer at each end, with the same 2 rows of 4.55 mm and the
    /// same 2.5 mm spacing. The pads cover 0.05 mm less of the width and the grooves and the top
    /// corners fall on other places, so the volume differs by a little (1403.732 mm^3, 0.32 mm^3
    /// less) and the mesh has other points (236).
    @Test func `the default face is the grooved face of these defaults, close to the face they replace`() async throws {
        let jaw = Self.jaw()
        let face = try await Self.mesh(jaw.face())
        #expect(abs(face.volume - 1404.0494696653225) < 0.5, "\(face.volume)")
        #expect(abs(face.volume - 1404.0494696653225) > 1e-3, "the face changed")
        #expect((face.bounds.minimum - Vector3D(0.0, -3.0, 8.0)).magnitude < 1e-9, "\(face.bounds)")
        #expect((face.bounds.maximum - Vector3D(47.349999994039536, 0.0, 19.599999994039536)).magnitude < 1e-6, "\(face.bounds)")
        #expect(3 * face.triangles == 2 * face.edges)
        // 6 columns by 2 rows of 5.8 by 4.55 mm pads, 2.5 mm apart, centered with 0.025 mm at each end
        let cells = jaw.padCells
        #expect(cells.count == 12 && Set(cells.map(\.x.lower)).count == 6 && Set(cells.map(\.z.lower)).count == 2)
        for cell in cells { #expect(abs(cell.x.length - 5.8) < 1e-12 && abs(cell.z.length - 4.55) < 1e-12) }
        let xs = Set(cells.map(\.x.lower)).sorted(), zs = Set(cells.map(\.z.lower)).sorted()
        for (a, b) in zip(xs, xs.dropFirst()) { #expect(abs(b - a - (5.8 + 2.5)) < 1e-9) }
        #expect(abs(zs[1] - zs[0] - (4.55 + 2.5)) < 1e-9)
        #expect(abs(xs[0] - 0.025) < 1e-9 && abs(47.35 - xs[5] - 5.8 - 0.025) < 1e-9)
        #expect(abs(zs[0] - jaw.barZ.lower) < 1e-9 && abs(zs[1] + 4.55 - jaw.barZ.upper) < 1e-9)
        // The pads are 1 mm high on a 2 mm base layer
        #expect(jaw.grooveDepth == 1 && abs(jaw.layout.input.faceLayer - jaw.grooveDepth - 2) < 1e-12)
    }

    @Test func `square pads with vertical walls are the blocks between the grooves`() async throws {
        // The pad builder gives the same solid as the grooves cut into the layer
        let jaw = Self.jaw()
        let pads = jaw.padFace(), grooved = jaw.groovedFace()
        let volume = try await measure(grooved).volume
        #expect(abs(try await measure(pads).volume - volume) < 1e-6)
        #expect(abs(try await overlapVolume(pads, grooved) - volume) < 1e-6)
        #expect(try await measure(jaw.face()).volume == volume)
        // Control: a slope makes the pad face differ
        #expect(try await measure(Self.jaw(.square, .degrees15).face()).volume < volume - 1)
    }

    // MARK: Pad cells

    @Test func `the pad cells are the rectangles of the pad layout, with the grooves between them`() {
        for change in [{ (_: inout SprueHolderInput) in }, { $0.padRows = 3; $0.padWidth = 7; $0.grooveWidth = 1.2 }, { $0.padRows = 1 }] {
            let jaw = Self.jaw(.square, .degrees0, change)
            let input = jaw.layout.input, w = input.grooveWidth
            let cells = jaw.padCells
            let layout = PadLayout.rectangles(faceWidth: input.width, faceHeight: jaw.barZ.length, padWidth: input.padWidth,
                                              padHeight: input.padHeight, spacing: w, rows: input.padRows)
            #expect(cells.count == layout.count && !cells.isEmpty)
            for (cell, r) in zip(cells, layout) {
                #expect(cell.x == r.x && abs(cell.z.lower - (r.y.lower + jaw.barZ.lower)) < 1e-12)
            }
            #expect(cells.count == (jaw.verticalGrooveX.count + 1) * (jaw.horizontalGrooveZ.count + 1))
            #expect(jaw.horizontalGrooveZ.count == input.padRows - 1)
            // Each groove is the gap between two neighbour columns or rows, a groove width wide
            let xs = Set(cells.map(\.x.lower)).sorted(), zs = Set(cells.map(\.z.lower)).sorted()
            for (x, left) in zip(jaw.verticalGrooveX, xs) { #expect(abs(x - (left + input.padWidth + w / 2)) < 1e-9) }
            for (z, low) in zip(jaw.horizontalGrooveZ, zs) { #expect(abs(z - (low + input.padHeight + w / 2)) < 1e-9) }
            #expect(abs(jaw.smallestPadDimension - min(input.padWidth, input.padHeight)) < 1e-12)
        }
    }

    @Test(arguments: [PadStyle.square, .rounded])
    func `there is one pad per cell, as high as the groove depth`(_ style: PadStyle) async throws {
        for slope in PadSlope.allCases {
            let jaw = Self.jaw(style, slope)
            let pads = try await Self.pads(jaw)
            #expect(pads.count == jaw.padCells.count, "\(style) \(slope)")
            for pad in pads {
                #expect(abs(pad.bounds.minimum.y + jaw.grooveDepth) < 1e-9 && abs(pad.bounds.maximum.y) < 1e-9, "\(style) \(slope)")
            }
        }
    }

    // MARK: Rounded

    @Test func `rounded pads are capsules: the rectangle less the four corners outside the round ends`() async throws {
        let jaw = Self.jaw(.rounded)
        let d = jaw.grooveDepth
        let pads = try await Self.pads(jaw)
        #expect(pads.count == jaw.padCells.count)
        var checked = 0
        for (pad, cell) in zip(pads, jaw.padCells) where Self.clearOfCorners(jaw, cell) {
            let w = cell.x.length, h = cell.z.length, r = min(w, h) / 2
            let expected = (w * h - (4 - Double.pi) * r * r) * d
            // The round ends are polygons, which lose a little of the circle
            #expect(pad.volume <= expected + 1e-9 && pad.volume > expected - 0.01 * Double.pi * r * r * d,
                    "\(cell): \(pad.volume) vs \(expected)")
            // Clearly less than the square pad
            #expect(pad.volume < w * h * d - 0.5 * (4 - Double.pi) * r * r * d)
            // The capsule fills its cell: it reaches all four sides, within the polygon of its round ends
            let e = 1e-3 * r
            #expect(abs(pad.bounds.minimum.x - cell.x.lower) < e && abs(pad.bounds.maximum.x - cell.x.upper) < e, "\(cell)")
            #expect(abs(pad.bounds.minimum.z - cell.z.lower) < e && abs(pad.bounds.maximum.z - cell.z.upper) < e, "\(cell)")
            checked += 1
        }
        #expect(checked >= jaw.padCells.count - 2)
        // The cell corner is empty, the middle of each side is TPU
        let cell = try #require(jaw.padCells.first { Self.clearOfCorners(jaw, $0) && $0.x.lower > 0 })
        let r = min(cell.x.length, cell.z.length) / 2, cut = r * (1 - 1 / 2.0.squareRoot())
        #expect(try await Self.probe(jaw.face(), x: cell.x.lower + cut / 2, y: -d / 2, z: cell.z.lower + cut / 2) < 1e-12)
        #expect(abs(try await Self.probe(jaw.face(), x: cell.x.lower + 0.02, y: -d / 2, z: cell.z.center) - 1e-6) < 1e-12)
        #expect(abs(try await Self.probe(jaw.face(), x: cell.x.center, y: -d / 2, z: cell.z.lower + 0.02) - 1e-6) < 1e-12)
        // Control: the square pad fills the corner
        #expect(abs(try await Self.probe(Self.jaw().face(), x: cell.x.lower + cut / 2, y: -d / 2, z: cell.z.lower + cut / 2) - 1e-6) < 1e-12)
    }

    @Test func `a square rounded pad is a circle`() async throws {
        // Pads as wide as they are high
        let jaw = Self.jaw(.rounded) { $0.padWidth = 4.55 }
        let d = jaw.grooveDepth
        let cell = try #require(jaw.padCells.first { $0.x.lower > 0 && $0.z.lower == jaw.barZ.lower })
        #expect(abs(cell.x.length - cell.z.length) < 1e-9)
        let pads = try await Self.pads(jaw)
        let pad = try #require(zip(pads, jaw.padCells).first { $0.1.x == cell.x && $0.1.z == cell.z }?.0)
        let r = cell.x.length / 2
        #expect(pad.volume <= Double.pi * r * r * d + 1e-9 && pad.volume > 0.99 * Double.pi * r * r * d, "\(pad.volume)")
        #expect(abs(pad.bounds.size.x - pad.bounds.size.z) < 1e-3 * r)
        #expect(abs(pad.bounds.size.x - 2 * r) < 1e-3 * r)
        // A point 45 degrees round from the middle, just inside the circle, is TPU, just outside it is empty
        let c = (x: cell.x.center, z: cell.z.center)
        let inside = (r - 0.05) / 2.0.squareRoot(), outside = (r + 0.05) / 2.0.squareRoot()
        #expect(abs(try await Self.probe(jaw.face(), x: c.x + inside, y: -d / 2, z: c.z + inside) - 1e-6) < 1e-12)
        #expect(try await Self.probe(jaw.face(), x: c.x + outside, y: -d / 2, z: c.z + outside) < 1e-12)
    }

    // MARK: Slope

    static let slopeCases: [(PadStyle, PadSlope)] = [PadStyle.square, .rounded].flatMap { style in
        [PadSlope.degrees15, .degrees30, .degrees45].map { (style, $0) }
    }

    @Test(arguments: slopeCases)
    func `a sloped pad wall leans in by the depth times the tangent of the slope`(_ style: PadStyle, _ slope: PadSlope) async throws {
        let jaw = Self.jaw(style, slope)
        let face = jaw.face()
        let d = jaw.grooveDepth, t = tan(slope.degrees * Double.pi / 180)
        #expect(abs(jaw.padInset - d * t) < 1e-12)
        // An interior pad of the bottom row: its left and bottom walls at mid height are in by d t / 2
        let cell = try #require(jaw.padCells.first { $0.x.lower > 0 && $0.z.lower == jaw.barZ.lower })
        let mid = d * t / 2
        for (offset, full) in [(mid + 0.02, true), (mid - 0.02, false)] {
            let left = try await Self.probe(face, x: cell.x.lower + offset, y: -d / 2, z: cell.z.center)
            let bottom = try await Self.probe(face, x: cell.x.center, y: -d / 2, z: cell.z.lower + offset)
            #expect(full ? abs(left - 1e-6) < 1e-12 : left < 1e-12, "\(style) \(slope) left \(offset)")
            #expect(full ? abs(bottom - 1e-6) < 1e-12 : bottom < 1e-12, "\(style) \(slope) bottom \(offset)")
        }
        // At the base the pad fills its cell; at the top it is inset by the full d t
        let base = try await Self.probe(face, x: cell.x.lower + 0.03, y: -d + 0.01, z: cell.z.center)
        #expect(abs(base - 1e-6) < 1e-12, "\(style) \(slope)")
        let top = try await Self.probe(face, x: cell.x.lower + d * t - 0.03, y: -0.01, z: cell.z.center)
        #expect(top < 1e-12, "\(style) \(slope)")
    }

    @Test(arguments: slopeCases)
    func `a sloped pad has the volume of its frustum and its inset top face`(_ style: PadStyle, _ slope: PadSlope) async throws {
        let jaw = Self.jaw(style, slope)
        let d = jaw.grooveDepth, i = jaw.padInset
        let pads = try await Self.pads(jaw)
        #expect(pads.count == jaw.padCells.count)
        // The round ends are polygons, so a rounded pad may lose 1 percent of its round area
        func slack(_ cell: JawDesign.PadCell) -> Double {
            style == .rounded ? 0.01 * Double.pi * pow(min(cell.x.length, cell.z.length) / 2, 2) * d : 1e-6
        }
        for (pad, cell) in zip(pads, jaw.padCells) where Self.clearOfCorners(jaw, cell) {
            let o = Self.outline(style, cell)
            // The inset area integrated over the height: the frustum of an offset outline
            let expected = d * (o.area - o.perimeter * i / 2 + o.k * i * i / 3)
            #expect(abs(pad.volume - expected) < slack(cell), "\(style) \(slope) \(cell): \(pad.volume) vs \(expected)")
            // Less than the pad with vertical walls
            #expect(pad.volume < o.area * d - o.perimeter * i * d / 4, "\(style) \(slope)")
            // The top face is the outline inset by the full d t: a sheet 1e-4 mm under the face
            // plane has the area of the outline inset by its mean depth
            let sheet = box(cell.x.expanded(by: 0.01), Interval(-1e-4, 1), cell.z.expanded(by: 0.01))
            let area = try await overlapVolume(jaw.face(), sheet) / 1e-4
            let s = i - 0.5e-4 * tan(slope.degrees * Double.pi / 180)
            let top = o.area - o.perimeter * s + o.k * s * s
            #expect(abs(area - top) < slack(cell) / d + 1e-5, "\(style) \(slope): \(area) vs \(top)")
        }
    }

    @Test(arguments: [PadStyle.square, .rounded])
    func `no pad overhangs: its cross-section never grows toward the face plane`(_ style: PadStyle) async throws {
        for slope in PadSlope.allCases {
            let jaw = Self.jaw(style, slope)
            let d = jaw.grooveDepth, input = jaw.layout.input
            var previous: (area: Double, bounds: BoundingBox3D)?
            for fraction in [0.05, 0.25, 0.5, 0.75, 0.95] {
                let y = -d + fraction * d
                let sheet = box(Interval(-1, input.width + 1), Interval(center: y, length: 0.002), Interval(-1, jaw.barZ.upper + 1))
                let slice = try await measure(Intersection { jaw.face(); sheet })
                let area = slice.volume / 0.002
                let bounds = try #require(slice.bounds)
                if let previous {
                    if slope == .degrees0 {
                        #expect(abs(area - previous.area) < 1e-6, "\(style) \(slope) at \(fraction)")
                    } else {
                        #expect(area < previous.area - 1e-3, "\(style) \(slope) at \(fraction)")
                    }
                    #expect(bounds.minimum.x >= previous.bounds.minimum.x - 1e-9 && bounds.maximum.x <= previous.bounds.maximum.x + 1e-9)
                    #expect(bounds.minimum.z >= previous.bounds.minimum.z - 1e-9 && bounds.maximum.z <= previous.bounds.maximum.z + 1e-9)
                }
                previous = (area, bounds)
            }
        }
    }

    // MARK: Validation

    @Test func `validated lowers a slope that leaves less than 0.4 mm on top of the smallest pad`() {
        func input(depth: Double, slope: PadSlope, style: PadStyle = .square, width: Double = 2) -> SprueHolderInput {
            var v = SprueHolderInput.defaults
            v.grooveWidth = 0.4
            v.padWidth = width
            v.grooveDepth = depth
            v.padSlope = slope
            v.padStyle = style
            return v
        }
        // Pads 2 mm wide and 4.55 mm high: the smallest dimension is the width
        #expect(abs(JawDesign(input(depth: 1, slope: .degrees0)).smallestPadDimension - 2) < 1e-9)
        for style in [PadStyle.square, .rounded] {
            // 1 mm deep: 45 degrees leaves nothing, 30 degrees 0.85 mm
            #expect(input(depth: 1, slope: .degrees45, style: style).validated().padSlope == .degrees30)
            #expect(input(depth: 1, slope: .degrees30, style: style).validated().padSlope == .degrees30)
            // 1.5 mm deep: 30 degrees leaves 0.27 mm, 15 degrees 1.2 mm
            #expect(input(depth: 1.5, slope: .degrees45, style: style).validated().padSlope == .degrees15)
            #expect(input(depth: 1.5, slope: .degrees15, style: style).validated().padSlope == .degrees15)
        }
        // The pad height counts as well: low pads limit the slope like narrow ones
        var low = input(depth: 1, slope: .degrees45, width: 5.8)
        low.padHeight = 2
        #expect(low.validated().padSlope == .degrees30)
        // Each kept slope leaves at least 0.4 mm, and the next steeper one would not
        for depth in [0.2, 0.5, 1.0, 1.5] {
            for slope in PadSlope.allCases {
                let v = input(depth: depth, slope: slope).validated()
                let jaw = JawDesign(v)
                #expect(v.padSlope == .degrees0 || jaw.smallestPadDimension - 2 * jaw.padInset >= 0.4 - 1e-9, "\(depth) \(slope)")
                #expect(v.padSlope.degrees <= slope.degrees, "never raised: \(depth) \(slope)")
                if v.padSlope != slope, let steeper = PadSlope.allCases.first(where: { $0.degrees > v.padSlope.degrees }) {
                    let inset = jaw.grooveDepth * tan(steeper.degrees * Double.pi / 180)
                    #expect(jaw.smallestPadDimension - 2 * inset < 0.4, "\(depth) \(slope)")
                }
                // Idempotent
                #expect(String(reflecting: v.validated()) == String(reflecting: v), "\(depth) \(slope)")
            }
        }
    }

    @Test func `validated keeps every slope at the defaults`() {
        for style in [PadStyle.square, .rounded] {
            for slope in PadSlope.allCases {
                var v = SprueHolderInput.defaults
                v.padStyle = style
                v.padSlope = slope
                let w = v.validated()
                #expect(w.padSlope == slope && w.padStyle == style, "\(style) \(slope)")
                #expect(String(reflecting: w.validated()) == String(reflecting: w))
            }
        }
        // At 45 degrees the default pads keep 4.55 - 2 = 2.55 mm on top of their height
        let jaw = Self.jaw(.square, .degrees45)
        #expect(abs(jaw.smallestPadDimension - 2 * jaw.padInset - (4.55 - 2)) < 1e-9)
    }

    @Test func `the slope choices are 0, 15, 30 and 45 degrees and the styles Square, Rounded and Circular`() {
        #expect(PadSlope.allCases.map(\.degrees) == [0, 15, 30, 45])
        #expect(PadSlope.allCases.map(\.displayName) == ["0°", "15°", "30°", "45°"])
        #expect(PadStyle.allCases.map(\.displayName) == ["Square", "Rounded", "Circular"])
        // The page stores the raw values; each reads back
        for slope in PadSlope.allCases { #expect(PadSlope(parameterString: slope.parameterString) == slope) }
        for style in PadStyle.allCases { #expect(PadStyle(parameterString: style.parameterString) == style) }
    }

    // MARK: The rest of the jaw

    static let allCases: [(PadStyle, PadSlope)] = [PadStyle.square, .rounded].flatMap { style in
        PadSlope.allCases.map { (style, $0) }
    }

    @Test(arguments: allCases)
    func `the pads change nothing else of the jaw`(_ style: PadStyle, _ slope: PadSlope) async throws {
        let plain = Self.jaw(), jaw = Self.jaw(style, slope)
        let input = jaw.layout.input
        // The backbone, its tabs and the face's bounds are those of the default jaw
        let backbone = try await Self.mesh(jaw.backbone()), reference = try await Self.mesh(plain.backbone())
        #expect(abs(backbone.volume - reference.volume) < 1e-9 && backbone.points == reference.points)
        #expect((backbone.bounds.minimum - reference.bounds.minimum).magnitude < 1e-12)
        #expect((backbone.bounds.maximum - reference.bounds.maximum).magnitude < 1e-12)
        #expect(jaw.tabCenters == plain.tabCenters)
        let face = try await Self.mesh(jaw.face()), plainFace = try await Self.mesh(plain.face())
        #expect((face.bounds.minimum - plainFace.bounds.minimum).magnitude < 1e-6, "\(style) \(slope)")
        #expect((face.bounds.maximum - plainFace.bounds.maximum).magnitude < 1e-6, "\(style) \(slope)")
        // One solid, closed, clear of the backbone and of the tabs, inside the rounded bar outline
        #expect(try await solidVolumes(jaw.face()).count == 1, "\(style) \(slope)")
        #expect(3 * face.triangles == 2 * face.edges)
        #expect(try await overlapVolume(jaw.face(), jaw.backbone()) < 1e-9)
        let r = jaw.cornerRadius
        for x in [0.1, input.width - 0.1] {
            #expect(try await Self.probe(jaw.face(), x: x, y: -0.05, z: jaw.barZ.upper - 0.1, size: 0.1) < 1e-12)
        }
        // The base layer is whole: the face layer less the groove depth, over the full bar
        let layer = try await measure(Intersection {
            jaw.face()
            box(Interval(-1, input.width + 1), Interval(-input.faceLayer, -jaw.grooveDepth), Interval(-1, jaw.barZ.upper + 1))
        }).volume
        let area = input.width * jaw.barZ.length - 2 * (r * r - Double.pi * r * r / 4)
        #expect(abs(layer - area * (input.faceLayer - jaw.grooveDepth)) < 0.05)
        // Printed on its back the jaw lies flat with the face up
        let printed = try #require(try await measure(jaw.printOrientation(Union { jaw.backbone(); jaw.face() })).bounds)
        #expect(abs(printed.minimum.z) < 1e-9 && abs(printed.maximum.z - input.insertThickness) < 1e-9)
        let printedFace = try #require(try await measure(jaw.printOrientation(jaw.face())).bounds)
        #expect(abs(printedFace.minimum.z - (input.insertThickness - input.faceLayer)) < 1e-9)
    }

    // MARK: Viewing

    /// Writes the jaw at each style and slope in print orientation as 3MF files for the viewer
    /// when `SPRUE_RENDER_DIR` is set.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil), arguments: allCases)
    func `write the pads for viewing`(_ style: PadStyle, _ slope: PadSlope) async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        let jaw = Self.jaw(style, slope)
        let name = "jaw \(style.rawValue) \(slope.rawValue)"
        try await ModelFileGenerator.build(named: name) {
            jaw.printOrientation(jaw.backbone()).inPart(name: "Backbone", color: .lightGray)
            jaw.printOrientation(jaw.face()).inPart(name: "Face", color: .crimson)
        }
        .write(to: directory.appending(path: "\(name).3mf"))
    }
}
