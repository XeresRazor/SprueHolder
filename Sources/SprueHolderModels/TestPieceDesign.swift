import Foundation
import Cadova

/// Small pieces that print quickly, each testing one mechanism of the holder. They use the same
/// parameters as the full model, so clearances and fits tuned on them carry over.
public struct TestPieceDesign: Sendable {
    public let input: SprueHolderInput

    public init(_ input: SprueHolderInput) {
        self.input = input.validated()
    }

    // MARK: Snap fit

    /// The input the snap-fit pieces are built from: a narrow insert, a short jaw, a shallow pocket.
    var snapInput: SprueHolderInput {
        var i = input
        i.faceWidth = 14
        i.jawHeight = 5
        i.pocketDepth = 4
        return i.validated()
    }

    var snapLayout: SprueHolderLayout { SprueHolderLayout(snapInput) }

    public var snapLedgeTopZ: Double { snapLayout.ledgeTopZ }

    /// How far the snap head's coordinates are moved to put it at the origin, with a 2 mm margin of
    /// plate around the head.
    private func toOrigin(_ geometry: any Geometry3D) -> any Geometry3D {
        let l = snapLayout
        return geometry.translated(x: -(l.headX(of: .a).lower - 2), y: -(l.headY(of: .a).lower - 2))
    }

    /// Half A's head, with both legs, on a plate the thickness of the arms that lies under the whole
    /// head, with the exit shaft through the plate. The bridge between the legs has the plate under
    /// it, so the piece has no cantilever.
    public func snapHead() -> any Geometry3D {
        let l = snapLayout
        let base = BaseDesign(snapInput)
        let plate = box(
            l.headX(of: .a).expanded(by: 2), l.headY(of: .a).expanded(by: 2), Interval(0, snapInput.height)
        )
        .subtracting { base.exitShaft(of: .a) }
        return toOrigin(Union { plate; base.head(of: .a) })
    }

    public var snapInsert: JawInsertDesign { JawInsertDesign(snapInput) }

    /// The insert seated in `snapHead()`, in the head's coordinates. Half A's insert needs no
    /// rotation: it is the installed insert translated to its clamping face and the ledge top.
    public func seatedSnapInsert() -> (backbone: any Geometry3D, face: any Geometry3D) {
        let l = snapLayout
        let insert = snapInsert
        func seat(_ geometry: any Geometry3D) -> any Geometry3D {
            toOrigin(geometry.translated(x: l.jawCenterX, y: l.faceY(of: .a), z: l.ledgeTopZ))
        }
        return (seat(insert.backbone()), seat(insert.face()))
    }

    // MARK: Spring

