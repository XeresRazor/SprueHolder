import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The jaw at the defaults, with no pad height step, so the grooves and the pads have one height;
/// `PadHeightStepTests` checks the rows that step down toward the tabs.
struct JawDesignTests {
    /// The defaults with no pad height step.
    static let flat: SprueHolderInput = {
        var i = SprueHolderInput.defaults
        i.padHeightStep = 0
        return i
    }()

    let jaw = JawDesign(JawDesignTests.flat)
    var layout: SprueHolderLayout { jaw.layout }
    var input: SprueHolderInput { jaw.layout.input }

    /// The bar's Z range in the jaw-local frame, measured from the tab end.
    var barZ: Interval { Interval(layout.jawBottomZ - layout.tabBottomZ, layout.jawTopZ - layout.tabBottomZ) }
    /// The whole jaw's Y range: the face plane at y = 0, the back at -insertThickness.
    var jawY: Interval { Interval(-input.insertThickness, 0) }
    var backboneY: Interval { Interval(-input.insertThickness, -input.faceLayer) }
    var faceY: Interval { Interval(-input.faceLayer, 0) }

    // The top of the bar goes through the fillet mask, which carries it in single precision, so
    // checks at the top edge use 1e-6 instead of 1e-9. The side edges are rounded through the same
    // mask, and the default width of 47.35 mm is no exact binary fraction, so checks of the right
    // edge at x = width use 1e-6 as well.

    /// A small cube around a point.
    func probe(x: Double, y: Double, z: Double, size: Double = 0.2) -> any Geometry3D {
        box(Interval(center: x, length: size), Interval(center: y, length: size), Interval(center: z, length: size))
    }

    /// The bounds of each solid of a geometry, sorted by their lower X.
    func solidBounds(_ geometry: any Geometry3D) async throws -> [BoundingBox3D] {
        try await ModelFileGenerator.evaluate { e in
            var result: [BoundingBox3D] = []
            for part in await e.components(of: geometry) where await e.measurements(of: part).volume > 1e-6 {
                if let b = await e.bounds(of: part) { result.append(b) }
            }
            return result.sorted { $0.minimum.x < $1.minimum.x }
        }
    }

    /// A jaw with three pad rows, so two horizontal grooves, for the checks between two grooves.
    var twoRows: JawDesign {
        jaw { $0.padRows = 3 }
    }

    /// The bar's Z range of a jaw in its jaw-local frame.
    static func barZ(of jaw: JawDesign) -> Interval {
        Interval(jaw.layout.jawBottomZ - jaw.layout.tabBottomZ, jaw.layout.jawTopZ - jaw.layout.tabBottomZ)
    }

    func jaw(_ change: (inout SprueHolderInput) -> Void) -> JawDesign {
        var i = Self.flat
        change(&i)
        return JawDesign(i)
    }

    // MARK: Bar

    @Test func `the bar spans exactly the width and the bar height`() async throws {
        let bounds = try #require(try await measure(jaw.backbone()).bounds)
        #expect(abs(bounds.minimum.x) < 1e-9)
        #expect(abs(bounds.maximum.x - input.width) < 1e-6)
        #expect(abs(bounds.maximum.z - barZ.upper) < 1e-6)
        #expect(abs(bounds.minimum.y - jawY.lower) < 1e-9)
        #expect(abs(bounds.maximum.y - backboneY.upper) < 1e-9)
        // The bar alone, above the tabs, has the full width at mid height
        let slab = box(Interval(-1, input.width + 1), Interval(-10, 10), Interval(center: barZ.center, length: 0.2))
        let mid = try #require(try await measure(Intersection { jaw.backbone(); slab }).bounds)
        #expect(abs(mid.size.x - input.width) < 1e-6)
        #expect(abs(mid.size.y - layout.backboneThickness) < 1e-9)
    }

    @Test func `the bar is the backbone thickness from the face layer to the back`() {
        #expect(abs(layout.backboneThickness - (input.insertThickness - input.faceLayer)) < 1e-12)
        #expect(abs(jaw.barZ.lower - barZ.lower) < 1e-12)
        #expect(abs(jaw.barZ.upper - barZ.upper) < 1e-12)
        // At the defaults the bar is 8 mm above the tab end and 11.6 mm tall
        #expect(abs(barZ.lower - 8.0) < 1e-9)
        #expect(abs(barZ.length - 11.6) < 1e-9)
    }

