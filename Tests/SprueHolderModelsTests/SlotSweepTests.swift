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
        #expect(d.slotSweepStart == 0.20 && d.slotSweepStep == 0.05 && d.slotSweepHoles == 7)
        #expect(SprueHolderLimits.slotSweepStart == 0.05...0.6)
        #expect(SprueHolderLimits.slotSweepStep == 0.02...0.2)
        #expect(SprueHolderLimits.slotSweepHoles == 1...12)
    }

    @Test func `the sweep inputs are validated into their limits`() {
        var low = SprueHolderInput.defaults
        low.slotSweepStart = 0
        low.slotSweepStep = 0
        low.slotSweepHoles = 0
        let l = low.validated()
        #expect(l.slotSweepStart == 0.05 && l.slotSweepStep == 0.02 && l.slotSweepHoles == 1)
        var high = SprueHolderInput.defaults
        high.slotSweepStart = 2
        high.slotSweepStep = 1
        high.slotSweepHoles = 20
        let h = high.validated()
        #expect(h.slotSweepStart == 0.6 && h.slotSweepStep == 0.2 && h.slotSweepHoles == 12)
        // The largest hole may pass the Slot clearance range (it is a test), and the smallest is at least 0.05 mm
        let largest = SlotSweepDesign(high).clearances
        #expect(largest.last! > SprueHolderLimits.slotClearance.upperBound)
        #expect(SlotSweepDesign(low).clearances.allSatisfy { $0 >= 0.05 })
        // Control: the defaults pass unchanged
        let d = SprueHolderInput.defaults.validated()
        #expect(d.slotSweepStart == 0.20 && d.slotSweepStep == 0.05 && d.slotSweepHoles == 7)
    }

    @Test func `the clearances are the start plus the index times the step`() {
        #expect(sweep.clearances == [0.20, 0.25, 0.30, 0.35, 0.40, 0.45, 0.50])
        var other = SprueHolderInput.defaults
        other.slotSweepStart = 0.1
        other.slotSweepStep = 0.03
        other.slotSweepHoles = 4
        let s = SlotSweepDesign(other)
        #expect(s.clearances.count == 4)
        for (i, c) in s.clearances.enumerated() { #expect(abs(c - (0.1 + Double(i) * 0.03)) < 1e-9) }
        // Control: the default Slot clearance is one of the default holes, not the first
        #expect(sweep.clearances.contains(input.slotClearance) && sweep.clearances[0] != input.slotClearance)
    }

    // MARK: The plate

    @Test func `the plate is one part with one hole per clearance`() async throws {
        #expect(try await solidVolumes(sweep.fused()).count == 1)
        // The body is the plate less the holes, measured below the labels
        for s in [sweep, SlotSweepDesign({ var i = SprueHolderInput.defaults; i.slotSweepHoles = 2; return i }())] {
            let size = s.plateSize
            let probe = box(Interval(0, size.x), Interval(0, size.y), Interval(0, s.plateHeight))
            let body = try await measure(Intersection { s.fused(); probe }).volume
            let holes = s.clearances.indices.map { s.holeX($0).length * s.holeY($0).length }.reduce(0, +)
            #expect(abs(body - (size.x * size.y - holes) * s.plateHeight) < 1e-3, "\(s.clearances.count)")
        }
        // Control: a different count changes the number of holes, not the number of parts
        #expect(try await solidVolumes(SlotSweepDesign({ var i = SprueHolderInput.defaults; i.slotSweepHoles = 1; return i }()).fused()).count == 1)
    }

    @Test func `the holes are the real slot of each clearance in X and in Y`() {
        for (i, c) in sweep.clearances.enumerated() {
            #expect(abs(sweep.holeX(i).length - (input.tabWidth + c)) < 1e-9, "hole \(i)")
            #expect(abs(sweep.holeY(i).length - (input.tabThickness + c)) < 1e-9, "hole \(i)")
            // The same sizes as the slots of the real base with this Slot clearance, where it is in range
            guard SprueHolderLimits.slotClearance.contains(c) else { continue }
            var real = SprueHolderInput.defaults
            real.slotClearance = c
            let layout = SprueHolderLayout(real)
            #expect(abs(sweep.holeX(i).length - layout.slotX(slot: 0).length) < 1e-9, "hole \(i)")
            #expect(abs(sweep.holeY(i).length - layout.slotY(of: .a).length) < 1e-9, "hole \(i)")
        }
        // Control: a hole is larger than the tab in both directions
        #expect(sweep.holeX(0).length > input.tabWidth && sweep.holeY(0).length > input.tabThickness)
    }

    @Test func `the holes lie in one row along X at the pitch`() {
        let n = sweep.clearances.count
        #expect(n == 7)
        for i in 0..<n {
            #expect(abs(sweep.holeY(i).center - sweep.rowY) < 1e-9, "hole \(i)")
            #expect(abs(sweep.holeX(i).center - (SlotSweepDesign.wall / 2 + (Double(i) + 0.5) * sweep.pitch)) < 1e-9)
        }
        for i in 1..<n { #expect(abs(sweep.holeX(i).center - sweep.holeX(i - 1).center - sweep.pitch) < 1e-9) }
        // The pitch is the widest hole plus the wall, and at least the label room plus 1 mm
        #expect(abs(sweep.pitch - (input.tabWidth + sweep.clearances.last! + SlotSweepDesign.wall)) < 1e-9)
        #expect(sweep.pitch >= SlotSweepDesign.labelMinimumWidth + SlotSweepDesign.labelSpacing)
        var narrow = SprueHolderInput.defaults
        narrow.tabWidth = 4
        narrow.slotSweepStart = 0.05
        let s = SlotSweepDesign(narrow)
        #expect(abs(s.pitch - (SlotSweepDesign.labelMinimumWidth + SlotSweepDesign.labelSpacing)) < 1e-9)
        // Control: the holes grow from left to right
        #expect(sweep.holeX(n - 1).length > sweep.holeX(0).length)
    }

    @Test func `the plate is the arm height with the holes through it`() async throws {
        #expect(sweep.plateHeight == input.height)
        let h = sweep.plateHeight
        for i in sweep.clearances.indices {
            let x = sweep.holeX(i), y = sweep.holeY(i)
            #expect(try await measure(Intersection { sweep.fused(); box(x, y, Interval(-1, h + 1)) }).volume < 1e-9, "hole \(i)")
            let grown = box(x.expanded(by: 0.01), y.expanded(by: 0.01), Interval(0, h))
            #expect(try await measure(Intersection { sweep.fused(); grown }).volume > 0.01, "hole \(i)")
        }
        let b = try #require(try await measure(sweep.fused()).bounds)
        #expect(abs(b.minimum.x) < 1e-9 && abs(b.minimum.y) < 1e-9 && abs(b.minimum.z) < 1e-9)
        #expect(abs(b.size.x - sweep.plateSize.x) < 1e-6 && abs(b.size.y - sweep.plateSize.y) < 1e-6)
        // The labels rise above the top face, by less than 0.6 mm
        #expect(b.maximum.z > h + 0.1 && b.maximum.z < h + 0.6)
    }

    @Test func `the holes keep 3 mm of wall from each other and from the plate edge`() {
        let wall = SlotSweepDesign.wall
        #expect(wall == 3)
        for s in [sweep, SlotSweepDesign(Self.largest)] {
            let size = s.plateSize
            let xs = s.clearances.indices.map { s.holeX($0) }, ys = s.clearances.indices.map { s.holeY($0) }
            for i in xs.indices.dropFirst() { #expect(xs[i].lower - xs[i - 1].upper >= wall - 1e-9, "hole \(i)") }
            #expect(xs.first!.lower >= wall - 1e-9 && size.x - xs.last!.upper >= wall - 1e-9)
            for y in ys {
                #expect(y.lower >= wall - 1e-9)
                // Behind the holes the margin holds the labels, and is more than the wall
                let back = size.y - y.upper
                #expect(back >= wall && back >= SlotSweepDesign.labelGap + SlotSweepDesign.labelDepth - 1e-9)
            }
        }
    }

    /// The largest sweep the limits allow, at the default tab.
    static var largest: SprueHolderInput {
        var big = SprueHolderInput.defaults
        big.slotSweepStart = 0.6
        big.slotSweepStep = 0.2
        big.slotSweepHoles = 12
        return big
    }

    @Test func `the plate fits 220 mm at the defaults and at the largest settings`() {
        let s = sweep.plateSize
        print("PLATE slot sweep defaults: \(s.x) x \(s.y) x \(sweep.plateHeight) mm")
        #expect(s.x <= 220 && s.y <= 220)
        let big = SlotSweepDesign(Self.largest)
        let b = big.plateSize
        print("PLATE slot sweep largest: \(b.x) x \(b.y) mm, clearances \(big.clearances.first!) to \(big.clearances.last!)")
        #expect(b.x <= 220 && b.y <= 220, "\(b)")
        // Control: the largest plate is larger than the default one
        #expect(b.x > s.x)
    }

    @Test func `each label names its clearance with two decimals`() {
        #expect(sweep.labelText(0) == "0.20")
        #expect(sweep.labelText(3) == "0.35")
        #expect(sweep.labelText(6) == "0.50")
        #expect(sweep.clearances.indices.map { sweep.labelText($0) } == ["0.20", "0.25", "0.30", "0.35", "0.40", "0.45", "0.50"])
        // Control: no x or y prefix
        #expect(!sweep.labelText(1).contains("x") && !sweep.labelText(1).contains("y"))
    }

    @Test func `one label per hole behind it, on the plate, clear of the holes and of each other`() async throws {
        for s in [sweep, SlotSweepDesign(Self.largest)] {
            let size = s.plateSize
            let labels = s.clearances.indices.map { s.label($0) }
            #expect(labels.count == s.clearances.count)
            var boxes: [BoundingBox3D] = []
            for (i, geometry) in labels.enumerated() {
                let region = s.labelRegion(i)
                let b = try #require(try await measure(geometry).bounds)
                boxes.append(b)
                #expect(b.minimum.x >= region.x.lower - 1e-6 && b.maximum.x <= region.x.upper + 1e-6, "\(i)")
                #expect(b.minimum.y >= region.y.lower - 1e-6 && b.maximum.y <= region.y.upper + 1e-6, "\(i)")
                #expect(b.maximum.z <= s.plateHeight + SlotSweepDesign.labelHeight + 1e-6)
                #expect(b.minimum.z < s.plateHeight, "the label fuses with the top face")
                // On the plate, at least 0.8 mm from its edge
                #expect(b.minimum.x >= SlotSweepDesign.labelMargin - 1e-6 && b.maximum.x <= size.x - SlotSweepDesign.labelMargin + 1e-6)
                #expect(b.minimum.y >= SlotSweepDesign.labelMargin - 1e-6 && b.maximum.y <= size.y - SlotSweepDesign.labelMargin + 1e-6)
                // Behind its own hole, reading along X: wider than tall
                #expect(b.minimum.y > s.holeY(i).upper && b.size.x > b.size.y, "\(i)")
                #expect(b.minimum.x < s.holeX(i).center && b.maximum.x > s.holeX(i).center, "\(i)")
                // As large as it fits: it fills its region in one direction, at least 2 mm high
                let fill = max(b.size.x / region.x.length, b.size.y / region.y.length)
                #expect(fill > 0.95 && b.size.y >= 2, "\(i) \(fill) \(b.size)")
                // Not over any hole, with 1 mm to spare
                for j in s.clearances.indices {
                    let hole = box(s.holeX(j).expanded(by: 1), s.holeY(j).expanded(by: 1),
                                   Interval(s.plateHeight - 1, s.plateHeight + 1))
                    #expect(try await overlapVolume(geometry, hole) < 1e-9, "\(i) \(j)")
                }
            }
            // Adjacent labels keep at least 1 mm apart
            for i in boxes.indices.dropFirst() {
                #expect(boxes[i].minimum.x - boxes[i - 1].maximum.x >= SlotSweepDesign.labelSpacing - 1e-6, "\(i)")
            }
        }
        #expect(SlotSweepDesign.labelSpacing >= 1 && SlotSweepDesign.labelGap >= 1)
        // Control: a label region is not empty
        #expect(sweep.labelRegion(0).x.length >= SlotSweepDesign.labelMinimumWidth && sweep.labelRegion(0).y.length > 2)
    }

    @Test func `the labels use the default label weight`() {
        // The page has no weight setting on this tab, so the input keeps the default
        #expect(sweep.input.labelWeight == SprueHolderInput.defaults.labelWeight)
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
        tight.slotSweepHoles = 2
        for s in [SlotSweepDesign(tight), sweep] {
            let plate = s.fused()
            for i in s.clearances.indices {
                #expect(try await overlapVolume(plate, s.seatedJaw(i)) < 1e-9, "hole \(i)")
                // The tab fits the hole with half the clearance free on each side
                let x = s.holeX(i), y = s.holeY(i)
                #expect(abs(x.length - input.tabWidth - s.clearances[i]) < 1e-9 && abs(y.length - input.tabThickness - s.clearances[i]) < 1e-9)
            }
        }
        // Control: moved by the clearance along X or Y, the tab meets the hole wall
        for moved in [sweep.seatedJaw(0).translated(x: sweep.clearances[0]), sweep.seatedJaw(0).translated(y: sweep.clearances[0])] {
            #expect(try await overlapVolume(sweep.fused(), moved) > 1e-3)
        }
    }

    // MARK: The model

    @Test func `the sweep model is only the plate on the bed`() async throws {
        let plate = try #require(try await measure(sweep.fused()).bounds)
        let shown = try #require(try await measure(sweep.colored()).bounds)
        print("SIZE slot sweep: \(shown.size.x) x \(shown.size.y) x \(shown.size.z)")
        #expect(shown.size.x <= 220 && shown.size.y <= 220)
        #expect(abs(shown.minimum.z) < 1e-9 && shown.minimum.x > -1e-9 && shown.minimum.y > -1e-9)
        #expect(abs(shown.size.x - plate.size.x) < 1e-6 && abs(shown.size.y - plate.size.y) < 1e-6)
        #expect(try await solidVolumes(sweep.fused()).count == 1)
    }

    @Test func `the plate has no labels and the labels rest on its top`() async throws {
        let plate = try #require(try await measure(sweep.plate()).bounds)
        let labels = try #require(try await measure(sweep.labels()).bounds)
        #expect(abs(plate.maximum.z - sweep.plateHeight) < 1e-9)
        #expect(abs(labels.minimum.z - sweep.plateHeight) < 1e-9)
        #expect(abs(labels.size.z - SlotSweepDesign.labelHeight) < 1e-9)
        #expect(try await overlapVolume(sweep.plate(), sweep.labels()) < 1e-9)
    }

    @Test func `the jaw model is the one plain test jaw on the bed`() async throws {
        let jaw = sweep.testJaw()
        let shown = try #require(try await measure(sweep.coloredJaw()).bounds)
        print("SIZE test jaw: \(shown.size.x) x \(shown.size.y) x \(shown.size.z)")
        #expect(abs(shown.minimum.z) < 1e-9 && shown.minimum.x > -1e-9 && shown.minimum.y > -1e-9)
        #expect(abs(shown.size.x - SlotSweepDesign.jawWidth) < 1e-6)
        #expect(try await solidVolumes(jaw).count == 1)
        #expect(abs(try await measure(sweep.coloredJaw()).volume - (try await measure(jaw).volume)) < 1e-6)
    }

    @Test func `the colored models name their materials`() async throws {
        #expect(try await partNames(sweep.colored()) == ["Slot labels", "Slot plate"])
        var off = SprueHolderInput.defaults
        off.multiMaterial = false
        #expect(try await partNames(SlotSweepDesign(off).colored()) == ["Slot plate"])
        #expect(try await partNames(sweep.coloredJaw()) == ["Test jaw (PLA)"])
    }

    // MARK: Print time

    @Test func `the plate prints in about 15 minutes and the jaw in under 25`() async throws {
        let plate = try await printMinutes(sweep.fused())
        print("PRINT TIME slot sweep plate: \(plate) min")
        #expect(plate <= 15)
        let jaw = try await printMinutes(sweep.testJaw())
        print("PRINT TIME slot sweep test jaw: \(jaw) min")
        #expect(jaw < 25)
        // Control: the largest sweep takes longer than the default one
        #expect(try await printMinutes(SlotSweepDesign(Self.largest).fused()) > plate)
    }

    // MARK: Documents

    @Test func `the README and the redesign spec describe the sweep without em dashes`() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        for path in ["README.md", "docs/superpowers/specs/2026-12-10-holder-redesign-design.md"] {
            let text = try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
            #expect(text.contains("Test: slot sweep"), "\(path)")
            for label in ["Slot sweep start", "Slot sweep step", "Slot sweep holes"] {
                #expect(text.contains(label), "\(path) \(label)")
            }
            #expect(text.contains("one row of 7 holes") && text.contains("0.20 to 0.50 mm in 0.05 mm steps"), "\(path)")
            // The plate size the documents give is the default plate
            let size = sweep.plateSize
            #expect(text.contains("\(SVG.num(size.x)) by \(SVG.num(size.y)) mm"), "\(path)")
            #expect(text.contains("Test: jaw tab's jaw slides into by hand and holds without rattling"), "\(path)")
            for gone in ["Slot sweep rows", "Slot sweep columns", "x0.35", "y0.30", "grid of through holes", "grid of labelled through holes"] {
                #expect(!text.contains(gone), "\(path) \(gone)")
            }
            #expect(text.contains("plain test jaw"), "\(path)")
            #expect(text.contains("Test: jaw"), "\(path)")
            #expect(!text.contains("Slot sweep jaws"), "\(path)")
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
        let model = try await ModelFileGenerator.build(named: "slot sweep") { sweep.colored() }
        try await model.write(to: directory.appending(path: "slot sweep.3mf"))
        var single = SprueHolderInput.defaults
        single.multiMaterial = false
        let fusedSweep = SlotSweepDesign(single)
        let fusedModel = try await ModelFileGenerator.build(named: "slot sweep fused") { fusedSweep.colored() }
        try await fusedModel.write(to: directory.appending(path: "slot sweep fused.3mf"))
        let jawModel = try await ModelFileGenerator.build(named: "test jaw") { sweep.coloredJaw() }
        try await jawModel.write(to: directory.appending(path: "test jaw.3mf"))
        let seated = try await ModelFileGenerator.build(named: "sweep tab seated") {
            sweep.fused().inPart(name: "Plate", color: .orange)
            sweep.seatedJaw(0).inPart(name: "Test jaw", color: .lightGray)
        }
        try await seated.write(to: directory.appending(path: "sweep tab seated.3mf"))
        // The same, clipped close around the slot below the bar, for a close section
        let clip = box(sweep.holeX(0).expanded(by: 1), sweep.holeY(0).expanded(by: 1),
                       Interval(0, sweep.plateHeight))
        let close = try await ModelFileGenerator.build(named: "sweep tab close") {
            sweep.fused().intersecting { clip }.inPart(name: "Plate", color: .orange)
            sweep.seatedJaw(0).intersecting { clip }.inPart(name: "Test jaw", color: .lightGray)
        }
        try await close.write(to: directory.appending(path: "sweep tab close.3mf"))
    }
}
