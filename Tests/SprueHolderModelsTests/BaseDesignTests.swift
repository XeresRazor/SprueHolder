import Testing
import Cadova
@testable import SprueHolderModels

struct BaseDesignTests {
    let base = BaseDesign(SprueHolderInput.defaults)
    var input: SprueHolderInput { base.layout.input }

    @Test func `the base is one solid`() async throws {
        let solids = try await solidVolumes(base.geometry())
        #expect(solids.count == 1)
    }

    @Test func `each half is one solid`() async throws {
        for half in Half.allCases {
            let solids = try await solidVolumes(base.body(of: half))
            #expect(solids.count == 1, "half \(half)")
        }
    }

    @Test func `the halves never touch except through the springs`() async throws {
        let overlap = try await overlapVolume(base.body(of: .a), base.body(of: .b))
        #expect(overlap < 1e-9)
    }

    @Test func `the halves are separated by the guide clearance`() async throws {
        // Grow half A's body outward by slightly less than the smallest gap: still no contact.
        let guide = input.guideClearance
        let grown = base.body(of: .a).offset(amount: guide - 0.01, style: .miter)
        let overlap = try await overlapVolume(grown, base.body(of: .b))
        #expect(overlap < 1e-9)
    }

    @Test func `the base sits on the bed and fills the footprint`() async throws {
        let m = try await measure(base.geometry())
        let bounds = try #require(m.bounds)
        #expect(abs(bounds.minimum.z) < 1e-9)
        #expect(abs(bounds.minimum.x) < 1e-6)
        #expect(abs(bounds.minimum.y) < 1e-6)
        #expect(abs(bounds.maximum.x - input.width) < 1e-6)
        #expect(abs(bounds.maximum.y - input.depth) < 1e-6)
    }

    @Test func `the highest point is the head top`() async throws {
        let bounds = try #require(try await measure(base.geometry()).bounds)
        #expect(abs(bounds.maximum.z - base.layout.headTopZ) < 1e-6)
    }

    @Test func `the raised plates clear the opposite arms`() async throws {
        // Everything above the arms is at least the Z clearance above the other half's arms,
        // in both directions.
        let l = base.layout
        let z = input.zClearance
        for half in Half.allCases {
            let arms = Union {
                for k in l.slotIndices(of: half) {
                    box(l.slots[k], l.armY(of: half), Interval(0, input.height))
                }
            }
            let other = base.body(of: half.other)
            let raised = arms.translated(z: z - 0.01)
            #expect(try await overlapVolume(raised, other) < 1e-9, "arms of \(half)")
            // Positive control: lifted past the clearance, the arms meet the raised plates.
            let lifted = arms.translated(z: z + 0.05)
            #expect(try await overlapVolume(lifted, other) > 1e-3, "lifted arms of \(half)")
        }
    }

    @Test func `squeezing by the stroke plus the preload brings the pad to the opposite head`() async throws {
        let squeeze = input.stroke + input.preload
        // The pad of A against the head of B, moved toward each other by `total` in all.
        func padHeadOverlap(_ total: Double) async throws -> Double {
            try await overlapVolume(
                base.pad(of: .a).translated(y: total / 2),
                base.head(of: .b).translated(y: -total / 2)
            )
        }
        #expect(try await padHeadOverlap(squeeze - 0.01) < 1e-9)
        #expect(try await padHeadOverlap(squeeze + 0.5) > 1e-3)

        // The whole bodies do not touch at the stop, and do just beyond it.
        let a = base.body(of: .a).translated(y: squeeze / 2)
        let b = base.body(of: .b).translated(y: -squeeze / 2)
        #expect(try await overlapVolume(a, b) < 1e-9)
        let beyond = base.body(of: .a).translated(y: squeeze / 2 + 0.5)
        let bBeyond = base.body(of: .b).translated(y: -squeeze / 2 - 0.5)
        #expect(try await overlapVolume(beyond, bBeyond) > 1e-3)
    }

    @Test func `the springs join the halves`() async throws {
        let withSprings = try await measure(base.geometry()).volume
        let withoutSprings = try await measure(Union { base.body(of: .a); base.body(of: .b) }).volume
        #expect(withSprings > withoutSprings)
    }

    @Test func `each spring stays inside its arm's width`() {
        let extent = input.waveAmplitude + input.beamThickness / 2
        #expect(extent < base.layout.armWidth / 2)
    }

