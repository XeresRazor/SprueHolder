import Testing
import Cadova
@testable import SprueHolderModels

/// The names of the solid parts of a geometry, sorted, and the bounds of each by name.
private func partNames(_ geometry: any Geometry3D) async throws -> [String] {
    try await ModelFileGenerator.evaluate { e in
        await e.parts(of: geometry).keys.map(\.name).sorted()
    }
}

struct TestPieceTests {
    let pieces = TestPieceDesign(SprueHolderInput.defaults)
    var input: SprueHolderInput { pieces.input }

    // MARK: Snap fit

    @Test func `the snap head is one small solid at the origin`() async throws {
        let m = try await measure(pieces.snapHead())
        let bounds = try #require(m.bounds)
        #expect(try await solidVolumes(pieces.snapHead()).count == 1)
        #expect(abs(bounds.minimum.x) < 1e-6 && abs(bounds.minimum.y) < 1e-6 && abs(bounds.minimum.z) < 1e-9)
        // Measured: 39.425 x 11.75 x 17.15, so these bounds are about 20 percent above
        #expect(bounds.size.x < 47.5 && bounds.size.y < 15 && bounds.size.z < 21)
    }

    @Test func `the snap head has a plate under the whole head and a post under each leg`() async throws {
        let l = pieces.snapLayout
        let head = pieces.snapHead()
        func atOrigin(_ x: Interval, _ y: Interval, _ z: Interval) -> any Geometry3D {
            box(Interval(x.lower - (l.headX(of: .a).lower - 2), x.upper - (l.headX(of: .a).lower - 2)),
                Interval(y.lower - (l.headY(of: .a).lower - 2), y.upper - (l.headY(of: .a).lower - 2)), z)
        }
        let y = l.headY(of: .a)
        let postY = y.lower + 1
        let legs = l.legSlots(of: .a)
        let bridgeSlot = l.slots[legs[0] + 1]
        // The plate lies under the bridge too, and under the margin around the head
        let plateProbe = atOrigin(bridgeSlot, Interval(postY, postY + 1), Interval(0.1, pieces.input.height - 0.1))
        #expect(try await overlapVolume(plateProbe, head) > 1e-3)
        let margin = atOrigin(Interval(l.headX(of: .a).lower - 1.5, l.headX(of: .a).lower - 0.5), Interval(postY, postY + 1), Interval(0.1, 1))
        #expect(try await overlapVolume(margin, head) > 1e-3)
        // A post stands on the plate under each leg, and none under the bridge
        let z = Interval(pieces.input.height + 0.5, l.headBottomZ - 0.5)
        for leg in legs {
            let slot = l.slots[leg]
            let probe = atOrigin(Interval(slot.lower + 0.3, slot.lower + 0.9), Interval(postY, postY + 1), z)
            #expect(try await overlapVolume(probe, head) > 1e-3, "leg \(leg)")
        }
        #expect(try await overlapVolume(atOrigin(bridgeSlot, Interval(postY, postY + 1), z), head) < 1e-9)
    }

    @Test func `the snap insert seats in the snap head with no overlap`() async throws {
        let seated = pieces.seatedSnapInsert()
        let both = Union { seated.backbone; seated.face }
        #expect(try await overlapVolume(both, pieces.snapHead()) < 1e-6)
    }

    @Test func `the seating probe can detect an overlap with the head`() async throws {
        // Positive control: shifted 0.5 mm in Y, into the head's side wall region, the insert overlaps
        let seated = pieces.seatedSnapInsert()
        let shifted = Union { seated.backbone; seated.face }.translated(y: 0.5)
        #expect(try await overlapVolume(shifted, pieces.snapHead()) > 1e-3)
    }

    @Test func `a seated snap insert cannot be pulled up`() async throws {
        let seated = pieces.seatedSnapInsert()
        let pulled = seated.backbone.translated(z: 0.5)
        #expect(try await overlapVolume(pulled, pieces.snapHead()) > 1e-3)
    }

