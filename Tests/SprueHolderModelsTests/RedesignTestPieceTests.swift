import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// A rough print time for a piece, from the volume `BuildTimeTests.measure` returns (it evaluates
/// the geometry and times the build). The volume is printed as if solid, which overstates a small
/// part with sparse infill, at a flow typical of a 0.4 mm nozzle and 0.2 mm layers: about 70 mm/s
/// for PETG and PLA (6 mm^3/s) and 25 mm/s for TPU (2 mm^3/s). It is a sanity bound, not a slicer.
private enum PrintTime {
    static let rigidFlow = 6.0
    static let tpuFlow = 2.0

    /// Minutes for the rigid (PETG, PLA) and TPU parts of a piece.
    static func minutes(rigid: [any Geometry3D], tpu: [any Geometry3D]) async throws -> (minutes: Double, buildSeconds: Double) {
        let timer = BuildTimeTests()
        var seconds = 0.0, build = 0.0
        for g in rigid {
            let r = try await timer.measure(g)
            seconds += r.volume / rigidFlow
            build += r.seconds
        }
        for g in tpu {
            let r = try await timer.measure(g)
            seconds += r.volume / tpuFlow
            build += r.seconds
        }
        return (seconds / 60, build)
    }
}

/// The names of the solid parts of a geometry, sorted.
private func partNames(_ geometry: any Geometry3D) async throws -> [String] {
    try await ModelFileGenerator.evaluate { e in
        await e.parts(of: geometry).keys.map(\.name).sorted()
    }
}

struct RedesignTestPieceTests {
    let pieces = TestPieceDesign(SprueHolderInput.defaults)
    var input: SprueHolderInput { pieces.input }
    var layout: RedesignLayout { RedesignLayout(input) }
    var slot: Int { pieces.jawFitSlot }

    func probe(x: Double, y: Double, z: Double, size: Double = 0.08) -> any Geometry3D {
        box(Interval(center: x, length: size), Interval(center: y, length: size), Interval(center: z, length: size))
    }

    func everything(_ set: TestPieceDesign.JawFitSet) -> any Geometry3D {
        Union { set.arm; set.backbone; set.face }
    }

    // MARK: Jaw fit, seated

    @Test func `the jaw fit arm is a 24 mm section of a real arm around its slot`() async throws {
        #expect(layout.workingSlots(of: .b).contains(slot))
        let window = pieces.jawFitArmY
        #expect(abs(window.length - TestPieceDesign.jawFitArmLength) < 1e-9)
        #expect(window.lower == layout.armY(of: .b).lower)
        #expect(window.lower <= layout.slotY(of: .b).lower && layout.slotY(of: .b).upper <= window.upper)
        for mode in Retention.allCases {
            var i = input
            i.retention = mode
            let frame = RedesignFrame(layout: RedesignLayout(i))
            let real = Intersection {
                frame.body(of: .b)
                box(layout.slots[slot], window, Interval(0, input.height))
            }
            let seated = pieces.seatedJawFit(mode).arm
            let realVolume = try await measure(real).volume
            #expect(abs(try await measure(seated).volume - realVolume) < 1e-6, "\(mode)")
            #expect(abs(try await overlapVolume(seated, real) - realVolume) < 1e-6, "\(mode)")
            let b = try #require(try await measure(seated).bounds)
            #expect(abs(b.minimum.x - layout.slots[slot].lower) < 1e-9 && abs(b.maximum.x - layout.slots[slot].upper) < 1e-9)
            #expect(abs(b.minimum.y - window.lower) < 1e-9 && abs(b.maximum.y - window.upper) < 1e-9)
            #expect(abs(b.minimum.z) < 1e-9 && abs(b.maximum.z - input.height) < 1e-9)
        }
        // The slot is a through hole in the friction arm
        let slotVolume = layout.slotX(slot: slot).length * layout.slotY(of: .b).length * input.height
        let full = layout.slots[slot].length * window.length * input.height
        #expect(abs(try await measure(pieces.seatedJawFit(.friction).arm).volume - (full - slotVolume)) < 1e-6)
    }