    @Test func `a squeezed base is still one solid`() async throws {
        let solids = try await solidVolumes(base.geometry(squeezed: input.preload))
        #expect(solids.count == 1)
    }

    @Test func `the plug slot passes through the ledge`() async throws {
        let l = base.layout
        let slot = Interval(center: l.centerX, length: input.prongGap + 2 * input.prongThickness)
        for half in Half.allCases {
            let y = Interval(center: l.plugCenterY(of: half), length: l.plugLength)
            let head = base.head(of: half)
            // Through the ledge, from the head bottom up to the ledge top: empty.
            let through = box(slot, y, Interval(l.headBottomZ - 0.5, l.ledgeTopZ + 0.5))
            #expect(try await overlapVolume(through, base.body(of: half)) < 1e-9, "slot \(half)")
            // Just above the ledge, inside the pocket: empty too.
            let above = box(slot, y, Interval(l.ledgeTopZ + 0.1, l.ledgeTopZ + 0.5))
            #expect(try await overlapVolume(above, base.body(of: half)) < 1e-9, "pocket \(half)")
            // Positive control: beside the slot the ledge is solid.
            let beside = box(
                Interval(center: l.centerX + slotWidth(base) / 2 + 0.5, length: 0.4), y,
                Interval(l.headBottomZ + 0.1, l.ledgeTopZ - 0.1)
            )
            #expect(try await overlapVolume(beside, head) > 1e-3, "ledge \(half)")
        }
    }

    @Test func `a shaft runs through the arms under each plug slot`() async throws {
        let l = base.layout
        for half in Half.allCases {
            let y = Interval(center: l.plugCenterY(of: half), length: l.plugLength)
            let probe = box(
                Interval(center: l.centerX, length: input.prongGap + 2 * input.prongThickness + 2 * input.hookDepth),
                y, Interval(-1, l.headBottomZ - 0.01)
            )
            #expect(try await overlapVolume(probe, base.geometry()) < 1e-9, "half \(half)")
            // Positive control: just outside the shaft the arms are solid.
            let reachX = base.plugReach.x
            for side in [-1.0, 1.0] {
                let beside = box(
                    Interval(center: l.centerX + side * (reachX + 0.5), length: 0.4), y,
                    Interval(0, input.height)
                )
                #expect(try await overlapVolume(beside, base.geometry()) > 1e-3, "beside \(half) \(side)")
            }
        }
    }

    @Test func `each pocket is open at the top and at the front`() async throws {
        let l = base.layout
        for half in Half.allCases {
            let head = base.head(of: half)
            let face = l.faceY(of: half), back = l.backY(of: half)
            let insertY = Interval(min(face, back), max(face, back))
            let x = Interval(center: l.centerX, length: input.faceWidth)
            let z = Interval(l.ledgeTopZ + 0.01, l.headTopZ)
            // The space for the insert body is clear of the walls.
            #expect(try await overlapVolume(box(x, insertY, z), head) < 1e-6, "pocket \(half)")
            // The back wall is solid just behind it.
            let wallY = half == .a ? Interval(back, back + 0.2) : Interval(back - 0.2, back)
            #expect(try await overlapVolume(box(x, wallY, z), head) > 1e-3, "wall \(half)")
            // The front is open: nothing between the pocket and the head's front edge.
            let front = l.pocketY(of: half)
            let frontEdge = half == .a ? Interval(front.lower, front.lower + 0.3) : Interval(front.upper - 0.3, front.upper)
            #expect(try await overlapVolume(box(x, frontEdge, z), head) < 1e-6, "front \(half)")
        }
    }

    @Test func `the head has a floor under the pocket`() async throws {
        let l = base.layout
        for half in Half.allCases {
            let y = l.pocketY(of: half)
            let near = half == .a ? Interval(y.lower + 0.1, y.lower + 0.5) : Interval(y.upper - 0.5, y.upper - 0.1)
            let probe = box(l.pocketX.expanded(by: -0.1), near, Interval(l.headBottomZ + 0.1, l.ledgeTopZ - 0.1))
            #expect(try await overlapVolume(probe, base.body(of: half)) > 1e-3, "half \(half)")
        }
    }
}

private func slotWidth(_ base: BaseDesign) -> Double { base.slotWidth }