    @Test func `a broken plug stub falls out through the shaft`() async throws {
        let seated = pieces.seatedSnapInsert()
        let plug = Intersection {
            seated.backbone
            box(Interval(-1000, 1000), Interval(-1000, 1000), Interval(-1000, pieces.snapLedgeTopZ))
        }
        let finalPush = input.ledgeThickness + input.hookClearance + input.hookLength + 0.5
        let head = pieces.snapHead()
        // The whole swept path is clear, not only the end position
        for push in [0.5, 1.0, 2.0, 3.0, finalPush] {
            #expect(try await overlapVolume(plug.translated(z: -push), head) < 1e-6, "push \(push)")
        }
        // The stub ends below the ledge, in or below the plate, so it went through the shaft
        let pushedBounds = try #require(try await measure(plug.translated(z: -finalPush)).bounds)
        let headBounds = try #require(try await measure(head).bounds)
        #expect(pushedBounds.minimum.z < pieces.snapLedgeTopZ - input.ledgeThickness)
        #expect(pushedBounds.minimum.z > headBounds.minimum.z - 10)
        #expect(pushedBounds.maximum.z > headBounds.minimum.z && pushedBounds.minimum.z < input.height)
    }

    @Test func `the stub probe can detect an overlap with the head`() async throws {
        // Positive controls for the probe above. The hooks are wedges that are widest at the ledge's
        // underside, so a stub pushed down never touches the head at any distance. The probe
        // does overlap when the stub is moved up into the ledge, or sideways into the shaft wall.
        let seated = pieces.seatedSnapInsert()
        let plug = Intersection {
            seated.backbone
            box(Interval(-1000, 1000), Interval(-1000, 1000), Interval(-1000, pieces.snapLedgeTopZ))
        }
        #expect(try await overlapVolume(plug.translated(z: 0.2), pieces.snapHead()) > 1e-3)
        #expect(try await overlapVolume(plug.translated(x: 0.5), pieces.snapHead()) > 1e-3)
    }

    @Test func `the snap insert prints face up on the bed`() async throws {
        let insert = pieces.snapInsert
        let printed = insert.printOrientation(Union { insert.backbone(); insert.face() })
        let bounds = try #require(try await measure(printed).bounds)
        #expect(abs(bounds.minimum.z) < 1e-9)
        #expect(abs(bounds.maximum.z - insert.input.insertThickness) < 1e-9)
    }

    // MARK: Spring

    @Test func `the spring piece is one solid spanning two spines and two springs`() async throws {
        #expect(try await solidVolumes(pieces.spring()).count == 1)
        let bounds = try #require(try await measure(pieces.spring()).bounds)
        let armWidth = SprueHolderLayout(input).armWidth
        #expect(abs(bounds.size.x - 2 * armWidth) < 1e-6)
        #expect(abs((bounds.minimum.x + bounds.maximum.x) / 2 - armWidth) < 1e-6)
        let expected = 2 * input.spineThickness + input.springLength
        #expect(abs(bounds.size.y - expected) < 1e-6)
        #expect(abs(bounds.size.z - input.height) < 1e-9)
    }

    @Test func `the spring piece has a spring in each arm width and none between`() async throws {
        let armWidth = SprueHolderLayout(input).armWidth
        let midY = input.spineThickness + input.springLength / 2
        func probe(_ x: Interval) -> any Geometry3D {
            box(x, Interval(midY - 0.5, midY + 0.5), Interval(-1, input.height + 1))
        }
        // Positive controls: a probe over each spring's x range meets the piece
        for i in 0..<2 {
            let x = armWidth * (0.5 + Double(i))
            let hit = try await overlapVolume(probe(Interval(x - armWidth / 2, x + armWidth / 2)), pieces.spring())
            #expect(hit > 1e-3, "spring \(i)")
        }
        // The beams stay at least 0.3 mm inside their arm, so the shared edge is clear at mid length
        let gap = try await overlapVolume(
            probe(Interval(armWidth - 0.25, armWidth + 0.25)),
            pieces.spring()
        )
        #expect(gap < 1e-9)
    }

    @Test func `a thicker spring sample weighs more`() async throws {
        let thin = try await measure(pieces.springSample(beam: 0.8, height: 8)).volume
        let thick = try await measure(pieces.springSample(beam: 1.6, height: 8)).volume
        #expect(thick > thin)
    }

    @Test func `a spring sample is as tall as asked`() async throws {
        for h in [4.0, 6.5, 12.0] {
            let bounds = try #require(try await measure(pieces.springSample(beam: 1.2, height: h)).bounds)
            #expect(abs(bounds.size.z - h) < 1e-9)
            #expect(abs(bounds.minimum.z) < 1e-9)
        }
    }

    // MARK: Guides

