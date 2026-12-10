import Testing
import Cadova
@testable import SprueHolderModels

struct FitTests {
    let design = SprueHolderDesign(SprueHolderInput.defaults)
    var input: SprueHolderInput { design.input }
    var layout: SprueHolderLayout { design.layout }

    func insert(_ half: Half, squeezed: Double = 0) -> any Geometry3D {
        Union {
            design.installedBackbone(of: half, squeezed: squeezed)
            design.installedFace(of: half, squeezed: squeezed)
        }
    }

    @Test func `an insert fits its pocket and plug slot with no overlap`() async throws {
        for half in Half.allCases {
            let overlap = try await overlapVolume(insert(half), design.base())
            #expect(overlap < 1e-6, "half \(half): overlap \(overlap)")
        }
    }

    @Test func `the overlap probe sees an insert that is out of place`() async throws {
        // Positive control for the no-overlap tests: shifted by a head wall, the insert hits the base
        for half in Half.allCases {
            let sign = half == .a ? 1.0 : -1.0
            let shifted = insert(half).translated(y: sign * input.headWall)
            #expect(try await overlapVolume(shifted, design.base()) > 1)
            let sideways = insert(half).translated(x: input.headWall + input.pocketClearance)
            #expect(try await overlapVolume(sideways, design.base()) > 1)
        }
        // An insert at its printed position does not fit the squeezed base, which has moved in
        let squeezedBase = design.base(squeezed: input.preload)
        #expect(try await overlapVolume(insert(.a), squeezedBase) > 1e-3)
    }

    @Test func `both inserts fit together at the printed position`() async throws {
        let both = Union { insert(.a); insert(.b) }
        #expect(try await overlapVolume(both, design.base()) < 1e-6)
    }

    @Test func `the two inserts overlap by the preload at the printed position`() async throws {
        let overlap = try await overlapVolume(insert(.a), insert(.b))
        // The overlap is the preload across the whole face, over the body height, minus the grooves
        let full = input.preload * input.faceWidth * layout.input.pocketDepth
        #expect(overlap > 0)
        #expect(overlap < input.preload * input.faceWidth * (input.pocketDepth + input.jawHeight))
        #expect(overlap > 0.5 * full)
    }

    @Test func `squeezed by the preload the inserts just touch`() async throws {
        let a = insert(.a, squeezed: input.preload)
        let b = insert(.b, squeezed: input.preload)
        #expect(try await overlapVolume(a, b) < 1e-6)
    }

    @Test func `squeezed by the preload the inserts still fit the squeezed base`() async throws {
        let base = design.base(squeezed: input.preload)
        let both = Union { insert(.a, squeezed: input.preload); insert(.b, squeezed: input.preload) }
        #expect(try await overlapVolume(both, base) < 1e-6)
    }

    @Test func `an insert sits on its ledge`() async throws {
        let bounds = try #require(try await measure(design.installedBackbone(of: .a)).bounds)
        // The plug reaches down below the head; the top is the insert top
        #expect(abs(bounds.maximum.z - layout.insertTopZ) < 1e-6)
        #expect(abs(bounds.minimum.z - (layout.headBottomZ - input.hookClearance - input.hookLength)) < 1e-6)
        // The hooks stay above the arms
        #expect(bounds.minimum.z > input.height)
    }

    @Test func `the hooks lock under the ledge`() async throws {
        // Without the head's ledge slot clearance the hooks would overlap the ledge. They reach
        // out past the slot, so a ledge copy with no slot overlaps the hooks.
        let l = layout
        let solidLedge = box(
            l.headX(of: .a), l.headY(of: .a), Interval(l.headBottomZ, l.ledgeTopZ)
        )
        let hooks = design.installedBackbone(of: .a)
        let overlap = try await overlapVolume(hooks, solidLedge)
        // The prongs themselves fill the slot, so the unslotted ledge overlaps them. The hooks sit
        // below the ledge, so they add nothing: the overlap is the prongs through the ledge only.
        // Through the ledge each prong is full length along Y (the neck is above the ledge).
        let perProng = input.prongThickness * input.ledgeThickness * l.plugLength
        let prongs = 2 * perProng
        #expect(abs(overlap - prongs) < 1e-3, "overlap \(overlap), prongs \(prongs)")
        // A hook's flat face is the hook clearance below the ledge's underside
        let bounds = try #require(try await measure(Intersection {
            hooks
            box(Interval(-1000, 1000), Interval(-1000, 1000), Interval(l.headBottomZ - 0.5, l.headBottomZ - 0.01))
        }).bounds)
        let expectedWidth = input.prongGap + 2 * input.prongThickness + 2 * input.hookDepth
        #expect(bounds.size.x > expectedWidth - 0.2)
    }

    @Test func `the hook clearance leaves a gap between the hooks and the ledge`() async throws {
        let c = input.hookClearance
        for half in Half.allCases {
            let up = { (dz: Double) in self.insert(half).translated(z: dz) }
            #expect(try await overlapVolume(up(c - 0.01), design.base()) < 1e-6, "half \(half)")
            // Positive control: lifted past the clearance, the hooks run into the ledge
            #expect(try await overlapVolume(up(c + 0.2), design.base()) > 1e-3, "half \(half)")
        }
    }

    @Test func `a broken plug stub can move down through the slot`() async throws {
        // Push the plug straight down past the ledge and out through the shaft: it clears the base.
        let l = layout
        let plug = Intersection {
            design.installedBackbone(of: .a)
            box(Interval(-1000, 1000), Interval(-1000, 1000), Interval(-1000, l.ledgeTopZ))
        }
        let pushed = plug.translated(z: -(input.ledgeThickness + input.hookClearance + input.hookLength + 0.5))
        #expect(try await overlapVolume(pushed, design.base()) < 1e-6)
        // Positive control: pushed the wrong way, up, the hooks run into the ledge
        let short = plug.translated(z: input.ledgeThickness / 2)
        #expect(try await overlapVolume(short, design.base()) > 1e-3)
    }

    @Test func `the assembly has the base and both inserts as separate solids`() async throws {
        let parts = design.assembly(opening: 0)
        #expect(try await solidVolumes(parts.base).count == 1)
        #expect(try await solidVolumes(parts.backbones).count == 2)
        // The faces touch each other at the squeezed jaws, so they fuse into one solid. Each face
        // alone is one solid, and together they have twice the volume of one.
        #expect(try await solidVolumes(parts.faces).count == 1)
        let one = try await solidVolumes(design.installedFace(of: .a))
        #expect(one.count == 1)
        #expect(abs(try await solidVolumes(parts.faces)[0] - 2 * one[0]) < 1e-3)
        // Positive control: with the faces a gap apart (squeezed past touching) the faces are two solids
        let apart = Union {
            design.installedFace(of: .a, squeezed: input.preload + 1)
            design.installedFace(of: .b, squeezed: input.preload + 1)
        }
        #expect(try await solidVolumes(apart).count == 2)
    }

    @Test func `the description reports the holder`() {
        #expect(design.description.contains("Base"))
        #expect(design.description.contains("mm"))
    }
}
