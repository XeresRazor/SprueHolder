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

/// Every coordinate of the holder as a plain number, computed from an input. The
/// geometry types read these, and the tests check them without building any geometry.
///
/// The arms left to right are half B's end arm, then the working arms alternating A, B, A, B,
/// and so on, then half A's end arm. Half A has its spine at y = 0 with arms pointing up in Y;
/// half B has its spine at y = depth with arms pointing down. The base is at its printed rest
/// position: the springs are relaxed and the jaw faces overlap by the `preload`.
public struct SprueHolderLayout: Sendable {
    public let input: SprueHolderInput

    public init(_ input: SprueHolderInput) {
        self.input = input
    }

    // MARK: Arms and slots

    /// The working arms of both halves plus the two end arms.
    public var slotCount: Int { 2 * input.armsPerHalf + 2 }

    /// Slot 0 is half B's end arm, odd slots belong to half A, even slots to half B, and the
    /// last slot is half A's end arm.
    public func owner(of slot: Int) -> Half { slot % 2 == 0 ? .b : .a }

    public func isEndArm(_ slot: Int) -> Bool { slot == 0 || slot == slotCount - 1 }

    /// The slots of the working arms of `half`, left to right. They carry tab slots and springs.
    public func workingSlots(of half: Half) -> [Int] {
        stride(from: half == .a ? 1 : 2, to: slotCount - 1, by: 2).map { $0 }
    }

    /// The end arm of `half`: `.b` is slot 0, `.a` is the last slot.
    public func endSlot(of half: Half) -> Int { half == .b ? 0 : slotCount - 1 }

    /// The gap after each slot. The pattern is symmetric, so the layout turned 180 degrees about
    /// its center is the same layout with the halves swapped, and one jaw fits both halves.
    /// Counted from the nearer end, the outer gap beside an end arm is the relief clearance, then
    /// the gaps pair up: guide, guide, relief, relief, guide, and so on. The arm next to the outer
    /// working arm of each end lies between two guide gaps, which keeps the halves in line.
    public var gaps: [Double] {
        let last = slotCount - 2
        return (0...last).map { k in
            let m = min(k, last - k)
            if m == 0 { return input.reliefClearance }
            return ((m - 1) / 2) % 2 == 0 ? input.guideClearance : input.reliefClearance
        }
    }

    /// The working arms, the end arms and the gaps fill the width.
    public var armWidth: Double {
        (input.width - gaps.reduce(0, +) - 2 * input.endArmWidth) / Double(2 * input.armsPerHalf)
    }

    /// The X range of each slot, left to right. The end arms are `endArmWidth` wide.
    public var slots: [Interval] {
        var result: [Interval] = []
        var x = 0.0
        for k in 0..<slotCount {
            let width = isEndArm(k) ? input.endArmWidth : armWidth
            result.append(Interval(x, x + width))
            x += width + (k < slotCount - 1 ? gaps[k] : 0)
        }
        return result
    }

    // MARK: Y

    public var centerY: Double { input.depth / 2 }

    public var armLength: Double { input.depth - 2 * input.spineThickness - input.springLength }

    public func spineY(of half: Half) -> Interval {
        half == .a ? Interval(0, input.spineThickness)
                   : Interval(input.depth - input.spineThickness, input.depth)
    }

    /// The Y range of an arm, including the part inside its spine. The tip of a working arm is
    /// the far end: the upper end for half A, the lower end for half B.
    public func armY(of half: Half) -> Interval {
        half == .a ? Interval(0, input.spineThickness + armLength)
                   : Interval(input.depth - input.spineThickness - armLength, input.depth)
    }

    /// The Y range of the end arm of `half`: the arm's range, with its tip held back so that at the
    /// full squeeze it stays `endReliefMargin` short of where the other half's end relief starts
    /// (`RearProfile.reliefStart`). At the defaults that is the working arm's range; a long pad or a
    /// low crest moves the relief start forward and shortens the end arms. The end arm still covers
    /// the side of the spring beside it.
    public func endArmY(of half: Half) -> Interval {
        let squeeze = input.preload + input.openingTravel
        let tip = max(input.spineThickness + input.springLength,
                      RearProfile.shape(self).reliefStart + squeeze + Self.endReliefMargin)
        let arm = armY(of: half)
        return half == .a ? Interval(arm.lower, min(arm.upper, input.depth - tip))
                          : Interval(max(arm.lower, tip), arm.upper)
    }

