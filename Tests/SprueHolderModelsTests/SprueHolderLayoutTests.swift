import Testing
@testable import SprueHolderModels

struct SprueHolderLayoutTests {
    let input = SprueHolderInput.defaults
    var layout: SprueHolderLayout { SprueHolderLayout(input) }

    private func make(_ edit: (inout SprueHolderInput) -> Void) -> SprueHolderLayout {
        var i = SprueHolderInput.defaults
        edit(&i)
        return SprueHolderLayout(i)
    }

    /// The default width and depth.
    let width = SprueHolderInput.defaults.width, depth = SprueHolderInput.defaults.depth

    private func near(_ a: Interval, _ b: Interval) -> Bool { abs(a.lower - b.lower) < 1e-9 && abs(a.upper - b.upper) < 1e-9 }

    // MARK: Arms and gaps

    @Test func `there are six arms with the end arms outermost`() {
        let l = layout
        #expect(l.slotCount == 6)
        #expect((0..<6).map { l.owner(of: $0) } == [.b, .a, .b, .a, .b, .a])
        #expect(l.isEndArm(0) && l.isEndArm(5))
        #expect((1...4).allSatisfy { !l.isEndArm($0) })
        #expect(l.endSlot(of: .b) == 0)
        #expect(l.endSlot(of: .a) == 5)
        #expect(l.workingSlots(of: .a) == [1, 3])
        #expect(l.workingSlots(of: .b) == [2, 4])
    }

    @Test func `the gaps start and end with the relief clearance`() {
        #expect(layout.gaps == [0.8, 0.25, 0.25, 0.25, 0.8])
    }

    /// The gap pattern for any arm count: counted from the nearer end, the outer gap is the
    /// relief clearance, then guide, guide, relief, relief, guide, and so on.
    func expectedGaps(arms: Int) -> [Double] {
        let last = 2 * arms
        return (0...last).map { k in
            let m = min(k, last - k)
            return m == 0 ? 0.8 : ((m - 1) / 2) % 2 == 0 ? 0.25 : 0.8
        }
    }

    @Test(arguments: [2, 3, 4, 5])
    func `the gap pattern is symmetric under the 180 degree turn`(arms: Int) {
        let l = make { $0.armsPerHalf = arms }
        #expect(l.gaps == expectedGaps(arms: arms))
        #expect(l.gaps == Array(l.gaps.reversed()))
        // Turned 180 degrees about the center, slot k lands on slot n - 1 - k, which belongs to
        // the other half
        let n = l.slotCount
        for k in 0..<n {
            #expect(abs(l.slots[k].lower - (width - l.slots[n - 1 - k].upper)) < 1e-9, "slot \(k)")
            #expect(l.owner(of: k) != l.owner(of: n - 1 - k))
        }
    }

    @Test(arguments: [2, 3, 4, 5])
    func `every half has an arm held between two guide gaps`(arms: Int) {
        let l = make { $0.armsPerHalf = arms }
        for half in Half.allCases {
            // Working slot s lies between gap s - 1 and gap s
            let guided = l.workingSlots(of: half).filter { s in
                l.gaps[s - 1] == l.input.guideClearance && l.gaps[s] == l.input.guideClearance
            }
            #expect(!guided.isEmpty, "\(half) with \(arms) arms")
        }
    }

    @Test func `the arm width is what is left after the gaps and the end arms`() {
        #expect(abs(layout.armWidth - (width - 2.35 - 10) / 4) < 1e-9 && abs(layout.armWidth - 8.75) < 1e-9)
    }

