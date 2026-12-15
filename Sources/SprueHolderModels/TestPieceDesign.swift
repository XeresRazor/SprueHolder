import Foundation
import Cadova

/// Small pieces that print quickly, each testing one mechanism of the holder. They use the same
/// parameters as the full model, so clearances and fits tuned on them carry over. They have no
/// label slots: the rear skin piece tests the skin and its keys across the whole slice, and the
/// Test: label slots model (`LabelSlotTestDesign`) tests the slots.
public struct TestPieceDesign: Sendable {
    public let input: SprueHolderInput

    public init(_ input: SprueHolderInput) {
        var v = input.validated()
        v.labelSlots = false
        self.input = v
    }

    // MARK: Spring

    /// The spring piece with the page's beam thickness and height: two parallel springs between two
    /// blocks. The full base has one spring for every arm, all in parallel, so this is a part of its
    /// stiffness. Its springs have the spring root fillets of the base, so they flex at the roots as
    /// the real springs do.
    public func spring() -> any Geometry3D {
        springSample(beam: input.beamThickness, height: input.height, rootFillets: true)
    }

    /// The folds of a spring with this beam thickness: the page's fold count, lowered so the folds
    /// do not touch at the full squeeze (the opening travel plus the preload). At least 2.
    public func foldCount(beam: Double) -> Int {
        min(input.folds, SpringDesign.maxFolds(
            thickness: beam, length: input.springLength, squeeze: input.openingTravel + input.preload
        ))
    }

    /// Two parallel springs between two blocks, each spring in the width of one arm. The blocks are
    /// two arms wide and `blockDepth` deep (the spine thickness if nil). The fold count is capped for
    /// each beam, so the folds do not touch at the full squeeze. With `rootFillets` each end run is
    /// blended into its block with the spring root fillet, as on a spine of the base: a quarter
    /// round at the free end of the run, at most the spring edge margin so it stays within the
    /// block, and a fillet under the turn that leaves the block, at most a quarter of the turn's
    /// outer radius (`SpringDesign.rootFillets(start:end:)`).
    public func springSample(beam: Double, height: Double, blockDepth: Double? = nil, rootFillets: Bool = false) -> any Geometry3D {
        let armWidth = SprueHolderLayout(input).armWidth
        let s = blockDepth ?? input.spineThickness
        let length = input.springLength
        let spring = SpringDesign(
            thickness: beam, length: length, width: armWidth - 2 * input.springMargin,
            folds: foldCount(beam: beam), height: height
        )
        let f = rootFillets ? SprueHolderLayout(input).springRootFillet : 0
        // The block ends at the side of the outer arm, so the fillet at a free end is at most the margin
        let root = SpringDesign.Root(radius: min(f, input.springMargin), liftRadius: min(f, (spring.gap / 2 + spring.thickness) / 4))
        let sample = Union {
            box(Interval(0, 2 * armWidth), Interval(0, s), Interval(0, height))
            for i in 0..<2 {
                spring.geometry().translated(x: armWidth * (0.5 + Double(i)), y: s)
            }
            box(Interval(0, 2 * armWidth), Interval(s + length, 2 * s + length), Interval(0, height))
        }
        guard f > 0 else { return sample }
        // The fillets, held to the outline of the blocks: a fillet as wide as the margin ends at
        // the side of the piece, and the plan arithmetic must not move it past
        return sample.adding {
            Union {
                for i in 0..<2 {
                    spring.rootFillets(start: root, end: root).extruded(height: height)
                        .translated(x: armWidth * (0.5 + Double(i)), y: s)
                }
            }
            .intersecting { box(Interval(0, 2 * armWidth), Interval(0, 2 * s + length), Interval(0, height)) }
        }
    }

    // MARK: Spring grid

    /// The size of the label lettering in mm.
    static let labelSize = 5.25
    /// How far the label text rises above its block in mm.
    static let labelHeight = 0.6