    // MARK: Tabs

    var belowBar: any Geometry3D {
        box(Interval(-1, input.width + 1), Interval(-10, 10), Interval(-1, barZ.lower))
    }

    @Test func `there is one tab per working arm, from z = 0 to the bar`() async throws {
        let tabs = try await solidBounds(Intersection { jaw.backbone(); belowBar })
        #expect(tabs.count == input.armsPerHalf)
        for t in tabs {
            #expect(abs(t.minimum.z) < 1e-9)
            #expect(abs(t.maximum.z - barZ.lower) < 1e-9)
            #expect(abs(t.size.x - input.tabWidth) < 1e-9)
            #expect(abs(t.size.y - input.tabThickness) < 1e-9)
        }
        let bounds = try #require(try await measure(jaw.backbone()).bounds)
        #expect(abs(bounds.minimum.z) < 1e-9)
    }

    @Test(arguments: [3.0, 2.5])
    func `the tabs are flush with the back face, at the tab centers`(thickness: Double) async throws {
        let jaw = jaw { $0.tabThickness = thickness }
        let tabs = try await solidBounds(Intersection { jaw.backbone(); belowBar })
        let centers = jaw.tabCenters
        #expect(tabs.count == centers.count)
        for (t, c) in zip(tabs, centers) {
            #expect(abs(t.center.x - c) < 1e-9)
            #expect(abs(t.minimum.y - backboneY.lower) < 1e-9)
            #expect(abs(t.size.y - thickness) < 1e-9)
        }
    }

    @Test(arguments: Half.allCases)
    func `installed, each tab lies in its arm's slot with 1.2 mm of arm on each side`(_ half: Half) async throws {
        let tabs = try await solidBounds(Intersection {
            jaw.installed(jaw.backbone(), for: half)
            box(Interval(-1, input.width + 1), Interval(-1, input.depth + 1), Interval(-1, layout.jawBottomZ))
        })
        let arms = layout.workingSlots(of: half)
        #expect(tabs.count == arms.count)
        for (t, k) in zip(tabs, arms) {
            let arm = layout.slots[k], slotX = layout.slotX(slot: k), slotY = layout.slotY(of: half)
            #expect(t.minimum.x >= arm.lower + 1.2 - 1e-9, "slot \(k)")
            #expect(t.maximum.x <= arm.upper - 1.2 + 1e-9, "slot \(k)")
            #expect(t.minimum.x >= slotX.lower - 1e-9 && t.maximum.x <= slotX.upper + 1e-9, "slot \(k)")
            #expect(abs(t.center.x - arm.center) < 1e-9, "slot \(k)")
            #expect(t.minimum.y >= slotY.lower - 1e-9 && t.maximum.y <= slotY.upper + 1e-9, "slot \(k)")
            #expect(abs(t.center.y - layout.tabY(of: half).center) < 1e-9, "slot \(k)")
            // The tab end is the tab recess above the arm bottom
            #expect(abs(t.minimum.z - layout.tabBottomZ) < 1e-9, "slot \(k)")
        }
    }

    @Test(arguments: Half.allCases)
    func `installed, the face meets the face plane and the bar floats the Z clearance above the arms`(_ half: Half) async throws {
        let face = try #require(try await measure(jaw.installed(jaw.face(), for: half)).bounds)
        let backbone = try #require(try await measure(jaw.installed(jaw.backbone(), for: half)).bounds)
        let faceY = layout.faceY(of: half), backboneY = layout.backboneY(of: half)
        // Half A's face is its lower Y end, half B's its upper end
        #expect(abs((half == .a ? face.minimum.y : face.maximum.y) - faceY) < 1e-9)
        #expect(abs(face.size.y - input.faceLayer) < 1e-9)
        #expect(abs(backbone.minimum.y - backboneY.lower) < 1e-9)
        #expect(abs(backbone.maximum.y - backboneY.upper) < 1e-9)
        #expect(abs(face.minimum.z - layout.jawBottomZ) < 1e-9)
        #expect(abs(face.maximum.z - layout.jawTopZ) < 1e-6)
        #expect(abs(face.minimum.x) < 1e-6 && abs(face.maximum.x - input.width) < 1e-6)
        #expect(abs(backbone.minimum.z - layout.tabBottomZ) < 1e-9)
    }