    /// The Y range of the springs on the working arms of `half`: from the arm tip to the opposite
    /// spine. The end arms have no springs.
    public func springY(of half: Half) -> Interval {
        half == .a ? Interval(input.spineThickness + armLength, input.depth - input.spineThickness)
                   : Interval(input.spineThickness, input.depth - input.spineThickness - armLength)
    }

    // MARK: Jaws

    /// The stiff part of a jaw: the insert thickness less the face layer.
    public var backboneThickness: Double { input.insertThickness - input.faceLayer }

    /// The Y of the back plane of the jaw carried by `half`, the side away from the clamp gap.
    /// Half A's jaw lies below it (smaller Y), half B's above it.
    public func backY(of half: Half) -> Double {
        half == .a ? centerY + input.insertThickness - input.preload / 2
                   : centerY - input.insertThickness + input.preload / 2
    }

    /// The Y of the face contact plane of the jaw carried by `half`. At rest the two planes
    /// overlap by the preload: half A's face is below half B's.
    public func faceY(of half: Half) -> Double {
        half == .a ? backY(of: .a) - input.insertThickness : backY(of: .b) + input.insertThickness
    }

    /// The Y range of the backbone, from the back plane toward the face by `backboneThickness`.
    /// Half A's backbone is `[back - thickness, back]`, half B's is `[back, back + thickness]`.
    /// The range is always ordered by Y (`lower < upper`), so the back plane is the upper end for
    /// half A and the lower end for half B. The face layer fills the rest up to `faceY`.
    public func backboneY(of half: Half) -> Interval {
        half == .a ? Interval(backY(of: .a) - backboneThickness, backY(of: .a))
                   : Interval(backY(of: .b), backY(of: .b) + backboneThickness)
    }

    /// The Y range of the tab, ordered by Y: flush with the back plane and `tabThickness` toward
    /// the face, so a jaw printed on its back has its tabs on the bed.
    public func tabY(of half: Half) -> Interval {
        half == .a ? Interval(backY(of: .a) - input.tabThickness, backY(of: .a))
                   : Interval(backY(of: .b), backY(of: .b) + input.tabThickness)
    }

    /// The Y range of the tab slot in the arms of `half`: the tab range grown by half the slot
    /// clearance on each side, ordered by Y.
    public func slotY(of half: Half) -> Interval {
        tabY(of: half).expanded(by: input.slotClearance / 2)
    }

    /// The X range of the tab slot in a working arm: `tabWidth + slotClearance` centered in the
    /// arm. Only working arms have a slot, so `slot` must not be an end arm.
    public func slotX(slot: Int) -> Interval {
        Interval(center: slots[slot].center, length: input.tabWidth + input.slotClearance)
    }

    /// The depth at which the slot wall is exactly `slotWall` at both tips: the slot of half B
    /// starts `slotWall` above its arm tip (the lower end of `armY(.b)`) and the slot of half A
    /// ends `slotWall` below its arm tip (the upper end of `armY(.a)`). Both slot positions move
    /// with half the depth and both tips with the full depth, so the offsets from the center are
    /// constant and the depth that satisfies each follows directly. The tab is flush with the back
    /// plane, so the slot's outer end lies `insertThickness - preload / 2 + slotClearance / 2` from
    /// the center for both halves, and the minimum depth is twice that plus twice the spine, the
    /// spring and the slot wall.
    public var minimumDepth: Double {
        let s = input.spineThickness, spring = input.springLength, wall = input.slotWall
        let offset = input.insertThickness - input.preload / 2 + input.slotClearance / 2
        return 2 * (offset + s + spring + wall)
    }

    // MARK: Heights