    /// The spring piece with the page's beam thickness and height: two parallel springs between two
    /// blocks. The full base has one spring for every arm, all in parallel, so this is a part of its
    /// stiffness.
    public func spring() -> any Geometry3D {
        springSample(beam: input.beamThickness, height: input.height)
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
    /// each beam, so the folds do not touch at the full squeeze.
    public func springSample(beam: Double, height: Double, blockDepth: Double? = nil) -> any Geometry3D {
        let armWidth = SprueHolderLayout(input).armWidth
        let s = blockDepth ?? input.spineThickness
        let length = input.springLength
        let spring = SpringDesign(
            thickness: beam, length: length, width: armWidth - 2 * input.springMargin,
            folds: foldCount(beam: beam), height: height
        )
        return Union {
            box(Interval(0, 2 * armWidth), Interval(0, s), Interval(0, height))
            for i in 0..<2 {
                spring.geometry().translated(x: armWidth * (0.5 + Double(i)), y: s)
            }
            box(Interval(0, 2 * armWidth), Interval(s + length, 2 * s + length), Interval(0, height))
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
        guard let font = weight.fileURL else {
            fatalError("The label font \(weight.fileName).ttf is missing from the SprueHolderResources bundle")
        }
        let sink = 0.1
        return Text(text)
            .withFont(FontWeight.family, style: weight.styleName, size: size, from: font)
            .withTextAlignment(horizontal: .center, vertical: .center)
            .extruded(height: height + sink)
            .translated(z: -sink)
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
        springGrid(spacing: spacing).inPart(name: "Spring grid (PETG)", color: input.baseColor)
    }

    // MARK: Guides

    /// Two arms per half, 8 mm wide, with the real guide and relief clearances, springs left out.
    /// The input is used as it is, without validation: the spring length is below its range.
    var guideInput: SprueHolderInput {
        var i = input
        i.armsPerHalf = 2
        i.springLength = 4
        i.width = 4 * 8 + 2 * i.guideClearance + i.reliefClearance
        i.depth = 2 * i.spineThickness + 22
        return i
    }

    /// The width of a guide bridge along Y.
    static let guideBridgeWidth = 4.0
    /// How far a guide bridge stays inside the edge of the zone where both halves' arms exist.
    static let guideBridgeMargin = 1.0

    /// The Y strip of the guide bridge of `half`: A's lies near A's spine side of the zone where
    /// both halves' arms exist, B's near B's spine side.
    func guideBridgeY(of half: Half) -> Interval {
        let l = SprueHolderLayout(guideInput)
        let zone = l.armY(of: .a).intersection(l.armY(of: .b))!
        let width = Self.guideBridgeWidth, margin = Self.guideBridgeMargin
        return half == .a ? Interval(zone.lower + margin, zone.lower + margin + width)
                          : Interval(zone.upper - margin - width, zone.upper - margin)
    }

    /// A bar along X over the slot `spanSlot` of the other half, from the middle of the arm before
    /// it to the middle of the arm after it. Each leg is solid from the arm top up to the bar top
    /// over the half of its arm nearest the span; between the legs the underside of the bar is the
    /// Z clearance above the arm tops, so it passes over the opposing arm and can be printed as a
    /// bridge.
    private func guideBridge(of half: Half, spanSlot: Int, base: BaseDesign) -> any Geometry3D {
        let l = base.layout
        let y = guideBridgeY(of: half)
        let first = l.slots[spanSlot - 1], second = l.slots[spanSlot + 1]
        let bottom = input.height + input.zClearance
        let top = l.raisedTopZ
        return Union {
            box(Interval(first.center, second.center), y, Interval(bottom, top))
            box(Interval(first.center, first.upper), y, Interval(input.height - BaseDesign.fuse, top))
            box(Interval(second.lower, second.center), y, Interval(input.height - BaseDesign.fuse, top))
        }
    }

    /// The two halves of the guide piece. They print loose, in place: each half has its spine, two
    /// arms and a bridge over an arm of the other half, resting on its own two arms. They can slide
    /// along Y and are held in X by the guide clearance and in Z by the bridges.
    public func guides() -> (a: any Geometry3D, b: any Geometry3D) {
        let base = BaseDesign(layout: SprueHolderLayout(guideInput))
        return (
            Union { base.frame(of: .a, exitShafts: false); guideBridge(of: .a, spanSlot: 1, base: base) },
            Union { base.frame(of: .b, exitShafts: false); guideBridge(of: .b, spanSlot: 2, base: base) }
        )
    }

    // MARK: Jaw fit

    /// One jaw fit set: a section of an arm with its tab slot (PETG) and a short piece of the jaw
    /// with one tab (the PLA backbone and the TPU face).
    public struct JawFitSet: Sendable {
        public let arm: any Geometry3D
        public let backbone: any Geometry3D
        public let face: any Geometry3D
    }

    /// The length of the arm section along Y, from the arm tip.
    public static let jawFitArmLength = 24.0
    /// The width of the jaw piece along X, centered on its tab.
    public static let jawFitBarWidth = 20.0
    /// The space between the arm section and the jaw piece of a set, and between the two sets.
    public static let jawFitGap = 4.0

    /// The layout of the redesigned holder with the given retention mode, every other value as on
    /// the page. The arm positions are the real ones.
    func redesignLayout(_ retention: Retention? = nil) -> RedesignLayout {
        var i = input
        if let retention { i.retention = retention }
        return RedesignLayout(i)
    }

    /// The slot the jaw fit is cut from: half B's first working arm. Half B's jaw is installed
    /// without turning, so its jaw-local X is the base's X.
    var jawFitSlot: Int { redesignLayout().workingSlots(of: .b)[0] }

    /// The Y window of the arm section: from half B's arm tip, `jawFitArmLength` along the arm, so
    /// it holds the slot and the real slot wall at the tip.
    var jawFitArmY: Interval {
        let tip = redesignLayout().armY(of: .b).lower
        return Interval(tip, tip + Self.jawFitArmLength)
    }

    /// The jaw fit of `retention` seated, in the base's coordinates: the arm section cut from half
    /// B's real body (with the dimples in detent mode), and a `jawFitBarWidth` wide piece of the
    /// real jaw installed for half B, centered on the arm, so it carries the one tab in the slot
    /// with that mode's features.
    func seatedJawFit(_ retention: Retention) -> JawFitSet {
        let layout = redesignLayout(retention)
        let frame = RedesignFrame(layout: layout)
        let jaw = RedesignJaw(layout: layout)
        let arm = layout.slots[jawFitSlot]
        let piece = box(Interval(center: arm.center, length: Self.jawFitBarWidth), Interval(-1000, 1000), Interval(-1000, 1000))
        return JawFitSet(
            arm: frame.body(of: .b).intersecting { box(arm, jawFitArmY, Interval(0, input.height)) },
            backbone: jaw.installed(jaw.backbone(), for: .b).intersecting { piece },
            face: jaw.installed(jaw.face(), for: .b).intersecting { piece }
        )
    }

    /// Moves a geometry in the base's coordinates to the arm section's print place: the arm lies
    /// flat as in the base, its left edge at x = 0 and its tip at y = 0.
    func jawFitArmToPrint(_ geometry: any Geometry3D) -> any Geometry3D {
        geometry.translated(x: -redesignLayout().slots[jawFitSlot].lower, y: -jawFitArmY.lower)
    }

    /// Moves a jaw-local geometry to the jaw piece's print place: on its back with the face up
    /// (`RedesignJaw.printOrientation`), the bar top at y = 0 and the tab end toward +Y, with the
    /// left edge `jawFitGap` to the right of the arm.
    func jawFitJawToPrint(_ geometry: any Geometry3D) -> any Geometry3D {
        let layout = redesignLayout()
        let jaw = RedesignJaw(layout: layout)
        let arm = layout.slots[jawFitSlot]
        return jaw.printOrientation(geometry)
            .translated(
                x: -(arm.center - Self.jawFitBarWidth / 2) + arm.length + Self.jawFitGap,
                y: jaw.barZ.upper
            )
    }

    /// One jaw fit set in print position, with its front left corner at the origin: the arm
    /// section printed flat as in the base, the jaw piece printed on its back beside it.
    ///
    /// The set lies loose rather than seated: the jaw prints on its back (the tab is the part
    /// that is tested, and only that orientation prints its edge features as plain walls without
    /// support), while the arm prints flat. Seat the jaw by hand after printing.
    public func jawFitSet(_ retention: Retention) -> JawFitSet {
        let seated = seatedJawFit(retention)
        // The installed jaw for half B is the jaw-local one moved by (0, faceY(.b), tabBottomZ)
        let layout = redesignLayout(retention)
        func local(_ g: any Geometry3D) -> any Geometry3D {
            g.translated(y: -layout.faceY(of: .b), z: -layout.tabBottomZ)
        }
        return JawFitSet(
            arm: jawFitArmToPrint(seated.arm),
            backbone: jawFitJawToPrint(local(seated.backbone)),
            face: jawFitJawToPrint(local(seated.face))
        )
    }

    /// How far the detent set lies to the right of the friction set.
    var jawFitSetPitch: Double {
        redesignLayout().slots[jawFitSlot].length + 2 * Self.jawFitGap + Self.jawFitBarWidth
    }

    /// The jaw fit in both retention modes side by side, in print position: the friction set at
    /// the origin, the detent set to its right. The two differ only in the retention features (the
    /// crush ribs, or the bumps and the dimples).
    public func jawFit() -> (friction: JawFitSet, detent: JawFitSet) {
        let detent = jawFitSet(.detent), pitch = jawFitSetPitch
        return (
            jawFitSet(.friction),
            JawFitSet(
                arm: detent.arm.translated(x: pitch),
                backbone: detent.backbone.translated(x: pitch),
                face: detent.face.translated(x: pitch)
            )
        )
    }

    // MARK: Rear skin

    /// The width of the rear skin slice along X.
    public static let rearSkinSliceWidth = 24.0

    /// The X range of the rear skin slice in the base: centered on half B's first working arm, the
    /// lane that half A's pad bridges. Both ends then lie inside half A's arms on either side of
    /// the lane, so the slice holds a whole bridge and nothing of it hangs over a cut edge. The
    /// keys run across the whole slice.
    var rearSkinSliceX: Interval {
        Interval(center: redesignLayout().slots[jawFitSlot].center, length: Self.rearSkinSliceWidth)
    }

    /// A `rearSkinSliceWidth` wide slice of half A's pad and spine, cut from the real core and the
    /// real skin (with the rear curve, the key slots and the keys) and moved so its left edge is
    /// at x = 0. It prints flat on the bed as the base does, the core in PETG and the skin in TPU.
    public func rearSkinPiece() -> (core: any Geometry3D, skin: any Geometry3D) {
        let layout = redesignLayout()
        let frame = RedesignFrame(layout: layout)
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
        var backbone: [any Geometry3D] = []
        var face: [any Geometry3D] = []
        var skin: [any Geometry3D] = []

        /// Everything of the piece.
        var all: any Geometry3D {
            let parts = base + backbone + face + skin
            return Union { for g in parts { g } }
        }
    }

    /// The chosen pieces in their print orientation, in a row along X, each by material.
    func platePieces(of pieces: [TestPiece], spacing: Double) -> [PlatePiece] {
        let insert = snapInsert
        // The printed insert lies along Y from the end of its plug to the top of its body, and is
        // centered on x = 0
        let insertReach = snapInput.ledgeThickness + snapInput.hookClearance + snapInput.hookLength
        func placed(_ geometry: any Geometry3D, at insertX: Double) -> any Geometry3D {
            insert.printOrientation(geometry)
                .translated(x: insertX + snapInput.faceWidth / 2, y: insertReach)
        }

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
            case .snapFit:
                let headX = place(snapLayout.headX(of: .a).length + 4)
                let insertX = place(snapInput.faceWidth)
                p.base.append(snapHead().translated(x: headX))
                p.backbone.append(placed(insert.backbone(), at: insertX))
                p.face.append(placed(insert.face(), at: insertX))
            case .spring:
                let springX = place(2 * SprueHolderLayout(input).armWidth)
                p.base.append(spring().translated(x: springX))
            case .guides:
                let guideX = place(guideInput.width)
                let halves = guides()
                p.base.append(halves.a.translated(x: guideX))
                p.base.append(halves.b.translated(x: guideX))
            case .jawFit:
                let fitX = place(jawFitSetPitch + jawFitSetPitch - Self.jawFitGap)
                let fit = jawFit()
                for set in [fit.friction, fit.detent] {
                    p.base.append(set.arm.translated(x: fitX))
                    p.backbone.append(set.backbone.translated(x: fitX))
                    p.face.append(set.face.translated(x: fitX))
                }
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
    /// `base`, the PLA backbones of the snap insert and the jaw fit in `backbone`, their TPU faces
    /// in `face` and the TPU rear skin in `skin`.
    public func plate(
        of pieces: [TestPiece] = TestPiece.allCases, spacing: Double = 8
    ) -> (base: any Geometry3D, backbone: any Geometry3D, face: any Geometry3D, skin: any Geometry3D) {
        let placed = platePieces(of: pieces, spacing: spacing)
        let base = placed.flatMap(\.base), backbone = placed.flatMap(\.backbone)
        let face = placed.flatMap(\.face), skin = placed.flatMap(\.skin)
        return (
            Union { for g in base { g } },
            Union { for g in backbone { g } },
            Union { for g in face { g } },
            Union { for g in skin { g } }
        )
    }

    /// The plate as named, colored parts, so that a slicer can give each material its own
    /// filament. The backbone and face parts are present only when the snap fit or the jaw fit is
    /// chosen, the skin part only when the rear skin is.
    public func coloredPlate(
        of pieces: [TestPiece] = TestPiece.allCases, spacing: Double = 8
    ) -> any Geometry3D {
        let plate = plate(of: pieces, spacing: spacing)
        return Union {
            plate.base.inPart(name: "Test pieces (PETG)", color: input.baseColor)
            if pieces.contains(.snapFit) || pieces.contains(.jawFit) {
                plate.backbone.inPart(name: "Insert backbone (PLA)", color: input.backboneColor)
                plate.face.inPart(name: "Insert face (TPU)", color: input.faceColor)
            }
            if pieces.contains(.rearSkin) {
                plate.skin.inPart(name: "Rear skin (TPU)", color: input.skinColor)
            }
        }
    }
}

/// The pieces of the test plate.
public enum TestPiece: Sendable, CaseIterable {
    /// A jaw head on a plate, and a short insert for it.
    case snapFit
    /// Two parallel serpentine springs between two blocks.
    case spring
    /// Two loose halves with arms, joined by guide bridges.
    case guides
    /// An arm section with a tab slot and a short jaw piece with one tab, in both retention modes.
    case jawFit
    /// A slice of the pad and spine with the rear curve, the skin and its keys.
    case rearSkin
}