    @Test func `the jaw fit jaw is a 20 mm piece of the real bar with one tab`() async throws {
        let c = layout.slots[slot].center
        let x = Interval(center: c, length: TestPieceDesign.jawFitBarWidth)
        for mode in Retention.allCases {
            var i = input
            i.retention = mode
            let jaw = RedesignJaw(layout: RedesignLayout(i))
            let seated = pieces.seatedJawFit(mode)
            let clip = box(x, Interval(-100, 100), Interval(-100, 100))
            let realBackbone = Intersection { jaw.installed(jaw.backbone(), for: .b); clip }
            let realFace = Intersection { jaw.installed(jaw.face(), for: .b); clip }
            let rb = try await measure(realBackbone).volume, rf = try await measure(realFace).volume
            #expect(abs(try await overlapVolume(seated.backbone, realBackbone) - rb) < 1e-6, "\(mode)")
            #expect(abs(try await measure(seated.backbone).volume - rb) < 1e-6, "\(mode)")
            #expect(abs(try await overlapVolume(seated.face, realFace) - rf) < 1e-6, "\(mode)")
            #expect(abs(try await measure(seated.face).volume - rf) < 1e-6, "\(mode)")
            let b = try #require(try await measure(Union { seated.backbone; seated.face }).bounds)
            #expect(abs(b.size.x - TestPieceDesign.jawFitBarWidth) < 1e-6)
            #expect(abs(b.minimum.z - layout.tabBottomZ) < 1e-9 && abs(b.maximum.z - layout.jawTopZ) < 1e-6)
            // One tab: below the bar the backbone is a single solid, inside the slot
            let below = Intersection { seated.backbone; box(x, Interval(-100, 100), Interval(-1, layout.jawBottomZ - 0.01)) }
            #expect(try await solidVolumes(below).count == 1, "\(mode)")
            let tb = try #require(try await measure(below).bounds)
            #expect(tb.minimum.x > layout.slots[slot].lower + 1.2 && tb.maximum.x < layout.slots[slot].upper - 1.2)
            #expect(try await solidVolumes(seated.backbone).count == 1)
            #expect(try await overlapVolume(seated.backbone, seated.face) < 1e-9)
        }
    }

    @Test func `seated, the jaw fit meets its arm only with that mode's retention`() async throws {
        let d = input.retentionDepth, clearance = input.slotClearance
        let ribExcess = 2 * (d - clearance / 2) * input.tabThickness * RedesignJaw.ribLength
        let friction = pieces.seatedJawFit(.friction)
        #expect(abs(try await overlapVolume(friction.backbone, friction.arm) - ribExcess) < 1e-6)
        let detent = pieces.seatedJawFit(.detent)
        #expect(try await overlapVolume(detent.backbone, detent.arm) < 1e-6)
        for set in [friction, detent] {
            #expect(try await overlapVolume(set.face, set.arm) < 1e-9)
        }
        // Positive control: the detent jaw in the friction arm (smooth walls) does overlap
        #expect(try await overlapVolume(detent.backbone, friction.arm) > 1e-2)
    }

    // MARK: Jaw fit, print position

