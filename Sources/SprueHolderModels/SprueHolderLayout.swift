/// A closed range along one axis.
public struct Interval: Sendable, Equatable {
    public var lower: Double
    public var upper: Double

    public init(_ lower: Double, _ upper: Double) {
        self.lower = lower
        self.upper = upper
    }

    public init(center: Double, length: Double) {
        self.init(center - length / 2, center + length / 2)
    }

    public var length: Double { upper - lower }
    public var center: Double { (lower + upper) / 2 }

    /// The overlap with another interval, or nil when they only touch or do not meet.
    public func intersection(_ other: Interval) -> Interval? {
        let lo = max(lower, other.lower), hi = min(upper, other.upper)
        return hi > lo ? Interval(lo, hi) : nil
    }

    public func expanded(by amount: Double) -> Interval {
        Interval(lower - amount, upper + amount)
    }
}

/// Half A has its spine at y = 0 and its arms pointing up in Y. Half B has its spine at
/// y = depth and its arms pointing down.
public enum Half: Sendable, CaseIterable {
    case a, b

    public var other: Half { self == .a ? .b : .a }
}

/// Every coordinate of the holder as a plain number, computed from an input. The geometry types
/// read these, and the tests check them without building any geometry.
///
/// The base is at its printed rest position: the springs are relaxed and the jaw pockets are
/// closer together than two inserts need by `preload`.
public struct SprueHolderLayout: Sendable {
    /// Gap between the front edge of a jaw head and the middle of the clamping gap.
    public static let headGap = 0.5
    /// The plug's length along Y as a fraction of the insert thickness.
    public static let plugFraction = 0.5

    public let input: SprueHolderInput

    public init(_ input: SprueHolderInput) {
        self.input = input
    }

    // MARK: Arms and slots

    public var slotCount: Int { 2 * input.armsPerHalf }

    /// The gap after each slot. Pairs alternate: the first pair has the guide clearance, the next
    /// the relief clearance, and so on. A B arm between two guide gaps is held between two A arms.
    public var gaps: [Double] {
        (0..<(slotCount - 1)).map { ($0 / 2) % 2 == 0 ? input.guideClearance : input.reliefClearance }
    }

    /// The arms and their gaps fill the width.
    public var armWidth: Double {
        (input.width - gaps.reduce(0, +)) / Double(slotCount)
    }

    /// The X range of each slot, left to right. Even slots belong to half A, odd slots to half B.
    public var slots: [Interval] {
        var result: [Interval] = []
        var x = 0.0
        for k in 0..<slotCount {
            result.append(Interval(x, x + armWidth))
            x += armWidth + (k < gaps.count ? gaps[k] : 0)
        }
        return result
    }

    public func slotIndices(of half: Half) -> [Int] {
        (0..<slotCount).filter { ($0 % 2 == 0) == (half == .a) }
    }

    public var armLength: Double { input.depth - 2 * input.spineThickness - input.springLength }

    public func spineY(of half: Half) -> Interval {
        half == .a ? Interval(0, input.spineThickness)
                   : Interval(input.depth - input.spineThickness, input.depth)
    }

    /// The Y range of an arm, including the part inside its spine.
    public func armY(of half: Half) -> Interval {
        half == .a ? Interval(0, input.spineThickness + armLength)
                   : Interval(input.depth - input.spineThickness - armLength, input.depth)
    }

    /// The Y range of the springs on the arms of `half`: from the arm tip to the opposite spine.
    public func springY(of half: Half) -> Interval {
        half == .a ? Interval(input.spineThickness + armLength, input.depth - input.spineThickness)
                   : Interval(input.spineThickness, input.depth - input.spineThickness - armLength)
    }

    // MARK: Jaws

    /// The two slots next to the middle: `slotP` and `slotQ = slotP + 1`. One belongs to each half.
    public var slotP: Int { slotCount / 2 - 1 }
    public var slotQ: Int { slotCount / 2 }

    /// The X range both jaws share: from the start of slot P to the end of slot Q.
    public var commonX: Interval { Interval(slots[slotP].lower, slots[slotQ].upper) }

    /// The middle of the common region. The pockets, plug slots and exit shafts are centered here.
    public var jawCenterX: Double { commonX.center }

    /// The widest face the heads allow: the common region less a head wall and the pocket
    /// clearance on each side.
    public var maxFaceWidth: Double {
        commonX.length - 2 * (input.headWall + input.pocketClearance)
    }