    /// Raised text centered on a block: its top face is at z = 0 of the result, the text rises
    /// `height` above it and sinks a little into the block so the two fuse. The font is a package
    /// resource of the chosen weight, so the web customizer has it too. A missing font stops the
    /// build, so the labels are never dropped silently.
    static func label(
        _ text: String, weight: FontWeight, size: Double = labelSize, height: Double = labelHeight
    ) -> any Geometry3D {
        labelOutline(text, weight: weight, size: size)
            .extruded(height: height + labelSink)
            .translated(z: -labelSink)
    }

    /// How far a label sinks into its block, so the two fuse.
    static let labelSink = 0.1

    /// The outline of a label's text, centered on the origin, in the Orbitron font of `weight`.
    static func labelOutline(_ text: String, weight: FontWeight, size: Double = labelSize) -> any Geometry2D {
        guard let font = weight.fileURL else {
            fatalError("The label font \(weight.fileName).ttf is missing from the SprueHolderResources bundle")
        }
        return Text(text)
            .withFont(FontWeight.family, style: weight.styleName, size: size, from: font)
            .withTextAlignment(horizontal: .center, vertical: .center)
    }

    private func label(_ text: String) -> any Geometry3D {
        Self.label(text, weight: input.labelWeight)
    }

    /// A grid of two-spring samples in print position, with its front left corner at the origin.
    /// Columns step the spring wall thickness (lines times the line width) along X and rows step the sample height along Y, as set by
    /// `SpringGridLayout`. Each sample has raised labels on its end blocks: the spring thickness on
    /// the lower block, the height on the upper one.
    public func springGrid(spacing: Double = 6) -> any Geometry3D {
        let layout = SpringGridLayout(input)
        let sampleWidth = 2 * SprueHolderLayout(input).armWidth
        let s = layout.blockDepth
        let sampleDepth = 2 * s + input.springLength
        return Union {
            for (j, height) in layout.heights.enumerated() {
                for (i, width) in layout.widths.enumerated() {
                    let lines = layout.widthLines[i]
                    Union {
                        springSample(beam: width, height: height, blockDepth: s)
                        label(layout.widthLabel(lines: lines))
                            .translated(x: sampleWidth / 2, y: s / 2, z: height)
                        label(layout.heightLabel(height))
                            .translated(x: sampleWidth / 2, y: sampleDepth - s / 2, z: height)
                    }
                    .translated(
                        x: Double(i) * (sampleWidth + spacing), y: Double(j) * (sampleDepth + spacing)
                    )
                }
            }
        }
    }

    /// The spring grid as one named part, so a slicer prints it in PETG.
    public func springGridColored(spacing: Double = 6) -> any Geometry3D {
        springGrid(spacing: spacing).inPart(name: "Spring grid (PETG)", color: input.coreColor)
    }

    // MARK: Guides

    /// The width of a working arm of the guide piece.
    static let guideArmWidth = 8.0

    /// How far a joint reaches into the piece it joins, so the pieces fuse into one solid.
    static let fuse = 0.02

    /// Two working arms per half, `guideArmWidth` wide, between the two end arms, with the real
    /// guide and relief clearances and the holder's gap pattern for two arms per half: half B's end
    /// arm, A, B, A, B, half A's end arm, with the gaps relief, guide, guide, guide, relief. The
    /// springs are left out. The input is used as it is, without validation: the spring length is
    /// below its range.
    var guideInput: SprueHolderInput {
        var i = input
        i.armsPerHalf = 2
        i.springLength = 4
        i.endArmWidth = min(i.endArmWidth, Self.guideArmWidth)
        i.depth = 2 * i.spineThickness + 22
        // The gaps do not depend on the width
        let gaps = SprueHolderLayout(i).gaps.reduce(0, +)
        i.width = 4 * Self.guideArmWidth + 2 * i.endArmWidth + gaps
        return i
    }

    var guideLayout: SprueHolderLayout { SprueHolderLayout(guideInput) }

