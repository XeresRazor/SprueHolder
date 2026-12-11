import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// A rough print time in minutes for a PETG or PLA piece: its volume printed as if solid at 6 mm^3/s,
/// the flow the other test pieces use (see `RearSkinPieceTests`).
private func printMinutes(_ geometry: any Geometry3D) async throws -> Double {
    try await measure(geometry).volume / 6 / 60
}

/// The names of the solid parts of a geometry, sorted.
private func partNames(_ geometry: any Geometry3D) async throws -> [String] {
    try await ModelFileGenerator.evaluate { e in
        await e.parts(of: geometry).keys.map(\.name).sorted()
    }
}

struct SlotSweepTests {
    let sweep = SlotSweepDesign(SprueHolderInput.defaults)
    var input: SprueHolderInput { sweep.input }
    var layout: SprueHolderLayout { SprueHolderLayout(input) }

    // MARK: Inputs

    @Test func `the sweep inputs have their defaults and limits`() {
        let d = SprueHolderInput.defaults
        #expect(d.slotSweepStart == 0.30 && d.slotSweepStep == 0.05)
        #expect(d.slotSweepColumns == 5 && d.slotSweepRows == 5)
        #expect(SprueHolderLimits.slotSweepStart == 0.05...0.6)
        #expect(SprueHolderLimits.slotSweepStep == 0.02...0.2)
        #expect(SprueHolderLimits.slotSweepColumns == 1...8)
        #expect(SprueHolderLimits.slotSweepRows == 1...8)
    }

    @Test func `the sweep inputs are validated into their limits`() {
        var low = SprueHolderInput.defaults
        low.slotSweepStart = 0
        low.slotSweepStep = 0
        low.slotSweepColumns = 0
        low.slotSweepRows = -1
        let l = low.validated()
        #expect(l.slotSweepStart == 0.05 && l.slotSweepStep == 0.02 && l.slotSweepColumns == 1 && l.slotSweepRows == 1)
        var high = SprueHolderInput.defaults
        high.slotSweepStart = 2
        high.slotSweepStep = 1
        high.slotSweepColumns = 20
        high.slotSweepRows = 20
        let h = high.validated()
        #expect(h.slotSweepStart == 0.6 && h.slotSweepStep == 0.2 && h.slotSweepColumns == 8 && h.slotSweepRows == 8)
        // Control: the defaults pass unchanged
        let d = SprueHolderInput.defaults.validated()
        #expect(d.slotSweepStart == 0.30 && d.slotSweepStep == 0.05 && d.slotSweepColumns == 5 && d.slotSweepRows == 5)
    }

