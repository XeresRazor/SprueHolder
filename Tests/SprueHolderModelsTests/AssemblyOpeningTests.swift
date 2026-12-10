import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The assembly preview is squeezed open by `preload + openingTravel * opening`, with `opening`
/// clamped to 0...1. The expected values here come from that formula and from the geometry's own
/// extents, not from the code under test.
struct AssemblyOpeningTests {
    let design = SprueHolderDesign(SprueHolderInput.defaults)
    var input: SprueHolderInput { design.input }

    /// The squeeze the brief's formula gives for an opening.
    func squeeze(_ opening: Double) -> Double {
        input.preload + input.openingTravel * min(max(opening, 0), 1)
    }

    /// The bounds of the base and the volume of each of the three groups of the assembly.
    func measured(_ opening: Double?) async throws -> (base: BoundingBox3D, volumes: [Double], faces: BoundingBox3D) {
        let parts = opening.map { design.assembly(opening: $0) } ?? design.assembly()
        let base = try await measure(parts.base)
        let backbones = try await measure(parts.backbones)
        let faces = try await measure(parts.faces)
        return (try #require(base.bounds), [base.volume, backbones.volume, faces.volume], try #require(faces.bounds))
    }

    @Test func `the default preview opening is half`() {
        #expect(SprueHolderDesign.defaultPreviewOpening == 0.5)
        #expect(OverviewDiagram.openFraction == SprueHolderDesign.defaultPreviewOpening)
    }

    @Test func `the base is squeezed by the preload plus the opening travel times the opening`() async throws {
        // Each half moves toward the other by half the squeeze, so the base is shorter by the squeeze
        for opening in [0.0, 0.25, 0.5, 1.0] {
            let size = try await measured(opening).base.size.y
            #expect(abs(size - (input.depth - squeeze(opening))) < 1e-6, "opening \(opening)")
        }
        // Control: a squeeze that is 0.5 mm larger is not what the assembly shows
        let size = try await measured(1).base.size.y
        #expect(abs(size - (input.depth - squeeze(1) - 0.5)) > 0.4)
        // At opening 0 the squeeze is exactly the preload
        let installed = try await measured(0).base.size.y
        #expect(abs(installed - (input.depth - input.preload)) < 1e-6)
    }

    @Test func `at opening 0 the inserts just touch and they open by the opening travel at 1`() async throws {
        // The two faces fuse into one solid when they touch, and are two solids when they are apart
        #expect(try await solidVolumes(design.assembly(opening: 0).faces).count == 1)
        #expect(try await solidVolumes(design.assembly(opening: 0.05).faces).count == 2)
        // No overlap at opening 0: the faces together have twice the volume of one
        let one = try await measure(design.installedFace(of: .a)).volume
        let both = try await measure(design.assembly(opening: 0).faces).volume
        #expect(abs(both - 2 * one) < 1e-3)
        // Control: squeezed 0.5 mm less than the preload the two faces do overlap
        let overlapping = Union {
            design.installedFace(of: .a, squeezed: input.preload - 0.5)
            design.installedFace(of: .b, squeezed: input.preload - 0.5)
        }
        #expect(try await measure(overlapping).volume < 2 * one - 1e-3)
        // The gap between the two faces is the opening travel at opening 1
        for (opening, gap) in [(0.5, input.openingTravel / 2), (1.0, input.openingTravel)] {
            let faces = try await ModelFileGenerator.evaluate { e in
                var boxes: [BoundingBox3D] = []
                for part in await e.components(of: design.assembly(opening: opening).faces) {
                    if let box = await e.bounds(of: part) { boxes.append(box) }
                }
                return boxes.sorted { $0.minimum.y < $1.minimum.y }
            }
            #expect(faces.count == 2, "opening \(opening)")
            #expect(abs((faces[1].minimum.y - faces[0].maximum.y) - gap) < 1e-6, "opening \(opening)")
        }
    }

    @Test func `at opening 1 the pad of half A meets the back wall of half B's head`() async throws {
        // The assembly's base is squeezed by the formula's value; the pad against the head, moved by it
        func overlap(_ total: Double) async throws -> Double {
            try await overlapVolume(
                design.baseDesign.pad(of: .a).translated(y: total / 2),
                design.baseDesign.head(of: .b).translated(y: -total / 2)
            )
        }
        let full = squeeze(1)
        #expect(abs(full - (input.preload + input.openingTravel)) < 1e-12)
        #expect(try await overlap(full) < 1e-9)
        // Control: a squeeze 0.5 mm larger drives the pad into the head
        #expect(try await overlap(full + 0.5) > 1e-3)
        // At half the opening there is still room, and the squeeze is between the two ends
        #expect(try await overlap(squeeze(0.5) + input.openingTravel / 2 - 0.01) < 1e-9)
        #expect(squeeze(0) < squeeze(0.5) && squeeze(0.5) < squeeze(1))
    }

    @Test func `an opening outside 0 to 1 is clamped`() async throws {
        let zero = try await measured(0), one = try await measured(1)
        for (value, expected) in [(-3.0, zero), (-0.001, zero), (7.0, one), (1.0001, one)] {
            let result = try await measured(value)
            #expect(result.base.size.y == expected.base.size.y, "opening \(value)")
            #expect(result.faces.size.y == expected.faces.size.y, "opening \(value)")
            #expect(result.volumes == expected.volumes, "opening \(value)")
        }
        // Control: the two ends are different, so the clamp check can fail
        #expect(abs(zero.base.size.y - one.base.size.y - input.openingTravel) < 1e-6)
        #expect(zero.faces.size.y != one.faces.size.y)
    }

    @Test func `the default assembly is the assembly at the default preview opening`() async throws {
        let plain = try await measured(nil)
        let half = try await measured(SprueHolderDesign.defaultPreviewOpening)
        #expect(plain.base.size.y == half.base.size.y)
        #expect(plain.faces.size.y == half.faces.size.y)
        #expect(plain.volumes == half.volumes)
        // Control: it is not the installed state or the fully open state
        for other in [0.0, 1.0] {
            let result = try await measured(other)
            #expect(abs(plain.base.size.y - result.base.size.y) > 1)
        }
    }
}