    /// The width of a guide bridge along Y.
    static let guideBridgeWidth = 4.0
    /// How far a guide bridge stays inside the edge of the zone where both halves' arms exist.
    static let guideBridgeMargin = 1.0

    /// The slot that the bridge of `half` spans: an arm of the other half between two working arms
    /// of `half`. Half A's bridge spans half B's first working arm (slot 2, between slots 1 and
    /// 3), half B's spans half A's second working arm (slot 3, between slots 2 and 4).
    func guideSpanSlot(of half: Half) -> Int { half == .a ? 2 : 3 }

    /// The Y strip of the guide bridge of `half`: A's lies near A's spine side of the zone where
    /// both halves' arms exist, B's near B's spine side.
    func guideBridgeY(of half: Half) -> Interval {
        let l = guideLayout
        let zone = l.armY(of: .a).intersection(l.armY(of: .b))!
        let width = Self.guideBridgeWidth, margin = Self.guideBridgeMargin
        return half == .a ? Interval(zone.lower + margin, zone.lower + margin + width)
                          : Interval(zone.upper - margin - width, zone.upper - margin)
    }

    /// The spine and every arm of `half` (its working arms and its end arm) as plain boxes, without
    /// tab slots.
    func guideFrame(of half: Half) -> any Geometry3D {
        let l = guideLayout
        let z = Interval(0, input.height)
        return Union {
            box(Interval(0, l.input.width), l.spineY(of: half), z)
            for k in 0..<l.slotCount where l.owner(of: k) == half {
                box(l.slots[k], l.armY(of: half), z)
            }
        }
    }

    /// A bar along X over the slot `guideSpanSlot(of:)` of the other half, from the middle of the
    /// arm before it to the middle of the arm after it. Each leg is solid from the arm top up to the
    /// bar top over the half of its arm nearest the span; between the legs the underside of the bar
    /// is the Z clearance above the arm tops, so it passes over the opposing arm and can be printed
    /// as a bridge.
    private func guideBridge(of half: Half) -> any Geometry3D {
        let l = guideLayout
        let span = guideSpanSlot(of: half)
        let y = guideBridgeY(of: half)
        let first = l.slots[span - 1], second = l.slots[span + 1]
        let bottom = l.jawBottomZ, top = l.crestZ
        return Union {
            box(Interval(first.center, second.center), y, Interval(bottom, top))
            box(Interval(first.center, first.upper), y, Interval(input.height - Self.fuse, top))
            box(Interval(second.lower, second.center), y, Interval(input.height - Self.fuse, top))
        }
    }

    /// The two halves of the guide piece. They print loose, in place: each half has its spine, two
    /// working arms, its end arm and a bridge over an arm of the other half, resting on its own two
    /// arms. They can slide along Y and are held in X by the guide clearance and in Z by the bridges.
    public func guides() -> (a: any Geometry3D, b: any Geometry3D) {
        (
            Union { guideFrame(of: .a); guideBridge(of: .a) },
            Union { guideFrame(of: .b); guideBridge(of: .b) }
        )
    }

    // MARK: Rear skin

    /// The layout of the holder with every value as on the page. The arm positions are the real
    /// ones.
    var pieceLayout: SprueHolderLayout { SprueHolderLayout(input) }

    /// The width of the rear skin slice along X.
    public static let rearSkinSliceWidth = 24.0

    /// The X range of the rear skin slice in the base: centered on half B's first working arm, the
    /// lane that half A's pad bridges. Both ends then lie inside half A's arms on either side of
    /// the lane, so the slice holds a whole bridge and nothing of it hangs over a cut edge. The
    /// keys run across the whole slice.
    var rearSkinSliceX: Interval {
        let layout = pieceLayout
        return Interval(center: layout.slots[layout.workingSlots(of: .b)[0]].center, length: Self.rearSkinSliceWidth)
    }

