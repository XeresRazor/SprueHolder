import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The jaw fit: each tab is a plain rectangular block in a slot `slotClearance` larger in X and in Y,
/// so it slides in and out by hand. The squeeze acts along Y, across the tab, and presses the tab
/// against its slot wall, so the jaw stays seated with no feature on the tab.
struct RetentionTests {
    func jaw(_ change: (inout SprueHolderInput) -> Void = { _ in }) -> JawDesign {
        var i = SprueHolderInput.defaults
        change(&i)
        return JawDesign(i)
    }

    /// The bounds of each solid of a geometry, sorted by their lower X.
    func solidBounds(_ geometry: any Geometry3D) async throws -> [BoundingBox3D] {
        try await ModelFileGenerator.evaluate { e in
            var result: [BoundingBox3D] = []
            for part in await e.components(of: geometry) where await e.measurements(of: part).volume > 1e-9 {
                if let b = await e.bounds(of: part) { result.append(b) }
            }
            return result.sorted { $0.minimum.x < $1.minimum.x }
        }
    }

    /// The slots of a half as boxes, through the arm height.
    func slotBoxes(_ layout: SprueHolderLayout, of half: Half) -> any Geometry3D {
        Union {
            for k in layout.workingSlots(of: half) {
                box(layout.slotX(slot: k), layout.slotY(of: half), Interval(0, layout.input.height))
            }
        }
    }

    /// The part of the backbone below the bar: the tabs.
    func tabs(_ jaw: JawDesign) -> any Geometry3D {
        Intersection {
            jaw.backbone()
            box(Interval(-1, jaw.input.width + 1), Interval(-20, 20), Interval(-1, jaw.tabLength))
        }
    }

    // MARK: The tab

    @Test(arguments: [0.05, 0.35, 0.4])
    func `every tab is a plain rectangle, its volume the width times the thickness times the length`(_ clearance: Double) async throws {
        let jaw = jaw { $0.slotClearance = clearance }
        let i = jaw.input
        let pieces = try await solidBounds(tabs(jaw))
        #expect(pieces.count == i.armsPerHalf)
        let one = i.tabWidth * i.tabThickness * jaw.tabLength
        #expect(abs(try await measure(tabs(jaw)).volume - one * Double(i.armsPerHalf)) < 1e-6)
        for (n, t) in pieces.enumerated() {
            #expect(abs(t.size.x - i.tabWidth) < 1e-9, "tab \(n)")
            #expect(abs(t.size.y - i.tabThickness) < 1e-9, "tab \(n)")
            #expect(abs(t.size.z - jaw.tabLength) < 1e-9, "tab \(n)")
            #expect(abs(t.center.x - jaw.tabCenters[n]) < 1e-9, "tab \(n)")
        }
        // Control: the tabs are what the bounds say, a full block each
        #expect(abs(one - pieces.map { $0.size.x * $0.size.y * $0.size.z }.reduce(0, +) / Double(i.armsPerHalf)) < 1e-9)
    }

    @Test func `no tab edge or face carries a feature, over the whole tab length`() async throws {
        let jaw = jaw()
        let i = jaw.input
        // Thin slabs through the tabs at many heights: each cut is exactly the tab rectangle
        let steps = 12
        for k in 0..<steps {
            let z = jaw.tabLength * (Double(k) + 0.5) / Double(steps)
            let slab = box(Interval(-1, i.width + 1), Interval(-20, 20), Interval(center: z, length: 0.05))
            let cut = try await solidBounds(Intersection { jaw.backbone(); slab })
            #expect(cut.count == i.armsPerHalf, "z \(z)")
            for (n, t) in cut.enumerated() {
                #expect(abs(t.minimum.x - (jaw.tabCenters[n] - i.tabWidth / 2)) < 1e-9, "z \(z) tab \(n)")
                #expect(abs(t.maximum.x - (jaw.tabCenters[n] + i.tabWidth / 2)) < 1e-9, "z \(z) tab \(n)")
                #expect(abs(t.minimum.y - jaw.tabY.lower) < 1e-9 && abs(t.maximum.y - jaw.tabY.upper) < 1e-9, "z \(z) tab \(n)")
            }
        }
        // Nothing of the backbone stands beside a tab, below the bar
        for c in jaw.tabCenters {
            for side in [Interval(c - i.tabWidth / 2 - 1, c - i.tabWidth / 2), Interval(c + i.tabWidth / 2, c + i.tabWidth / 2 + 1)] {
                let beside = box(side, Interval(-20, 20), Interval(-1, jaw.tabLength))
                #expect(try await overlapVolume(jaw.backbone(), beside) < 1e-9, "beside \(c)")
            }
        }
    }

    @Test func `the backbone is the bar and the plain tabs`() async throws {
        let jaw = jaw()
        let i = jaw.input
        let bar = try await measure(jaw.bar(y: Interval(-i.insertThickness, -i.faceLayer))).volume
        let tab = i.tabWidth * i.tabThickness * jaw.tabLength
        #expect(abs(try await measure(jaw.backbone(engraved: false)).volume - bar - tab * Double(i.armsPerHalf)) < 1e-6)
    }

    // MARK: Seating

