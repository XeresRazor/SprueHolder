// A compatibility layer for the parameter diagrams, which still draw the jaw head and snap-fit
// holder. Tasks 12 and 13 of the holder redesign redraw them from `SprueHolderLayout`, `BaseDesign`
// and `JawDesign` and delete this file. The overview diagram does not use it.

/// The jaw head and snap-fit values the diagrams still draw, fixed at the values they were drawn
/// with. They are not page parameters.
struct LegacyDiagramParts: Sendable {
    let input: SprueHolderInput

    let faceWidth = 16.0
    let pocketDepth = 8.0
    let headWall = 3.0
    let neckThickness = 1.2
    let hookDepth = 0.6
    let prongThickness = 1.2
    let prongGap = 1.5
    let ledgeThickness = 2.0
    let hookLength = 2.0
    let hookClearance = 0.15
    let reliefDepth = 4.0
    let plugClearance = 0.2
    let pocketClearance = 0.15
}

/// Parts of the jaw head holder that the help diagrams still draw. They are not in the glossary,
/// so their labels carry no number.
enum LegacyPart: Sendable {
    case jawHead, backWall

    var name: String {
        switch self {
        case .jawHead: "Jaw head"
        case .backWall: "Back wall"
        }
    }
}

extension ParameterDiagrams {
    static func label(_ part: LegacyPart, _ x: Double, _ y: Double, anchor: String = "start") -> String {
        SVG.text(x, y, size: textSize, part.name, anchor: anchor, fill: ink, [("class", "label")])
    }
}

extension SprueHolderInput {
    /// The values the diagrams draw for the jaw head and the snap fit.
    var legacy: LegacyDiagramParts { LegacyDiagramParts(input: self) }
}

/// The coordinates of the jaw head and snap-fit holder that the diagrams draw.
struct LegacyLayout: Sendable {
    /// Gap between the front edge of a jaw head and the middle of the clamping gap.
    static let headGap = 0.5
    /// The plug's length along Y as a fraction of the insert thickness.
    static let plugFraction = 0.5

    let input: SprueHolderInput

    init(_ input: SprueHolderInput) {
        self.input = input
    }

    // MARK: Arms and slots

    var slotCount: Int { 2 * input.armsPerHalf }

    /// The gap after each slot. Pairs alternate: the first pair has the guide clearance, the next
    /// the relief clearance, and so on. A B arm between two guide gaps is held between two A arms.
    var gaps: [Double] {
        (0..<(slotCount - 1)).map { ($0 / 2) % 2 == 0 ? input.guideClearance : input.reliefClearance }
    }

    /// The arms and their gaps fill the width.
    var armWidth: Double {
        (input.width - gaps.reduce(0, +)) / Double(slotCount)
    }

    /// The X range of each slot, left to right. Even slots belong to half A, odd slots to half B.
    var slots: [Interval] {
        var result: [Interval] = []
        var x = 0.0
        for k in 0..<slotCount {
            result.append(Interval(x, x + armWidth))
            x += armWidth + (k < gaps.count ? gaps[k] : 0)
        }
        return result
    }

    func slotIndices(of half: Half) -> [Int] {
        (0..<slotCount).filter { ($0 % 2 == 0) == (half == .a) }
    }

    var armLength: Double { input.depth - 2 * input.spineThickness - input.springLength }

    func spineY(of half: Half) -> Interval {
        half == .a ? Interval(0, input.spineThickness)
                   : Interval(input.depth - input.spineThickness, input.depth)
    }

    /// The Y range of an arm, including the part inside its spine.
    func armY(of half: Half) -> Interval {
        half == .a ? Interval(0, input.spineThickness + armLength)
                   : Interval(input.depth - input.spineThickness - armLength, input.depth)
    }

    /// The Y range of the springs on the arms of `half`: from the arm tip to the opposite spine.
    func springY(of half: Half) -> Interval {
        half == .a ? Interval(input.spineThickness + armLength, input.depth - input.spineThickness)
                   : Interval(input.spineThickness, input.depth - input.spineThickness - armLength)
    }

    // MARK: Jaws

    /// The two slots next to the middle: `slotP` and `slotQ = slotP + 1`. One belongs to each half.
    var slotP: Int { slotCount / 2 - 1 }
    var slotQ: Int { slotCount / 2 }

    /// The X range both jaws share: from the start of slot P to the end of slot Q.
    var commonX: Interval { Interval(slots[slotP].lower, slots[slotQ].upper) }

    /// The middle of the common region. The pockets, plug slots and exit shafts are centered here.
    var jawCenterX: Double { commonX.center }

    /// The widest face the heads allow: the common region less a head wall and the pocket
    /// clearance on each side.
    var maxFaceWidth: Double {
        commonX.length - 2 * (input.legacy.headWall + input.legacy.pocketClearance)
    }

    /// The narrowest face that holds the plug: the prongs, their gap and the hooks, plus 2 mm.
    var plugFaceNeed: Double {
        input.legacy.prongGap + 2 * input.legacy.prongThickness + 2 * input.legacy.hookDepth + 2
    }

    var centerY: Double { input.depth / 2 }

    /// The Y of the inside of the back wall of the pocket.
    func backY(of half: Half) -> Double {
        half == .a ? centerY + input.insertThickness - input.preload / 2
                   : centerY - input.insertThickness + input.preload / 2
    }

    /// The Y of an installed insert's clamping face, at the printed position of the base.
    func faceY(of half: Half) -> Double {
        half == .a ? backY(of: .a) - input.insertThickness : backY(of: .b) + input.insertThickness
    }