    @Test func `the jaw fit sets print flat with the jaw on its back`() async throws {
        let fit = pieces.jawFit()
        for (name, set) in [("friction", fit.friction), ("detent", fit.detent)] {
            let arm = try #require(try await measure(set.arm).bounds)
            #expect(abs(arm.minimum.z) < 1e-9 && abs(arm.maximum.z - input.height) < 1e-9, "\(name)")
            let backbone = try #require(try await measure(set.backbone).bounds)
            let face = try #require(try await measure(set.face).bounds)
            #expect(abs(backbone.minimum.z) < 1e-9, "\(name)")
            #expect(abs(face.maximum.z - input.insertThickness) < 1e-6, "\(name) face up")
            #expect(abs(face.minimum.z - layout.backboneThickness) < 1e-6, "\(name)")
            // The tab lies on the bed too
            #expect(abs(backbone.maximum.z - layout.backboneThickness) < 1e-6)
            // Arm and jaw lie side by side, apart
            #expect(arm.maximum.x + TestPieceDesign.jawFitGap - 1e-6 <= backbone.minimum.x, "\(name)")
            #expect(try await overlapVolume(set.arm, Union { set.backbone; set.face }) < 1e-9)
        }
        // The friction set is at the origin; the detent set lies beside it
        let all = try #require(try await measure(everything(fit.friction)).bounds)
        #expect(abs(all.minimum.x) < 1e-6 && abs(all.minimum.y) < 1e-6 && abs(all.minimum.z) < 1e-9)
        let detent = try #require(try await measure(everything(fit.detent)).bounds)
        #expect(detent.minimum.x >= all.maximum.x + TestPieceDesign.jawFitGap - 1e-6)
        #expect(abs(detent.minimum.y) < 1e-6)
    }

    @Test func `the print position is the seated geometry moved`() async throws {
        for mode in Retention.allCases {
            let seated = pieces.seatedJawFit(mode)
            let set = pieces.jawFitSet(mode)
            for (name, a, b) in [("arm", seated.arm, set.arm), ("backbone", seated.backbone, set.backbone), ("face", seated.face, set.face)] {
                let va = try await measure(a).volume, vb = try await measure(b).volume
                #expect(abs(va - vb) < 1e-6, "\(mode) \(name)")
            }
            #expect(abs(try await overlapVolume(pieces.jawFitArmToPrint(seated.arm), set.arm) - (try await measure(set.arm).volume)) < 1e-6)
        }
    }

    @Test func `the two jaw fit sets differ only in the retention features`() async throws {
        let fit = pieces.jawFit()
        let pitch = pieces.jawFitSetPitch
        let f = fit.friction
        let d = TestPieceDesign.JawFitSet(
            arm: fit.detent.arm.translated(x: -pitch), backbone: fit.detent.backbone.translated(x: -pitch),
            face: fit.detent.face.translated(x: -pitch)
        )
        // The regions where the features are: the tab edges (jaw) and the dimples (arm)
        let w = input.tabWidth, tabLength = layout.jawBottomZ - layout.tabBottomZ
        let tabZones = pieces.jawFitJawToPrint(Union {
            for edge in [layout.slots[slot].center - w / 2, layout.slots[slot].center + w / 2] {
                box(Interval(center: edge, length: 1.2), Interval(-100, 100), Interval(-1, tabLength - 0.5))
            }
        })
        var di = input
        di.retention = .detent
        let dimpleFrame = RedesignFrame(layout: RedesignLayout(di))
        let r = RedesignJaw(layout: RedesignLayout(di)).dimpleRadius + 0.1
        let dimpleZones = pieces.jawFitArmToPrint(Union {
            for c in dimpleFrame.dimpleCenters(of: .b) where layout.slots[slot].lower < c.x && c.x < layout.slots[slot].upper {
                box(Interval(center: c.x, length: 2 * r), Interval(-100, 100), Interval(center: c.y, length: 2 * r))
            }
        })
        // Faces identical
        let fv = try await measure(f.face).volume
        #expect(abs(try await measure(d.face).volume - fv) < 1e-6)
        #expect(abs(try await overlapVolume(f.face, d.face) - fv) < 1e-6)
        // Outside the feature zones the backbones and arms are identical
        for (name, a, b, zones) in [("backbone", f.backbone, d.backbone, tabZones), ("arm", f.arm, d.arm, dimpleZones)] {
            let ao = a.subtracting { zones }, bo = b.subtracting { zones }
            let va = try await measure(ao).volume
            #expect(va > 100, "\(name)")
            #expect(abs(try await measure(bo).volume - va) < 1e-6, "\(name)")
            #expect(abs(try await overlapVolume(ao, bo) - va) < 1e-6, "\(name)")
            // Positive control: inside the zones they differ
            let ai = try await overlapVolume(a, zones), bi = try await overlapVolume(b, zones)
            let common = try await overlapVolume(Intersection { a; zones }, b)
            #expect(ai - common > 1e-3 || bi - common > 1e-3, "\(name) features differ")
        }
    }

