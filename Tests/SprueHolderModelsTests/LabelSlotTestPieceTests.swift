import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The Test: label slots model (`LabelSlotTestDesign`): the PETG spine section with one label slot
/// per clearance, the raised clearance labels and the test label, its parts, its fit and its
/// documents.
struct LabelSlotTestPieceTests {
    typealias L = SprueHolderLimits
    let piece = LabelSlotTestDesign(SprueHolderInput.defaults)

    static func piece(start: Double, step: Double, slots: Int, multiMaterial: Bool = true) -> LabelSlotTestDesign {
        var i = SprueHolderInput.defaults
        i.labelSlotSweepStart = start
        i.labelSlotSweepStep = step
        i.labelSlotSweepSlots = slots
        i.multiMaterial = multiMaterial
        return LabelSlotTestDesign(i)
    }

    /// The largest sweep the limits allow.
    static var largest: LabelSlotTestDesign { piece(start: 0.6, step: 0.2, slots: 12) }

    // MARK: Inputs and layout

    @Test func `the sweep settings have their defaults and limits and are validated into them`() {
        let d = SprueHolderInput.defaults
        #expect(d.labelSlotSweepStart == 0.20 && d.labelSlotSweepStep == 0.05 && d.labelSlotSweepSlots == 7)
        #expect(L.labelSlotSweepStart == 0.05...0.6 && L.labelSlotSweepStep == 0.02...0.2 && L.labelSlotSweepSlots == 1...12)
        let low = Self.piece(start: 0, step: 0, slots: 0).input, high = Self.piece(start: 2, step: 1, slots: 40).input
        #expect(low.labelSlotSweepStart == 0.05 && low.labelSlotSweepStep == 0.02 && low.labelSlotSweepSlots == 1)
        #expect(high.labelSlotSweepStart == 0.6 && high.labelSlotSweepStep == 0.2 && high.labelSlotSweepSlots == 12)
    }

