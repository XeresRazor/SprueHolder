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

struct RearSkinPieceTests {
    let pieces = TestPieceDesign(SprueHolderInput.defaults)
    var input: SprueHolderInput { pieces.input }
    var layout: SprueHolderLayout { SprueHolderLayout(input) }

    func probe(x: Double, y: Double, z: Double, size: Double = 0.08) -> any Geometry3D {
        box(Interval(center: x, length: size), Interval(center: y, length: size), Interval(center: z, length: size))
    }

    // MARK: Rear skin

    @Test func `the rear skin piece is the real core and skin of half A in a 24 mm slab`() async throws {
        let piece = pieces.rearSkinPiece()
        let sliceX = pieces.rearSkinSliceX
        #expect(abs(sliceX.length - TestPieceDesign.rearSkinSliceWidth) < 1e-9)
        let frame = BaseDesign(layout: layout)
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
        let width = TestPieceDesign.rearSkinSliceWidth, start = layout.skinStartZ
        for i in 1..<(c.count - 1) {
            let n = normal(i)
            // Just inside the curve: skin above the start of the skin, core below it
            let z = c[i].z - 0.1 * n.z
            let material = z > start + 0.05 ? piece.skin : z < start - 0.05 ? piece.core : solid
            for x in [1.0, width / 2, width - 1] {
                let inner = probe(x: x, y: c[i].y - 0.1 * n.y, z: z)
                let outer = probe(x: x, y: c[i].y + 0.1 * n.y, z: c[i].z + 0.1 * n.z)
                #expect(try await overlapVolume(inner, material) > 0.99 * 0.08 * 0.08 * 0.08, "inside at \(i), \(x)")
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

    @Test func `the rear skin piece fits in 80 by 80 mm`() async throws {
        let skin = pieces.rearSkinPiece()
        let b = try #require(try await measure(Union { skin.core; skin.skin }).bounds)
        print("SIZE rear skin: \(b.size.x) x \(b.size.y) x \(b.size.z)")
        #expect(b.size.x <= 80 && b.size.y <= 80, "\(b.size)")
        #expect(abs(b.minimum.z) < 1e-9)
    }

    @Test func `the rear skin piece prints in under 25 minutes`() async throws {
        let skin = pieces.rearSkinPiece()
        let rear = try await PrintTime.minutes(rigid: [skin.core], tpu: [skin.skin])
        print("PRINT TIME rear skin: \(rear.minutes) min (build \(rear.buildSeconds) s)")
        #expect(rear.minutes < 25)
        #expect(rear.buildSeconds < BuildTimeTests.budget)
    }

    // MARK: Plate

    @Test func `the test pieces are the spring, the guides and the rear skin`() {
        #expect(TestPiece.allCases == [.spring, .guides, .rearSkin])
    }

    @Test func `the plate pieces have disjoint bounding boxes and do not overlap`() async throws {
        let placed = pieces.platePieces(of: TestPiece.allCases, spacing: 8)
        #expect(placed.map(\.piece) == TestPiece.allCases)
        var boxes: [(String, BoundingBox3D)] = []
        for p in placed {
            boxes.append(("\(p.piece)", try #require(try await measure(p.all).bounds)))
        }
        for i in boxes.indices {
            for j in boxes.indices where j > i {
                let a = boxes[i].1, b = boxes[j].1
                let apart = a.maximum.x <= b.minimum.x + 1e-9 || b.maximum.x <= a.minimum.x + 1e-9
                    || a.maximum.y <= b.minimum.y + 1e-9 || b.maximum.y <= a.minimum.y + 1e-9
                #expect(apart, "\(boxes[i].0) and \(boxes[j].0)")
                #expect(try await overlapVolume(placed[i].all, placed[j].all) < 1e-9, "\(boxes[i].0) and \(boxes[j].0)")
            }
        }
        // Everything lies on the bed
        let plate = pieces.plate()
        let all = try #require(try await measure(Union { plate.base; plate.skin }).bounds)
        #expect(abs(all.minimum.z) < 1e-9 && all.minimum.x > -1e-9 && all.minimum.y > -1e-9)
    }

    @Test func `the plate puts the rear skin piece in its materials`() async throws {
        let rear = pieces.plate(of: [.rearSkin])
        #expect(try await solidVolumes(rear.base).count == 1)
        #expect(try await solidVolumes(rear.skin).count == 1)
        // Alone it starts at the origin
        let b = try #require(try await measure(Union { rear.base; rear.skin }).bounds)
        #expect(abs(b.minimum.x) < 1e-6 && abs(b.minimum.y) < 1e-6 && abs(b.minimum.z) < 1e-9)
    }

    @Test func `the colored plate names the materials`() async throws {
        #expect(try await partNames(pieces.coloredPlate(of: [.rearSkin])) == ["Rear skin (TPU)", "Test pieces (PETG)"])
        #expect(try await partNames(pieces.coloredPlate()) == ["Rear skin (TPU)", "Test pieces (PETG)"])
    }

    // MARK: Viewing

    /// Writes the rear skin piece and the plate as 3MF files for the viewer when `SPRUE_RENDER_DIR` is set.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil))
    func `write the test pieces for viewing`() async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        let pieces = self.pieces
        let files: [(String, @Sendable () -> any Geometry3D)] = [
            ("rear skin", { pieces.coloredPlate(of: [.rearSkin]) }),
            ("plate", { pieces.coloredPlate() }),
        ]
        for (name, build) in files {
            let file = try await ModelFileGenerator.build(named: name) { build() }
            try await file.write(to: directory.appending(path: "\(name).3mf"))
        }
    }
}