    // MARK: Rear skin

    @Test func `the rear skin piece is the real core and skin of half A in a 24 mm slab`() async throws {
        let piece = pieces.rearSkinPiece()
        let sliceX = pieces.rearSkinSliceX
        #expect(abs(sliceX.length - TestPieceDesign.rearSkinSliceWidth) < 1e-9)
        let frame = RedesignFrame(layout: layout)
        let skin = RearSkinDesign(frame: frame)
        let slab = box(sliceX, Interval(-1, layout.padFront(of: .a)), Interval(-1, layout.crestZ + 1))
        for (name, real, made) in [
            ("core", Intersection { frame.body(of: .a); slab }, piece.core),
            ("skin", Intersection { skin.geometry(of: .a); slab }, piece.skin),
        ] {
            let moved = real.translated(x: -sliceX.lower)
            let v = try await measure(moved).volume
            #expect(v > 10, "\(name)")
            #expect(abs(try await measure(made).volume - v) < 1e-6, "\(name)")
            #expect(abs(try await overlapVolume(made, moved) - v) < 1e-6, "\(name)")
        }
        let b = try #require(try await measure(Union { piece.core; piece.skin }).bounds)
        #expect(abs(b.minimum.x) < 1e-9 && abs(b.maximum.x - TestPieceDesign.rearSkinSliceWidth) < 1e-9)
        #expect(abs(b.minimum.y) < 1e-6 && abs(b.maximum.y - layout.padFront(of: .a)) < 1e-6)
        #expect(abs(b.minimum.z) < 1e-9 && abs(b.maximum.z - layout.crestZ) < 1e-6)
    }

    @Test func `the rear skin slab stands on its own arms on both sides`() {
        // Each slab edge lies inside one of half A's working arms, so every lane the slab crosses
        // is bridged from both sides and nothing hangs over a cut edge
        let x = pieces.rearSkinSliceX
        let arms = layout.workingSlots(of: .a).map { layout.slots[$0] }
        #expect(arms.contains { $0.lower < x.lower && x.lower < $0.upper })
        #expect(arms.contains { $0.lower < x.upper && x.upper < $0.upper })
    }

    @Test func `the rear skin piece has the holder's rear profile`() async throws {
        let piece = pieces.rearSkinPiece()
        let solid = Union { piece.core; piece.skin }
        let c = RearProfile(layout).curve()
        func normal(_ i: Int) -> ProfilePoint {
            let a = c[max(i - 1, 0)], b = c[min(i + 1, c.count - 1)]
            let dy = b.y - a.y, dz = b.z - a.z, n = (dy * dy + dz * dz).squareRoot()
            return ProfilePoint(y: dz / n, z: -dy / n)
        }
        let width = TestPieceDesign.rearSkinSliceWidth
        for i in 1..<(c.count - 1) {
            let n = normal(i)
            for x in [1.0, width / 2, width - 1] {
                let inner = probe(x: x, y: c[i].y - 0.1 * n.y, z: c[i].z - 0.1 * n.z)
                let outer = probe(x: x, y: c[i].y + 0.1 * n.y, z: c[i].z + 0.1 * n.z)
                #expect(try await overlapVolume(inner, piece.skin) > 0.99 * 0.08 * 0.08 * 0.08, "inside at \(i), \(x)")
                #expect(try await overlapVolume(outer, solid) < 1e-9, "outside at \(i), \(x)")
            }
        }
    }