    @Test func `the slots step from the start by the step, 12 mm apart, on a 96 mm section`() {
        #expect(piece.clearances == [0.20, 0.25, 0.30, 0.35, 0.40, 0.45, 0.50])
        #expect(piece.clearances.indices.map(piece.labelText) == ["0.20", "0.25", "0.30", "0.35", "0.40", "0.45", "0.50"])
        #expect(piece.pitch == 12 && piece.length == 96)
        #expect(piece.clearances.indices.map(piece.slotCenter) == [12, 24, 36, 48, 60, 72, 84])
        let other = Self.piece(start: 0.1, step: 0.03, slots: 4)
        #expect(other.clearances.count == 4 && other.length == 4 * 12 + 12)
        for (i, c) in other.clearances.enumerated() { #expect(abs(c - (0.1 + Double(i) * 0.03)) < 1e-9) }
        // The default Label clearance, the fit the sweep found good, is its second slot, not the first
        let standard = SprueHolderInput.defaults.labelClearance
        #expect(piece.clearances[1] == standard && piece.clearances[0] != standard && piece.labelText(1) == "0.25")
        // The section is the default pad, from the back of the spine to the pad front, crest high
        let layout = SprueHolderLayout(.defaults)
        #expect(piece.depth == layout.padFront(of: .a) && piece.height == layout.crestZ)
    }

    @Test func `every groove keeps at least 2.5 mm of wall from its neighbors and from the ends`() {
        for p in [piece, Self.largest, Self.piece(start: 0.05, step: 0.02, slots: 1)] {
            let widths = p.slots.map(\.floorWidth)
            for i in p.clearances.indices.dropFirst() {
                let wall = p.slotCenter(i) - widths[i] / 2 - (p.slotCenter(i - 1) + widths[i - 1] / 2)
                #expect(wall >= LabelSlotTestDesign.wall - 1e-9, "\(p.clearances[i]): \(wall)")
            }
            #expect(p.slotCenter(0) - widths[0] / 2 >= LabelSlotTestDesign.wall)
            #expect(p.length - p.slotCenter(p.clearances.count - 1) - widths.last! / 2 >= LabelSlotTestDesign.wall)
        }
        // The widest sweep widens the pitch
        #expect(Self.largest.pitch > 12 && Self.largest.clearances.last! > L.labelClearance.upperBound)
        print("LABEL SLOTS largest sweep: \(Self.largest.clearances.first!) to \(Self.largest.clearances.last!), pitch \(Self.largest.pitch), length \(Self.largest.length) mm")
    }

    // MARK: The section

    @Test func `the section is one PETG solid on the bed with a groove at every slot`() async throws {
        let core = piece.core()
        #expect(try await solidVolumes(core).count == 1)
        let b = try #require(try await measure(core).bounds)
        #expect(abs(b.minimum.z) < 1e-9 && abs(b.minimum.x) < 1e-9 && abs(b.minimum.y) < 1e-9)
        #expect(abs(b.size.x - 96) < 1e-6 && abs(b.size.y - piece.depth) < 1e-6 && abs(b.size.z - piece.height) < 1e-6)
        print("SIZE label slots section: \(b.size.x) x \(b.size.y) x \(b.size.z) mm")
        for (i, slot) in piece.slots.enumerated() {
            let x = piece.slotCenter(i)
            // Empty in front of the floor, solid behind it and under the ledge
            #expect(try await PadStyleTests.probe(core, x: x, y: slot.floorY - 0.02, z: 5) < 1e-12, "\(i)")
            #expect(try await PadStyleTests.probe(core, x: x, y: slot.floorY + 0.02, z: 5) > 0, "\(i)")
            #expect(try await PadStyleTests.probe(core, x: x, y: 1.5, z: 0.98) > 0, "\(i)")
        }
        // No skin: the section follows the rear curve itself
        let blank = try await measure(piece.blank()).volume
        let area = try await measure(LabelSlots.alongX(Polygon(piece.section.map { Vector2D($0.y, $0.z) }), over: Interval(0, 1))).volume
        #expect(abs(blank - area * 96) < 1e-3)
    }

    @Test func `the overhangs of the section are the groove and dimple faces, within 45 degrees of vertical`() async throws {
        let triangles = try await MeshReader.triangles(of: piece.core())
        var worst = 0.0
        for t in triangles where t.normal.z < -1e-6 && t.area > 1e-8 {
            if [t.a, t.b, t.c].allSatisfy({ abs($0.z) < 1e-6 }) { continue }
            worst = max(worst, asin(min(1, -t.normal.z)) * 180 / .pi)
        }
        print("OVERHANG label slots section: the steepest downward face is \(worst) degrees past vertical")
        #expect(worst <= 45, "\(worst)")
    }

    // MARK: The clearance labels

    @Test func `one raised label per slot on the crest, clear of the grooves and of each other`() async throws {
        let crest = piece.height
        var boxes: [BoundingBox3D] = []
        let labels = piece.labels()
        for i in piece.clearances.indices {
            let region = piece.labelRegion(i)
            let one = Intersection { labels; box(Interval(center: piece.slotCenter(i), length: piece.pitch), Interval(-1, 40), Interval(-1, 20)) }
            let b = try #require(try await measure(one).bounds)
            boxes.append(b)
            #expect(b.minimum.x >= region.x.lower - 1e-6 && b.maximum.x <= region.x.upper + 1e-6, "\(i)")
            #expect(b.minimum.y >= region.y.lower - 1e-6 && b.maximum.y <= region.y.upper + 1e-6, "\(i)")
            // Raised 0.4 above the crest top, starting on the crest surface
            #expect(abs(b.maximum.z - crest - 0.4) < 1e-6 && b.minimum.z > crest - 0.3, "\(i): \(b)")
            // Over its slot, reading along X, and far from the groove, which ends at the floor
            #expect(b.minimum.x < piece.slotCenter(i) && b.maximum.x > piece.slotCenter(i) && b.size.x > b.size.y)
            #expect(b.minimum.y > piece.slots[i].floorY + 5)
        }
        for i in boxes.indices.dropFirst() {
            #expect(boxes[i].minimum.x - boxes[i - 1].maximum.x >= LabelSlotTestDesign.labelSpacing - 1e-6)
        }
        #expect(try await overlapVolume(labels, piece.core()) < 1e-6)
        #expect(try await solidVolumes(piece.fused()).count == 1)
        let lowest = try #require(try await measure(labels).bounds).minimum.z
        print("LABEL SLOTS clearance labels: lowest point \(lowest) mm, crest \(crest) mm")
    }

    // MARK: The test label in the slots

    @Test(arguments: [0.05, 0.2, 0.35, 0.5, 0.6])
    func `a seated test label overlaps nothing and stands on the ledge`(_ c: Double) async throws {
        let p = Self.piece(start: c, step: 0.05, slots: 1)
        let core = p.core()
        let seated = p.seatedLabel(0)
        let label = Union { seated.body; seated.text }
        let overlap = try await overlapVolume(label, core)
        print(String(format: "FIT clearance %.2f: seated overlap %.2e mm^3, bump gap %.3f mm, interference while sliding %.3f mm", c, overlap, c / 2, LabelSlots.insertionInterference(clearance: c)))
        #expect(overlap < 1e-6, "\(c): \(overlap)")
        // On the ledge: 0.01 lower it meets the core
        #expect(try await overlapVolume(label.translated(z: -0.01), core) > 1e-4)
        // The back gap: moved 0.17 toward the base the label still clears the core, 0.19 it does not
        if c >= 0.35 {
            #expect(try await overlapVolume(label.translated(y: 0.17), core) < 1e-6)
            #expect(try await overlapVolume(label.translated(y: 0.19), core) > 1e-4)
        }
        // Lifted 3 mm, with the tip pressed to the floor, the bumps press into the plain flanks
        // up to a clearance of about 0.51
        let lifted = try await overlapVolume(label.translated(y: min(c / 2, L.labelBackGap) - 0.002, z: 3), core)
        if LabelSlots.insertionInterference(clearance: c) > 0.01 {
            #expect(lifted > 1e-5, "\(c): \(lifted)")
        } else if LabelSlots.insertionInterference(clearance: c) < -0.005 {
            #expect(lifted < 1e-6, "\(c): \(lifted)")
        }
    }

    // MARK: The model

    @Test func `the model has the section, its labels and the test label as named, colored parts`() async throws {
        let on = try await MultiMaterialTests.partInfos(of: piece.colored())
        let d = SprueHolderInput.defaults
        #expect(on.keys.sorted() == ["Label slot core", "Label slot text", "Test label", "Test label text"])
        #expect(on["Label slot core"]?.material == .plain(d.coreColor) && on["Label slot text"]?.material == .plain(d.backboneColor))
        #expect(on["Test label"]?.material == .plain(d.backboneColor) && on["Test label text"]?.material == .plain(d.faceColor))
        for (name, part) in on where name != "Label slot text" { #expect(part.solids == 1 && 3 * part.triangles == 2 * part.edges, "\(name)") }
        // The clearance labels are one solid per glyph
        #expect(try #require(on["Label slot text"]).solids >= piece.clearances.count * 3)
        // The lowest points: the section on the bed, its labels at the crest, so a slicer keeps them
        // as one object; the test label and its text fill both on the bed
        let lows = on.mapValues { $0.bounds!.minimum.z }
        print("LOWEST POINTS label slots: \(lows.sorted { $0.key < $1.key })")
        #expect(abs(lows["Label slot core"]!) < 1e-9 && lows["Label slot text"]! > piece.height - 0.3)
        #expect(abs(lows["Test label"]!) < 1e-6 && abs(lows["Test label text"]!) < 1e-6)
        // The test label lies beside the section, in front of the pad front, on the bed
        let label = try #require(on["Test label"]?.bounds)
        #expect(label.minimum.y >= piece.depth + LabelSlotTestDesign.testLabelGap - 1e-6 && abs(label.center.x - 48) < 1e-6)
        #expect(abs(label.size.x - 14) < 1e-6 && abs(label.size.y - 13.74) < 0.01 && abs(label.size.z - 6.62) < 0.01)
        // Off: the section and its labels fused, and the test label with open cavities
        let off = try await MultiMaterialTests.partInfos(of: Self.piece(start: 0.2, step: 0.05, slots: 7, multiMaterial: false).colored())
        #expect(off.keys.sorted() == ["Label slot section", "Test label"])
        #expect(off["Label slot section"]?.material == .plain(d.coreColor) && off["Test label"]?.material == .plain(d.backboneColor))
        let section = try #require(off["Label slot section"]), core = try #require(on["Label slot core"]), text = try #require(on["Label slot text"])
        #expect(section.solids == 1 && abs(section.volume - core.volume - text.volume) < 1e-3)
        #expect(abs(try #require(off["Test label"]).volume - (try #require(on["Test label"]).volume)) < 1e-6)
        // Exported, each part is one object
        let file = try await ModelFileGenerator.build(named: "Test: label slots") { piece.colored() }
        let package = try MultiMaterialTests.objects(in: try await file.data())
        #expect(package.objects.filter(\.mesh).map(\.name).sorted() == on.keys.sorted())
        // The Multi-material help names the parts of this tab
        let help = try #require(HelpCatalog.entries.first { $0.label == "Multi-material" }).text
        for name in ["Label slot core", "Label slot text", "Test label text", "Label slot section"] {
            #expect(help.contains(name), "\(name)")
        }
        // The whole bed: the section and the label beside it
        print("SIZE label slots bed: \(piece.length) x \(label.maximum.y) mm")
    }

    @Test func `the piece prints in about an hour and the test label in under 7 minutes`() async throws {
        let section = try await measure(piece.fused()).volume / 6 / 60
        let label = try await measure(piece.testLabel.fused()).volume / 6 / 60
        print("PRINT TIME label slots section: \(section) min, test label: \(label) min (solid at 6 mm^3/s)")
        #expect(section < 70 && label < 7)
    }

    @Test func `the section with its grooves and labels builds within the budget`() async throws {
        var volume = 0.0
        let elapsed = try await ContinuousClock().measure {
            volume = try await ModelFileGenerator.evaluate { e in
                await e.measurements(of: piece.colored()).volume
            }
        }
        let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
        print("BUILD TIME Test: label slots: \(seconds) s")
        #expect(volume > 0 && seconds < BuildTimeTests.budget)
    }

    // MARK: Documents

    @Test func `the README and the labels spec describe the test piece without em dashes`() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        for path in ["README.md", "docs/superpowers/specs/2026-12-14-sprue-labels-design.md"] {
            let text = try String(contentsOf: root.appending(path: path), encoding: .utf8)
            #expect(text.contains("Test: label slots"), "\(path)")
            for label in ["Label slot sweep start", "Label slot sweep step", "Label slot sweep slots"] {
                #expect(text.contains(label), "\(path) \(label)")
            }
            #expect(text.contains("7 slots from 0.20 to 0.50 mm in 0.05 mm steps") && text.contains("12 mm"), "\(path)")
            #expect(text.contains("Label slot core") && text.contains("Test label text"), "\(path)")
            #expect(!text.contains("\u{2014}"), "\(path)")
        }
    }

    // MARK: Viewing

    /// Writes the model, a test label seated in the middle slot and the label alone for the viewer
    /// when `SPRUE_RENDER_DIR` is set.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil))
    func `write the label slots for viewing`() async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        let piece = self.piece
        try await ModelFileGenerator.build(named: "label slots") { piece.colored() }
            .write(to: directory.appending(path: "label slots.3mf"))
        let seated = piece.seatedLabel(3)
        try await ModelFileGenerator.build(named: "label seated") {
            piece.core().inPart(name: "Core", color: piece.input.coreColor)
            seated.body.inPart(name: "Label", color: piece.input.backboneColor)
            seated.text.inPart(name: "Text", color: piece.input.faceColor)
        }
        .write(to: directory.appending(path: "label seated.3mf"))
        let label = piece.testLabel, raised = LabelDesign(profile: piece.profile, text: "G", style: .raised)
        try await ModelFileGenerator.build(named: "label print") {
            label.printOrientation(label.body()).inPart(name: "Label", color: piece.input.backboneColor)
            label.printOrientation(label.textPart()).inPart(name: "Text", color: piece.input.faceColor)
            raised.printOrientation(raised.body()).translated(x: 20).inPart(name: "Raised label", color: piece.input.backboneColor)
            raised.printOrientation(raised.textPart()).translated(x: 20).inPart(name: "Raised text", color: piece.input.faceColor)
        }
        .write(to: directory.appending(path: "label print.3mf"))
    }
}