    @Test func `the guide halves are two separate solids that do not touch`() async throws {
        #expect(abs(SprueHolderLayout(pieces.guideInput).armWidth - 8) < 1e-9)
        let g = pieces.guides()
        #expect(try await solidVolumes(g.a).count == 1)
        #expect(try await solidVolumes(g.b).count == 1)
        #expect(try await overlapVolume(g.a, g.b) < 1e-9)
        #expect(try await solidVolumes(Union { g.a; g.b }).count == 2)
    }

    @Test func `half A can slide along X by the guide clearance and no further`() async throws {
        let g = pieces.guides()
        let guide = input.guideClearance
        for sign in [1.0, -1.0] {
            let inside = g.a.translated(x: sign * (guide - 0.01))
            #expect(try await overlapVolume(inside, g.b) < 1e-9, "inside, sign \(sign)")
            let beyond = g.a.translated(x: sign * (guide + 0.05))
            #expect(try await overlapVolume(beyond, g.b) > 1e-3, "beyond, sign \(sign)")
        }
    }

    @Test func `half A can slide along Y freely`() async throws {
        let g = pieces.guides()
        #expect(try await overlapVolume(g.a.translated(y: 3), g.b) < 1e-9)
        #expect(try await overlapVolume(g.a.translated(y: -3), g.b) < 1e-9)
        // Positive control: the same shift in X (past the guide clearance) does overlap
        #expect(try await overlapVolume(g.a.translated(x: 3), g.b) > 1e-3)
    }

    @Test func `the bridges trap the halves in Z by the Z clearance in both directions`() async throws {
        let g = pieces.guides()
        let z = input.zClearance
        for (name, lifted, other) in [("A", g.a, g.b), ("B", g.b, g.a)] {
            #expect(try await overlapVolume(lifted.translated(z: z - 0.01), other) < 1e-9, "\(name) up inside")
            #expect(try await overlapVolume(lifted.translated(z: z + 0.05), other) > 1e-3, "\(name) up beyond")
            #expect(try await overlapVolume(lifted.translated(z: -(z - 0.01)), other) < 1e-9, "\(name) down inside")
            #expect(try await overlapVolume(lifted.translated(z: -(z + 0.05)), other) > 1e-3, "\(name) down beyond")
        }
    }

    /// The bridge of `half`: the slot it spans, its two leg slots and the center of its Y strip. The
    /// strips are found from the layout: A's near A's spine side of the zone where both halves'
    /// arms exist, B's near B's spine side.
    private func bridge(of half: Half) -> (span: Interval, legs: [Interval], y: Double, spanSlot: Int) {
        let l = SprueHolderLayout(pieces.guideInput)
        let zone = l.armY(of: .a).intersection(l.armY(of: .b))!
        let spanSlot = half == .a ? 1 : 2
        return (
            l.slots[spanSlot], [l.slots[spanSlot - 1], l.slots[spanSlot + 1]],
            half == .a ? zone.lower + 3 : zone.upper - 3, spanSlot
        )
    }

    @Test func `the overlap zone of the arms has room for two strips`() async throws {
        let l = SprueHolderLayout(pieces.guideInput)
        let zone = try #require(l.armY(of: .a).intersection(l.armY(of: .b)))
        // Two 4 mm strips, a 2 mm gap and a 1 mm margin on each side
        #expect(zone.length >= 4 + 4 + 2 + 2)
    }