    /// The narrowest face that holds the plug: the prongs, their gap and the hooks, plus 2 mm.
    public var plugFaceNeed: Double {
        input.prongGap + 2 * input.prongThickness + 2 * input.hookDepth + 2
    }

    public var centerY: Double { input.depth / 2 }

    /// The Y of the inside of the back wall of the pocket.
    public func backY(of half: Half) -> Double {
        half == .a ? centerY + input.insertThickness - input.preload / 2
                   : centerY - input.insertThickness + input.preload / 2
    }

    /// The Y of an installed insert's clamping face, at the printed position of the base.
    public func faceY(of half: Half) -> Double {
        half == .a ? backY(of: .a) - input.insertThickness : backY(of: .b) + input.insertThickness
    }

    public var pocketX: Interval {
        Interval(center: jawCenterX, length: input.faceWidth + 2 * input.pocketClearance)
    }

    /// The slots of the two legs of a head. The half that owns slot P has legs on P and Q + 1
    /// and straddles slot Q. The other half has legs on P - 1 and Q and straddles slot P.
    public func legSlots(of half: Half) -> [Int] {
        ownsSlotP(half) ? [slotP, slotQ + 1] : [slotP - 1, slotQ]
    }

    private func ownsSlotP(_ half: Half) -> Bool { (slotP % 2 == 0) == (half == .a) }

    /// The X range of a head: from the start of its first leg's arm to the end of its second's.
    /// The middle of the head is a bridge over the opposing arm between the legs.
    public func headX(of half: Half) -> Interval {
        let legs = legSlots(of: half)
        return Interval(slots[legs[0]].lower, slots[legs[1]].upper)
    }

    /// The Y range of the pocket, from the head's open front edge to the back wall.
    public func pocketY(of half: Half) -> Interval {
        half == .a ? Interval(centerY + Self.headGap, backY(of: .a))
                   : Interval(backY(of: .b), centerY - Self.headGap)
    }

    public func headY(of half: Half) -> Interval {
        half == .a ? Interval(centerY + Self.headGap, backY(of: .a) + input.headWall)
                   : Interval(backY(of: .b) - input.headWall, centerY - Self.headGap)
    }

    public var plugLength: Double { input.insertThickness * Self.plugFraction }

    public func plugCenterY(of half: Half) -> Double {
        half == .a ? backY(of: .a) - plugLength / 2
                   : backY(of: .b) + plugLength / 2
    }

    /// The slot of the arm that carries the thumbrest pad: the half's own central slot.
    public func padSlot(of half: Half) -> Int {
        ownsSlotP(half) ? slotP : slotQ
    }

    // MARK: Heights

    /// How far the head stands above the arms: room for the hooks below the ledge.
    public var hookRoom: Double { input.hookLength + input.hookClearance + 1 }
    public var headBottomZ: Double { input.height + hookRoom }
    public var ledgeTopZ: Double { headBottomZ + input.ledgeThickness }
    public var headTopZ: Double { ledgeTopZ + input.pocketDepth }
    public var insertTopZ: Double { headTopZ + input.jawHeight }
    public var raisedBottomZ: Double { input.height + input.zClearance }
    public var raisedTopZ: Double { raisedBottomZ + input.thumbrestHeight }

    // MARK: Thumbrests

    /// The pad is a solid block on the half's own central arm.
    public func padX(of half: Half) -> Interval { slots[padSlot(of: half)] }

    /// Where half A's pad ends along Y. It stops short of the back wall of half B's head by the
    /// opening travel plus the preload, so the head meets the pad after that much travel.
    public var padFront: Double {
        headY(of: .b).lower - (input.openingTravel + input.preload)
    }

    public func padY(of half: Half) -> Interval {
        half == .a ? Interval(0, padFront) : Interval(input.depth - padFront, input.depth)
    }

    // MARK: Feasibility

    /// True when the pieces fit together: the pad is longer than the spine and stays on its arm,
    /// each head lies inside the width, overlaps its arms and stays within them in Y, the pad meets the opposite
    /// head, and the face fits between the head walls.
    public var isFeasible: Bool {
        guard armLength >= 4, padFront >= input.spineThickness + 1 else { return false }
        guard SpringDesign.fits(
            thickness: input.beamThickness, length: input.springLength, folds: input.folds,
            span: armWidth - 2 * input.springMargin
        ) else { return false }
        guard input.faceWidth <= maxFaceWidth + 1e-9, input.faceWidth >= plugFaceNeed else { return false }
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
}