    @Test func `the clearances are the start plus the index times the step`() {
        #expect(sweep.clearances.x == [0.30, 0.35, 0.40, 0.45, 0.50])
        #expect(sweep.clearances.y == [0.30, 0.35, 0.40, 0.45, 0.50])
        var other = SprueHolderInput.defaults
        other.slotSweepStart = 0.1
        other.slotSweepStep = 0.05
        other.slotSweepColumns = 6
        other.slotSweepRows = 2
        let s = SlotSweepDesign(other)
        for (i, c) in s.clearances.x.enumerated() { #expect(abs(c - (0.1 + Double(i) * 0.05)) < 1e-9) }
        for (j, c) in s.clearances.y.enumerated() { #expect(abs(c - (0.1 + Double(j) * 0.05)) < 1e-9) }
        #expect(s.clearances.x.count == 6 && s.clearances.y.count == 2)
        // Control: the columns and rows differ when their counts differ
        #expect(s.clearances.x != s.clearances.y)
    }

    // MARK: The plate

    @Test func `the plate is one part with a hole per column and row`() async throws {
        #expect(try await solidVolumes(sweep.plate()).count == 1)
        #expect(input.slotSweepColumns * input.slotSweepRows == 25)
        // Control: a hole count change changes the number of holes cut, not the number of parts
        var two = SprueHolderInput.defaults
        two.slotSweepColumns = 2
        two.slotSweepRows = 1
        let s = SlotSweepDesign(two)
        #expect(try await solidVolumes(s.plate()).count == 1)
        let probe = box(Interval(0, s.plateSize.x), Interval(0, s.plateSize.y), Interval(0, s.plateHeight))
        let body = try await measure(Intersection { s.plate(); probe }).volume
        let holes = (0..<2).map { s.holeX(column: $0).length * s.holeY(row: 0).length }.reduce(0, +)
        #expect(abs(body - (s.plateSize.x * s.plateSize.y - holes) * s.plateHeight) < 1e-3)
    }

    @Test func `the plate is the base high with the real slot sizes in its holes`() async throws {
        #expect(sweep.plateHeight == input.height)
        for (i, cx) in sweep.clearances.x.enumerated() {
            #expect(abs(sweep.holeX(column: i).length - (input.tabWidth + cx)) < 1e-9, "column \(i)")
        }
        for (j, cy) in sweep.clearances.y.enumerated() {
            #expect(abs(sweep.holeY(row: j).length - (input.tabThickness + cy)) < 1e-9, "row \(j)")
        }
        let b = try #require(try await measure(sweep.plate()).bounds)
        #expect(abs(b.minimum.x) < 1e-9 && abs(b.minimum.y) < 1e-9 && abs(b.minimum.z) < 1e-9)
        #expect(abs(b.size.x - sweep.plateSize.x) < 1e-6 && abs(b.size.y - sweep.plateSize.y) < 1e-6)
        // The labels rise above the top face, by less than 0.6 mm
        #expect(b.maximum.z > input.height + 0.1 && b.maximum.z < input.height + 0.6)
        #expect(SlotSweepDesign.labelHeight < 0.6)
    }

    @Test func `every hole is a through hole of its clearances at its grid place`() async throws {
        let h = sweep.plateHeight
        for i in sweep.clearances.x.indices {
            for j in sweep.clearances.y.indices {
                let x = sweep.holeX(column: i), y = sweep.holeY(row: j)
                // Nothing in the hole over the full height, and the walls are right at its edges
                #expect(try await measure(Intersection { sweep.plate(); box(x, y, Interval(-1, h + 1)) }).volume < 1e-9,
                        "column \(i) row \(j)")
                let grown = box(x.expanded(by: 0.01), y.expanded(by: 0.01), Interval(0, h))
                #expect(try await measure(Intersection { sweep.plate(); grown }).volume > 0.01, "column \(i) row \(j)")
            }
        }
        // Columns step along X and rows down Y: row 0 is at the top (the back)
        #expect(sweep.holeX(column: 1).center > sweep.holeX(column: 0).center)
        #expect(sweep.holeY(row: 1).center < sweep.holeY(row: 0).center)
        // The holes are centered in their cells
        for i in sweep.clearances.x.indices {
            #expect(abs(sweep.holeX(column: i).center - (sweep.gridOrigin.x + (Double(i) + 0.5) * sweep.pitch.x)) < 1e-9)
        }
    }

    @Test func `the holes keep 3 mm of wall from each other and from the plate edge`() {
        let wall = SlotSweepDesign.wall
        #expect(wall == 3)
        let w = sweep.plateSize
        let xs = sweep.clearances.x.indices.map { sweep.holeX(column: $0) }
        let ys = sweep.clearances.y.indices.map { sweep.holeY(row: $0) }
        for i in xs.indices.dropFirst() { #expect(xs[i].lower - xs[i - 1].upper >= wall - 1e-9, "column \(i)") }
        // Row 0 is the top: each next row is lower
        for j in ys.indices.dropFirst() { #expect(ys[j - 1].lower - ys[j].upper >= wall - 1e-9, "row \(j)") }
        #expect(w.x - xs.last!.upper >= wall - 1e-9)
        #expect(ys.last!.lower >= wall - 1e-9)
        // The left and top bands hold the labels and are wider than the wall
        #expect(xs.first!.lower >= SlotSweepDesign.labelBand + 1 && w.y - ys.first!.upper >= SlotSweepDesign.labelBand)
        // Control: the largest hole sets the pitch
        #expect(abs(sweep.pitch.x - (input.tabWidth + sweep.clearances.x.last! + wall)) < 1e-9)
        #expect(abs(sweep.pitch.y - (input.tabThickness + sweep.clearances.y.last! + wall)) < 1e-9)
    }

    @Test func `the plate fits 220 mm at the defaults and at the largest settings`() {
        let s = sweep.plateSize
        #expect(s.x <= 220 && s.y <= 220)
        var big = SprueHolderInput.defaults
        big.slotSweepStart = 0.6
        big.slotSweepStep = 0.2
        big.slotSweepColumns = 8
        big.slotSweepRows = 8
        let b = SlotSweepDesign(big).plateSize
        #expect(b.x <= 220 && b.y <= 220, "\(b)")
        #expect(b.x > s.x && b.y > s.y)
    }

    @Test func `each label names its clearance, columns with x and rows with y`() {
        #expect(sweep.columnLabelText(column: 0) == "x0.30")
        #expect(sweep.columnLabelText(column: 4) == "x0.50")
        #expect(sweep.rowLabelText(row: 0) == "y0.30")
        #expect(sweep.rowLabelText(row: 2) == "y0.40")
        // Control: the columns and rows are not swapped
        #expect(sweep.columnLabelText(column: 1) != sweep.rowLabelText(row: 1))
    }

    @Test func `the labels stay on the plate in their bands, away from the holes and the edge`() async throws {
        for weight in [FontWeight.regular, .bold, .black] {
            var i = SprueHolderInput.defaults
            i.labelWeight = weight
            let s = SlotSweepDesign(i)
            let w = s.plateSize
            var labels: [(geometry: any Geometry3D, region: (x: Interval, y: Interval))] = []
            for column in s.clearances.x.indices { labels.append((s.columnLabel(column: column), s.columnLabelRegion(column: column))) }
            for row in s.clearances.y.indices { labels.append((s.rowLabel(row: row), s.rowLabelRegion(row: row))) }
            #expect(labels.count == 10)
            for (geometry, region) in labels {
                let b = try #require(try await measure(geometry).bounds)
                #expect(b.minimum.x >= region.x.lower - 1e-6 && b.maximum.x <= region.x.upper + 1e-6, "\(weight)")
                #expect(b.minimum.y >= region.y.lower - 1e-6 && b.maximum.y <= region.y.upper + 1e-6, "\(weight)")
                #expect(b.maximum.z <= s.plateHeight + SlotSweepDesign.labelHeight + 1e-6)
                #expect(b.minimum.z < s.plateHeight, "the label fuses with the top face")
                // At least 0.8 mm from the plate edge
                #expect(b.minimum.x >= SlotSweepDesign.labelMargin - 1e-6 && b.maximum.x <= w.x - SlotSweepDesign.labelMargin + 1e-6)
                #expect(b.minimum.y >= SlotSweepDesign.labelMargin - 1e-6 && b.maximum.y <= w.y - SlotSweepDesign.labelMargin + 1e-6)
                // The text fills most of the region in one direction, so it is as large as it fits (never over 1)
                let fill = max(b.size.x / region.x.length, b.size.y / region.y.length)
                #expect(fill > 0.95, "\(weight) \(fill)")
                // Not over any hole, with 1 mm to spare
                for column in s.clearances.x.indices {
                    for row in s.clearances.y.indices {
                        let hole = box(s.holeX(column: column).expanded(by: 1), s.holeY(row: row).expanded(by: 1),
                                       Interval(s.plateHeight - 1, s.plateHeight + 1))
                        #expect(try await overlapVolume(geometry, hole) < 1e-9, "\(weight) \(column) \(row)")
                    }
                }
            }
        }
        // The column labels are over the top row and the row labels left of the first column
        #expect(sweep.columnLabelRegion(column: 0).y.lower > sweep.holeY(row: 0).upper)
        #expect(sweep.rowLabelRegion(row: 0).x.upper < sweep.holeX(column: 0).lower)
        // Control: a label region is not empty
        #expect(sweep.columnLabelRegion(column: 0).y.length > 5 && sweep.rowLabelRegion(row: 0).x.length > 5)
    }

    // MARK: The test jaw

    @Test func `the test jaw is the bar section and one plain rectangular tab`() async throws {
        let testJaw = sweep.testJaw()
        let jaw = sweep.jaw
        let bar = SlotSweepDesign.jawWidth * jaw.barZ.length * layout.backboneThickness
        let tab = input.tabWidth * input.tabThickness * jaw.tabLength
        #expect(abs(try await measure(testJaw).volume - bar - tab) < 1e-4)
        // The tab, cut below the bar: exactly the tab rectangle over its whole length
        let tabOnly = Intersection { testJaw; sweep.printOrientation(box(Interval(-50, 50), Interval(-50, 50), Interval(-1, jaw.tabLength))) }
        #expect(abs(try await measure(tabOnly).volume - tab) < 1e-6)
        let b = try #require(try await measure(tabOnly).bounds)
        #expect(abs(b.size.x - input.tabWidth) < 1e-9 && abs(b.size.z - input.tabThickness) < 1e-9)
        #expect(abs(b.size.y - jaw.tabLength) < 1e-9)
        // Nothing stands beside the tab edges
        let half = input.tabWidth / 2
        for side in [Interval(-half - 1, -half), Interval(half, half + 1)] {
            let beside = sweep.printOrientation(box(side, Interval(-20, 20), Interval(-1, jaw.tabLength)))
            #expect(try await overlapVolume(testJaw, beside) < 1e-9, "\(side)")
        }
    }

    @Test func `the test jaw has the real tab and bar`() {
        let jaw = sweep.jaw
        let real = JawDesign(input)
        #expect(jaw.barZ == real.barZ && jaw.tabY == real.tabY && jaw.tabLength == real.tabLength)
        #expect(jaw.tabLength == layout.jawBottomZ - input.tabRecess)
        #expect(SlotSweepDesign.jawWidth == 20)
    }

    @Test func `the test jaw lies on its back on the bed`() async throws {
        let jaw = sweep.testJaw()
        let b = try #require(try await measure(jaw).bounds)
        #expect(abs(b.minimum.z) < 1e-9)
        #expect(abs(b.maximum.z - layout.backboneThickness) < 1e-6)
        #expect(abs(b.minimum.x) < 1e-6 && abs(b.minimum.y) < 1e-6)
        #expect(abs(b.size.y - sweep.jaw.barZ.upper) < 1e-6)
        // The whole back face rests on the bed: the bar section and the tab
        let back = SlotSweepDesign.jawWidth * sweep.jaw.barZ.length + input.tabWidth * sweep.jaw.tabLength
        let layer = try await measure(Intersection { jaw; box(Interval(-50, 50), Interval(-50, 50), Interval(0, 0.01)) }).volume
        #expect(abs(layer / 0.01 - back) < 0.05 * back, "\(layer / 0.01) \(back)")
    }

    @Test func `a seated test jaw meets no wall of any hole`() async throws {
        // The smallest sweep clearance the limits allow, and the defaults
        var tight = SprueHolderInput.defaults
        tight.slotSweepStart = 0.05
        tight.slotSweepStep = 0.05
        tight.slotSweepColumns = 2
        tight.slotSweepRows = 2
        for s in [SlotSweepDesign(tight), sweep] {
            let plate = s.plate()
            for i in s.clearances.x.indices {
                for j in s.clearances.y.indices {
                    #expect(try await overlapVolume(plate, s.seatedJaw(column: i, row: j)) < 1e-9, "column \(i) row \(j)")
                }
            }
        }
        // Control: moved by the X clearance, the tab meets the hole wall
        let moved = sweep.seatedJaw(column: 0, row: 0).translated(x: sweep.clearances.x[0])
        #expect(try await overlapVolume(sweep.plate(), moved) > 1e-3)
    }

    // MARK: The model

    @Test func `the sweep model is only the plate on the bed by default`() async throws {
        let plate = try #require(try await measure(sweep.pieces().plate).bounds)
        let shown = try #require(try await measure(sweep.colored(jaw: false)).bounds)
        print("SIZE slot sweep (plate only): \(shown.size.x) x \(shown.size.y) x \(shown.size.z)")
        #expect(shown.size.x <= 220 && shown.size.y <= 220)
        #expect(abs(shown.minimum.z) < 1e-9 && shown.minimum.x > -1e-9 && shown.minimum.y > -1e-9)
        #expect(abs(shown.size.x - plate.size.x) < 1e-6 && abs(shown.size.y - plate.size.y) < 1e-6)
        #expect(try await partNames(sweep.colored(jaw: false)) == ["Slot plate (PETG)"])
    }

    @Test func `with the jaw on, the one test jaw is beside the plate and on the bed`() async throws {
        let parts = sweep.pieces()
        let plate = try #require(try await measure(parts.plate).bounds)
        let jaw = try #require(try await measure(parts.jaw).bounds)
        let all = try #require(try await measure(sweep.colored(jaw: true)).bounds)
        print("SIZE slot sweep (with jaw): \(all.size.x) x \(all.size.y) x \(all.size.z)")
        #expect(all.size.x <= 220 && all.size.y <= 220)
        #expect(abs(all.minimum.z) < 1e-9 && all.minimum.x > -1e-9 && all.minimum.y > -1e-9)
        #expect(jaw.minimum.x >= plate.maximum.x + SlotSweepDesign.spacing - 1e-6)
        #expect(try await solidVolumes(parts.jaw).count == 1)
        #expect(try await solidVolumes(parts.plate).count == 1)
        #expect(try await overlapVolume(parts.plate, parts.jaw) < 1e-9)
        #expect(abs(try await measure(parts.jaw).volume - (try await measure(sweep.testJaw()).volume)) < 1e-6)
        // Control: the jaw makes the model wider
        let plateOnly = try #require(try await measure(sweep.colored(jaw: false)).bounds)
        #expect(all.size.x >= plateOnly.size.x + SlotSweepDesign.spacing + SlotSweepDesign.jawWidth - 1e-6)
    }

    @Test func `the colored sweep names its materials, the jaw only when on`() async throws {
        #expect(try await partNames(sweep.colored(jaw: false)) == ["Slot plate (PETG)"])
        #expect(try await partNames(sweep.colored(jaw: true)) == ["Slot plate (PETG)", "Test jaw (PLA)"])
    }

    // MARK: Print time

    @Test func `the plate prints in under 90 minutes and the jaw in under 25`() async throws {
        let plate = try await printMinutes(sweep.plate())
        print("PRINT TIME slot sweep plate: \(plate) min")
        #expect(plate < 90)
        let jaw = try await printMinutes(sweep.testJaw())
        print("PRINT TIME slot sweep test jaw: \(jaw) min")
        #expect(jaw < 25)
        #expect(plate + jaw < 100)
    }

    // MARK: Documents

    @Test func `the README and the redesign spec describe the sweep without em dashes`() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        for path in ["README.md", "docs/superpowers/specs/2026-12-10-holder-redesign-design.md"] {
            let text = try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
            #expect(text.contains("Test: slot sweep"), "\(path)")
            for label in ["Slot sweep start", "Slot sweep step", "Slot sweep columns", "Slot sweep rows", "Slot sweep jaws"] {
                #expect(text.contains(label), "\(path) \(label)")
            }
            #expect(text.contains("0.30 to 0.50 mm") && text.contains("5 columns by 5 rows") && text.contains("25 holes"), "\(path)")
            #expect(text.contains("plain test jaw"), "\(path)")
            #expect(!text.contains("\u{2014}"), "\(path)")
        }
    }

    // MARK: Viewing

    /// Writes the sweep and a tab seated in the plate as 3MF files for the viewer when
    /// `SPRUE_RENDER_DIR` is set.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil))
    func `write the slot sweep for viewing`() async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        let sweep = self.sweep
        let model = try await ModelFileGenerator.build(named: "slot sweep") { sweep.colored(jaw: false) }
        try await model.write(to: directory.appending(path: "slot sweep.3mf"))
        let withJaws = try await ModelFileGenerator.build(named: "slot sweep jaws") { sweep.colored(jaw: true) }
        try await withJaws.write(to: directory.appending(path: "slot sweep jaws.3mf"))
        let seated = try await ModelFileGenerator.build(named: "sweep tab seated") {
            sweep.plate().inPart(name: "Plate", color: .orange)
            sweep.seatedJaw(column: 0, row: 0).inPart(name: "Test jaw", color: .lightGray)
        }
        try await seated.write(to: directory.appending(path: "sweep tab seated.3mf"))
        // The same, clipped close around the slot below the bar, for a close section
        let clip = box(sweep.holeX(column: 0).expanded(by: 1), sweep.holeY(row: 0).expanded(by: 1),
                       Interval(0, sweep.plateHeight))
        let close = try await ModelFileGenerator.build(named: "sweep tab close") {
            sweep.plate().intersecting { clip }.inPart(name: "Plate", color: .orange)
            sweep.seatedJaw(column: 0, row: 0).intersecting { clip }.inPart(name: "Test jaw", color: .lightGray)
        }
        try await close.write(to: directory.appending(path: "sweep tab close.3mf"))
    }
}