    /// The lower edge of the jaw bar, floating the Z clearance above the arm tops.
    public var jawBottomZ: Double { input.height + input.zClearance }
    public var jawTopZ: Double { input.height + input.jawHeight }
    /// The tab end stays this far above the arm bottom (z = 0).
    public var tabBottomZ: Double { input.tabRecess }
    /// The top of the pad crest.
    public var crestZ: Double { input.height + input.zClearance + input.thumbrestHeight }
    /// Where the rear skin starts above the bed: half the base height. Below it the rear of the
    /// base is core, so the skin's lowest point differs from the core's and a slicer groups the two
    /// parts of the 3MF as one object.
    public var skinStartZ: Double { input.height / 2 }

    // MARK: Stop

    /// Where the front face of a pad sits, short of the back of the other half's jaw bar by the
    /// opening travel plus the preload. Half A's pad front is a Y from the bottom, half B's is its
    /// mirror image.
    public func padFront(of half: Half) -> Double {
        let front = backY(of: .b) - (input.openingTravel + input.preload)
        return half == .a ? front : input.depth - front
    }

    /// Half A's pad covers `[0, padFront]`, half B's covers `[padFront, depth]`.
    public func padY(of half: Half) -> Interval {
        half == .a ? Interval(0, padFront(of: .a)) : Interval(padFront(of: .b), input.depth)
    }

    // MARK: Plan corners, the end relief and the keys

    /// The radius of the four rear corners of the base in plan. The outer surface of each corner
    /// is a quarter circle of this radius through the whole half and its skin; `BaseDesign`,
    /// `RearSkinDesign` and the plan diagrams all use it.
    public var rearCornerRadius: Double { input.rearRadius }

    /// The radius of the rounded end arm tips in plan: the rear radius, at most half the end arm width.
    public var endArmTipRadius: Double { min(input.rearRadius, input.endArmWidth / 2) }

    // MARK: Fillets in plan

    /// The Y of the inner face of the spine of `half`, where its arms start.
    public func spineFaceY(of half: Half) -> Double {
        half == .a ? input.spineThickness : input.depth - input.spineThickness
    }

    /// The Y of the tips of the working arms of `half`.
    public func armTipY(of half: Half) -> Double {
        half == .a ? armY(of: .a).upper : armY(of: .b).lower
    }

    /// The width of a spring's runs: the working arm less the spring edge margin on each side.
    public var springSpan: Double { armWidth - 2 * input.springMargin }

    /// The X range of the spring of the working arm in `slot`.
    public func springX(slot: Int) -> Interval {
        Interval(center: slots[slot].center, length: springSpan)
    }

    /// An inside corner at the root of an arm: the side of the arm at `x` meets the spine face,
    /// and the lane beside it lies toward `toward` along X (1 or -1).
    public struct PocketCorner: Sendable, Equatable {
        public let x: Double
        public let toward: Double
    }

    /// The inside corners at the arm roots of `half`, each rounded with the pocket corner radius:
    /// both sides of every working arm and the inner side of the end arm, wherever a lane of the
    /// other half's working arm and spring runs beside the arm. The side of the outer working arm
    /// that faces the other half's end arm has none, since the pad behind the end relief fills
    /// that lane at the spine.
    public func pocketCorners(of half: Half) -> [PocketCorner] {
        let lanes = workingSlots(of: half.other)
        var corners: [PocketCorner] = []
        for k in (workingSlots(of: half) + [endSlot(of: half)]).sorted() {
            if lanes.contains(k - 1) { corners.append(PocketCorner(x: slots[k].lower, toward: -1)) }
            if lanes.contains(k + 1) { corners.append(PocketCorner(x: slots[k].upper, toward: 1)) }
        }
        return corners
    }

    /// The radius of the pocket fillets at the arm roots, as `validated()` limits it: 0.1 mm clear
    /// of the spring beside the arm on the guide side, and at most a quarter of the arm width.
    public var pocketCornerRadius: Double { input.pocketCornerRadius }

    /// The radius of the two tip corners of every working arm, at most the spring edge margin.
    public var armTipRadius: Double { input.armTipRadius }