    @Test func `the slots tile the width with the gaps between them`() {
        let l = layout
        #expect(l.slots.count == 6)
        #expect(abs(l.slots.first!.lower) < 1e-12)
        #expect(abs(l.slots.last!.upper - width) < 1e-9)
        #expect(abs(l.slots.first!.length - 5) < 1e-12)
        #expect(abs(l.slots.last!.length - 5) < 1e-12)
        for k in 1..<5 { #expect(abs(l.slots[k].length - l.armWidth) < 1e-9) }
        for k in 0..<5 { #expect(abs(l.slots[k + 1].lower - l.slots[k].upper - l.gaps[k]) < 1e-9) }
    }

    @Test(arguments: [3, 5])
    func `other arm counts keep the slots tiling the width`(arms: Int) {
        let l = make { $0.armsPerHalf = arms }
        let n = 2 * arms + 2
        #expect(l.slotCount == n)
        #expect(l.gaps.count == n - 1)
        #expect(l.gaps.first == 0.8 && l.gaps.last == 0.8)
        #expect(l.gaps == expectedGaps(arms: arms))
        #expect(abs(l.armWidth - (width - l.gaps.reduce(0, +) - 10) / Double(2 * arms)) < 1e-9)
        #expect(abs(l.slots.first!.lower) < 1e-12)
        #expect(abs(l.slots.last!.upper - width) < 1e-9)
        for k in 0..<(n - 1) { #expect(abs(l.slots[k + 1].lower - l.slots[k].upper - l.gaps[k]) < 1e-9) }
        #expect(l.owner(of: 0) == .b && l.owner(of: n - 1) == .a)
        #expect(l.workingSlots(of: .a).count == arms && l.workingSlots(of: .b).count == arms)
        #expect(l.workingSlots(of: .a) == Array(stride(from: 1, to: n - 1, by: 2)))
        #expect(l.workingSlots(of: .b) == Array(stride(from: 2, to: n - 1, by: 2)))
    }

    // MARK: Y

    @Test func `the arm and spring ranges follow the old formulas`() {
        let l = layout
        // The depth 64.35 less two 4 mm spines and a 20 mm spring
        #expect(abs(l.armLength - (depth - 8 - 20)) < 1e-9 && abs(l.armLength - 36.35) < 1e-9)
        #expect(abs(l.centerY - depth / 2) < 1e-9)
        #expect(near(l.spineY(of: .a), Interval(0, 4)))
        #expect(near(l.spineY(of: .b), Interval(depth - 4, depth)))
        #expect(near(l.armY(of: .a), Interval(0, depth - 24)))
        #expect(near(l.armY(of: .b), Interval(24, depth)))
        #expect(near(l.springY(of: .a), Interval(depth - 24, depth - 4)))
        #expect(near(l.springY(of: .b), Interval(4, 24)))
    }

    // MARK: Jaws

    @Test func `the jaw planes at the defaults`() {
        let l = layout
        // The center, the 6 mm insert and half the 2 mm preload
        let c = depth / 2
        #expect(abs(l.backY(of: .a) - (c + 6 - 1)) < 1e-9)
        #expect(abs(l.backY(of: .b) - (c - 6 + 1)) < 1e-9)
        #expect(abs(l.faceY(of: .a) - (c - 1)) < 1e-9)
        #expect(abs(l.faceY(of: .b) - (c + 1)) < 1e-9)
        #expect(abs(l.backboneThickness - 3) < 1e-9)
    }

    @Test func `the faces overlap by the preload`() {
        let l = layout
        #expect(abs((l.faceY(of: .b) - l.faceY(of: .a)) - 2) < 1e-9)
    }

    /// Half A's backbone lies between its face layer and its back plane: its upper end is the back
    /// plane (the larger Y). Half B is the mirror: its lower end is the back plane.
    @Test func `the backbone runs from the back plane toward the face`() {
        let l = layout
        let a = l.backboneY(of: .a), b = l.backboneY(of: .b)
        let c = depth / 2
        #expect(abs(a.upper - (c + 5)) < 1e-9)
        #expect(abs(a.lower - (c + 5 - 3)) < 1e-9)
        #expect(abs(b.lower - (c - 5)) < 1e-9)
        #expect(abs(b.upper - (c - 5 + 3)) < 1e-9)
        for half in Half.allCases { #expect(l.backboneY(of: half).lower < l.backboneY(of: half).upper) }
        // The face layer fills the rest of the insert thickness, up to the face plane.
        #expect(abs(l.faceY(of: .a) - (a.lower - 3)) < 1e-9)
        #expect(abs(l.faceY(of: .b) - (b.upper + 3)) < 1e-9)
    }

    @Test func `the tab is flush with the back plane and the slot is a clearance wider`() {
        let l = make { $0.tabThickness = 3.0 }
        for half in Half.allCases {
            let tab = l.tabY(of: half), slot = l.slotY(of: half)
            #expect(abs(tab.length - 3.0) < 1e-9)
            #expect(abs(slot.length - (3.0 + l.input.slotClearance)) < 1e-9 && abs(slot.length - 3.35) < 1e-9)
            #expect(abs(slot.center - tab.center) < 1e-9)
            let bb = l.backboneY(of: half)
            #expect(tab.lower >= bb.lower - 1e-9 && tab.upper <= bb.upper + 1e-9)
        }
        // Half A's back plane is its upper end, half B's its lower end
        #expect(abs(l.tabY(of: .a).upper - l.backY(of: .a)) < 1e-9)
        #expect(abs(l.tabY(of: .b).lower - l.backY(of: .b)) < 1e-9)
        // At the default the tab fills the backbone
        for half in Half.allCases {
            #expect(abs(layout.tabY(of: half).length - layout.backboneY(of: half).length) < 1e-9)
        }
    }

    @Test func `the slot in X is centered in its arm`() {
        let l = layout
        for slot in l.workingSlots(of: .a) + l.workingSlots(of: .b) {
            let x = l.slotX(slot: slot)
            #expect(abs(x.length - (l.input.tabWidth + l.input.slotClearance)) < 1e-9 && abs(x.length - 6.35) < 1e-9)
            #expect(abs(x.center - l.slots[slot].center) < 1e-9)
            // At least 1.2 mm of arm on each side
            #expect(x.lower - l.slots[slot].lower >= 1.2 - 1e-9)
            #expect(l.slots[slot].upper - x.upper >= 1.2 - 1e-9)
        }
    }

    @Test func `the slots lie within their arms in Y with the slot wall at the tip`() {
        let l = layout
        #expect(l.slotY(of: .b).lower >= l.armY(of: .b).lower + 3 - 1e-9)
        #expect(l.slotY(of: .a).upper <= l.armY(of: .a).upper - 3 + 1e-9)
    }

    // MARK: Minimum depth

    @Test func `the minimum depth at the defaults`() {
        // 2 * (slot offset above the center 6 - 2 / 2 + 0.35 / 2 = 5.175 + spine 4 + spring 20 + wall 3)
        let i = layout.input
        let offset = i.insertThickness - i.preload / 2 + i.slotClearance / 2
        #expect(abs(offset - 5.175) < 1e-9)
        #expect(abs(layout.minimumDepth - 2 * (offset + i.spineThickness + i.springLength + i.slotWall)) < 1e-9)
        #expect(abs(layout.minimumDepth - 64.35) < 1e-9)
        // The default depth is the minimum depth
        #expect(abs(layout.minimumDepth - SprueHolderInput.defaults.depth) < 1e-9)
    }

    @Test func `at the minimum depth both slot walls are exactly the slot wall`() {
        for edit in [{ (_: inout SprueHolderInput) in },
                     { $0.insertThickness = 8; $0.preload = 2.5 },
                     { $0.slotWall = 4.5; $0.springLength = 20 },
                     { $0.tabThickness = 3.0; $0.slotClearance = 0.3 }] {
            let probe = make(edit)
            let atMinimum = make { edit(&$0); $0.depth = probe.minimumDepth }
            // The minimum depth does not depend on the depth.
            #expect(abs(atMinimum.minimumDepth - probe.minimumDepth) < 1e-9)
            let wall = atMinimum.input.slotWall
            #expect(abs(atMinimum.slotY(of: .b).lower - (atMinimum.armY(of: .b).lower + wall)) < 1e-9)
            #expect(abs(atMinimum.slotY(of: .a).upper - (atMinimum.armY(of: .a).upper - wall)) < 1e-9)
        }
    }

    @Test func `the minimum depth follows from the back plane and the slot clearance`() {
        for edit in [{ (_: inout SprueHolderInput) in },
                     { $0.insertThickness = 8; $0.preload = 2.5 },
                     { $0.tabThickness = 3.0; $0.slotClearance = 0.3 }] {
            let l = make(edit), i = l.input
            // The slot's outer end is the back plane plus half the clearance, so the tab thickness
            // does not enter
            let offset = i.insertThickness - i.preload / 2 + i.slotClearance / 2
            let expected = 2 * (offset + i.spineThickness + i.springLength + i.slotWall)
            #expect(abs(l.minimumDepth - expected) < 1e-9)
        }
    }

    @Test func `a smaller depth leaves less than the slot wall at one tip and a larger one more`() {
        let min = layout.minimumDepth
        let shallow = make { $0.depth = min - 0.5 }
        let deep = make { $0.depth = min + 0.5 }
        for (l, sign) in [(shallow, -1.0), (deep, 1.0)] {
            let wallB = l.slotY(of: .b).lower - l.armY(of: .b).lower - 3
            let wallA = l.armY(of: .a).upper - l.slotY(of: .a).upper - 3
            #expect(wallB * sign > 0 && wallA * sign > 0)
        }
    }

    // MARK: Heights

    @Test func `the heights at the defaults`() {
        let l = layout
        #expect(abs(l.jawBottomZ - 8.4) < 1e-9)
        #expect(abs(l.jawTopZ - 20) < 1e-9)
        #expect(abs(l.tabBottomZ - 0.4) < 1e-9)
        #expect(abs(l.crestZ - 12.4) < 1e-9)
    }

    // MARK: Stop

    @Test func `the pad front stops short of the other jaw by the travel and preload`() {
        let l = layout
        // The back of jaw B less the opening travel and the preload: the center, less the insert,
        // plus half the preload, less 5 mm of travel and 2 mm of preload at the defaults
        let i = l.input
        let front = i.depth / 2 - i.insertThickness + i.preload / 2 - (i.openingTravel + i.preload)
        #expect(i.openingTravel == 5)
        #expect(abs(l.padFront(of: .a) - front) < 1e-9)
        #expect(abs(l.padFront(of: .b) - (i.depth - front)) < 1e-9)
        #expect(abs(l.padFront(of: .a) - (l.backY(of: .b) - (i.openingTravel + i.preload))) < 1e-9)
        #expect(l.padY(of: .a) == Interval(0, l.padFront(of: .a)))
        #expect(l.padY(of: .b) == Interval(l.padFront(of: .b), depth))
    }

    // MARK: Feasibility

    @Test func `the default layout is feasible`() {
        #expect(layout.isFeasible)
        #expect(layout.failedChecks.isEmpty)
        #expect(layout.minimumDepth <= depth + 1e-9)
    }

    @Test func `a depth of 40 is infeasible`() {
        #expect(!make { $0.depth = 40 }.isFeasible)
    }

    @Test func `each feasibility condition fails on its own`() {
        let cases: [(String, SprueHolderLayout.Check, (inout SprueHolderInput) -> Void)] = [
            ("arm too narrow for the tab", .armWidth, { $0.tabWidth = 8 }),
            // A short arm also breaks the depth check unless the slot wall is made negative
            ("arm too short", .armLength, { $0.depth = 28; $0.slotWall = -30; $0.openingTravel = 0 }),
            ("spring does not fit", .springFits, { $0.folds = 2 }),
            ("depth below the minimum", .depth, { $0.depth = 40 }),
            ("pad too short", .padFront, { $0.openingTravel = 22 }),
            ("crest too low", .crest, { $0.thumbrestHeight = 2 }),
            ("end arm wider than a working arm", .endArm,
             { $0.width = 60; $0.tabWidth = 4; $0.slotClearance = 0.05; $0.endArmWidth = 12; $0.springMargin = 0.2 }),
        ]
        for (name, check, edit) in cases {
            let l = make(edit)
            #expect(!l.isFeasible, "\(name)")
            #expect(l.failedChecks == [check], "\(name): \(l.failedChecks)")
        }
    }
}
