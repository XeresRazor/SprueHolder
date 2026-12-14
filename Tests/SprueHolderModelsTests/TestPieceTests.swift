import Foundation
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

    @Test func `the spring piece has the root fillets of the springs of the base`() async throws {
        let layout = SprueHolderLayout(input), armWidth = layout.armWidth, s = input.spineThickness
        let spring = SpringDesign(thickness: input.beamThickness, length: input.springLength, width: layout.springSpan,
                                  folds: pieces.foldCount(beam: input.beamThickness), height: input.height)
        let f = layout.springRootFillet, lift = min(f, (spring.gap / 2 + spring.thickness) / 4)
        #expect(f == input.springRootFillet && f > 0 && abs(lift - layout.springLiftFillet) < 1e-12)
        let piece = pieces.spring(), bare = pieces.springSample(beam: input.beamThickness, height: input.height)
        func probe(_ x: Double, _ y: Double) -> any Geometry3D {
            box(Interval(center: x, length: 0.04), Interval(center: y, length: 0.04), Interval(center: input.height / 2, length: 0.04))
        }
        let full = 0.99 * 0.04 * 0.04 * 0.04
        // Each block face carries both kinds of fillet, mirrored at the far block
        let n = spring.folds, lastRight = (n - 1) % 2 == 0
        for i in 0..<2 {
            let cx = armWidth * (0.5 + Double(i))
            for (face, up, butt, outward, turn, side) in [
                (s, 1.0, -spring.width / 2, -1.0, spring.turnCenter(0).x, spring.turnIsRight(0) ? 1.0 : -1.0),
                (s + input.springLength, -1.0, lastRight ? spring.width / 2 : -spring.width / 2, lastRight ? 1.0 : -1.0,
                 spring.turnCenter(n - 2).x, spring.turnIsRight(n - 2) ? 1.0 : -1.0),
            ] {
                // The free end: solid in the corner, empty inside the fillet circle
                let corner = probe(cx + butt + outward * 0.05, face + up * 0.05)
                let inside = probe(cx + butt + outward * f * (1 - 0.6 / 2.0.squareRoot()), face + up * f * (1 - 0.6 / 2.0.squareRoot()))
                #expect(try await overlapVolume(corner, piece) > full, "free end \(i) at \(face)")
                #expect(try await overlapVolume(corner, bare) < 1e-9, "no fillet without them \(i) at \(face)")
                #expect(try await overlapVolume(inside, piece) < 1e-9, "inside the arc \(i) at \(face)")
                // Under the turn: the wedge between the face and the turn
                let wedge = probe(cx + turn + side * (spring.gap / 2 + spring.thickness) / 2, face + up * 0.06)
                #expect(try await overlapVolume(wedge, piece) > full, "under the turn \(i) at \(face)")
                #expect(try await overlapVolume(wedge, bare) < 1e-9, "no wedge without them \(i) at \(face)")
            }
        }
        #expect(try await solidVolumes(piece).count == 1)
        // With the spring root fillet at 0 the piece is the plain sample
        var square = SprueHolderInput.defaults
        square.springRootFillet = 0
        let plain = TestPieceDesign(square)
        #expect(abs(try await measure(plain.spring()).volume - measure(bare).volume) < 1e-6)
        #expect(try await measure(piece).volume > measure(bare).volume + 0.1)
    }

    @Test func `a thicker spring sample weighs more`() async throws {
        let thin = try await measure(pieces.springSample(beam: 0.8, height: 8)).volume
        let thick = try await measure(pieces.springSample(beam: 1.6, height: 8)).volume
        #expect(thick > thin)
    }

    @Test func `a thicker beam of a sample gets fewer folds so the folds never touch`() async throws {
        let armWidth = SprueHolderLayout(input).armWidth
        let s = input.spineThickness
        let squeeze = input.openingTravel + input.preload
        // The solid length along Y through the middle of the first spring, between the two blocks,
        // is the number of runs times the beam thickness
        func runs(beam: Double) async throws -> Double {
            let sample = pieces.springSample(beam: beam, height: 8)
            let probe = box(
                Interval(center: armWidth / 2, length: 0.05),
                Interval(s + 0.01, s + input.springLength - 0.01), Interval(0, 8)
            )
            let chord = try await measure(Intersection { sample; probe }).volume / (0.05 * 8)
            return chord / beam
        }
        // The 20 mm spring takes the 8 mm squeeze with 6 folds up to a beam of 2.0 mm
        for (beam, folds) in [(0.42, 6), (0.84, 6), (1.5, 6), (2.0, 5), (2.4, 4), (3.0, 3)] {
            #expect(pieces.foldCount(beam: beam) == folds, "beam \(beam)")
            #expect(Double(folds) * beam + squeeze <= input.springLength + 1e-9)
            #expect(abs(try await runs(beam: beam) - Double(folds)) < 0.1, "beam \(beam)")
        }
        // The thickest beam above drops to three folds
        #expect(pieces.foldCount(beam: 3.0) == 3)
        // The reduced sample is one solid per two springs plus blocks, with positive volume
        let thick = pieces.springSample(beam: 3.0, height: 8)
        #expect(try await solidVolumes(thick).count == 1)
        let blocks = 2 * (2 * armWidth * s * 8)
        #expect(try await measure(thick).volume > blocks + 1)
        // Positive control: the page asks for 6 folds, so the lowered counts are the cap at work
        #expect(input.folds == 6)
    }

    @Test func `a spring sample is as tall as asked`() async throws {
        for h in [4.0, 6.5, 12.0] {
            let bounds = try #require(try await measure(pieces.springSample(beam: 0.84, height: h)).bounds)
            #expect(abs(bounds.size.z - h) < 1e-9)
            #expect(abs(bounds.minimum.z) < 1e-9)
        }
    }

    // MARK: Guides

    @Test func `the guide halves are two separate solids that do not touch`() async throws {
        let l = pieces.guideLayout
        #expect(abs(l.armWidth - 8) < 1e-9)
        // The holder's arm order and gap pattern for two arms per half
        #expect((0..<l.slotCount).map { l.owner(of: $0) } == [.b, .a, .b, .a, .b, .a])
        let g0 = input.guideClearance, r = input.reliefClearance
        #expect(l.gaps == [r, g0, g0, g0, r])
        #expect(abs(l.slots.last!.upper - l.input.width) < 1e-9)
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
        let l = pieces.guideLayout
        let zone = l.armY(of: .a).intersection(l.armY(of: .b))!
        // Half A's bridge spans half B's first working arm, half B's spans half A's second
        let spanSlot = half == .a ? 2 : 3
        #expect(l.owner(of: spanSlot) == half.other && l.owner(of: spanSlot - 1) == half && l.owner(of: spanSlot + 1) == half)
        #expect(!l.isEndArm(spanSlot - 1) && !l.isEndArm(spanSlot + 1))
        return (
            l.slots[spanSlot], [l.slots[spanSlot - 1], l.slots[spanSlot + 1]],
            half == .a ? zone.lower + 3 : zone.upper - 3, spanSlot
        )
    }

    @Test func `the overlap zone of the arms has room for two strips`() async throws {
        let l = pieces.guideLayout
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
        let l = pieces.guideLayout
        let h = input.height, zc = input.zClearance
        let top = h + zc + input.thumbrestHeight
        for (half, own) in [(Half.a, g.a), (Half.b, g.b)] {
            let other = half.other
            let b = bridge(of: half)
            let aboveArms = Union {
                for k in 0..<l.slotCount where l.owner(of: k) == other {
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

    /// The pieces these plate tests cover. `RearSkinPieceTests` covers the rear skin and the whole
    /// plate.
    static let framePieces: [TestPiece] = [.spring, .guides]

    @Test func `the plate holds every piece on the bed`() async throws {
        let plate = pieces.plate()
        let all = Union { plate.base; plate.skin }
        let bounds = try #require(try await measure(all).bounds)
        #expect(abs(bounds.minimum.z) < 1e-9)
        #expect(bounds.minimum.x > -1e-9 && bounds.minimum.y > -1e-9)
        #expect(bounds.size.x < 200 && bounds.size.y < 100)
    }

    @Test func `the spring and the guides are three PETG pieces`() async throws {
        let plate = pieces.plate(of: Self.framePieces)
        // The spring and the two loose guide halves
        #expect(try await solidVolumes(plate.base).count == 3)
        #expect(try await solidVolumes(plate.skin).isEmpty)
    }

    @Test func `the plate materials do not overlap`() async throws {
        let plate = pieces.plate()
        #expect(try await overlapVolume(plate.base, plate.skin) < 1e-9)
    }

    @Test func `each piece can be printed alone`() async throws {
        let spring = pieces.plate(of: [.spring])
        #expect(try await solidVolumes(spring.base).count == 1)
        #expect(try await solidVolumes(spring.skin).isEmpty)

        let guides = pieces.plate(of: [.guides])
        #expect(try await solidVolumes(guides.base).count == 2)
        let bounds = try #require(try await measure(guides.base).bounds)
        #expect(abs(bounds.minimum.x) < 1e-9 && abs(bounds.minimum.y) < 1e-9)
    }

    @Test func `the colored plate has one part per material`() async throws {
        let spring = pieces.coloredPlate(of: [.spring])
        let springBase = try #require(try await measure(pieces.plate(of: [.spring]).base).bounds)
        let springBounds = try #require(try await measure(spring).bounds)
        // No skin part leaks into a plate without the rear skin
        #expect(abs(springBounds.size.x - springBase.size.x) < 1e-9)
        #expect(abs(springBounds.size.y - springBase.size.y) < 1e-9)
        #expect(try await partNames(spring) == ["Test pieces (PETG)"])
        #expect(try await partNames(pieces.coloredPlate(of: Self.framePieces)) == ["Test pieces (PETG)"])

        let all = pieces.coloredPlate()
        let allBounds = try #require(try await measure(all).bounds)
        #expect(allBounds.size.x > springBounds.size.x)
        #expect(try await partNames(all) == ["Rear skin (TPU)", "Test pieces (PETG)"])

        let plain = pieces.plate()
        let reference = try #require(try await measure(Union { plain.base; plain.skin }).bounds)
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
    let s = layout.blockDepth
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
        let d = 2 * layout.blockDepth + input.springLength
        let n = Double(layout.widths.count), m = Double(layout.heights.count)
        let b = try #require(try await measure(pieces.springGrid(spacing: spacing)).bounds)
        #expect(abs(b.minimum.x) < 1e-6 && abs(b.minimum.y) < 1e-6 && abs(b.minimum.z) < 1e-6)
        #expect(abs(b.size.x - (n * w + (n - 1) * spacing)) < 1e-6)
        #expect(abs(b.size.y - (m * d + (m - 1) * spacing)) < 1e-6)
        #expect(abs(b.maximum.z - (layout.heights.max()! + 0.6)) < 1e-6)
        #expect(abs(b.maximum.z - 8.6) < 1e-6)
    }

    @Test func `the label weight is a page choice that defaults to bold`() {
        #expect(SprueHolderInput.defaults.labelWeight == .bold)
    }

    @Test func `every weight gives one solid per sample and labels that stay on the blocks`() async throws {
        for weight in FontWeight.allCases {
            var input = SprueHolderInput.defaults
            input.labelWeight = weight
            let design = TestPieceDesign(input)
            let grid = design.springGrid(spacing: spacing)
            #expect(try await solidVolumes(grid).count == 9, "\(weight)")
            for sample in gridSamples(design, spacing: spacing) {
                let z = Interval(sample.height + 0.01, sample.height + 0.6)
                let region = box(sample.x.expanded(by: spacing / 2), sample.y.expanded(by: spacing / 2), z)
                func labelOutside(blocksShrunkBy inset: Double) async throws -> Double {
                    let blocks = Union {
                        box(sample.x.expanded(by: -inset), sample.lowerBlock.expanded(by: -inset), z)
                        box(sample.x.expanded(by: -inset), sample.upperBlock.expanded(by: -inset), z)
                    }
                    return try await measure(Intersection { grid; region.subtracting { blocks } }).volume
                }
                // The text keeps 0.8 mm from every block edge; the control shrinks the blocks
                // past the text
                #expect(try await labelOutside(blocksShrunkBy: 0.8) < 1e-6, "\(weight)")
                #expect(try await labelOutside(blocksShrunkBy: 2.2) > 0.1, "\(weight)")
            }
        }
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

    @Test func `the defaults give a 64.5 x 106.2 x 8.6 grid`() async throws {
        let layout = SpringGridLayout(pieces.input)
        #expect(layout.widths == [0.42, 0.84, 1.26] && layout.heights == [4, 6, 8])
        let b = try #require(try await measure(pieces.springGrid(spacing: spacing)).bounds)
        print("GRID defaults extents \(b.size.x) x \(b.size.y) x \(b.maximum.z)")
        // Three samples two arms wide (2 x 8.75 mm) and two 6 mm spaces; three rows of a 20 mm
        // spring between two blocks of the least depth, 5.7 mm, and two 6 mm spaces
        #expect(abs(b.size.x - 64.5) < 0.01)
        #expect(abs(b.size.y - 106.2) < 0.01)
        #expect(abs(b.maximum.z - 8.6) < 1e-6)
    }

    @Test func `the grid follows the ranges: 5 line counts and 5 variations from 4 to 12`() async throws {
        var input = SprueHolderInput.defaults
        input.springGridMinLines = 1
        input.springGridMaxLines = 5
        input.springGridHeightStart = 4
        input.springGridHeightEnd = 12
        input.springGridHeightCount = 5
        let other = TestPieceDesign(input)
        let layout = SpringGridLayout(other.input)
        #expect(layout.widths.count == 5 && layout.heights.count == 5)
        #expect(layout.heights == [4, 6, 8, 10, 12])
        let grid = other.springGrid(spacing: spacing)
        #expect(try await solidVolumes(grid).count == 25)
        let b = try #require(try await measure(grid).bounds)
        let w = 2 * SprueHolderLayout(other.input).armWidth
        let d = 2 * SpringGridLayout(other.input).blockDepth + other.input.springLength
        #expect(abs(b.size.x - (5 * w + 4 * spacing)) < 1e-6)
        #expect(abs(b.size.y - (5 * d + 4 * spacing)) < 1e-6)
        #expect(abs(b.maximum.z - 12.6) < 1e-6)
        // Positive control: the default grid is smaller on both axes
        let base = try #require(try await measure(pieces.springGrid(spacing: spacing)).bounds)
        #expect(b.size.x > base.size.x + 1 && b.size.y > base.size.y + 1)
    }

    @Test func `the sample count is widths times heights and the other nozzle changes the columns`() async throws {
        var input = SprueHolderInput.defaults
        input.nozzle = .mm02
        input.springGridMinLines = 2
        input.springGridMaxLines = 6
        input.springGridHeightStart = 5
        input.springGridHeightEnd = 7
        input.springGridHeightCount = 2
        let other = TestPieceDesign(input)
        let layout = SpringGridLayout(other.input)
        #expect(layout.widths.count == 5 && layout.heights == [5, 7])
        let grid = other.springGrid(spacing: spacing)
        #expect(try await solidVolumes(grid).count == layout.widths.count * layout.heights.count)
        let b = try #require(try await measure(grid).bounds)
        #expect(abs(b.maximum.z - 7.6) < 1e-6)
    }

    @Test func `the labels show the rounded heights`() async throws {
        var input = SprueHolderInput.defaults
        input.springGridHeightStart = 4
        input.springGridHeightEnd = 9
        input.springGridHeightCount = 4
        let design = TestPieceDesign(input)
        let layout = SpringGridLayout(design.input)
        #expect(layout.heights.map(layout.heightLabel) == ["t4.0", "t5.7", "t7.3", "t9.0"])
        // The label text comes from the rounded height: the second row's value is 5.7, not the
        // unrounded 5.666..., and the label "t5.7" is a different shape than "t5.6" (control)
        #expect(abs(layout.heights[1] - 5.7) < 1e-9)
        #expect(layout.heights[1] != 4 + 5.0 / 3)
        let a = try await measure(TestPieceDesign.label(layout.heightLabel(layout.heights[1]), weight: .bold)).volume
        let reference = try await measure(TestPieceDesign.label("t5.7", weight: .bold)).volume
        let other = try await measure(TestPieceDesign.label("t5.6", weight: .bold)).volume
        #expect(abs(a - reference) < 1e-9)
        #expect(abs(a - other) > 1e-6)
        // The grid rows sit at the rounded heights: the top of each row's blocks
        let grid = design.springGrid(spacing: spacing)
        for sample in gridSamples(design, spacing: spacing) {
            let at = box(sample.x, sample.lowerBlock, Interval(sample.height - 0.01, sample.height))
            #expect(try await measure(Intersection { grid; at }).volume > 0.5)
            let above = box(sample.x, sample.lowerBlock, Interval(sample.height + 0.01, sample.height + 0.6))
            #expect(try await measure(Intersection { grid; above }).volume > 0.1)
        }
    }

    @Test func `a thin spine does not shrink the blocks below the label depth`() async throws {
        var input = SprueHolderInput.defaults
        input.spineThickness = 3
        let design = TestPieceDesign(input)
        let layout = SpringGridLayout(design.input)
        #expect(design.input.spineThickness == 3)
        #expect(layout.blockDepth == SpringGridLayout.minimumBlockDepth)
        let grid = design.springGrid(spacing: spacing)
        #expect(try await solidVolumes(grid).count == 9)
        let d = 2 * SpringGridLayout.minimumBlockDepth + design.input.springLength
        let b = try #require(try await measure(grid).bounds)
        #expect(abs(b.size.y - (3 * d + 2 * spacing)) < 1e-6)
        // The default spine of 4 mm is below the minimum too, so the blocks take the minimum
        #expect(SpringGridLayout(.defaults).blockDepth == SpringGridLayout.minimumBlockDepth)
        var thick = SprueHolderInput.defaults
        thick.spineThickness = 6
        #expect(SpringGridLayout(thick).blockDepth == 6)
        for sample in gridSamples(design, spacing: spacing) {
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
            #expect(try await labelOutside(blocksShrunkBy: 2.2) > 0.1)
        }
    }

    @Test func `the colored grid is one PETG part`() async throws {
        #expect(try await partNames(pieces.springGridColored(spacing: spacing)) == ["Spring grid (PETG)"])
    }
}

// MARK: Label font

/// The extents of a label's text at the real size, and its extruded volume.
private func labelMeasure(_ text: String, weight: FontWeight, size: Double = TestPieceDesign.labelSize) async throws
    -> (volume: Double, width: Double, height: Double) {
    let m = try await measure(TestPieceDesign.label(text, weight: weight, size: size))
    let b = try #require(m.bounds)
    return (m.volume, b.size.x, b.size.y)
}

struct FontWeightTests {
    @Test func `the weights run from regular to black with their names`() {
        #expect(FontWeight.allCases == [.regular, .medium, .semiBold, .bold, .extraBold, .black])
        #expect(FontWeight.allCases.map(\.displayName) == ["Regular", "Medium", "SemiBold", "Bold", "ExtraBold", "Black"])
        #expect(FontWeight.allCases.map(\.fileName) == [
            "Orbitron-Regular", "Orbitron-Medium", "Orbitron-SemiBold",
            "Orbitron-Bold", "Orbitron-ExtraBold", "Orbitron-Black",
        ])
        // The typographic style names from each font's name table (name ID 17, or the
        // subfamily for the two fonts that have no ID 17), under the family "Orbitron"
        #expect(FontWeight.allCases.map(\.styleName) == ["Regular", "Medium", "SemiBold", "Bold", "ExtraBold", "Black"])
        #expect(FontWeight.family == "Orbitron")
    }

    @Test func `every weight's font file is in the bundle`() {
        for weight in FontWeight.allCases {
            let url = weight.fileURL
            #expect(url != nil, "\(weight)")
            if let url {
                #expect(FileManager.default.fileExists(atPath: url.path), "\(weight)")
                #expect(url.lastPathComponent == weight.fileName + ".ttf")
                // The page's customizer finds resources only without a subdirectory, so all six
                // files sit side by side at the root of the bundle, not in the Orbitron folder
                #expect(url.deletingLastPathComponent() == FontWeight.regular.fileURL?.deletingLastPathComponent())
                #expect(url.deletingLastPathComponent().lastPathComponent != "Orbitron")
                #expect(url.deletingLastPathComponent().lastPathComponent != "static")
            }
        }
    }

    @Test func `the label size is 5.25 mm and the height 0.6 mm`() {
        #expect(TestPieceDesign.labelSize == 5.25)
        #expect(TestPieceDesign.labelHeight == 0.6)
    }

    @Test func `each weight renders its own font and none falls back to another`() async throws {
        let text = "t10.5"
        var measured: [(volume: Double, width: Double, height: Double)] = []
        for weight in FontWeight.allCases { measured.append(try await labelMeasure(text, weight: weight)) }
        // A heavier weight has more material, strictly
        for (a, b) in zip(measured, measured.dropFirst()) { #expect(a.volume < b.volume) }
        // The widths differ between the lightest and the heaviest
        #expect(abs(measured[0].width - measured[5].width) > 0.05)
        // Positive control: the same text set in a different font, Space Mono Bold, has a volume of
        // 15.7789 mm^3 and a size of 15.5715 x 3.822 mm at 5.25 mm with a 0.7 mm extrusion. These
        // fixed numbers stand for a fallback font, and no Orbitron weight matches them.
        let spaceMono = (volume: 15.778864241641664, width: 15.5715, height: 3.822)
        for (weight, m) in zip(FontWeight.allCases, measured) {
            #expect(abs(m.width - spaceMono.width) > 1, "\(weight)")
            #expect(abs(m.volume - spaceMono.volume) > 0.1, "\(weight)")
        }
    }

    /// Every label the grid can produce: the line count of every allowed maximum, and every base
    /// thickness in 0.1 mm steps over the height limits.
    private var allLabels: [String] {
        let layout = SpringGridLayout(.defaults)
        var labels = Set<String>()
        for lines in SprueHolderLimits.springGridMaxLines {
            labels.insert(layout.widthLabel(lines: lines))
        }
        var t = SprueHolderLimits.height.lowerBound
        while t <= SprueHolderLimits.height.upperBound + 1e-9 {
            labels.insert(layout.heightLabel((t * 10).rounded() / 10))
            t += 0.1
        }
        return labels.sorted()
    }

    private var layout8Label: String { SpringGridLayout(.defaults).widthLabel(lines: SprueHolderLimits.springGridMaxLines.upperBound) }

    @Test func `the widest label of the heaviest weight fits the end blocks with a margin`() async throws {
        let input = SprueHolderInput.defaults
        let blockWidth = 2 * SprueHolderLayout(input).armWidth
        let blockDepth = SpringGridLayout(input).blockDepth
        // Two 8.75 mm arms, and the least block depth over the 4 mm spine
        #expect(blockWidth > 17 && blockDepth == SpringGridLayout.minimumBlockDepth)
        var widest = (text: "", width: 0.0)
        var tallest = (text: "", height: 0.0)
        for text in allLabels {
            let m = try await labelMeasure(text, weight: .black)
            if m.width > widest.width { widest = (text, m.width) }
            if m.height > tallest.height { tallest = (text, m.height) }
        }
        print("WIDEST Black label \(widest.text): \(widest.width) mm wide; tallest \(tallest.text): \(tallest.height) mm; block \(blockWidth) x \(blockDepth)")
        #expect((blockWidth - widest.width) / 2 >= 0.8)
        #expect((blockDepth - tallest.height) / 2 >= 0.8)
        // The widest label is a height label, and a width label is narrower (control)
        #expect(widest.text.hasPrefix("t"))
        let widestWidthLabel = try await labelMeasure(layout8Label, weight: .black)
        #expect(widestWidthLabel.width < widest.width)
        // Positive control: the same labels at three times the size do not fit
        let big = try await labelMeasure(widest.text, weight: .black, size: 3 * TestPieceDesign.labelSize)
        #expect((blockWidth - big.width) / 2 < 0.8)
    }
}
