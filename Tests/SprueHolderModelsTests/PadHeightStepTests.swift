import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The rows of pads step down toward the tabs. The rows are counted from the top: row 0 is the row
/// farthest from the tabs, the one with the largest jaw-local Z (the tab end is at z = 0). Row i
/// stands `max(floor, padHeight - i * padHeightStep)` above the base layer, with
/// `floor = min(padHeight, 0.4)`; the base layer is the face layer less the top row's height, so
/// the top row reaches the face plane and the lower rows stop short of it. The clamping pressure
/// is highest at the bottom of the jaws and tips their tops outward; the shorter pads at the
/// bottom counter it.
struct PadHeightStepTests {
    static func input(_ style: PadStyle = .square, _ slope: PadSlope = .degrees0,
                      _ change: (inout SprueHolderInput) -> Void = { _ in }) -> SprueHolderInput {
        var v = SprueHolderInput.defaults
        v.padStyle = style
        v.padSlope = slope
        change(&v)
        return v
    }

    static func jaw(_ style: PadStyle = .square, _ slope: PadSlope = .degrees0,
                    _ change: (inout SprueHolderInput) -> Void = { _ in }) -> JawDesign {
        JawDesign(input(style, slope, change))
    }

    static func near(_ a: [Double], _ b: [Double]) -> Bool {
        a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 1e-9 }
    }

    // MARK: The heights of the rows

    @Test func `the defaults have a step of 0.2 mm and two rows of 1 and 0.8 mm`() {
        let d = SprueHolderInput.defaults
        #expect(d.padHeight == 1 && d.padHeightStep == 0.2 && d.padLength == 4.55)
        #expect(SprueHolderLimits.padHeightStep == 0...0.5 && SprueHolderLimits.minimumRowHeight == 0.4)
        #expect(SprueHolderLimits.padHeight == 0.2...1.5 && SprueHolderLimits.padLength == 2...20)
        let jaw = JawDesign(d)
        #expect(Self.near(jaw.rowHeights, [1.0, 0.8]), "\(jaw.rowHeights)")
        #expect(jaw.rowHeight(0) == 1 && jaw.rowHeight(1) == 0.8)
        #expect(!jaw.hasEqualRowHeights)
    }

    @Test func `row 0 is the top row, farthest from the tabs`() {
        let jaw = Self.jaw { $0.padRows = 3 }
        let rows = jaw.rowCenterZ
        #expect(rows.count == 3 && rows == rows.sorted(by: >))
        // The top row's cells end at the top of the bar, the bottom row's start at its bottom,
        // and the tabs reach down from z = 0 to the bar
        let cells = jaw.padCells
        #expect(abs(rows[0] - (jaw.barZ.upper - jaw.layout.input.padLength / 2)) < 1e-9)
        #expect(abs(rows[2] - (jaw.barZ.lower + jaw.layout.input.padLength / 2)) < 1e-9)
        #expect(jaw.tabLength == jaw.barZ.lower && jaw.barZ.lower > 0)
        // Column by column from the bottom up, so the last cell of each column is in row 0
        let column = cells.filter { $0.x == cells[0].x }
        #expect(jaw.row(atZ: column.last!.z.center) == 0 && jaw.row(atZ: column.first!.z.center) == 2)
        #expect(jaw.row(atZ: -100) == nil)
        // The rows' Z ranges, from the top down
        #expect(jaw.rowZ.map(\.upper) == jaw.rowZ.map(\.upper).sorted(by: >))
    }

    @Test func `three rows with a pad height of 1.2 mm are 1.2, 1 and 0.8 mm high`() {
        let jaw = Self.jaw { $0.padRows = 3; $0.padHeight = 1.2 }
        #expect(Self.near(jaw.rowHeights, [1.2, 1.0, 0.8]), "\(jaw.rowHeights)")
        // At the default pad height, 1, 0.8 and 0.6 mm
        #expect(Self.near(Self.jaw { $0.padRows = 3 }.rowHeights, [1.0, 0.8, 0.6]))
    }

    @Test func `six rows stop at the 0.4 mm floor`() {
        // 2 mm pads, so 6 rows fit the jaw
        let jaw = Self.jaw { $0.padRows = 6; $0.padLength = 2; $0.padColumns = 24; $0.grooveWidth = 0.4 }
        #expect(jaw.layout.input.padRows == 6)
        #expect(Self.near(jaw.rowHeights, [1.0, 0.8, 0.6, 0.4, 0.4, 0.4]), "\(jaw.rowHeights)")
        // A steeper step reaches the floor sooner
        let steep = Self.jaw { $0.padRows = 6; $0.padLength = 2; $0.padColumns = 24; $0.grooveWidth = 0.4; $0.padHeightStep = 0.5 }
        #expect(Self.near(steep.rowHeights, [1.0, 0.5, 0.4, 0.4, 0.4, 0.4]))
        // A top row at or below the floor keeps every row at its height
        let low = Self.jaw { $0.padRows = 6; $0.padLength = 2; $0.padColumns = 24; $0.grooveWidth = 0.4; $0.padHeight = 0.3 }
        #expect(Self.near(low.rowHeights, Array(repeating: 0.3, count: 6)) && low.hasEqualRowHeights)
        let floor = Self.jaw { $0.padRows = 3; $0.padHeight = 0.4 }
        #expect(Self.near(floor.rowHeights, [0.4, 0.4, 0.4]))
        // Never taller than the top row, never lower than the floor
        for h in stride(from: 0.2, through: 1.5, by: 0.1) {
            for step in stride(from: 0.0, through: 0.5, by: 0.05) {
                let jaw = Self.jaw { $0.padRows = 6; $0.padLength = 2; $0.padColumns = 24; $0.grooveWidth = 0.4
                    $0.padHeight = h; $0.padHeightStep = step }
                let heights = jaw.rowHeights, floor = min(jaw.padHeight, 0.4)
                #expect(heights.allSatisfy { $0 <= jaw.padHeight + 1e-12 && $0 >= floor - 1e-12 }, "\(h) \(step)")
                #expect(zip(heights, heights.dropFirst()).allSatisfy { $0 >= $1 - 1e-12 }, "\(h) \(step)")
                #expect(heights.first == jaw.padHeight)
            }
        }
    }

    @Test func `no step gives every row the pad height`() {
        for rows in 1...4 {
            let jaw = Self.jaw { $0.padRows = rows; $0.padHeightStep = 0 }
            #expect(jaw.rowHeights.count == rows && jaw.rowHeights.allSatisfy { $0 == 1 } && jaw.hasEqualRowHeights)
        }
        // One row has one height at any step
        #expect(Self.jaw { $0.padRows = 1; $0.padHeightStep = 0.5 }.hasEqualRowHeights)
    }

    @Test(arguments: [(PadStyle.square, PadArrangement.square), (.rounded, .square), (.circular, .square), (.circular, .diamond)])
    func `every style counts its rows from the top`(_ style: PadStyle, _ arrangement: PadArrangement) {
        let jaw = Self.jaw(style) { $0.padRows = 3; $0.padArrangement = arrangement; $0.padDiameter = 3 }
        #expect(jaw.rowCenterZ.count == 3 && Self.near(jaw.rowHeights, [1.0, 0.8, 0.6]), "\(style) \(arrangement)")
        for pad in jaw.allPads {
            let z = pad.bounds.z.center
            #expect(pad.row == jaw.row(atZ: z) && pad.height == jaw.rowHeight(pad.row))
        }
        // The higher the pad, the lower its row number, so the top row is row 0
        let byZ = jaw.allPads.sorted { $0.bounds.z.center > $1.bounds.z.center }
        #expect(zip(byZ, byZ.dropFirst()).allSatisfy { $0.row <= $1.row })
        #expect(byZ.first?.row == 0 && byZ.last?.row == 2)
        if style == .circular && arrangement == .diamond {
            // The diamond's staggered rows each count as a row: neighbour rows are offset
            let row0 = jaw.allPads.filter { $0.row == 0 }.map(\.bounds.x.center).sorted()
            let row1 = jaw.allPads.filter { $0.row == 1 }.map(\.bounds.x.center).sorted()
            #expect(!row0.isEmpty && !row1.isEmpty && Set(row0).isDisjoint(with: row1))
        }
    }

    // MARK: The face

    /// The top of each pad above the base layer, by its row counted from the top.
    static func padTops(_ jaw: JawDesign) async throws -> [(row: Int, minY: Double, maxY: Double)] {
        try await PadStyleTests.pads(jaw).map { pad in
            (jaw.row(atZ: pad.bounds.center.z) ?? -1, pad.bounds.minimum.y, pad.bounds.maximum.y)
        }
    }

    @Test(arguments: [(PadStyle.square, PadArrangement.square), (.rounded, .square), (.circular, .square), (.circular, .diamond)])
    func `each pad stands on the base layer and is as high as its row`(_ style: PadStyle, _ arrangement: PadArrangement) async throws {
        let jaw = Self.jaw(style) { $0.padRows = 3; $0.padArrangement = arrangement; $0.padDiameter = 3 }
        let tops = try await Self.padTops(jaw)
        #expect(tops.count == jaw.keptPads.count && !tops.isEmpty, "\(style) \(arrangement)")
        for top in tops {
            #expect(top.row >= 0, "\(style) \(arrangement)")
            // From the top of the base layer, one row step below the face plane per row
            #expect(abs(top.minY + jaw.padHeight) < 1e-9, "\(style) \(arrangement)")
            #expect(abs(top.maxY - (jaw.rowHeight(top.row) - jaw.padHeight)) < 1e-9, "\(style) \(arrangement) row \(top.row): \(top.maxY)")
        }
        #expect(Set(tops.map(\.row)) == [0, 1, 2])
        // The base layer is the face layer less the top row's height, over the full bar
        let input = jaw.layout.input, r = jaw.cornerRadius
        let layer = try await measure(Intersection {
            jaw.face()
            box(Interval(-1, input.width + 1), Interval(-input.faceLayer, -jaw.padHeight), Interval(-1, jaw.barZ.upper + 1))
        }).volume
        let area = input.width * jaw.barZ.length - 2 * (r * r - Double.pi * r * r / 4)
        #expect(abs(layer - area * (input.faceLayer - jaw.padHeight)) < 0.1, "\(style) \(arrangement)")
        // One solid
        #expect(try await solidVolumes(jaw.face()).count == 1)
    }

    @Test func `a probe finds the top row a step higher in jaw-local Y than the next row`() async throws {
        let jaw = JawDesign(SprueHolderInput.defaults)
        let cells = jaw.padCells
        let column = cells.filter { $0.x == cells[2].x }.sorted { $0.z.center > $1.z.center }
        let (top, bottom) = (column[0], column[1])
        #expect(top.z.center > bottom.z.center && jaw.row(atZ: top.z.center) == 0 && jaw.row(atZ: bottom.z.center) == 1)
        let face = jaw.face()
        // The top row reaches the face plane, y = 0; the next row stops 0.2 mm below it
        func probe(_ cell: PadCell, _ y: Double) async throws -> Double {
            try await PadStyleTests.probe(face, x: cell.x.center, y: y, z: cell.z.center)
        }
        #expect(abs(try await probe(top, -0.01) - 1e-6) < 1e-12)
        #expect(try await probe(bottom, -0.01) < 1e-12)
        #expect(try await probe(bottom, -0.19) < 1e-12)
        #expect(abs(try await probe(bottom, -0.21) - 1e-6) < 1e-12)
        // Measured: the tops of the two pads are exactly the step apart in Y
        let tops = try await Self.padTops(jaw)
        let row0 = tops.filter { $0.row == 0 }.map(\.maxY), row1 = tops.filter { $0.row == 1 }.map(\.maxY)
        #expect(row0.count == 6 && row1.count == 6)
        for (a, b) in zip(row0, row1) { #expect(abs(a - b - SprueHolderInput.defaults.padHeightStep) < 1e-9) }
        #expect(row0.allSatisfy { abs($0) < 1e-9 })
    }

    @Test func `the default face has stepped rows built by the pad builder`() async throws {
        let jaw = JawDesign(SprueHolderInput.defaults)
        let face = try await PadStyleTests.mesh(jaw.face())
        #expect(abs(face.volume - 1372.3359698610245) < 1e-6, "\(face.volume)")
        #expect(face.points == 302 && face.triangles == 600 && face.edges == 900, "\(face.points) \(face.triangles) \(face.edges)")
        #expect(3 * face.triangles == 2 * face.edges)
        #expect((face.bounds.minimum - Vector3D(0.0, -3.0, 8.0)).magnitude < 1e-9, "\(face.bounds)")
        #expect((face.bounds.maximum - Vector3D(47.349999994039536, 0.0, 19.599999994039536)).magnitude < 1e-6, "\(face.bounds)")
        // The volume is the flat face less the drop of the bottom row: 6 pads of 5.81 by 4.55 mm, 0.2 mm lower
        let flat = 1404.0494696653225
        #expect(abs(face.volume - (flat - 6 * (47.35 - 5 * 2.5) / 6 * 4.55 * 0.2)) < 1e-6)
        #expect(try await solidVolumes(jaw.face()).count == 1)
    }

    @Test func `with no step the default face is the pinned grooved face`() async throws {
        var flat = SprueHolderInput.defaults
        flat.padHeightStep = 0
        let jaw = JawDesign(flat)
        #expect(jaw.hasEqualRowHeights)
        let face = try await PadStyleTests.mesh(jaw.face())
        #expect(abs(face.volume - 1404.0494696653225) < 1e-6, "\(face.volume)")
        #expect(face.points == 224 && face.triangles == 444, "\(face.points) \(face.triangles)")
        // The groove-cutting shortcut only holds for one height: with the step the grooved face
        // would fill the lower rows to the face plane
        let stepped = JawDesign(SprueHolderInput.defaults)
        let grooved = try await measure(stepped.groovedFace()).volume, built = try await measure(stepped.face()).volume
        #expect(abs(grooved - 1404.0494696653225) < 1e-6 && built < grooved - 5)
    }

    // MARK: Slope

    @Test(arguments: [PadStyle.square, .rounded], [PadSlope.degrees15, .degrees30])
    func `each row's top is inset by its own height times the tangent`(_ style: PadStyle, _ slope: PadSlope) async throws {
        let jaw = Self.jaw(style, slope) { $0.padRows = 3 }
        #expect(jaw.layout.input.padSlope == slope)
        let t = tan(slope.degrees * Double.pi / 180)
        #expect(abs(jaw.padInset - jaw.padHeight * t) < 1e-12)
        let face = jaw.face()
        let cells = jaw.padCells
        let column = cells.filter { $0.x == cells[cells.count / 2].x }.sorted { $0.z.center > $1.z.center }
        for (row, cell) in column.enumerated() {
            let h = jaw.rowHeight(row)
            #expect(abs(jaw.inset(height: h) - h * t) < 1e-12)
            // At mid height of the pad its left wall is in by half its own inset
            let y = -jaw.padHeight + h / 2, mid = h * t / 2
            let inside = try await PadStyleTests.probe(face, x: cell.x.lower + mid + 0.02, y: y, z: cell.z.center)
            let outside = try await PadStyleTests.probe(face, x: cell.x.lower + mid - 0.02, y: y, z: cell.z.center)
            #expect(abs(inside - 1e-6) < 1e-12 && outside < 1e-12, "\(style) \(slope) row \(row)")
            // Just under its top it is in by nearly all of it, and above its top there is nothing
            let topY = h - jaw.padHeight
            let under = try await PadStyleTests.probe(face, x: cell.x.lower + h * t + 0.03, y: topY - 0.01, z: cell.z.center)
            #expect(abs(under - 1e-6) < 1e-12, "\(style) \(slope) row \(row)")
            if row > 0 {
                #expect(try await PadStyleTests.probe(face, x: cell.x.center, y: topY + 0.02, z: cell.z.center) < 1e-12)
            }
        }
    }

    @Test func `the slope rule of validated uses the top row, the tallest`() {
        // 2 mm pads 1.5 mm high keep at most 15 degrees, whatever the lower rows are
        for step in [0.0, 0.2, 0.5] {
            let v = Self.input(.square, .degrees45) {
                $0.padColumns = 24; $0.grooveWidth = 0.4; $0.padHeight = 1.5; $0.padHeightStep = step; $0.padRows = 3
            }.validated()
            #expect(v.padSlope == .degrees15, "\(step)")
            let jaw = JawDesign(v)
            #expect(jaw.smallestPadDimension - 2 * jaw.padInset >= 0.4 - 1e-9)
            #expect(jaw.padInset == jaw.inset(height: jaw.rowHeights.max()!))
        }
    }

    // MARK: Corner pads

    @Test func `a corner pad is kept or left out by the inset at its own row's height`() async throws {
        // Three rows of 2 mm pads under 10 mm corners at 30 degrees: the corners reach two rows down
        func jaw(_ step: Double) -> JawDesign {
            JawDesign(Self.input(.rounded, .degrees30) {
                $0.padRows = 3; $0.padColumns = 24; $0.padLength = 2; $0.padHeight = 1.5; $0.padHeightStep = step
                $0.jawCornerRadius = 10
            })
        }
        let flat = jaw(0), stepped = jaw(0.5)
        #expect(flat.layout.input.padSlope == .degrees15 && stepped.layout.input.padSlope == .degrees15)
        for pad in stepped.allPads {
            #expect(pad.height == stepped.rowHeight(pad.row))
            // The rule at the pad's own height, against the same pad at the top row's height
            let same = flat.allPads.first { $0.bounds == pad.bounds }!
            let kept = stepped.topHoldsMinimumDisk(pad), keptTall = flat.topHoldsMinimumDisk(same)
            // A lower pad is inset less, so it is never dropped where the tall one is kept
            if keptTall { #expect(kept || stepped.isInsideCorners(pad.bounds), "\(pad.bounds)") }
            #expect(stepped.keptPads.contains { $0.bounds == pad.bounds } == (stepped.isInsideCorners(pad.bounds) || kept))
        }
        // The lower rows keep corner pads the top row's height would leave out
        #expect(stepped.droppedPadCount < flat.droppedPadCount, "\(stepped.droppedPadCount) vs \(flat.droppedPadCount)")
        try await CornerPadTests.checkAgainstInset(stepped, "stepped")
        try await CornerPadTests.checkAgainstInset(flat, "flat")
    }

    // MARK: Validation

    @Test func `validated clamps the step and is idempotent`() {
        for step in [-1.0, 0, 0.05, 0.2, 0.5, 0.8] {
            for h in [0.1, 0.3, 1.0, 1.5, 2.0] {
                let v = Self.input { $0.padHeightStep = step; $0.padHeight = h; $0.padRows = 3 }.validated()
                #expect(v.padHeightStep == min(max(step, 0), 0.5), "\(step)")
                #expect(String(reflecting: v.validated()) == String(reflecting: v), "\(step) \(h)")
            }
        }
        // The step changes nothing but the pads: the jaw height and the slope stay
        let flat = Self.input { $0.padHeightStep = 0 }.validated(), stepped = SprueHolderInput.defaults.validated()
        #expect(flat.jawHeight == stepped.jawHeight && flat.padRows == stepped.padRows && flat.padSlope == stepped.padSlope)
        #expect(String(reflecting: SprueHolderInput.defaults.validated()) == String(reflecting: SprueHolderInput.defaults))
    }

    @Test func `a larger step or a lower pad height never makes a row taller`() {
        for rows in 1...4 {
            var previous: [Double]?
            for step in stride(from: 0.0, through: 0.5, by: 0.05) {
                let heights = Self.jaw { $0.padRows = rows; $0.padHeightStep = step }.rowHeights
                if let previous { #expect(zip(heights, previous).allSatisfy { $0 <= $1 + 1e-12 }, "\(rows) \(step)") }
                previous = heights
            }
            var lower: [Double]?
            for h in stride(from: 1.5, through: 0.2, by: -0.1) {
                let heights = Self.jaw { $0.padRows = rows; $0.padHeight = h }.rowHeights
                if let lower { #expect(zip(heights, lower).allSatisfy { $0 <= $1 + 1e-12 }, "\(rows) \(h)") }
                lower = heights
            }
        }
    }

    // MARK: The rest of the jaw

    @Test func `the step changes nothing of the backbone, the tabs or the bounds of the face`() async throws {
        var flatInput = SprueHolderInput.defaults
        flatInput.padHeightStep = 0
        let flat = JawDesign(flatInput), stepped = JawDesign(SprueHolderInput.defaults)
        #expect(flat.barZ == stepped.barZ && flat.tabCenters == stepped.tabCenters && flat.tabLength == stepped.tabLength)
        let a = try await PadStyleTests.mesh(flat.backbone()), b = try await PadStyleTests.mesh(stepped.backbone())
        #expect(a.volume == b.volume && a.points == b.points)
        #expect((a.bounds.minimum - b.bounds.minimum).magnitude < 1e-12 && (a.bounds.maximum - b.bounds.maximum).magnitude < 1e-12)
        let fa = try #require(try await measure(flat.face()).bounds), fb = try #require(try await measure(stepped.face()).bounds)
        #expect((fa.minimum - fb.minimum).magnitude < 1e-6 && (fa.maximum - fb.maximum).magnitude < 1e-6)
        #expect(try await overlapVolume(stepped.face(), stepped.backbone()) < 1e-9)
        // The face plane, where the two jaws meet, is the same: the top row reaches it
        #expect(SprueHolderLayout(flatInput.validated()).faceY(of: .a) == stepped.layout.faceY(of: .a))
    }

    // MARK: Viewing

    static let viewCases: [(PadStyle, PadArrangement, PadSlope)] = [
        (PadStyle.square, PadArrangement.square), (.rounded, .square), (.circular, .diamond),
    ].flatMap { s in [PadSlope.degrees0, .degrees30].map { (s.0, s.1, $0) } }

    /// Writes jaws of three rows in print orientation, face up, as 3MF files for the viewer when
    /// `SPRUE_RENDER_DIR` is set.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil), arguments: viewCases)
    func `write the stepped jaws for viewing`(_ style: PadStyle, _ arrangement: PadArrangement, _ slope: PadSlope) async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        let jaw = Self.jaw(style, slope) { $0.padRows = 3; $0.padArrangement = arrangement }
        let name = "stepped \(style.rawValue) \(arrangement.rawValue) \(slope.rawValue)"
        try await ModelFileGenerator.build(named: name) {
            jaw.printOrientation(jaw.backbone()).inPart(name: "Backbone", color: .lightGray)
            jaw.printOrientation(jaw.face()).inPart(name: "Face", color: .crimson)
        }
        .write(to: directory.appending(path: "\(name).3mf"))
    }
}