    @Test func `each bridge rests on both its leg arms and passes over the opposing arm`() async throws {
        let g = pieces.guides()
        let h = input.height, zc = input.zClearance
        let top = h + zc + input.thumbrestHeight
        for (half, own, opposing) in [(Half.a, g.a, g.b), (Half.b, g.b, g.a)] {
            let b = bridge(of: half)
            let y = Interval(center: b.y, length: 2)
            // Both legs: solid from the arm top to the bridge top, on the arm's X range
            for (n, leg) in b.legs.enumerated() {
                // The leg is solid over the half of its arm nearest the span
                let side = n == 0 ? 1.0 : -1.0
                let probe = box(Interval(center: leg.center + side * leg.length / 4, length: 1), y, Interval(h + 0.1, top - 0.1))
                #expect(try await overlapVolume(probe, own) > 1e-3, "\(half) leg \(leg)")
                // Positive control for the next probe: the same probe over the opposing half is empty
                #expect(try await overlapVolume(probe, opposing) < 1e-9)
            }
            // The leg is solid below the bridge underside: it touches the arm top
            let legFoot = box(Interval(center: b.legs[0].center + b.legs[0].length / 4, length: 1), y, Interval(h - 0.1, h + 0.1))
            #expect(try await overlapVolume(legFoot, own) > 1e-3, "\(half) foot")
            // The span over the opposing arm is a bar over the whole arm in X
            let spanProbe = box(b.span.expanded(by: -0.5), y, Interval(h + zc + 0.1, top - 0.1))
            let spanVolume = (b.span.length - 1) * 2 * (top - h - zc - 0.2)
            #expect(abs(try await overlapVolume(spanProbe, own) - spanVolume) < 1e-6, "\(half) span")
            // The opposing arm passes under it, up to its own top at z = height
            let armProbe = box(b.span.expanded(by: -0.5), y, Interval(h - 0.1, h + 0.1))
            #expect(try await overlapVolume(armProbe, opposing) > 1e-3, "\(half) opposing arm")
            #expect(try await overlapVolume(armProbe, own) < 1e-9)
            // The gap between the arm top and the bridge underside is the Z clearance, and is empty
            let gap = box(b.span.expanded(by: -0.5), y, Interval(h + 0.001, h + zc - 0.001))
            #expect(try await overlapVolume(gap, Union { own; opposing }) < 1e-9, "\(half) gap")
            let justAbove = box(b.span.expanded(by: -0.5), y, Interval(h + zc + 0.001, h + zc + 0.01))
            #expect(try await overlapVolume(justAbove, own) > 1e-3, "\(half) underside")
        }
    }

    @Test func `the two bridges use separate strips at least 2 mm apart`() async throws {
        let g = pieces.guides()
        let h = input.height, zc = input.zClearance
        let z = Interval(h + zc + 0.1, h + zc + input.thumbrestHeight - 0.1)
        let a = bridge(of: .a), b = bridge(of: .b)
        // Each half's bridge is 4 mm wide in Y: a probe 3.8 mm wide at its center is filled, and
        // probes just beyond the 4 mm strip, 2.1 mm from the center, are empty
        for (half, own, spec) in [(Half.a, g.a, a), (Half.b, g.b, b)] {
            let full = box(spec.span.expanded(by: -0.5), Interval(center: spec.y, length: 3.8), z)
            #expect(abs(try await overlapVolume(full, own) - (spec.span.length - 1) * 3.8 * z.length) < 1e-6, "\(half)")
            for side in [-2.1, 2.1] {
                let beside = box(spec.span.expanded(by: -0.5), Interval(center: spec.y + side, length: 0.05), z)
                #expect(try await overlapVolume(beside, own) < 1e-9, "\(half) beside \(side)")
            }
        }
        #expect(abs(a.y - b.y) >= 4 + 2)
        #expect(a.y < b.y)
    }

    @Test func `nothing of one half lies over the other half except the bridge spans`() async throws {
        let g = pieces.guides()
        let l = SprueHolderLayout(pieces.guideInput)
        let h = input.height, zc = input.zClearance
        let top = h + zc + input.thumbrestHeight
        for (half, own) in [(Half.a, g.a), (Half.b, g.b)] {
            let other = half.other
            let b = bridge(of: half)
            let aboveArms = Union {
                for k in l.slotIndices(of: other) {
                    box(l.slots[k], l.armY(of: other), Interval(h + 0.001, top + 5))
                }
                box(Interval(0, l.input.width), l.spineY(of: other), Interval(h + 0.001, top + 5))
            }
            let over = try await overlapVolume(own, aboveArms)
            // Positive control: the span does lie over the other half, as a 4 mm wide strip
            let span = b.span.length * 4 * (top - h - zc)
            #expect(over > 1e-3, "\(half) span is over the other half")
            #expect(abs(over - span) < 1e-3, "\(half) only the span: \(over) vs \(span)")
            // Nothing outside the span's strip
            let strip = box(b.span, Interval(center: b.y, length: 4), Interval(h, top + 5))
            #expect(try await overlapVolume(own, aboveArms.subtracting { strip }) < 1e-9, "\(half)")
        }
    }

    // MARK: Plate

