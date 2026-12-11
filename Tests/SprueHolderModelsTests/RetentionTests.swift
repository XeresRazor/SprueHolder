import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The friction ribs: a crush rib on each of the two X edges of each tab, pressing into the slot
/// side walls. They are the only retention feature, always on.
struct RetentionTests {
    func jaw(_ change: (inout SprueHolderInput) -> Void = { _ in }) -> JawDesign {
        var i = SprueHolderInput.defaults
        change(&i)
        return JawDesign(i)
    }

    /// A small cube around a point.
    func probe(x: Double, y: Double, z: Double, size: Double = 0.02) -> any Geometry3D {
        box(Interval(center: x, length: size), Interval(center: y, length: size), Interval(center: z, length: size))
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

    /// The tab boxes of a jaw in its local frame, without features.
    func tabBoxes(_ jaw: JawDesign) -> any Geometry3D {
        Union {
            for x in jaw.tabCenters {
                box(Interval(center: x, length: jaw.input.tabWidth), jaw.tabY, Interval(0, jaw.barZ.lower))
            }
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

    // MARK: Friction

    @Test(arguments: [0.15, 0.3, 0.5])
    func `the tab and both ribs exceed the slot width by twice the depth less the clearance`(_ depth: Double) async throws {
        let jaw = jaw { $0.retentionDepth = depth }
        let i = jaw.input, layout = jaw.layout
        // A thin slab through the ribs, below the bar
        let slab = box(Interval(-1, i.width + 1), Interval(-10, 10), Interval(center: jaw.ribZ.center, length: 0.1))
        let tabs = try await solidBounds(Intersection { jaw.backbone(); slab })
        #expect(tabs.count == i.armsPerHalf)
        let slotWidth = layout.slotX(slot: layout.workingSlots(of: .b)[0]).length
        for t in tabs {
            #expect(abs(t.size.x - (i.tabWidth + 2 * depth)) < 1e-9)
            #expect(abs(t.size.x - slotWidth - (2 * depth - i.slotClearance)) < 1e-9)
        }
        #expect(abs(jaw.ribInterference - (2 * depth - i.slotClearance)) < 1e-12)
    }

    @Test func `the ribs are on every tab's X edges, inside the tab's Y range, flush with and never past the back face`() async throws {
        let jaw = jaw()
        let i = jaw.input
        let ribs = try await solidBounds(jaw.frictionRibs())
        #expect(ribs.count == 2 * i.armsPerHalf)
        for (n, r) in ribs.enumerated() {
            let c = jaw.tabCenters[n / 2]
            let edge = n % 2 == 0 ? c - i.tabWidth / 2 : c + i.tabWidth / 2
            // Proud of its edge by the retention depth, outward
            let outward = n % 2 == 0 ? Interval(edge - i.retentionDepth, edge) : Interval(edge, edge + i.retentionDepth)
            #expect(abs(r.minimum.x - outward.lower) < 1e-9 && abs(r.maximum.x - outward.upper) < 1e-9, "rib \(n)")
            // The full tab thickness, and not past it
            #expect(abs(r.minimum.y - jaw.tabY.lower) < 1e-9 && abs(r.maximum.y - jaw.tabY.upper) < 1e-9, "rib \(n)")
            #expect(r.minimum.y >= -i.insertThickness - 1e-9, "rib \(n)")
            // 0.8 mm along Z, in the lower two thirds of the tab, above the tab end
            #expect(abs(r.size.z - JawDesign.ribLength) < 1e-9, "rib \(n)")
            #expect(r.minimum.z >= -1e-9 && r.maximum.z <= jaw.barZ.lower * 2 / 3 + 1e-9, "rib \(n)")
        }
        // The ribs never touch the tab's front or back face: none lies over the tab's X range
        #expect(try await overlapVolume(jaw.frictionRibs(), tabBoxes(jaw)) < 1e-9)
    }

    // MARK: Seating

    @Test(arguments: Half.allCases)
    func `seated, the jaw meets the frame only in the rib interference`(_ half: Half) async throws {
        let jaw = jaw(), frame = BaseDesign(layout: jaw.layout)
        let i = jaw.input
        let seated = jaw.installed(jaw.backbone(), for: half)
        let overlap = try await overlapVolume(seated, Union { frame.body(of: .a); frame.body(of: .b) })
        // The ribs' volume beyond the slot
        let excess = try await measure(jaw.installed(jaw.frictionRibs(), for: half).subtracting { slotBoxes(jaw.layout, of: half) }).volume
        #expect(abs(overlap - excess) < 1e-6)
        // Per tab: two ribs, each the depth less half the clearance into the wall
        let perTab = 2 * (i.retentionDepth - i.slotClearance / 2) * i.tabThickness * JawDesign.ribLength
        #expect(abs(overlap - perTab * Double(i.armsPerHalf)) < 1e-6)
        #expect(abs(perTab - 0.528) < 1e-9)
    }

    // MARK: The backbone

    @Test func `the backbone is the plain backbone with the ribs added, and the slot walls are smooth`() async throws {
        let jaw = jaw(), frame = BaseDesign(layout: jaw.layout)
        let plain = try await measure(jaw.plainBackbone()).volume
        let ribs = try await measure(jaw.frictionRibs()).volume
        let i = jaw.input
        #expect(abs(ribs - 2 * Double(i.armsPerHalf) * i.retentionDepth * i.tabThickness * JawDesign.ribLength) < 1e-9)
        #expect(abs(try await measure(jaw.backbone()).volume - plain - ribs) < 1e-9)
        // Every slot is a plain box through the arm: nothing of the arm is cut beside it
        for half in Half.allCases {
            let layout = jaw.layout
            for k in layout.workingSlots(of: half) {
                let around = box(layout.slots[k], layout.slotY(of: half), Interval(0, i.height))
                let walls = (layout.slots[k].length - layout.slotX(slot: k).length) * layout.slotY(of: half).length * i.height
                #expect(abs(try await overlapVolume(frame.body(of: half), around) - walls) < 1e-6, "\(half) slot \(k)")
            }
        }
    }

    @Test func `the ribs stay at or above the tab end and the jaw prints flat`() async throws {
        let jaw = jaw()
        let local = try #require(try await measure(jaw.backbone()).bounds)
        #expect(abs(local.minimum.z) < 1e-9)
        let ribs = try #require(try await measure(jaw.frictionRibs()).bounds)
        #expect(ribs.minimum.z >= -1e-9)
        #expect(ribs.maximum.z <= jaw.barZ.lower)
        // Printed on its back, nothing stands below the bed or above the backbone
        let printed = try #require(try await measure(jaw.printOrientation(jaw.backbone())).bounds)
        #expect(abs(printed.minimum.z) < 1e-9)
        #expect(printed.maximum.z <= jaw.input.insertThickness - jaw.input.faceLayer + 1e-9)
        // Installed, the tab end and the ribs stay at or above tabBottomZ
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

    /// Writes the frame halves with both jaws seated, and the jaw alone, as 3MF files for the viewer
    /// when `SPRUE_RENDER_DIR` is set.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil))
    func `write the friction ribs for viewing`() async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        let jaw = jaw(), frame = BaseDesign(layout: jaw.layout)
        let seated = try await ModelFileGenerator.build(named: "ribs seated") {
            frame.body(of: .a).inPart(name: "Half A", color: .steelBlue)
            frame.body(of: .b).inPart(name: "Half B", color: .orange)
            Union {
                jaw.installed(jaw.backbone(), for: .a)
                jaw.installed(jaw.backbone(), for: .b)
            }
            .inPart(name: "Backbone", color: .lightGray)
        }
        try await seated.write(to: directory.appending(path: "ribs seated.3mf"))
        let alone = try await ModelFileGenerator.build(named: "jaw ribs") {
            jaw.backbone().inPart(name: "Backbone", color: .lightGray)
        }
        try await alone.write(to: directory.appending(path: "jaw ribs.3mf"))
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