    /// The radius of the spring root fillets at the free ends of the end runs, as `validated()`
    /// limits it: at most the beam thickness, and 0.1 mm clear of the neighbouring arm.
    public var springRootFillet: Double { input.springRootFillet }

    /// The radius of the spring root fillet at the free end of an end run on an arm tip. Beside a
    /// rounded tip corner it is the spring root fillet, blending into the corner; beside a square
    /// corner it is at most the spring edge margin, so it never passes the side of the arm.
    public var springTipRootFillet: Double {
        armTipRadius > 0 ? springRootFillet : min(springRootFillet, input.springMargin)
    }

    /// The outer radius of a spring's turns at rest: half the fold gap plus the beam thickness.
    public var springTurnOuterRadius: Double {
        let n = Double(input.folds), t = input.beamThickness
        return (input.springLength - n * t) / (n - 1) / 2 + t
    }

    /// The radius of the fillet where the first and the last turn leave the face their end run
    /// stands on: the spring root fillet, at most a quarter of the turn's outer radius, so the
    /// fillet ends on the face within the spring's width.
    public var springLiftFillet: Double { min(springRootFillet, springTurnOuterRadius / 4) }

    /// How far the end arm relief reaches past the other half's end arm tip at the full squeeze, along Y.
    public static let endReliefMargin = 0.5

    /// The Y, in half A's frame, where the relief over the other half's end arm starts: the other
    /// half's end arm tip at the full squeeze, less the relief margin. Never inside the spine.
    public var endReliefStart: Double {
        let tip = input.spineThickness + input.springLength
        let squeeze = input.preload + input.openingTravel
        return max(input.spineThickness, tip - squeeze - Self.endReliefMargin)
    }

    /// The X range of the skin keys and their key slots: 2 mm (`RearProfile.keyEndWall`) short of
    /// each side, and at least `SprueHolderInput.keyWall` clear of the rounded rear corners, so
    /// the corner cut never comes closer than that to a key slot.
    public var keyX: Interval {
        let inset = max(RearProfile.keyEndWall, rearCornerRadius + SprueHolderInput.keyWall)
        return Interval(inset, input.width - inset)
    }

    // MARK: Label slots

    /// The X centers of the label slots of each spine, left to right: three at the label pitch
    /// centered on the width, `width / 2 - 16`, `width / 2` and `width / 2 + 16`, or none with Label
    /// slots off. The set is symmetric about the middle of the base, so half B, half A turned 180
    /// degrees about the center, has its slots at the same X.
    public var labelSlotCenters: [Double] {
        guard input.labelSlots else { return [] }
        let middle = input.width / 2, pitch = SprueHolderLimits.labelPitch
        return [middle - pitch, middle, middle + pitch]
    }

    // MARK: Feasibility

    enum Check: Sendable, Equatable {
        case armWidth, armLength, springFits, depth, padFront, crest, endArm
    }

    /// The conditions that do not hold, in a fixed order.
    var failedChecks: [Check] {
        var failed: [Check] = []
        // Within a rounding error, since `validated()` makes the arm exactly this wide
        if armWidth < input.tabWidth + input.slotClearance + 2.4 - 1e-9 { failed.append(.armWidth) }
        if armLength < 4 { failed.append(.armLength) }
        if !SpringDesign.fits(
            thickness: input.beamThickness, length: input.springLength, folds: input.folds,
            span: armWidth - 2 * input.springMargin
        ) { failed.append(.springFits) }
        if input.depth < minimumDepth { failed.append(.depth) }
        if padFront(of: .a) < input.spineThickness + 1 { failed.append(.padFront) }
        if crestZ - input.height < input.zClearance + 3 { failed.append(.crest) }
        if input.endArmWidth > armWidth { failed.append(.endArm) }
        return failed
    }

    /// True when the pieces fit together: the arm is wide enough for the slot with 1.2 mm on each
    /// side, long enough, the spring fits, the depth holds the slot walls, the pad is longer than
    /// the spine, the crest clears the jaw bar and the end arm is no wider than a working arm.
    public var isFeasible: Bool { failedChecks.isEmpty }
}
