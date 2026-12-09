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
    /// Clearance in X between a wing and the jaw heads.
    public static let wingMargin = 0.5
    /// The narrowest wing that is worth building.
    public static let minimumWing = 3.0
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

    public var centerX: Double { input.width / 2 }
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
        Interval(center: centerX, length: input.faceWidth + 2 * input.pocketClearance)
    }

    public var headX: Interval {
        Interval(center: centerX, length: input.faceWidth + 2 * input.pocketClearance + 2 * input.headWall)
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

    /// The slot of the arm that carries the head: the slot of `half` nearest the middle.
    public func postSlot(of half: Half) -> Int {
        let candidates = [slotCount / 2 - 1, slotCount / 2]
        return candidates.first { ($0 % 2 == 0) == (half == .a) }!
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

    public var padX: Interval { Interval(center: centerX, length: input.thumbrestWidth) }

    /// Where half A's pad ends along Y. It stops short of the back wall of half B's head by the
    /// stroke plus the preload, so the head meets the pad after that much travel.
    public var padFront: Double {
        headY(of: .b).lower - (input.stroke + input.preload)
    }

    public func padY(of half: Half) -> Interval {
        half == .a ? Interval(0, padFront) : Interval(input.depth - padFront, input.depth)
    }

    /// The X range of the wing of `half`: over an arm of the other half, to one side of the heads.
    /// Nil when no arm has at least `minimumWing` of room there.
    public func wingX(of half: Half) -> Interval? {
        let left = Interval(0, headX.lower - Self.wingMargin)
        let right = Interval(headX.upper + Self.wingMargin, input.width)
        var best: Interval?
        for k in slotIndices(of: half.other) {
            for region in [left, right] {
                if let range = slots[k].intersection(region), range.length > (best?.length ?? 0) {
                    best = range
                }
            }
        }
        guard let best, best.length >= Self.minimumWing else { return nil }
        return best
    }

    /// The wing reaches over the tips of the other half's arms by the thumbrest overhang.
    public func wingY(of half: Half) -> Interval {
        let reach = input.spineThickness + input.springLength + input.thumbrestOverhang
        return half == .a ? Interval(0, reach) : Interval(input.depth - reach, input.depth)
    }

    // MARK: Feasibility

    /// True when the pieces fit together: the pad is longer than the spine, each head overlaps its
    /// arm, the wings exist and stop before the opposite spine.
    public var isFeasible: Bool {
        guard armLength >= 4, padFront >= input.spineThickness + 1 else { return false }
        for half in Half.allCases {
            guard let overlap = armY(of: half).intersection(headY(of: half)), overlap.length >= 2 else { return false }
            guard slots[postSlot(of: half)].intersection(headX) != nil else { return false }
            guard wingX(of: half) != nil else { return false }
            let wing = wingY(of: half)
            let opposite = spineY(of: half.other)
            guard wing.intersection(opposite.expanded(by: 1)) == nil else { return false }
        }
        return true
    }
}