    @Test(arguments: Half.allCases)
    func `seated, a tab meets nothing of the frame and has half the clearance on each side`(_ half: Half) async throws {
        let jaw = jaw(), frame = BaseDesign(layout: jaw.layout)
        let i = jaw.input, layout = jaw.layout
        let seated = jaw.installed(jaw.backbone(), for: half)
        #expect(try await overlapVolume(seated, Union { frame.body(of: .a); frame.body(of: .b) }) < 1e-9)
        // The seated tabs lie inside their slots, half the clearance from each wall
        let placed = try await solidBounds(jaw.installed(tabs(jaw), for: half))
        let slots = layout.workingSlots(of: half).map { layout.slotX(slot: $0) }.sorted { $0.lower < $1.lower }
        #expect(placed.count == slots.count)
        let y = layout.slotY(of: half)
        for (t, x) in zip(placed, slots) {
            #expect(abs(t.minimum.x - x.lower - i.slotClearance / 2) < 1e-9)
            #expect(abs(x.upper - t.maximum.x - i.slotClearance / 2) < 1e-9)
            #expect(abs(t.minimum.y - y.lower - i.slotClearance / 2) < 1e-9)
            #expect(abs(y.upper - t.maximum.y - i.slotClearance / 2) < 1e-9)
        }
        // Control: moved by the full clearance along X, a tab meets its slot wall
        let moved = jaw.installed(jaw.backbone(), for: half).translated(x: i.slotClearance)
        #expect(try await overlapVolume(moved, frame.body(of: half)) > 1e-3)
    }

    @Test func `the slot walls are smooth`() async throws {
        let jaw = jaw(), frame = BaseDesign(layout: jaw.layout)
        let i = jaw.input, layout = jaw.layout
        for half in Half.allCases {
            for k in layout.workingSlots(of: half) {
                let around = box(layout.slots[k], layout.slotY(of: half), Interval(0, i.height))
                let walls = (layout.slots[k].length - layout.slotX(slot: k).length) * layout.slotY(of: half).length * i.height
                #expect(abs(try await overlapVolume(frame.body(of: half), around) - walls) < 1e-6, "\(half) slot \(k)")
            }
        }
    }

    @Test func `the jaw prints flat on its back`() async throws {
        let jaw = jaw()
        let local = try #require(try await measure(jaw.backbone()).bounds)
        #expect(abs(local.minimum.z) < 1e-9)
        let printed = try #require(try await measure(jaw.printOrientation(jaw.backbone())).bounds)
        #expect(abs(printed.minimum.z) < 1e-9)
        #expect(abs(printed.maximum.z - (jaw.input.insertThickness - jaw.input.faceLayer)) < 1e-9)
        // The whole back of the bar, less the engraved jaw code, and of every tab rests on the bed
        let i = jaw.input
        let code = try await ModelFileGenerator.evaluate { e in await e.measurements(of: jaw.codeOutline()).area }
        #expect(code > 1)
        let back = try await measure(jaw.bar(y: Interval(-i.insertThickness, -i.faceLayer))).volume / jaw.layout.backboneThickness
            + i.tabWidth * jaw.tabLength * Double(i.armsPerHalf) - code
        let layer = try await measure(Intersection {
            jaw.printOrientation(jaw.backbone())
            box(Interval(-1, i.width + 1), Interval(-100, 100), Interval(0, 0.01))
        }).volume
        #expect(abs(layer / 0.01 - back) < 1e-3 * back)
        for half in Half.allCases {
            let installed = try #require(try await measure(jaw.installed(jaw.backbone(), for: half)).bounds)
            #expect(abs(installed.minimum.z - jaw.layout.tabBottomZ) < 1e-9)
        }
    }

    @Test func `the backbone and each half stay one solid`() async throws {
        let jaw = jaw(), frame = BaseDesign(layout: jaw.layout)
        #expect(try await solidVolumes(jaw.backbone()).count == 1)
        for half in Half.allCases {
            #expect(try await solidVolumes(frame.body(of: half)).count == 1, "\(half)")
        }
    }

    // MARK: Viewing

    /// Writes the frame halves with both jaws seated, the jaw alone and one tab seated in its arm as
    /// 3MF files for the viewer when `SPRUE_RENDER_DIR` is set.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil))
    func `write the jaw fit for viewing`() async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        let jaw = jaw(), frame = BaseDesign(layout: jaw.layout)
        let seated = try await ModelFileGenerator.build(named: "jaws seated") {
            frame.body(of: .a).inPart(name: "Half A", color: .steelBlue)
            frame.body(of: .b).inPart(name: "Half B", color: .orange)
            Union {
                jaw.installed(jaw.backbone(), for: .a)
                jaw.installed(jaw.backbone(), for: .b)
            }
            .inPart(name: "Backbone", color: .lightGray)
        }
        try await seated.write(to: directory.appending(path: "jaws seated.3mf"))
        let alone = try await ModelFileGenerator.build(named: "jaw") {
            jaw.backbone().inPart(name: "Backbone", color: .lightGray)
        }
        try await alone.write(to: directory.appending(path: "jaw.3mf"))
        // The first tab of half B seated in its arm, clipped around the slot, for a close section
        let layout = jaw.layout, k = layout.workingSlots(of: .b)[0]
        let clip = box(layout.slots[k], layout.slotY(of: .b).expanded(by: 2), Interval(0, layout.jawBottomZ))
        let tab = try await ModelFileGenerator.build(named: "tab seated") {
            frame.body(of: .b).intersecting { clip }.inPart(name: "Arm", color: .orange)
            jaw.installed(jaw.backbone(), for: .b).intersecting { clip }.inPart(name: "Tab", color: .lightGray)
        }
        try await tab.write(to: directory.appending(path: "tab seated.3mf"))
    }
}