    @Test func `the plate holds every piece on the bed`() async throws {
        let plate = pieces.plate()
        let all = Union { plate.base; plate.backbone; plate.face }
        let bounds = try #require(try await measure(all).bounds)
        #expect(abs(bounds.minimum.z) < 1e-9)
        #expect(bounds.minimum.x > -1e-9 && bounds.minimum.y > -1e-9)
        #expect(bounds.size.x < 200 && bounds.size.y < 100)
        // The insert's front edge is at y = 0 and it is inside the plate in x
        let insertBounds = try #require(try await measure(Union { plate.backbone; plate.face }).bounds)
        #expect(abs(insertBounds.minimum.y) < 1e-9)
        #expect(insertBounds.minimum.x >= 0)
    }

    @Test func `the plate has four PETG pieces and one two-material insert`() async throws {
        let plate = pieces.plate()
        // The snap head, the spring, and the two loose guide halves
        #expect(try await solidVolumes(plate.base).count == 4)
        #expect(try await solidVolumes(plate.backbone).count == 1)
        #expect(try await solidVolumes(plate.face).count == 1)
    }

    @Test func `the plate pieces do not overlap`() async throws {
        let plate = pieces.plate()
        #expect(try await overlapVolume(plate.base, plate.backbone) < 1e-9)
        #expect(try await overlapVolume(plate.base, plate.face) < 1e-9)
        #expect(try await overlapVolume(plate.backbone, plate.face) < 1e-9)
    }

    @Test func `the insert on the plate is face up`() async throws {
        let plate = pieces.plate()
        let faceBounds = try #require(try await measure(plate.face).bounds)
        let backboneBounds = try #require(try await measure(plate.backbone).bounds)
        #expect(abs(faceBounds.maximum.z - input.insertThickness) < 1e-9)
        #expect(abs(backboneBounds.minimum.z) < 1e-9)
    }

    @Test func `each piece can be printed alone`() async throws {
        let snap = pieces.plate(of: [.snapFit])
        #expect(try await solidVolumes(snap.base).count == 1)
        #expect(try await solidVolumes(snap.backbone).count == 1)
        #expect(try await solidVolumes(snap.face).count == 1)

        let spring = pieces.plate(of: [.spring])
        #expect(try await solidVolumes(spring.base).count == 1)
        #expect(try await solidVolumes(spring.backbone).isEmpty)

        let guides = pieces.plate(of: [.guides])
        #expect(try await solidVolumes(guides.base).count == 2)
        let bounds = try #require(try await measure(guides.base).bounds)
        #expect(abs(bounds.minimum.x) < 1e-9 && abs(bounds.minimum.y) < 1e-9)
    }

    @Test func `the colored plate has one part per material`() async throws {
        let spring = pieces.coloredPlate(of: [.spring])
        let springBase = try #require(try await measure(pieces.plate(of: [.spring]).base).bounds)
        let springBounds = try #require(try await measure(spring).bounds)
        // No insert parts leak into a plate without the snap fit
        #expect(abs(springBounds.size.x - springBase.size.x) < 1e-9)
        #expect(abs(springBounds.size.y - springBase.size.y) < 1e-9)
        #expect(try await partNames(spring) == ["Test pieces (PETG)"])

        let all = pieces.coloredPlate()
        let allBounds = try #require(try await measure(all).bounds)
        #expect(allBounds.size.x > springBounds.size.x)
        #expect(try await partNames(all) == ["Insert backbone (PLA)", "Insert face (TPU)", "Test pieces (PETG)"])

        let plain = pieces.plate()
        let reference = try #require(try await measure(Union { plain.base; plain.backbone; plain.face }).bounds)
        #expect(abs(allBounds.size.x - reference.size.x) < 1e-9)
        #expect(abs(allBounds.size.y - reference.size.y) < 1e-9)
    }
}

// MARK: Spring grid

/// One sample's place in the grid: its footprint and the two end blocks.
private struct GridSample {
    let x: Interval
    let y: Interval
    let lowerBlock: Interval
    let upperBlock: Interval
    let height: Double
}

private func gridSamples(_ pieces: TestPieceDesign, spacing: Double) -> [GridSample] {
    let input = pieces.input
    let layout = SpringGridLayout(input)
    let w = 2 * SprueHolderLayout(input).armWidth
    let s = input.spineThickness
    let d = 2 * s + input.springLength
    var samples: [GridSample] = []
    for j in layout.heights.indices {
        for i in layout.widths.indices {
            let x0 = Double(i) * (w + spacing), y0 = Double(j) * (d + spacing)
            samples.append(GridSample(
                x: Interval(x0, x0 + w), y: Interval(y0, y0 + d),
                lowerBlock: Interval(y0, y0 + s), upperBlock: Interval(y0 + d - s, y0 + d),
                height: layout.heights[j]
            ))
        }
    }
    return samples
}

