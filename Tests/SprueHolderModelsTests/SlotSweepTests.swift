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
        #expect(d.slotSweepStart == 0.15 && d.slotSweepStep == 0.10)
        #expect(d.slotSweepColumns == 4 && d.slotSweepRows == 3)
        #expect(SprueHolderLimits.slotSweepStart == 0.05...0.6)
        #expect(SprueHolderLimits.slotSweepStep == 0.02...0.2)
        #expect(SprueHolderLimits.slotSweepColumns == 1...6)
        #expect(SprueHolderLimits.slotSweepRows == 1...5)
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
        #expect(h.slotSweepStart == 0.6 && h.slotSweepStep == 0.2 && h.slotSweepColumns == 6 && h.slotSweepRows == 5)
        // Control: the defaults pass unchanged
        let d = SprueHolderInput.defaults.validated()
        #expect(d.slotSweepStart == 0.15 && d.slotSweepStep == 0.10 && d.slotSweepColumns == 4 && d.slotSweepRows == 3)
    }

    @Test func `the clearances are the start plus the index times the step`() {
        #expect(sweep.clearances.x == [0.15, 0.25, 0.35, 0.45])
        #expect(sweep.clearances.y == [0.15, 0.25, 0.35])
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
        #expect(sweep.clearances.x != sweep.clearances.y)
    }

    // MARK: Blocks

    @Test func `there is one separate block per column and row`() async throws {
        let volumes = try await solidVolumes(sweep.blocks())
        #expect(volumes.count == input.slotSweepColumns * input.slotSweepRows)
        #expect(volumes.count == 12)
        var two = SprueHolderInput.defaults
        two.slotSweepColumns = 2
        two.slotSweepRows = 1
        #expect(try await solidVolumes(SlotSweepDesign(two).blocks()).count == 2)
    }

    @Test func `a block is a working arm wide and the base high and 24 mm long`() async throws {
        #expect(sweep.blockWidth == layout.armWidth)
        #expect(sweep.blockHeight == input.height)
        #expect(sweep.blockLength == 24)
        let b = try #require(try await measure(sweep.block(column: 0, row: 0)).bounds)
        #expect(abs(b.minimum.x) < 1e-9 && abs(b.minimum.y) < 1e-9 && abs(b.minimum.z) < 1e-9)
        #expect(abs(b.size.x - layout.armWidth) < 1e-6 && abs(b.size.y - 24) < 1e-6)
        // The label rises above the top face, by less than 0.6 mm
        #expect(b.maximum.z > input.height + 0.1 && b.maximum.z < input.height + 0.6)
        #expect(SlotSweepDesign.labelHeight < 0.6)
    }

    @Test func `every slot is a through hole of its clearances`() async throws {
        let w = sweep.blockWidth, h = sweep.blockHeight, len = sweep.blockLength
        for (i, cx) in sweep.clearances.x.enumerated() {
            for (j, cy) in sweep.clearances.y.enumerated() {
                let x = sweep.slotX(column: i), y = sweep.slotY(row: j)
                #expect(abs(x.length - (input.tabWidth + cx)) < 1e-9)
                #expect(abs(y.length - (input.tabThickness + cy)) < 1e-9)
                #expect(abs(x.center - w / 2) < 1e-9)
                let block = sweep.block(column: i, row: j)
                // The block up to its top face is the box less the slot
                let body = try await measure(Intersection { block; box(Interval(0, w), Interval(0, len), Interval(0, h)) }).volume
                #expect(abs(body - (w * len - x.length * y.length) * h) < 1e-3, "column \(i) row \(j)")
                // Nothing in the slot over the full height, and the walls are right at its edges
                #expect(try await measure(Intersection { block; box(x, y, Interval(-1, h + 1)) }).volume < 1e-9)
                let grown = box(x.expanded(by: 0.01), y.expanded(by: 0.01), Interval(0, h))
                #expect(try await measure(Intersection { block; grown }).volume > 0.01)
            }
        }
    }

    @Test func `the slot is the slot wall from the block end as in the real arm`() {
        for j in sweep.clearances.y.indices {
            #expect(abs(sweep.slotY(row: j).lower - input.slotWall) < 1e-9)
        }
        // The real arm at its smallest depth has exactly the slot wall between its slot and its tip
        var tight = SprueHolderInput.defaults
        tight.depth = SprueHolderLayout(tight.validated()).minimumDepth
        let real = SprueHolderLayout(tight.validated())
        #expect(abs(real.slotY(of: .b).lower - real.armY(of: .b).lower - tight.slotWall) < 1e-9)
        #expect(abs(real.armY(of: .a).upper - real.slotY(of: .a).upper - tight.slotWall) < 1e-9)
    }

    @Test func `each block carries its own two clearances as its label`() {
        #expect(sweep.labelText(column: 1, row: 0) == "x0.25\ny0.15")
        #expect(sweep.labelText(column: 3, row: 2) == "x0.45\ny0.35")
        #expect(sweep.labelText(column: 0, row: 0) == "x0.15\ny0.15")
        // Control: the columns and rows are not swapped
        #expect(sweep.labelText(column: 0, row: 2) == "x0.15\ny0.35")
    }

    @Test func `the labels stay on the block and away from the slot`() async throws {
        let region = sweep.labelRegion
        for weight in [FontWeight.regular, .bold, .black] {
            var i = SprueHolderInput.defaults
            i.labelWeight = weight
            let s = SlotSweepDesign(i)
            for column in s.clearances.x.indices {
                for row in s.clearances.y.indices {
                    let b = try #require(try await measure(s.label(column: column, row: row)).bounds)
                    // Inside the label region, which lies on the block past the slot
                    #expect(b.minimum.x >= region.x.lower - 1e-6 && b.maximum.x <= region.x.upper + 1e-6, "\(weight)")
                    #expect(b.minimum.y >= region.y.lower - 1e-6 && b.maximum.y <= region.y.upper + 1e-6, "\(weight)")
                    #expect(b.maximum.z <= s.blockHeight + SlotSweepDesign.labelHeight + 1e-6)
                    #expect(b.minimum.z < s.blockHeight, "the label fuses with the top face")
                    // The text fills most of the region in one direction, so it is as large as it fits
                    let fill = max(b.size.x / region.x.length, b.size.y / region.y.length)
                    #expect(fill > 0.95, "\(weight) \(fill)")
                }
            }
        }
        #expect(region.y.lower >= sweep.slotY(row: sweep.clearances.y.count - 1).upper + 1 - 1e-9)
        #expect(region.y.upper <= sweep.blockLength - 0.8 + 1e-9)
        #expect(region.x.lower >= 0.8 - 1e-9 && region.x.upper <= sweep.blockWidth - 0.8 + 1e-9)
        // Control: the slot reaches into Y values below the region
        #expect(sweep.slotY(row: 0).upper < region.y.lower)
    }

    @Test func `a long slot makes the block longer so the label still fits`() {
        var long = SprueHolderInput.defaults
        long.insertThickness = 15
        long.tabThickness = 12
        long.slotWall = 6
        long.slotSweepStart = 0.6
        long.slotSweepStep = 0.2
        let s = SlotSweepDesign(long)
        #expect(s.blockLength > 24)
        #expect(s.labelRegion.y.length >= SlotSweepDesign.labelRoom - 1e-9)
    }

    // MARK: Jaws

    @Test func `the ribbed jaw has a rib on both tab X edges and the plain jaw has none`() async throws {
        let ribbed = sweep.ribbedJaw(), plain = sweep.plainJaw()
        let jaw = sweep.jaw
        let d = input.retentionDepth, half = input.tabWidth / 2
        // The probes in the jaw-local frame, at the middle of each rib
        for x in [-half - d / 2, half + d / 2] {
            let probe = box(Interval(center: x, length: d / 2), Interval(center: jaw.tabY.center, length: 1),
                            Interval(center: jaw.ribZ.center, length: 0.4))
            let placed = sweep.printOrientation(probe)
            #expect(try await overlapVolume(ribbed, placed) > 1e-4, "rib at \(x)")
            #expect(try await overlapVolume(plain, placed) < 1e-9, "no rib at \(x)")
        }
        // The ribs are the only difference
        let ribs = 2 * d * input.tabThickness * JawDesign.ribLength
        let r = try await measure(ribbed).volume, p = try await measure(plain).volume
        #expect(abs(r - p - ribs) < 1e-4)
        #expect(try await measure(Intersection { ribbed; plain }).volume - p > -1e-4)
        // The plain jaw is the bar section and the tab
        let bar = SlotSweepDesign.jawWidth * jaw.barZ.length * layout.backboneThickness
        let tab = input.tabWidth * input.tabThickness * jaw.tabLength
        #expect(abs(p - bar - tab) < 1e-4)
    }

    @Test func `the test jaws have the real tab and bar`() {
        let jaw = sweep.jaw
        let real = JawDesign(input)
        #expect(jaw.barZ == real.barZ && jaw.tabY == real.tabY && jaw.ribZ == real.ribZ)
        #expect(jaw.tabLength == layout.jawBottomZ - input.tabRecess)
        #expect(SlotSweepDesign.jawWidth == 20)
    }

    @Test func `both jaws lie on their backs on the bed`() async throws {
        for (name, jaw) in [("ribbed", sweep.ribbedJaw()), ("plain", sweep.plainJaw())] {
            let b = try #require(try await measure(jaw).bounds)
            #expect(abs(b.minimum.z) < 1e-9, "\(name)")
            #expect(abs(b.maximum.z - layout.backboneThickness) < 1e-6, "\(name)")
            #expect(abs(b.minimum.x) < 1e-6 && abs(b.minimum.y) < 1e-6, "\(name)")
            #expect(abs(b.size.y - sweep.jaw.barZ.upper) < 1e-6, "\(name)")
            // The whole back face rests on the bed: the bar section and the tab
            let back = SlotSweepDesign.jawWidth * sweep.jaw.barZ.length + input.tabWidth * sweep.jaw.tabLength
            let layer = try await measure(Intersection { jaw; box(Interval(-50, 50), Interval(-50, 50), Interval(0, 0.01)) }).volume
            #expect(abs(layer / 0.01 - back) < 0.05 * back, "\(name) \(layer / 0.01) \(back)")
        }
    }

    @Test func `a seated ribbed jaw presses its ribs into the walls by the rib interference`() async throws {
        let d = input.retentionDepth
        for (i, cx) in sweep.clearances.x.enumerated() {
            let block = sweep.block(column: i, row: 0)
            let ribbed = sweep.seatedJaw(ribbed: true, column: i, row: 0)
            let plain = sweep.seatedJaw(ribbed: false, column: i, row: 0)
            let interference = 2 * d - cx
            let expected = max(0, interference) * input.tabThickness * JawDesign.ribLength
            #expect(abs(try await overlapVolume(block, ribbed) - expected) < 1e-4, "column \(i)")
            #expect(try await overlapVolume(block, plain) < 1e-9, "column \(i)")
        }
        // At the defaults the first two columns grip and the last two do not
        #expect(sweep.clearances.x.map { ((2 * d - $0) * 100).rounded() / 100 } == [0.15, 0.05, -0.05, -0.15])
    }

    // MARK: The model

    @Test func `the sweep model has the blocks and the two jaws apart, on the bed, within 220 mm`() async throws {
        let parts = sweep.pieces()
        let blocks = try #require(try await measure(parts.blocks).bounds)
        let jaws = try #require(try await measure(parts.jaws).bounds)
        let all = try #require(try await measure(Union { parts.blocks; parts.jaws }).bounds)
        print("SIZE slot sweep: \(all.size.x) x \(all.size.y) x \(all.size.z)")
        #expect(all.size.x <= 220 && all.size.y <= 220)
        #expect(abs(all.minimum.z) < 1e-9 && all.minimum.x > -1e-9 && all.minimum.y > -1e-9)
        // The jaws are beside the blocks and apart from each other
        #expect(jaws.minimum.x >= blocks.maximum.x + SlotSweepDesign.spacing - 1e-6)
        #expect(try await solidVolumes(parts.jaws).count == 2)
        #expect(try await solidVolumes(parts.blocks).count == 12)
        #expect(try await overlapVolume(parts.blocks, parts.jaws) < 1e-9)
    }

    @Test func `the blocks are 3 mm apart in a grid of columns along X and rows along Y`() async throws {
        let w = sweep.blockWidth, len = sweep.blockLength, gap = SlotSweepDesign.spacing
        #expect(gap == 3)
        let b = try #require(try await measure(sweep.blocks()).bounds)
        #expect(abs(b.size.x - (4 * w + 3 * gap)) < 1e-6)
        #expect(abs(b.size.y - (3 * len + 2 * gap)) < 1e-6)
        let origin = sweep.blockOrigin(column: 2, row: 1)
        #expect(abs(origin.x - 2 * (w + gap)) < 1e-9 && abs(origin.y - (len + gap)) < 1e-9)
        // The gap between two neighbor blocks is empty
        let between = box(Interval(w + 0.01, w + gap - 0.01), Interval(0, len), Interval(0, 10))
        #expect(try await measure(Intersection { sweep.blocks(); between }).volume < 1e-9)
    }

    @Test func `the colored sweep names its materials`() async throws {
        #expect(try await partNames(sweep.colored()) == ["Slot blocks (PETG)", "Test jaws (PLA)"])
    }

    @Test func `the jaw marks stay on the bar face, away from the tab`() async throws {
        let jaw = sweep.jaw
        let bar = Interval(0, jaw.barZ.length)
        for ribbed in [true, false] {
            let b = try #require(try await measure(sweep.jawMark(ribbed: ribbed)).bounds)
            #expect(b.minimum.y >= bar.lower + 0.8 - 1e-6 && b.maximum.y <= bar.upper - 0.8 + 1e-6, "\(ribbed)")
            #expect(b.minimum.x >= 0.8 - 1e-6 && b.maximum.x <= SlotSweepDesign.jawWidth - 0.8 + 1e-6, "\(ribbed)")
            #expect(b.maximum.z <= layout.backboneThickness + SlotSweepDesign.labelHeight + 1e-6)
            #expect(b.minimum.z < layout.backboneThickness)
        }
        #expect(SlotSweepDesign.jawMarkText(ribbed: true) == "RIB" && SlotSweepDesign.jawMarkText(ribbed: false) == "PLAIN")
    }

    // MARK: Print time

    @Test func `each piece prints in under 25 minutes and the whole sweep in under 90`() async throws {
        var total = 0.0
        for i in sweep.clearances.x.indices {
            for j in sweep.clearances.y.indices {
                let minutes = try await printMinutes(sweep.block(column: i, row: j))
                #expect(minutes < 25, "block \(i) \(j)")
                total += minutes
            }
        }
        let blocks = total
        for ribbed in [true, false] {
            let minutes = try await printMinutes(Union {
                ribbed ? sweep.ribbedJaw() : sweep.plainJaw()
                sweep.jawMark(ribbed: ribbed)
            })
            print("PRINT TIME slot sweep \(ribbed ? "ribbed" : "plain") jaw: \(minutes) min")
            #expect(minutes < 25)
            total += minutes
        }
        print("PRINT TIME slot sweep: one block \(blocks / 12) min, blocks \(blocks) min, total \(total) min")
        #expect(total < 90)
    }

    // MARK: Documents

    @Test func `the README and the redesign spec describe the sweep without em dashes`() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        for path in ["README.md", "docs/superpowers/specs/2026-12-10-holder-redesign-design.md"] {
            let text = try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
            #expect(text.contains("Test: slot sweep"), "\(path)")
            for label in ["Slot sweep start", "Slot sweep step", "Slot sweep columns", "Slot sweep rows"] {
                #expect(text.contains(label), "\(path) \(label)")
            }
            #expect(text.contains("0.15 to 0.45 mm") && text.contains("0.15 to 0.35 mm"), "\(path)")
            #expect(text.contains("twice the Retention depth less the X clearance")
                    || text.contains("twice the `Retention depth`\nless the X clearance"), "\(path)")
            #expect(text.contains("RIB") && text.contains("PLAIN"), "\(path)")
            #expect(!text.contains("\u{2014}"), "\(path)")
        }
    }

    // MARK: Viewing

    /// Writes the sweep and a tab seated in a block as 3MF files for the viewer when
    /// `SPRUE_RENDER_DIR` is set.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil))
    func `write the slot sweep for viewing`() async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        let sweep = self.sweep
        let model = try await ModelFileGenerator.build(named: "slot sweep") { sweep.colored() }
        try await model.write(to: directory.appending(path: "slot sweep.3mf"))
        let seated = try await ModelFileGenerator.build(named: "sweep tab seated") {
            sweep.block(column: 0, row: 0).inPart(name: "Block", color: .orange)
            sweep.seatedJaw(ribbed: true, column: 0, row: 0).inPart(name: "Ribbed jaw", color: .lightGray)
        }
        try await seated.write(to: directory.appending(path: "sweep tab seated.3mf"))
        // The same, clipped close around the slot below the bar, for a close section
        let clip = box(sweep.slotX(column: 0).expanded(by: 1), sweep.slotY(row: 0).expanded(by: 1),
                       Interval(0, sweep.blockHeight))
        let close = try await ModelFileGenerator.build(named: "sweep tab close") {
            sweep.block(column: 0, row: 0).intersecting { clip }.inPart(name: "Block", color: .orange)
            sweep.seatedJaw(ribbed: true, column: 0, row: 0).intersecting { clip }.inPart(name: "Ribbed jaw", color: .lightGray)
        }
        try await close.write(to: directory.appending(path: "sweep tab close.3mf"))
    }
}
