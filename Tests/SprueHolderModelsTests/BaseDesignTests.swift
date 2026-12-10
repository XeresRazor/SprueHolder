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

    @Test func `each head stands on both of its legs and bridges the opposing arm`() async throws {
        let l = base.layout
        for half in Half.allCases {
            let head = base.head(of: half)
            let postY = try #require(l.armY(of: half).intersection(l.headY(of: half)))
            let legs = l.legSlots(of: half)
            let z = Interval(input.height + 0.5, l.headBottomZ - 0.5)
            for leg in legs {
                // A probe inside the leg's arm slot, clear of the plug void, meets the post
                let slot = l.slots[leg]
                let x = Interval(slot.lower + 0.3, slot.lower + 0.9)
                #expect(try await overlapVolume(box(x, postY, z), head) > 1e-3, "leg \(leg) of \(half)")
            }
            // Between the legs, over the opposing arm, the head is a bridge with nothing below it
            let bridge = Interval(l.slots[legs[0] + 1].lower, l.slots[legs[0] + 1].upper)
            let opposingArm = box(bridge, postY, Interval(input.height + 0.5, l.headBottomZ - 0.5))
            #expect(try await overlapVolume(opposingArm, head) < 1e-9, "bridge \(half)")
            // The bridge is solid above that gap (positive control for the probe's position)
            let above = box(bridge, postY, Interval(l.headBottomZ + 0.1, l.ledgeTopZ - 0.1))
            #expect(try await overlapVolume(above, head) > 1e-3, "bridge top \(half)")
        }
    }

    @Test func `the opposite arm passes under the head with the hook room and no further`() async throws {
        let l = base.layout
        for half in Half.allCases {
            let head = base.head(of: half)
            let arms = base.frame(of: half.other)
            #expect(try await overlapVolume(arms.translated(z: l.hookRoom - 0.01), head) < 1e-9, "\(half)")
            // Positive control: lifted past the hook room the arm runs into the head
            #expect(try await overlapVolume(arms.translated(z: l.hookRoom + 0.2), head) > 1e-3, "lifted \(half)")
            // At rest the arm does not touch the head
            #expect(try await overlapVolume(arms, head) < 1e-9, "at rest \(half)")
        }
    }

    @Test func `the pad is solid from the bed to its top`() async throws {
        let l = base.layout
        for half in Half.allCases {
            let x = l.padX(of: half), y = l.padY(of: half)
            let probe = box(x.expanded(by: -0.5), y.expanded(by: -0.5), Interval(0.1, l.raisedTopZ - 0.1))
            let pad = base.body(of: half)
            let expected = (x.length - 1) * (y.length - 1) * (l.raisedTopZ - 0.2)
            #expect(abs(try await overlapVolume(probe, pad) - expected) < 1e-3, "pad \(half)")
            // Positive control: a probe above the pad's top meets nothing
            let above = box(x, y, Interval(l.raisedTopZ + 0.1, l.raisedTopZ + 1))
            #expect(try await overlapVolume(above, pad) < 1e-9)
        }
    }

    @Test func `nothing of the pad hangs over the opposite half`() async throws {
        let l = base.layout
        let z = input.zClearance
        let squeeze = input.openingTravel + input.preload
        for half in Half.allCases {
            let pad = base.pad(of: half)
            let lifted = base.body(of: half.other).translated(z: z + 0.05)
            #expect(try await overlapVolume(lifted, pad) < 1e-9, "\(half)")
            // Positive control: the lifted opposite body moved to the stop does meet the pad
            let sign = half == .a ? -1.0 : 1.0
            let moved = lifted.translated(y: sign * (squeeze + 0.5))
            #expect(try await overlapVolume(moved, pad) > 1e-3, "moved \(half)")
            // Below the arm tops the pad is all inside its own arm (it overhangs nothing there)
            let low = Intersection { pad; box(Interval(-1000, 1000), Interval(-1000, 1000), Interval(0, input.height)) }
            let arm = box(l.padX(of: half), l.armY(of: half), Interval(0, input.height))
            let lowVolume = try await measure(low).volume
            #expect(lowVolume > 1)
            #expect(abs(try await overlapVolume(low, arm) - lowVolume) < 1e-6, "own arm \(half)")
            // Positive control: an arm of the other half would not contain it
            let wrong = box(l.padX(of: half.other), l.armY(of: half), Interval(0, input.height))
            #expect(try await overlapVolume(low, wrong) < 1e-9)
        }
    }

    @Test(arguments: 2...5)
    func `for every arm count the base is one solid and the halves only meet through the springs`(_ arms: Int) async throws {
        var i = SprueHolderInput.defaults
        i.armsPerHalf = arms
        let b = BaseDesign(i)
        #expect(try await solidVolumes(b.geometry()).count == 1)
        #expect(try await overlapVolume(b.body(of: .a), b.body(of: .b)) < 1e-9)
        for half in Half.allCases {
            #expect(try await solidVolumes(b.body(of: half)).count == 1, "half \(half)")
            let l = b.layout
            // The opposite arms pass under the head, and the lifted ones do not
            let arms = b.frame(of: half.other)
            #expect(try await overlapVolume(arms.translated(z: l.hookRoom - 0.01), b.head(of: half)) < 1e-9)
            #expect(try await overlapVolume(arms.translated(z: l.hookRoom + 0.2), b.head(of: half)) > 1e-3)
        }
    }

    @Test func `squeezing by the opening travel plus the preload brings the pad to the opposite head`() async throws {
        let squeeze = input.openingTravel + input.preload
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

    @Test func `each spring stays inside its slot by the margin`() async throws {
        let l = base.layout
        let springs = base.springs()
        let bounds = try #require(try await measure(springs).bounds)
        let left = l.slots.first!.lower + input.springMargin, right = l.slots.last!.upper - input.springMargin
        #expect(bounds.minimum.x >= left - 1e-6 && bounds.maximum.x <= right + 1e-6)
        // The runs reach the margin line, so the check is tight
        #expect(abs(bounds.minimum.x - left) < 1e-6 && abs(bounds.maximum.x - right) < 1e-6)
        // Nothing of any spring lies in the guide gap beside a slot
        for slot in l.slots {
            let beside = box(Interval(slot.lower - 0.2, slot.lower + input.springMargin - 0.01), Interval(-1, input.depth + 1), Interval(-1, input.height + 1))
            #expect(try await overlapVolume(springs, beside) < 1e-9, "left of slot \(slot)")
            // Positive control: the runs are there just inside the margin
            let inside = box(Interval(slot.lower + input.springMargin + 0.01, slot.lower + input.springMargin + 0.2), Interval(-1, input.depth + 1), Interval(-1, input.height + 1))
            #expect(try await overlapVolume(springs, inside) > 1e-3, "inside slot \(slot)")
        }
    }

    @Test func `the springs stay out of the exit shafts`() async throws {
        let l = base.layout
        for half in Half.allCases {
            #expect(try await overlapVolume(base.springs(), base.exitShaft(of: half)) < 1e-9, "half \(half)")
        }
        // Positive control: a column the width of the shaft stretched in Y over the springs of the
        // slot nearest the shaft does meet a spring
        let reach = base.plugReach
        let wide = box(
            Interval(center: l.slots[l.slotP].center, length: 2 * reach.x),
            Interval(-1, input.depth + 1), Interval(-1, input.height + 1)
        )
        #expect(try await overlapVolume(base.springs(), wide) > 1e-3)
    }

    @Test func `a base squeezed by the opening travel plus the preload is still one solid with open gaps`() async throws {
        let squeeze = input.openingTravel + input.preload
        let springs = base.springs(squeezed: squeeze)
        let solids = try await solidVolumes(springs)
        // One spring per arm: each is one solid
        #expect(solids.count == base.layout.slots.count)
        // Geometric probes at the middle of the first spring: each gap is empty and each run solid
        let l = base.layout
        let design = SpringDesign(
            thickness: input.beamThickness, length: input.springLength - squeeze,
            width: l.armWidth - 2 * input.springMargin, folds: input.folds, height: input.height
        )
        let x = l.slots[l.slotIndices(of: .a)[0]].center
        let y0 = l.springY(of: .a).lower + squeeze / 2
        func fill(_ y: Double) async throws -> Double {
            let probe = box(Interval(center: x, length: 0.05), Interval(center: y0 + y, length: 0.05), Interval(0, input.height))
            return try await measure(Intersection { springs; probe }).volume / (0.05 * 0.05 * input.height)
        }
        for i in 0..<(input.folds - 1) {
            #expect(try await fill((design.runY(i).upper + design.runY(i + 1).lower) / 2) < 1e-9, "gap \(i)")
            #expect(try await fill(design.runY(i).center) > 0.99, "run \(i)")
        }
    }

    @Test func `a squeezed base is still one solid`() async throws {
        let solids = try await solidVolumes(base.geometry(squeezed: input.preload))
        #expect(solids.count == 1)
    }

    @Test func `the plug slot passes through the ledge`() async throws {
        let l = base.layout
        let slot = Interval(center: l.jawCenterX, length: input.prongGap + 2 * input.prongThickness)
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
                Interval(center: l.jawCenterX + slotWidth(base) / 2 + 0.5, length: 0.4), y,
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
                Interval(center: l.jawCenterX, length: input.prongGap + 2 * input.prongThickness + 2 * input.hookDepth),
                y, Interval(-1, l.headBottomZ - 0.01)
            )
            #expect(try await overlapVolume(probe, base.geometry()) < 1e-9, "half \(half)")
            // Positive control: just outside the shaft the arms are solid.
            let reachX = base.plugReach.x
            for side in [-1.0, 1.0] {
                let beside = box(
                    Interval(center: l.jawCenterX + side * (reachX + 0.5), length: 0.4), y,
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
            let x = Interval(center: l.jawCenterX, length: input.faceWidth)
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
