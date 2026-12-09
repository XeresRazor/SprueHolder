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
        return geometry.translated(x: -(l.headX.lower - 2), y: -(l.headY(of: .a).lower - 2))
    }

    /// Half A's head on a plate the thickness of the arms, with the exit shaft through the plate.
    public func snapHead() -> any Geometry3D {
        let l = snapLayout
        let base = BaseDesign(snapInput)
        let plate = box(
            l.headX.expanded(by: 2), l.headY(of: .a).expanded(by: 2), Interval(0, snapInput.height)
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
            toOrigin(geometry.translated(x: l.centerX, y: l.faceY(of: .a), z: l.ledgeTopZ))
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

    /// Two parallel springs between two blocks, each spring in the width of one arm. The blocks are
    /// two arms wide and a spine thick. The wave amplitude is capped so the beam stays inside its arm.
    public func springSample(beam: Double, height: Double) -> any Geometry3D {
        let armWidth = SprueHolderLayout(input).armWidth
        let s = input.spineThickness
        let length = input.springLength
        let amplitude = min(input.waveAmplitude, max(0, (armWidth - beam) / 2 - 0.3))
        let spring = SpringDesign(
            thickness: beam, length: length, amplitude: amplitude, waves: input.waves, height: height
        )
        return Union {
            box(Interval(0, 2 * armWidth), Interval(0, s), Interval(0, height))
            for i in 0..<2 {
                spring.geometry().translated(x: armWidth * (0.5 + Double(i)), y: s)
            }
            box(Interval(0, 2 * armWidth), Interval(s + length, 2 * s + length), Interval(0, height))
        }
    }

    // MARK: Guides

    /// Two arms per half, 8 mm wide, with the real guide and relief clearances, springs left out.
    /// The input is used as it is, without validation: the spring length is below its range.
    var guideInput: SprueHolderInput {
        var i = input
        i.armsPerHalf = 2
        i.springLength = 4
        i.width = 4 * 8 + 2 * i.guideClearance + i.reliefClearance
        i.depth = 2 * i.spineThickness + 18
        return i
    }

    /// The two halves of the guide piece. They print loose, in place: each half has its spine, two
    /// arms and a wing over an arm of the other half. They can slide along Y and are held in X by
    /// the guide clearance and in Z by the wings.
    public func guides() -> (a: any Geometry3D, b: any Geometry3D) {
        let base = BaseDesign(layout: SprueHolderLayout(guideInput))
        let l = base.layout
        return (
            Union { base.frame(of: .a, exitShafts: false); base.wing(of: .a, x: l.slots[1]) },
            Union { base.frame(of: .b, exitShafts: false); base.wing(of: .b, x: l.slots[2]) }
        )
    }

    // MARK: Plate

    /// The chosen pieces in their print orientation, in a row along X. The PETG pieces are in
    /// `base`, the PLA part of the insert in `backbone` and its TPU part in `face`.
    public func plate(
        of pieces: [TestPiece] = TestPiece.allCases, spacing: Double = 8
    ) -> (base: any Geometry3D, backbone: any Geometry3D, face: any Geometry3D) {
        let insert = snapInsert
        // The printed insert lies along Y from the end of its plug to the top of its body, and is
        // centered on x = 0
        let insertReach = snapInput.ledgeThickness + snapInput.hookLength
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

        var base: [any Geometry3D] = []
        var backbone: [any Geometry3D] = []
        var face: [any Geometry3D] = []

        for piece in pieces {
            switch piece {
            case .snapFit:
                let headX = place(snapLayout.headX.length + 4)
                let insertX = place(snapInput.faceWidth)
                base.append(snapHead().translated(x: headX))
                backbone.append(placed(insert.backbone(), at: insertX))
                face.append(placed(insert.face(), at: insertX))
            case .spring:
                let springX = place(2 * SprueHolderLayout(input).armWidth)
                base.append(spring().translated(x: springX))
            case .guides:
                let guideX = place(guideInput.width)
                let halves = guides()
                base.append(halves.a.translated(x: guideX))
                base.append(halves.b.translated(x: guideX))
            }
        }

        // Copies, because the builder closures are concurrent and cannot capture the vars
        let allBase = base, allBackbone = backbone, allFace = face
        return (
            Union { for g in allBase { g } },
            Union { for g in allBackbone { g } },
            Union { for g in allFace { g } }
        )
    }

    /// The plate as named, colored parts, so that a slicer can give each material its own
    /// filament. The insert parts are present only when the snap fit is chosen.
    public func coloredPlate(
        of pieces: [TestPiece] = TestPiece.allCases, spacing: Double = 8
    ) -> any Geometry3D {
        let plate = plate(of: pieces, spacing: spacing)
        return Union {
            plate.base.inPart(name: "Test pieces (PETG)", color: input.baseColor)
            if pieces.contains(.snapFit) {
                plate.backbone.inPart(name: "Insert backbone (PLA)", color: input.backboneColor)
                plate.face.inPart(name: "Insert face (TPU)", color: input.faceColor)
            }
        }
    }
}

/// The pieces of the test plate.
public enum TestPiece: Sendable, CaseIterable {
    /// A jaw head on a plate, and a short insert for it.
    case snapFit
    /// Two parallel wavy springs between two blocks.
    case spring
    /// Two loose halves with arms and wings.
    case guides
}