struct SpringGridTests {
    let pieces = TestPieceDesign(SprueHolderInput.defaults)
    let spacing = 6.0

    @Test func `the grid has one solid per sample`() async throws {
        let layout = SpringGridLayout(pieces.input)
        let volumes = try await solidVolumes(pieces.springGrid(spacing: spacing))
        #expect(layout.widths.count * layout.heights.count == 9)
        #expect(volumes.count == 9)
    }

    @Test func `the grid starts at the origin and has the expected size`() async throws {
        let input = pieces.input
        let layout = SpringGridLayout(input)
        let w = 2 * SprueHolderLayout(input).armWidth
        let d = 2 * input.spineThickness + input.springLength
        let n = Double(layout.widths.count), m = Double(layout.heights.count)
        let b = try #require(try await measure(pieces.springGrid(spacing: spacing)).bounds)
        #expect(abs(b.minimum.x) < 1e-6 && abs(b.minimum.y) < 1e-6 && abs(b.minimum.z) < 1e-6)
        #expect(abs(b.size.x - (n * w + (n - 1) * spacing)) < 1e-6)
        #expect(abs(b.size.y - (m * d + (m - 1) * spacing)) < 1e-6)
        #expect(abs(b.maximum.z - (layout.heights.max()! + 0.6)) < 1e-6)
        #expect(abs(b.maximum.z - 8.6) < 1e-6)
    }

    @Test func `every sample has a label over each end block and none over the spring`() async throws {
        let grid = pieces.springGrid(spacing: spacing)
        for sample in gridSamples(pieces, spacing: spacing) {
            let z = Interval(sample.height + 0.01, sample.height + 0.6)
            func volume(over y: Interval) async throws -> Double {
                try await measure(Intersection { grid; box(sample.x, y, z) }).volume
            }
            #expect(try await volume(over: sample.lowerBlock) > 0.5)
            #expect(try await volume(over: sample.upperBlock) > 0.5)
            let springY = Interval(sample.lowerBlock.upper, sample.upperBlock.lower)
            #expect(try await volume(over: springY) < 1e-6)
        }
    }

    @Test func `the labels stay on their blocks`() async throws {
        let grid = pieces.springGrid(spacing: spacing)
        for sample in gridSamples(pieces, spacing: spacing) {
            let z = Interval(sample.height + 0.01, sample.height + 0.6)
            let region = box(sample.x.expanded(by: spacing / 2), sample.y.expanded(by: spacing / 2), z)
            func labelOutside(blocksShrunkBy inset: Double) async throws -> Double {
                let blocks = Union {
                    box(sample.x.expanded(by: -inset), sample.lowerBlock.expanded(by: -inset), z)
                    box(sample.x.expanded(by: -inset), sample.upperBlock.expanded(by: -inset), z)
                }
                return try await measure(Intersection { grid; region.subtracting { blocks } }).volume
            }
            #expect(try await labelOutside(blocksShrunkBy: 0) < 1e-6)
            // Positive control: with the blocks shrunk, the label is outside them
            #expect(try await labelOutside(blocksShrunkBy: 2.2) > 0.1)
        }
    }

    @Test func `a different height center and nozzle change the grid`() async throws {
        var input = SprueHolderInput.defaults
        input.springGridHeightCenter = 8
        input.nozzle = .mm02
        let other = TestPieceDesign(input)
        let layout = SpringGridLayout(other.input)
        #expect(layout.widths.count * layout.heights.count != 9)
        let grid = other.springGrid(spacing: spacing)
        #expect(try await solidVolumes(grid).count == layout.widths.count * layout.heights.count)
        let b = try #require(try await measure(grid).bounds)
        let w = 2 * SprueHolderLayout(other.input).armWidth
        let n = Double(layout.widths.count)
        #expect(abs(b.size.x - (n * w + (n - 1) * spacing)) < 1e-6)
        #expect(abs(b.maximum.z - (layout.heights.max()! + 0.6)) < 1e-6)
    }

    @Test func `the colored grid is one PETG part`() async throws {
        #expect(try await partNames(pieces.springGridColored(spacing: spacing)) == ["Spring grid (PETG)"])
    }
}