    @Test func `the rear skin piece has every key in its slot and the skin does not overlap the core`() async throws {
        let piece = pieces.rearSkinPiece()
        #expect(try await overlapVolume(piece.core, piece.skin) < 1e-6)
        #expect(try await solidVolumes(piece.core).count == 1)
        #expect(try await solidVolumes(piece.skin).count == 1)
        // A probe in the middle of each tooth is skin, across the slab
        let teeth = RearProfile(layout).teeth
        #expect(teeth.count == input.skinKeys)
        for (n, tooth) in teeth.enumerated() {
            let y = tooth.map(\.y).reduce(0, +) / Double(tooth.count)
            let z = tooth.map(\.z).reduce(0, +) / Double(tooth.count)
            for x in [0.5, TestPieceDesign.rearSkinSliceWidth / 2, TestPieceDesign.rearSkinSliceWidth - 0.5] {
                let p = probe(x: x, y: y, z: z, size: 0.05)
                #expect(try await overlapVolume(p, piece.skin) > 0.99 * 0.05 * 0.05 * 0.05, "tooth \(n) at \(x)")
                #expect(try await overlapVolume(p, piece.core) < 1e-9, "tooth \(n) at \(x)")
            }
        }
    }

    // MARK: Size and print time

    @Test func `each new piece fits in 80 by 80 mm`() async throws {
        let fit = pieces.jawFit()
        let skin = pieces.rearSkinPiece()
        for (name, g) in [
            ("jaw fit", Union { everything(fit.friction); everything(fit.detent) }),
            ("rear skin", Union { skin.core; skin.skin }),
        ] {
            let b = try #require(try await measure(g).bounds)
            print("SIZE \(name): \(b.size.x) x \(b.size.y) x \(b.size.z)")
            #expect(b.size.x <= 80 && b.size.y <= 80, "\(name) \(b.size)")
            #expect(abs(b.minimum.z) < 1e-9, "\(name)")
        }
    }

    @Test func `each new piece prints in under 25 minutes`() async throws {
        let fit = pieces.jawFit()
        let skin = pieces.rearSkinPiece()
        let jaw = try await PrintTime.minutes(
            rigid: [fit.friction.arm, fit.detent.arm, fit.friction.backbone, fit.detent.backbone],
            tpu: [fit.friction.face, fit.detent.face]
        )
        let rear = try await PrintTime.minutes(rigid: [skin.core], tpu: [skin.skin])
        print("PRINT TIME jaw fit: \(jaw.minutes) min (build \(jaw.buildSeconds) s), rear skin: \(rear.minutes) min (build \(rear.buildSeconds) s)")
        #expect(jaw.minutes < 25)
        #expect(rear.minutes < 25)
        #expect(jaw.buildSeconds < BuildTimeTests.budget && rear.buildSeconds < BuildTimeTests.budget)
    }

    // MARK: Plate

    @Test func `the test pieces include the jaw fit and the rear skin`() {
        #expect(TestPiece.allCases == [.snapFit, .spring, .guides, .jawFit, .rearSkin])
    }