    /// A `rearSkinSliceWidth` wide slice of half A's pad and spine, cut from the real core and the
    /// real skin (with the rear curve, the key slots and the keys) and moved so its left edge is
    /// at x = 0. It prints flat on the bed as the base does, the core in PETG and the skin in TPU.
    /// As in the base, the skin starts at half the base height on the core, so the two parts of the
    /// piece have different lowest points and a slicer loads them as one object.
    public func rearSkinPiece() -> (core: any Geometry3D, skin: any Geometry3D) {
        let layout = pieceLayout
        let frame = BaseDesign(layout: layout)
        let skin = RearSkinDesign(frame: frame)
        let x = rearSkinSliceX
        let slab = box(x, Interval(-1, layout.padFront(of: .a)), Interval(-1, layout.crestZ + 1))
        return (
            frame.body(of: .a).intersecting { slab }.translated(x: -x.lower),
            skin.geometry(of: .a).intersecting { slab }.translated(x: -x.lower)
        )
    }

    // MARK: Plate

    /// One piece on the plate, at its place, by material.
    struct PlatePiece: Sendable {
        let piece: TestPiece
        /// The x of the piece's left edge.
        let x: Double
        var base: [any Geometry3D] = []
        var skin: [any Geometry3D] = []

        /// Everything of the piece.
        var all: any Geometry3D {
            let parts = base + skin
            return Union { for g in parts { g } }
        }
    }

    /// The chosen pieces in their print orientation, in a row along X, each by material.
    func platePieces(of pieces: [TestPiece], spacing: Double) -> [PlatePiece] {
        // The x of each piece's left edge
        var x = 0.0
        func place(_ width: Double) -> Double {
            defer { x += width + spacing }
            return x
        }

        var result: [PlatePiece] = []
        for piece in pieces {
            var p = PlatePiece(piece: piece, x: x)
            switch piece {
            case .spring:
                let springX = place(2 * SprueHolderLayout(input).armWidth)
                p.base.append(spring().translated(x: springX))
            case .guides:
                let guideX = place(guideInput.width)
                let halves = guides()
                p.base.append(halves.a.translated(x: guideX))
                p.base.append(halves.b.translated(x: guideX))
            case .rearSkin:
                let skinX = place(Self.rearSkinSliceWidth)
                let piece = rearSkinPiece()
                p.base.append(piece.core.translated(x: skinX))
                p.skin.append(piece.skin.translated(x: skinX))
            }
            result.append(p)
        }
        return result
    }

    /// The chosen pieces in their print orientation, in a row along X. The PETG pieces are in
    /// `base` and the TPU rear skin in `skin`.
    public func plate(
        of pieces: [TestPiece] = TestPiece.allCases, spacing: Double = 8
    ) -> (base: any Geometry3D, skin: any Geometry3D) {
        let placed = platePieces(of: pieces, spacing: spacing)
        let base = placed.flatMap(\.base), skin = placed.flatMap(\.skin)
        return (
            Union { for g in base { g } },
            Union { for g in skin { g } }
        )
    }

    /// The plate as named, colored parts, so that a slicer can give each material its own
    /// filament. The skin part is present only when the rear skin is chosen.
    public func coloredPlate(
        of pieces: [TestPiece] = TestPiece.allCases, spacing: Double = 8
    ) -> any Geometry3D {
        let plate = plate(of: pieces, spacing: spacing)
        return Union {
            plate.base.inPart(name: "Test pieces (PETG)", color: input.coreColor)
            if pieces.contains(.rearSkin) {
                plate.skin.inPart(name: "Rear skin (TPU)", color: input.skinColor)
            }
        }
    }
}

/// The pieces of the test plate.
public enum TestPiece: Sendable, CaseIterable {
    /// Two parallel serpentine springs between two blocks.
    case spring
    /// Two loose halves with arms, joined by guide bridges.
    case guides
    /// A slice of the pad and spine with the rear curve, the skin and its keys.
    case rearSkin
}
