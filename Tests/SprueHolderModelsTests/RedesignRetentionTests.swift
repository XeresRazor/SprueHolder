import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The retention features: crush ribs (friction) or bumps and dimples (detent) on the two X edges
/// of each tab and in the slot side walls.
struct RedesignRetentionTests {
    static let modes = Retention.allCases

    func input(_ retention: Retention, _ change: (inout SprueHolderInput) -> Void = { _ in }) -> SprueHolderInput {
        var i = SprueHolderInput.defaults
        i.retention = retention
        change(&i)
        return i
    }

    func jaw(_ retention: Retention, _ change: (inout SprueHolderInput) -> Void = { _ in }) -> RedesignJaw {
        RedesignJaw(input(retention, change))
    }

    func frame(_ retention: Retention, _ change: (inout SprueHolderInput) -> Void = { _ in }) -> RedesignFrame {
        RedesignFrame(input(retention, change))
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
    func tabBoxes(_ jaw: RedesignJaw) -> any Geometry3D {
        Union {
            for x in jaw.tabCenters {
                box(Interval(center: x, length: jaw.input.tabWidth), jaw.tabY, Interval(0, jaw.barZ.lower))
            }
        }
    }

    /// The slots of a half as boxes, through the arm height.
    func slotBoxes(_ layout: RedesignLayout, of half: Half) -> any Geometry3D {
        Union {
            for k in layout.workingSlots(of: half) {
                box(layout.slotX(slot: k), layout.slotY(of: half), Interval(0, layout.input.height))
            }
        }
    }

    /// The working arm of `half` whose X range holds `x`.
    func arm(of x: Double, in layout: RedesignLayout, half: Half) -> Int? {
        layout.workingSlots(of: half).first { layout.slots[$0].lower <= x && x <= layout.slots[$0].upper }
    }

    /// The area of the part of a circle of `radius` beyond a chord at `height` from its edge.
    func segmentArea(radius r: Double, height h: Double) -> Double {
        r * r * acos((r - h) / r) - (r - h) * (2 * r * h - h * h).squareRoot()
    }

    // MARK: Friction

    @Test(arguments: [0.15, 0.3, 0.5])
    func `friction: the tab and both ribs exceed the slot width by twice the depth less the clearance`(_ depth: Double) async throws {
        let jaw = jaw(.friction) { $0.retentionDepth = depth }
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

    @Test func `friction: the ribs are on the X edges, inside the tab's Y range, flush with and never past the back face`() async throws {
        let jaw = jaw(.friction)
        let i = jaw.input
        let ribs = try await solidBounds(jaw.retentionFeatures())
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
            #expect(abs(r.size.z - RedesignJaw.ribLength) < 1e-9, "rib \(n)")
            #expect(r.minimum.z >= -1e-9 && r.maximum.z <= jaw.barZ.lower * 2 / 3 + 1e-9, "rib \(n)")
        }
        // The ribs never touch the tab's front or back face: none lies over the tab's X range
        #expect(try await overlapVolume(jaw.retentionFeatures(), tabBoxes(jaw)) < 1e-9)
    }

    @Test func `friction: the slot walls are smooth`() async throws {
        let frame = frame(.friction)
        for half in Half.allCases {
            let plain = try await measure(frame.plainBody(of: half)).volume
            let body = try await measure(frame.body(of: half)).volume
            #expect(abs(body - plain) < 1e-9, "\(half)")
            // The detent's dimple places are solid in friction mode
            let detent = RedesignFrame(input(.detent))
            #expect(abs(try await overlapVolume(frame.body(of: half), detent.dimples(of: half))
                        - (try await overlapVolume(frame.plainBody(of: half), detent.dimples(of: half)))) < 1e-9)
            #expect(try await overlapVolume(frame.body(of: half), detent.dimples(of: half)) > 1e-3, "\(half)")
        }
    }

    // MARK: Detent

    @Test(arguments: Half.allCases)
    func `detent: bump and dimple centers match along X and Z when the jaw is seated`(_ half: Half) async throws {
        let jaw = jaw(.detent), frame = frame(.detent)
        let dimples = frame.dimpleCenters(of: half).sorted { $0.x < $1.x }
        #expect(dimples.count == 2 * jaw.input.armsPerHalf)
        var bumps: [Vector3D] = []
        for b in jaw.bumpCenters {
            let placed = try #require(try await measure(jaw.installed(probe(x: b.x, y: -1, z: b.y), for: half)).bounds)
            bumps.append(placed.center)
        }
        bumps.sort { $0.x < $1.x }
        #expect(bumps.count == dimples.count)
        for (b, d) in zip(bumps, dimples) {
            #expect(abs(b.x - d.x) < 1e-9)
            #expect(abs(b.z - d.y) < 1e-9)
        }
    }

    @Test func `detent: each bump is a half-round of twice the depth, proud by the depth, on its edge near the tab end`() async throws {
        let jaw = jaw(.detent)
        let i = jaw.input, d = i.retentionDepth, r = jaw.bumpRadius
        #expect(abs(r - 2 * d) < 1e-12)
        #expect(abs(jaw.dimpleRadius - (2 * d + 0.05)) < 1e-12)
        let bumps = try await solidBounds(jaw.retentionFeatures())
        #expect(bumps.count == 2 * i.armsPerHalf)
        let chord = 2 * (r * r - (r - d) * (r - d)).squareRoot()
        for (n, b) in bumps.enumerated() {
            let c = jaw.tabCenters[n / 2]
            let edge = n % 2 == 0 ? c - i.tabWidth / 2 : c + i.tabWidth / 2
            let outward = n % 2 == 0 ? Interval(edge - d, edge) : Interval(edge, edge + d)
            // The arc is drawn in 2D, which Cadova holds at a fixed precision, so its points are
            // checked to 1e-7
            #expect(abs(b.minimum.x - outward.lower) < 1e-7 && abs(b.maximum.x - outward.upper) < 1e-7, "bump \(n)")
            #expect(abs(b.minimum.y - jaw.tabY.lower) < 1e-9 && abs(b.maximum.y - jaw.tabY.upper) < 1e-9, "bump \(n)")
            #expect(abs(b.size.z - chord) < 1e-7, "bump \(n)")
            #expect(abs(b.center.z - jaw.bumpCenterZ) < 1e-7, "bump \(n)")
            // Above the tab end, and near it: in the lower third
            #expect(b.minimum.z >= -1e-9, "bump \(n)")
            #expect(b.maximum.z <= jaw.barZ.lower / 3, "bump \(n)")
        }
        // The bump center lies inside the tab, the radius less the depth in from its edge
        for (n, b) in jaw.bumpCenters.enumerated() {
            let c = jaw.tabCenters[n / 2]
            let expected = n % 2 == 0 ? c - i.tabWidth / 2 + (r - d) : c + i.tabWidth / 2 - (r - d)
            #expect(abs(b.x - expected) < 1e-12)
        }
        #expect(try await overlapVolume(jaw.retentionFeatures(), tabBoxes(jaw)) < 1e-9)
    }

    @Test(arguments: [(0.15, 0.4), (0.5, 0.0), (0.05, 2.0), (0.3, 0.0)])
    func `detent: the dimple is inside the arm, with at least 0.6 mm of arm beyond it`(_ depth: Double, _ recess: Double) async throws {
        let frame = frame(.detent) { $0.retentionDepth = depth; $0.tabRecess = recess }
        let layout = frame.layout, jaw = RedesignJaw(layout: layout)
        let rd = jaw.dimpleRadius
        for half in Half.allCases {
            for c in frame.dimpleCenters(of: half) {
                // Below the dimple, down to the arm bottom
                #expect(c.y - rd >= RedesignJaw.dimpleFloor - 1e-9, "\(half)")
                // Beside it, out to the side of the arm
                let k = try #require(arm(of: c.x, in: layout, half: half))
                let arm = layout.slots[k]
                let left: Double = c.x - rd - arm.lower, right: Double = arm.upper - c.x - rd
                #expect(min(left, right) >= 0.6 - 1e-9, "\(half)")
                // Above it, the tab end: the bump does not hang below the tab end
                #expect(c.y - layout.tabBottomZ >= jaw.bumpRadius - 1e-9, "\(half)")
            }
            // The arm is solid just beyond each dimple (outward along X and below in Z)
            let body = frame.body(of: half)
            for c in frame.dimpleCenters(of: half) {
                let k = try #require(arm(of: c.x, in: layout, half: half))
                let out = c.x > layout.slotX(slot: k).center ? 1.0 : -1.0
                let y = layout.slotY(of: half).center
                #expect(try await overlapVolume(body, probe(x: c.x + out * (rd + 0.02), y: y, z: c.y)) > 7e-6)
                let wall = out > 0 ? layout.slotX(slot: k).upper : layout.slotX(slot: k).lower
                #expect(try await overlapVolume(body, probe(x: wall + out * 0.03, y: y, z: c.y - rd - 0.02)) > 7e-6)
                // Inside the dimple, beyond the slot wall, is empty
                let depth = c.x + out * rd - wall
                #expect(out * depth > 0)
                #expect(try await overlapVolume(body, probe(x: wall + depth / 2, y: y, z: c.y, size: abs(depth) / 4)) < 1e-12)
            }
        }
    }

    @Test(arguments: [0.15, 0.3, 0.5])
    func `detent: the slot plus the dimple depth exceeds the tab plus the bump by at least 0.05 a side`(_ depth: Double) async throws {
        let jaw = jaw(.detent) { $0.retentionDepth = depth }, frame = RedesignFrame(layout: jaw.layout)
        let i = jaw.input, layout = jaw.layout
        let k = layout.workingSlots(of: .b)[0]
        let slot = layout.slotX(slot: k)
        // The dimple reaches from the bump center by its radius; the slot wall is half the
        // clearance beyond the tab edge
        let dimpleDepth = (i.tabWidth / 2 - jaw.bumpRadius + i.retentionDepth) + jaw.dimpleRadius - slot.length / 2
        #expect(dimpleDepth > 0)
        let perSide = (slot.length / 2 + dimpleDepth) - (i.tabWidth / 2 + i.retentionDepth)
        #expect(perSide >= 0.05 - 1e-9)
        #expect(slot.length + 2 * dimpleDepth - (i.tabWidth + 2 * i.retentionDepth) >= 0.05)
        // Measured in the frame: the cavity across the slot at the dimple height
        let c = try #require(frame.dimpleCenters(of: .b).first)
        let slab = box(slot.expanded(by: 1), Interval(center: layout.slotY(of: .b).center, length: 0.01), Interval(center: c.y, length: 1e-3))
        let cavity = try await measure(slab.subtracting { frame.body(of: .b) }).bounds
        let width = try #require(cavity).size.x
        #expect(abs(width - (slot.length + 2 * dimpleDepth)) < 1e-6)
    }

    // MARK: Seating

    @Test(arguments: Half.allCases)
    func `friction: seated, the jaw meets the frame only in the rib interference`(_ half: Half) async throws {
        let jaw = jaw(.friction), frame = RedesignFrame(layout: jaw.layout)
        let i = jaw.input
        let seated = jaw.installed(jaw.backbone(), for: half)
        let overlap = try await overlapVolume(seated, Union { frame.body(of: .a); frame.body(of: .b) })
        // The ribs' volume beyond the slot
        let excess = try await measure(jaw.installed(jaw.retentionFeatures(), for: half).subtracting { slotBoxes(jaw.layout, of: half) }).volume
        #expect(abs(overlap - excess) < 1e-6)
        // Per tab: two ribs, each the depth less half the clearance into the wall
        let perTab = 2 * (i.retentionDepth - i.slotClearance / 2) * i.tabThickness * RedesignJaw.ribLength
        #expect(abs(overlap - perTab * Double(i.armsPerHalf)) < 1e-6)
        #expect(abs(perTab - 0.528) < 1e-9)
    }

    @Test(arguments: Half.allCases)
    func `detent: seated, each bump sits in its dimple and the jaw does not meet the frame`(_ half: Half) async throws {
        let jaw = jaw(.detent), frame = RedesignFrame(layout: jaw.layout)
        let i = jaw.input
        let seated = jaw.installed(jaw.backbone(), for: half)
        #expect(try await overlapVolume(seated, Union { frame.body(of: .a); frame.body(of: .b) }) < 1e-9)
        // Without the dimples the bumps would overlap the wall by the part beyond the slot
        let plain = try await overlapVolume(seated, frame.plainBody(of: half))
        let excess = try await measure(jaw.installed(jaw.retentionFeatures(), for: half).subtracting { slotBoxes(jaw.layout, of: half) }).volume
        #expect(excess > 1e-3)
        #expect(abs(plain - excess) < 1e-6)
        // Close to the true circular segment, a little under it (the arc is a polygon)
        let r = jaw.bumpRadius, h = i.retentionDepth - i.slotClearance / 2
        let perTab = 2 * segmentArea(radius: r, height: h) * i.tabThickness
        #expect(plain <= perTab * Double(i.armsPerHalf) + 1e-9)
        #expect(plain >= 0.98 * perTab * Double(i.armsPerHalf))
    }

    // MARK: Nothing else changes

    @Test func `switching retention changes only the features of the jaw`() async throws {
        let f = jaw(.friction), d = jaw(.detent)
        let plainF = f.backbone().subtracting { f.retentionFeatures() }
        let plainD = d.backbone().subtracting { d.retentionFeatures() }
        let vF = try await measure(plainF).volume, vD = try await measure(plainD).volume
        #expect(abs(vF - vD) < 1e-9)
        #expect(abs(try await overlapVolume(plainF, plainD) - vF) < 1e-9)
        // The plain backbone is the backbone without the features, and the features add to it
        for jaw in [f, d] {
            let plain = try await measure(jaw.plainBackbone()).volume
            #expect(abs(plain - vF) < 1e-9)
            let features = try await measure(jaw.retentionFeatures()).volume
            #expect(features > 1e-3)
            #expect(abs(try await measure(jaw.backbone()).volume - plain - features) < 1e-9)
        }
        // The face does not change
        let faceF = try await measure(f.face()).volume
        #expect(abs(faceF - (try await measure(d.face()).volume)) < 1e-9)
        #expect(abs(try await overlapVolume(f.face(), d.face()) - faceF) < 1e-9)
    }

    @Test func `switching retention changes only the dimples of the frame`() async throws {
        let f = frame(.friction), d = frame(.detent)
        for half in Half.allCases {
            let plain = try await measure(f.plainBody(of: half)).volume
            #expect(abs(try await measure(d.plainBody(of: half)).volume - plain) < 1e-9)
            #expect(abs(try await overlapVolume(f.plainBody(of: half), d.plainBody(of: half)) - plain) < 1e-9)
            // Detent: the plain body less exactly the dimples' share of it
            let cut = try await overlapVolume(d.plainBody(of: half), d.dimples(of: half))
            #expect(cut > 1e-3)
            #expect(abs(try await measure(d.body(of: half)).volume - (plain - cut)) < 1e-9)
            #expect(abs(try await overlapVolume(d.body(of: half), f.body(of: half)) - (plain - cut)) < 1e-9)
        }
        // The springs do not change
        let s = try await measure(f.springs()).volume
        #expect(abs(try await measure(d.springs()).volume - s) < 1e-9)
    }

    @Test(arguments: modes)
    func `the features stay at or above the tab end and the jaw prints flat`(_ retention: Retention) async throws {
        let jaw = jaw(retention)
        let local = try #require(try await measure(jaw.backbone()).bounds)
        #expect(abs(local.minimum.z) < 1e-9)
        let features = try #require(try await measure(jaw.retentionFeatures()).bounds)
        #expect(features.minimum.z >= -1e-9)
        #expect(features.maximum.z <= jaw.barZ.lower)
        // Printed on its back, nothing stands below the bed or above the face
        let printed = try #require(try await measure(jaw.printOrientation(jaw.backbone())).bounds)
        #expect(abs(printed.minimum.z) < 1e-9)
        #expect(printed.maximum.z <= jaw.input.insertThickness - jaw.input.faceLayer + 1e-9)
        // Installed, the tab end and the features stay at or above tabBottomZ
        for half in Half.allCases {
            let installed = try #require(try await measure(jaw.installed(jaw.backbone(), for: half)).bounds)
            #expect(abs(installed.minimum.z - jaw.layout.tabBottomZ) < 1e-9)
        }
    }

    @Test(arguments: modes)
    func `the backbone and each half stay one solid`(_ retention: Retention) async throws {
        let jaw = jaw(retention), frame = RedesignFrame(layout: jaw.layout)
        #expect(try await solidVolumes(jaw.backbone()).count == 1)
        for half in Half.allCases {
            #expect(try await solidVolumes(frame.body(of: half)).count == 1, "\(half)")
        }
    }

    // MARK: Viewing

    /// Writes both modes as 3MF files for the viewer when `SPRUE_RENDER_DIR` is set: the frame
    /// halves with both jaws seated, and the jaw alone.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil), arguments: modes)
    func `write the retention for viewing`(_ retention: Retention) async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        let jaw = jaw(retention), frame = RedesignFrame(layout: jaw.layout)
        let seated = try await ModelFileGenerator.build(named: "retention \(retention.rawValue)") {
            frame.body(of: .a).inPart(name: "Half A", color: .steelBlue)
            frame.body(of: .b).inPart(name: "Half B", color: .orange)
            Union {
                jaw.installed(jaw.backbone(), for: .a)
                jaw.installed(jaw.backbone(), for: .b)
            }
            .inPart(name: "Backbone", color: .lightGray)
        }
        try await seated.write(to: directory.appending(path: "retention \(retention.rawValue).3mf"))
        let alone = try await ModelFileGenerator.build(named: "jaw \(retention.rawValue)") {
            jaw.backbone().inPart(name: "Backbone", color: .lightGray)
        }
        try await alone.write(to: directory.appending(path: "jaw \(retention.rawValue).3mf"))
    }
}