    var pocketX: Interval {
        Interval(center: jawCenterX, length: input.legacy.faceWidth + 2 * input.legacy.pocketClearance)
    }

    /// The slots of the two legs of a head. The half that owns slot P has legs on P and Q + 1
    /// and straddles slot Q. The other half has legs on P - 1 and Q and straddles slot P.
    func legSlots(of half: Half) -> [Int] {
        ownsSlotP(half) ? [slotP, slotQ + 1] : [slotP - 1, slotQ]
    }

    private func ownsSlotP(_ half: Half) -> Bool { (slotP % 2 == 0) == (half == .a) }

    /// The X range of a head: from the start of its first leg's arm to the end of its second's.
    /// The middle of the head is a bridge over the opposing arm between the legs.
    func headX(of half: Half) -> Interval {
        let legs = legSlots(of: half)
        return Interval(slots[legs[0]].lower, slots[legs[1]].upper)
    }

    /// The Y range of the pocket, from the head's open front edge to the back wall.
    func pocketY(of half: Half) -> Interval {
        half == .a ? Interval(centerY + Self.headGap, backY(of: .a))
                   : Interval(backY(of: .b), centerY - Self.headGap)
    }

    func headY(of half: Half) -> Interval {
        half == .a ? Interval(centerY + Self.headGap, backY(of: .a) + input.legacy.headWall)
                   : Interval(backY(of: .b) - input.legacy.headWall, centerY - Self.headGap)
    }

    var plugLength: Double { input.insertThickness * Self.plugFraction }

    func plugCenterY(of half: Half) -> Double {
        half == .a ? backY(of: .a) - plugLength / 2
                   : backY(of: .b) + plugLength / 2
    }

    /// The slot of the arm that carries the thumbrest pad: the half's own central slot.
    func padSlot(of half: Half) -> Int {
        ownsSlotP(half) ? slotP : slotQ
    }

    // MARK: Heights

    /// How far the head stands above the arms: room for the hooks below the ledge.
    var hookRoom: Double { input.legacy.hookLength + input.legacy.hookClearance + 1 }
    var headBottomZ: Double { input.height + hookRoom }
    var ledgeTopZ: Double { headBottomZ + input.legacy.ledgeThickness }
    var headTopZ: Double { ledgeTopZ + input.legacy.pocketDepth }
    var insertTopZ: Double { headTopZ + input.jawHeight }
    var raisedBottomZ: Double { input.height + input.zClearance }
    var raisedTopZ: Double { raisedBottomZ + input.thumbrestHeight }

    // MARK: Thumbrests

    /// The pad is a solid block on the half's own central arm.
    func padX(of half: Half) -> Interval { slots[padSlot(of: half)] }

    /// Where half A's pad ends along Y. It stops short of the back wall of half B's head by the
    /// opening travel plus the preload, so the head meets the pad after that much travel.
    var padFront: Double {
        headY(of: .b).lower - (input.openingTravel + input.preload)
    }

    func padY(of half: Half) -> Interval {
        half == .a ? Interval(0, padFront) : Interval(input.depth - padFront, input.depth)
    }

    // MARK: Feasibility

    /// True when the pieces fit together: the pad is longer than the spine and stays on its arm,
    /// each head lies inside the width, overlaps its arms and stays within them in Y, the pad meets the opposite
    /// head, and the face fits between the head walls.
    var isFeasible: Bool {
        guard armLength >= 4, padFront >= input.spineThickness + 1 else { return false }
        guard SpringDesign.fits(
            thickness: input.beamThickness, length: input.springLength, folds: input.folds,
            span: armWidth - 2 * input.springMargin
        ) else { return false }
        guard input.legacy.faceWidth <= maxFaceWidth + 1e-9, input.legacy.faceWidth >= plugFaceNeed else { return false }
        for half in Half.allCases {
            let head = headX(of: half)
            guard head.lower >= 0, head.upper <= input.width else { return false }
            guard let overlap = armY(of: half).intersection(headY(of: half)), overlap.length >= 2 else { return false }
            // The head lies within its own arms in Y: nothing hangs past an arm tip over the opposing arm
            guard headY(of: half).lower >= armY(of: half).lower - 1e-9,
                  headY(of: half).upper <= armY(of: half).upper + 1e-9 else { return false }
            guard padFront <= armY(of: .a).upper else { return false }
            guard padX(of: half).intersection(headX(of: half.other)) != nil else { return false }
        }
        return true
    }

    // MARK: From the jaw insert and the snap-fit base

    /// The length of the neck of a prong above the ledge.
    static let neckLength = 1.0
    /// The width of the relief slot beside each prong.
    static let reliefWidth = 0.8
    /// How far the relief slots reach in front of the prongs.
    static let reliefLead = 0.5

    /// How far the hooks of a plug reach from the slot center along X and Y.
    var plugReach: (x: Double, y: Double) {
        (slotWidth / 2 + input.legacy.hookDepth + 0.3,
         plugLength / 2 + input.legacy.plugClearance + 0.3)
    }

    /// The width of the ledge slot along X: the two prongs and the gap between them, with the
    /// plug clearance on each side.
    var slotWidth: Double {
        input.legacy.prongGap + 2 * input.legacy.prongThickness + 2 * input.legacy.plugClearance
    }

    /// The input of the guides test piece as the Z clearance diagram draws it: two arms per half,
    /// 8 mm wide, with the guide and relief clearances.
    static func guideInput(_ v: SprueHolderInput) -> SprueHolderInput {
        var i = v
        i.armsPerHalf = 2
        i.springLength = 4
        i.width = 4 * 8 + 2 * i.guideClearance + i.reliefClearance
        i.depth = 2 * i.spineThickness + 22
        return i
    }
}