    @Test(arguments: [2, 3, 4, 5])
    func `one jaw fits both halves: each tab center lands on a slot center`(arms: Int) {
        let jaw = jaw { $0.armsPerHalf = arms }
        let l = jaw.layout, w = l.input.width
        #expect(jaw.tabCenters.count == arms)
        // Half B's jaw is placed without turning, half A's is turned 180 degrees about Z
        let placed: [Half: [Double]] = [.b: jaw.tabCenters, .a: jaw.tabCenters.map { w - $0 }.sorted()]
        for half in Half.allCases {
            let slots = l.workingSlots(of: half).map { l.slotX(slot: $0).center }
            #expect(placed[half]!.count == slots.count)
            for (x, c) in zip(placed[half]!, slots) { #expect(abs(x - c) < 1e-9, "\(half), \(arms) arms") }
        }
    }

    @Test func `half B's jaw is half A's turned 180 degrees about the holder's center`() async throws {
        let whole = Union { jaw.backbone(); jaw.face() }
        let a = jaw.installed(whole, for: .a)
        let b = jaw.installed(whole, for: .b)
        let turned = a.rotated(z: 180°).translated(x: input.width, y: input.depth)
        let volume = try await measure(b).volume
        // The turned jaw and half B's jaw are the same solid: they overlap in all their volume
        #expect(abs(try await overlapVolume(turned, b) - volume) < 1e-6)
        #expect(abs(try await measure(turned).volume - volume) < 1e-6)
        // Positive control: half A's jaw itself is not where half B's is
        #expect(try await overlapVolume(a, b) < volume - 1)
    }

    // MARK: Corners

    @Test func `the top corners are rounded with the jaw corner radius`() async throws {
        let r = input.jawCornerRadius
        for part in [jaw.backbone(), jaw.face()] {
            let y = try #require(try await measure(part).bounds).center.y
            for (x, inward) in [(0.0, 1.0), (input.width, -1.0)] {
                // The bounding corner is outside the solid
                let corner = try await overlapVolume(part, probe(x: x + inward * 0.1, y: y, z: barZ.upper - 0.1))
                #expect(corner < 1e-9)
                // A point r / 2 in from the corner along X and Z is inside
                let inside = try await overlapVolume(part, probe(x: x + inward * r / 2, y: y, z: barZ.upper - r / 2))
                #expect(abs(inside - 0.008) < 1e-9)
                // The side is straight up to where the arc starts
                let side = try await overlapVolume(part, probe(x: x + inward * 0.1, y: y, z: barZ.upper - r - 0.2))
                #expect(abs(side - 0.008) < 1e-9)
            }
        }
    }

    @Test func `the bottom corners of the bar are square`() async throws {
        let y = backboneY.center
        for x in [0.1, input.width - 0.1] {
            let v = try await overlapVolume(jaw.backbone(), probe(x: x, y: y, z: barZ.lower + 0.1))
            #expect(abs(v - 0.008) < 1e-9)
        }
    }

    @Test func `with no corner radius the top corners are square`() async throws {
        let square = jaw { $0.jawCornerRadius = 0 }
        let v = try await overlapVolume(square.backbone(), probe(x: 0.1, y: backboneY.center, z: barZ.upper - 0.1))
        #expect(abs(v - 0.008) < 1e-9)
    }

    @Test func `the backbone volume is the rounded bar plus the tabs`() async throws {
        let r = input.jawCornerRadius
        let area = input.width * barZ.length - 2 * (r * r - Double.pi * r * r / 4)
        let tabs = Double(input.armsPerHalf) * input.tabWidth * input.tabThickness * barZ.lower
        let expected = area * layout.backboneThickness + tabs
        let volume = try await measure(jaw.backbone()).volume
        // The arcs are polygons, which lose a little of the quarter circles
        #expect(abs(volume - expected) < 0.05)
        #expect(volume < expected + 1e-9)
    }

    // MARK: Face and grooves

    @Test func `the face covers the full width and the full bar height on the clamping side`() async throws {
        let bounds = try #require(try await measure(jaw.face()).bounds)
        #expect(abs(bounds.minimum.x) < 1e-9 && abs(bounds.maximum.x - input.width) < 1e-6)
        #expect(abs(bounds.minimum.y - faceY.lower) < 1e-9 && abs(bounds.maximum.y) < 1e-9)
        #expect(abs(bounds.minimum.z - barZ.lower) < 1e-9 && abs(bounds.maximum.z - barZ.upper) < 1e-6)
        #expect(try await overlapVolume(jaw.face(), jaw.backbone()) < 1e-9)
    }

    @Test func `the face has no tab`() async throws {
        #expect(try await overlapVolume(jaw.face(), belowBar) < 1e-9)
    }

    @Test func `vertical grooves lie between the pad columns, centered on the width`() {
        // 6 columns of 5.8 mm pads leave 5 grooves, a pad and a groove apart
        let xs = jaw.verticalGrooveX
        #expect(xs.count == 5)
        let pitch = input.padWidth + input.grooveWidth
        #expect(abs(xs[0] - (0.025 + input.padWidth + input.grooveWidth / 2)) < 1e-9)
        #expect(abs(xs[0] - (input.width - xs[4])) < 1e-9)
        for i in 1..<xs.count { #expect(abs(xs[i] - xs[i - 1] - pitch) < 1e-9) }
    }

    @Test func `the default has one horizontal groove at the middle of the bar`() {
        #expect(jaw.horizontalGrooveZ.count == 1)
        #expect(abs(jaw.horizontalGrooveZ[0] - (barZ.lower + barZ.upper) / 2) < 1e-9)
    }

    @Test func `horizontal grooves lie between the pad rows, which fill the bar height`() {
        let jaw = twoRows
        let input = jaw.layout.input
        let barZ = Self.barZ(of: jaw)
        let zs = jaw.horizontalGrooveZ
        #expect(zs.count == input.padRows - 1 && zs.count == 2)
        let pitch = input.padLength + input.grooveWidth
        #expect(abs(zs[0] - (barZ.lower + input.padLength + input.grooveWidth / 2)) < 1e-9)
        #expect(abs(zs[1] - (barZ.upper - input.padLength - input.grooveWidth / 2)) < 1e-9)
        for j in 1..<zs.count { #expect(abs(zs[j] - zs[j - 1] - pitch) < 1e-9) }
    }

    @Test func `the grooves are cut into the face at their positions`() async throws {
        let jaw = twoRows
        let face = jaw.face()
        let d = jaw.padHeight
        let midZ = (jaw.horizontalGrooveZ[0] + jaw.horizontalGrooveZ[1]) / 2
        for x in jaw.verticalGrooveX {
            // In the groove, just under the face plane: empty. Below the groove root: TPU
            #expect(try await overlapVolume(face, probe(x: x, y: -d / 2, z: midZ, size: 0.1)) < 1e-9)
            let root = try await overlapVolume(face, probe(x: x, y: -d - 0.1, z: midZ, size: 0.1))
            #expect(abs(root - 0.001) < 1e-9)
        }
        let midX = (jaw.verticalGrooveX[0] + jaw.verticalGrooveX[1]) / 2
        for z in jaw.horizontalGrooveZ {
            #expect(try await overlapVolume(face, probe(x: midX, y: -d / 2, z: z, size: 0.1)) < 1e-9)
        }
        // Between the grooves the face is full
        let land = try await overlapVolume(face, probe(x: midX, y: -0.05, z: midZ, size: 0.1))
        #expect(abs(land - 0.001) < 1e-9)
    }

    @Test func `the face volume is the plate less the grooves and the margins`() async throws {
        let r = input.jawCornerRadius
        let area = input.width * barZ.length - 2 * (r * r - Double.pi * r * r / 4)
        let plate = area * input.faceLayer
        let w = input.grooveWidth, d = jaw.padHeight
        // At the defaults no vertical groove reaches into a rounded corner. The horizontal grooves
        // run the full width, except the top one, which the corners shorten; its exact loss is
        // measured below, so this checks the vertical grooves and the crossings.
        let nv = Double(jaw.verticalGrooveX.count), nh = Double(jaw.horizontalGrooveZ.count)
        #expect(jaw.verticalGrooveX[0] - w / 2 > r)
        // The margins: 0.025 mm of base layer at each end of the face, outside the block of pads
        let block = try #require(jaw.padBlock)
        #expect(abs(block.x.lower - 0.025) < 1e-9 && abs(input.width - block.x.upper - 0.025) < 1e-9)
        #expect(abs(block.z.lower - barZ.lower) < 1e-9 && abs(block.z.upper - barZ.upper) < 1e-9)
        let groovesBox = Union {
            for z in jaw.horizontalGrooveZ {
                box(Interval(0, input.width), Interval(-d, 0), Interval(center: z, length: w))
            }
            box(Interval(-1, block.x.lower), Interval(-d, 0), barZ)
            box(Interval(block.x.upper, input.width + 1), Interval(-d, 0), barZ)
        }
        let horizontalCut = try await overlapVolume(
            Intersection {
                JawDesign.frontOutline(width: input.width, height: barZ.length, cornerRadius: r)
                    .translated(y: barZ.lower)
                    .extruded(height: input.faceLayer)
                    .rotated(x: 90°)
            },
            groovesBox
        )
        #expect(horizontalCut <= nh * input.width * w * d + 2 * 0.025 * barZ.length * d + 1e-9)
        let vertical = nv * w * d * barZ.length - nv * nh * w * w * d
        let expected = plate - horizontalCut - vertical
        #expect(abs(try await measure(jaw.face()).volume - expected) < 0.05)
    }

    @Test func `pad height never exceeds the face layer minus one wall`() async throws {
        let wall = input.effectiveLineWidth
        #expect(jaw.padHeight <= input.faceLayer - wall + 1e-12)
        #expect(abs(jaw.padHeight - input.padHeight) < 1e-12)
        // A deep groove request is held at the face layer minus one wall: on a 1.6 mm face layer,
        // since the default face layer takes the deepest groove of the page
        let deep = jaw { $0.faceLayer = 1.6; $0.padHeight = 1.5 }
        #expect(abs(deep.padHeight - (deep.layout.input.faceLayer - deep.layout.input.effectiveLineWidth)) < 1e-12)
        // At a groove crossing, the TPU left behind the groove is at least one wall
        let x = deep.verticalGrooveX[0], z = deep.horizontalGrooveZ[0]
        let column = box(Interval(center: x, length: 0.1), Interval(-input.faceLayer - 1, 1), Interval(center: z, length: 0.1))
        let left = try #require(try await measure(Intersection { deep.face(); column }).bounds)
        #expect(left.size.y >= wall - 1e-9)
        #expect(abs(left.maximum.y + deep.padHeight) < 1e-9)
    }

    @Test func `neighbour pads are a groove width apart`() {
        for change in [{ (_: inout SprueHolderInput) in }, { $0.padRows = 4; $0.padWidth = 2; $0.padLength = 3; $0.grooveWidth = 3 }] {
            let jaw = jaw(change)
            let input = jaw.layout.input, w = input.grooveWidth
            let xs = Set(jaw.padCells.map(\.x.lower)).sorted(), zs = Set(jaw.padCells.map(\.z.lower)).sorted()
            for (a, b) in zip(xs, xs.dropFirst()) { #expect(abs(b - a - input.padWidth - w) < 1e-9) }
            for (a, b) in zip(zs, zs.dropFirst()) { #expect(abs(b - a - input.padLength - w) < 1e-9) }
            // As many columns as fit across, and the rows asked for
            #expect(xs.count == PadLayout.fittingCount(length: input.width, size: input.padWidth, spacing: w))
            #expect(zs.count == input.padRows)
        }
    }

    @Test func `one pad row leaves a face without horizontal grooves`() async throws {
        let plain = jaw { $0.padRows = 1 }
        #expect(plain.horizontalGrooveZ.isEmpty && plain.verticalGrooveX.count == 5)
        #expect(try await solidVolumes(plain.face()).count == 1)
    }

    // MARK: Solids

    @Test func `the backbone is one solid and the face is one solid`() async throws {
        #expect(try await solidVolumes(jaw.backbone()).count == 1)
        #expect(try await solidVolumes(jaw.face()).count == 1)
    }

    @Test func `the backbone and the face together fill the jaw plate`() async throws {
        let bounds = try #require(try await measure(Union { jaw.backbone(); jaw.face() }).bounds)
        #expect(abs(bounds.minimum.y - jawY.lower) < 1e-9)
        #expect(abs(bounds.maximum.y) < 1e-9)
        // At mid height between grooves the plate is the full insert thickness
        let x = (jaw.verticalGrooveX[0] + jaw.verticalGrooveX[1]) / 2
        let z = (jaw.horizontalGrooveZ[0] + barZ.upper) / 2
        let column = box(Interval(center: x, length: 0.1), Interval(-10, 10), Interval(center: z, length: 0.1))
        let v = try await overlapVolume(Union { jaw.backbone(); jaw.face() }, column)
        #expect(abs(v - 0.01 * input.insertThickness) < 1e-9)
    }

    // MARK: Print orientation

    @Test func `print orientation lies the jaw on its back with the face up`() async throws {
        let whole = try #require(try await measure(jaw.printOrientation(Union { jaw.backbone(); jaw.face() })).bounds)
        #expect(abs(whole.minimum.z) < 1e-9)
        #expect(abs(whole.maximum.z - input.insertThickness) < 1e-9)
        let face = try #require(try await measure(jaw.printOrientation(jaw.face())).bounds)
        #expect(abs(face.minimum.z - (input.insertThickness - input.faceLayer)) < 1e-9)
        #expect(abs(face.maximum.z - input.insertThickness) < 1e-9)
        let backbone = try #require(try await measure(jaw.printOrientation(jaw.backbone())).bounds)
        #expect(abs(backbone.minimum.z) < 1e-9)
        #expect(abs(backbone.maximum.z - layout.backboneThickness) < 1e-9)
        // The jaw lies in X and Y: its width along X and its full height along Y
        #expect(abs(whole.size.x - input.width) < 1e-6)
        #expect(abs(whole.size.y - barZ.upper) < 1e-6)
    }

    @Test func `printed, the grooves open upward`() async throws {
        let face = jaw.printOrientation(jaw.face())
        let x = jaw.verticalGrooveX[0]
        // The probe at the top of the face, in the groove, is empty; just beside the groove it is TPU
        let printedProbe = { (x: Double) -> any Geometry3D in
            // Below the horizontal groove, so only the vertical groove can empty it
            self.jaw.printOrientation(self.probe(x: x, y: -0.05, z: self.barZ.lower + 1, size: 0.1))
        }
        #expect(try await overlapVolume(face, printedProbe(x)) < 1e-9)
        let beside = try await overlapVolume(face, printedProbe(x + input.grooveWidth))
        #expect(abs(beside - 0.001) < 1e-9)
    }

    @Test(arguments: [3.0, 2.5])
    func `printed, the tabs lie on the bed`(thickness: Double) async throws {
        let jaw = jaw { $0.tabThickness = thickness }
        let tabs = try await solidBounds(jaw.printOrientation(Intersection { jaw.backbone(); belowBar }))
        #expect(tabs.count == input.armsPerHalf)
        for t in tabs {
            #expect(abs(t.minimum.z) < 1e-9)
            #expect(abs(t.maximum.z - thickness) < 1e-9)
        }
    }

    // MARK: Viewing

    /// Writes the jaw as 3MF files for the viewer when `SPRUE_RENDER_DIR` is set: the jaw in its
    /// local frame, in print orientation, and both jaws installed in the frame.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil))
    func `write the jaw for viewing`() async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        let jaw = self.jaw
        let local = try await ModelFileGenerator.build(named: "jaw") {
            jaw.backbone().inPart(name: "Backbone", color: .lightGray)
            jaw.face().inPart(name: "Face", color: .crimson)
        }
        try await local.write(to: directory.appending(path: "jaw.3mf"))
        let printed = try await ModelFileGenerator.build(named: "jaw print") {
            jaw.printOrientation(jaw.backbone()).inPart(name: "Backbone", color: .lightGray)
            jaw.printOrientation(jaw.face()).inPart(name: "Face", color: .crimson)
        }
        try await printed.write(to: directory.appending(path: "jaw print.3mf"))
        let frame = BaseDesign(SprueHolderInput.defaults)
        let installed = try await ModelFileGenerator.build(named: "jaws installed") {
            frame.body(of: .a).inPart(name: "Half A", color: .steelBlue)
            frame.body(of: .b).inPart(name: "Half B", color: .orange)
            Union {
                jaw.installed(jaw.backbone(), for: .a)
                jaw.installed(jaw.backbone(), for: .b)
            }
            .inPart(name: "Backbone", color: .lightGray)
            Union {
                jaw.installed(jaw.face(), for: .a)
                jaw.installed(jaw.face(), for: .b)
            }
            .inPart(name: "Face", color: .crimson)
        }
        try await installed.write(to: directory.appending(path: "jaws installed.3mf"))
    }
}