    @Test func `the plate pieces have disjoint bounding boxes`() async throws {
        let placed = pieces.platePieces(of: TestPiece.allCases, spacing: 8)
        #expect(placed.map(\.piece) == TestPiece.allCases)
        var boxes: [(String, BoundingBox3D)] = []
        for p in placed {
            boxes.append(("\(p.piece)", try #require(try await measure(p.all).bounds)))
        }
        // Inside the jaw fit, each of the four loose objects has its own box too
        let fit = pieces.jawFit()
        let x = try #require(placed.first { $0.piece == .jawFit }).x
        for (name, g) in [("friction arm", fit.friction.arm), ("friction jaw", Union { fit.friction.backbone; fit.friction.face }),
                          ("detent arm", fit.detent.arm), ("detent jaw", Union { fit.detent.backbone; fit.detent.face })] {
            boxes.append((name, try #require(try await measure(g.translated(x: x)).bounds)))
        }
        for i in boxes.indices {
            for j in boxes.indices where j > i {
                let a = boxes[i].1, b = boxes[j].1
                // The jaw fit's objects lie inside the jaw fit's own box
                if boxes[i].0 == "jawFit" && j >= placed.count { continue }
                let apart = a.maximum.x <= b.minimum.x + 1e-9 || b.maximum.x <= a.minimum.x + 1e-9
                    || a.maximum.y <= b.minimum.y + 1e-9 || b.maximum.y <= a.minimum.y + 1e-9
                #expect(apart, "\(boxes[i].0) and \(boxes[j].0)")
            }
        }
        // Everything lies on the bed
        let plate = pieces.plate()
        let all = try #require(try await measure(Union { plate.base; plate.backbone; plate.face; plate.skin }).bounds)
        #expect(abs(all.minimum.z) < 1e-9 && all.minimum.x > -1e-9 && all.minimum.y > -1e-9)
    }

    @Test func `the plate puts each new piece in its material`() async throws {
        let fit = pieces.plate(of: [.jawFit])
        #expect(try await solidVolumes(fit.base).count == 2)
        #expect(try await solidVolumes(fit.backbone).count == 2)
        #expect(try await solidVolumes(fit.face).count == 2)
        #expect(try await solidVolumes(fit.skin).isEmpty)
        let rear = pieces.plate(of: [.rearSkin])
        #expect(try await solidVolumes(rear.base).count == 1)
        #expect(try await solidVolumes(rear.skin).count == 1)
        #expect(try await solidVolumes(rear.backbone).isEmpty)
        #expect(try await solidVolumes(rear.face).isEmpty)
        // Each alone starts at the origin
        for g in [Union { fit.base; fit.backbone; fit.face }, Union { rear.base; rear.skin }] {
            let b = try #require(try await measure(g).bounds)
            #expect(abs(b.minimum.x) < 1e-6 && abs(b.minimum.y) < 1e-6 && abs(b.minimum.z) < 1e-9)
        }
    }

    @Test func `the colored plate names the materials of the new pieces`() async throws {
        #expect(try await partNames(pieces.coloredPlate(of: [.jawFit])) == ["Insert backbone (PLA)", "Insert face (TPU)", "Test pieces (PETG)"])
        #expect(try await partNames(pieces.coloredPlate(of: [.rearSkin])) == ["Rear skin (TPU)", "Test pieces (PETG)"])
        #expect(try await partNames(pieces.coloredPlate()) == ["Insert backbone (PLA)", "Insert face (TPU)", "Rear skin (TPU)", "Test pieces (PETG)"])
    }

    // MARK: Viewing

    /// Writes the new pieces and the plate as 3MF files for the viewer when `SPRUE_RENDER_DIR` is set.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil))
    func `write the test pieces for viewing`() async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        let pieces = self.pieces
        let files: [(String, @Sendable () -> any Geometry3D)] = [
            ("jaw fit", { pieces.coloredPlate(of: [.jawFit]) }),
            ("rear skin", { pieces.coloredPlate(of: [.rearSkin]) }),
            ("plate", { pieces.coloredPlate() }),
            ("jaw fit seated", {
                Union {
                    for (n, mode) in Retention.allCases.enumerated() {
                        let s = pieces.seatedJawFit(mode)
                        Union {
                            s.arm.inPart(name: "Arm \(mode)", color: .steelBlue)
                            s.backbone.inPart(name: "Backbone \(mode)", color: .white)
                            s.face.inPart(name: "Face \(mode)", color: .red)
                        }
                        .translated(x: Double(n) * 30)
                    }
                }
            }),
        ]
        for (name, build) in files {
            let file = try await ModelFileGenerator.build(named: name) { build() }
            try await file.write(to: directory.appending(path: "\(name).3mf"))
        }
    }
}
