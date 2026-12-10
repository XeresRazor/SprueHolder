import Testing
@testable import SprueHolderModels

struct SprueHolderLayoutTests {
    let input = SprueHolderInput.defaults
    var layout: SprueHolderLayout { SprueHolderLayout(input) }

    @Test func `the default layout is feasible`() {
        #expect(layout.isFeasible)
    }

    @Test func `the gaps pair up as guide guide, relief relief`() {
        let l = layout
        #expect(l.gaps == [input.guideClearance, input.guideClearance,
                           input.reliefClearance, input.reliefClearance, input.guideClearance])
    }

    @Test func `the first B arm is held between two A arms by the guide clearance`() {
        let l = layout
        #expect(l.gaps[0] == input.guideClearance)
        #expect(l.gaps[1] == input.guideClearance)
    }

    @Test func `the arms and gaps fill the width`() {
        let l = layout
        #expect(abs(l.armWidth * Double(l.slotCount) + l.gaps.reduce(0, +) - input.width) < 1e-9)
        #expect(abs(l.slots.last!.upper - input.width) < 1e-9)
        #expect(abs(l.slots.first!.lower) < 1e-12)
    }

    @Test func `slots are separated by exactly their gaps`() {
        let l = layout
        for k in 0..<(l.slotCount - 1) {
            #expect(abs((l.slots[k + 1].lower - l.slots[k].upper) - l.gaps[k]) < 1e-9)
        }
    }

    @Test func `the halves take alternate slots`() {
        let l = layout
        #expect(l.slotIndices(of: .a) == [0, 2, 4])
        #expect(l.slotIndices(of: .b) == [1, 3, 5])
    }

    @Test func `a spring fills the gap between an arm tip and the opposite spine`() {
        let l = layout
        #expect(abs(l.springY(of: .a).length - input.springLength) < 1e-9)
        #expect(abs(l.springY(of: .b).length - input.springLength) < 1e-9)
        #expect(abs(l.springY(of: .a).lower - l.armY(of: .a).upper) < 1e-9)
        #expect(abs(l.springY(of: .a).upper - l.spineY(of: .b).lower) < 1e-9)
        #expect(abs(l.springY(of: .b).upper - l.armY(of: .b).lower) < 1e-9)
        #expect(abs(l.springY(of: .b).lower - l.spineY(of: .a).upper) < 1e-9)
    }

    @Test func `the printed pockets are closer than two inserts by the preload`() {
        let l = layout
        let backToBack = l.backY(of: .a) - l.backY(of: .b)
        #expect(abs(backToBack - (2 * input.insertThickness - input.preload)) < 1e-9)
    }

    @Test func `the inserts overlap by the preload at the printed position`() {
        let l = layout
        let overlap = l.faceY(of: .b) - l.faceY(of: .a)
        #expect(abs(overlap - (input.preload)) < 1e-9 || abs(-overlap - input.preload) < 1e-9)
    }

    @Test func `the two heads never touch`() {
        let l = layout
        #expect(l.headY(of: .b).upper < l.headY(of: .a).lower)
        #expect(abs((l.headY(of: .a).lower - l.headY(of: .b).upper) - 2 * SprueHolderLayout.headGap) < 1e-9)
    }

    @Test func `the central slots, jaw center and head spans at the defaults`() {
        let l = layout
        #expect(l.slotP == 2 && l.slotQ == 3)
        #expect(abs(l.jawCenterX - 34.725) < 1e-9)
        #expect(abs(l.commonX.lower - 23.05) < 1e-9 && abs(l.commonX.upper - 46.4) < 1e-9)
        #expect(abs(l.headX(of: .a).lower - 23.05) < 1e-9 && abs(l.headX(of: .a).upper - 58.475) < 1e-9)
        #expect(abs(l.headX(of: .b).lower - 11.525) < 1e-9 && abs(l.headX(of: .b).upper - 46.4) < 1e-9)
        #expect(abs(l.maxFaceWidth - 17.05) < 1e-9)
        #expect(l.legSlots(of: .a) == [2, 4])
        #expect(l.legSlots(of: .b) == [1, 3])
        #expect(l.padSlot(of: .a) == 2 && l.padSlot(of: .b) == 3)
        #expect(input.faceWidth == 16.0 && input.zClearance == 0.4)
    }

    @Test(arguments: 2...5)
    func `every arm count has legs on its own arms straddling an opposing arm`(_ arms: Int) {
        var i = SprueHolderInput.defaults
        i.armsPerHalf = arms
        let l = SprueHolderLayout(i.validated())
        #expect(l.slotP == arms - 1 && l.slotQ == arms)
        #expect(abs(l.jawCenterX - (l.slots[l.slotP].lower + l.slots[l.slotQ].upper) / 2) < 1e-12)
        #expect(abs(l.maxFaceWidth - ((l.slots[l.slotQ].upper - l.slots[l.slotP].lower) - 2 * (l.input.headWall + l.input.pocketClearance))) < 1e-12)
        #expect(l.input.faceWidth <= l.maxFaceWidth + 1e-9)
        #expect(l.isFeasible)
        for half in Half.allCases {
            let legs = l.legSlots(of: half)
            #expect(legs.count == 2)
            // Both legs stand on the half's own arms, with exactly one opposing arm between them
            #expect(legs.allSatisfy { l.slotIndices(of: half).contains($0) })
            #expect(legs[1] - legs[0] == 2)
            #expect(abs(l.headX(of: half).lower - l.slots[legs[0]].lower) < 1e-12)
            #expect(abs(l.headX(of: half).upper - l.slots[legs[1]].upper) < 1e-12)
            #expect(l.headX(of: half).lower >= -1e-12 && l.headX(of: half).upper <= l.input.width + 1e-12)
            // The pocket sits inside the head and the common region lies inside both heads
            #expect(l.pocketX.lower >= l.headX(of: half).lower + l.input.headWall - 1e-9)
            #expect(l.pocketX.upper <= l.headX(of: half).upper - l.input.headWall + 1e-9)
            // The pad stands on a central slot and meets the opposite head's span
            #expect([l.slotP, l.slotQ].contains(l.padSlot(of: half)))
            #expect(l.padX(of: half).intersection(l.headX(of: half.other)) != nil)
            for leg in legs {
                let overlap = l.armY(of: half).intersection(l.headY(of: half))
                #expect((overlap?.length ?? 0) >= 2, "leg \(leg)")
            }
        }
    }

    @Test func `the two halves own different central slots`() {
        let l = layout
        #expect(l.padSlot(of: .a) != l.padSlot(of: .b))
        #expect(l.padSlot(of: .a) % 2 == 0)
        #expect(l.padSlot(of: .b) % 2 == 1)
    }

    @Test func `a face wider than the maximum is clamped and a narrower one is kept`() {
        var i = SprueHolderInput.defaults
        i.faceWidth = 40
        #expect(abs(i.validated().faceWidth - 17.05) < 1e-9)
        i.faceWidth = 12
        #expect(i.validated().faceWidth == 12)
        // An unvalidated wide face is infeasible (positive control for the feasibility check)
        var wide = SprueHolderInput.defaults
        wide.faceWidth = 20
        #expect(!SprueHolderLayout(wide).isFeasible)
    }

    @Test func `the plug is flush with the back wall of each pocket`() {
        let l = layout
        #expect(abs(l.plugCenterY(of: .a) - (l.backY(of: .a) - l.plugLength / 2)) < 1e-12)
        #expect(abs(l.plugCenterY(of: .b) - (l.backY(of: .b) + l.plugLength / 2)) < 1e-12)
        #expect(abs(l.plugCenterY(of: .a) + l.plugLength / 2 - l.backY(of: .a)) < 1e-12)
    }

    @Test func `the head leaves room for the hook clearance and the hooks`() {
        #expect(abs(layout.hookRoom - (input.hookLength + input.hookClearance + 1)) < 1e-12)
    }

    @Test func `the plug slot stays behind the head's front edge`() {
        let l = layout
        let front = l.plugCenterY(of: .a) - l.plugLength / 2 - input.plugClearance
        #expect(front >= l.pocketY(of: .a).lower - 1e-9)
        let frontB = l.plugCenterY(of: .b) + l.plugLength / 2 + input.plugClearance
        #expect(frontB <= l.pocketY(of: .b).upper + 1e-9)
    }

    @Test func `heights stack in order`() {
        let l = layout
        #expect(l.headBottomZ > input.height)
        #expect(l.ledgeTopZ > l.headBottomZ)
        #expect(l.headTopZ > l.ledgeTopZ)
        #expect(l.insertTopZ > l.headTopZ)
        #expect(abs(l.raisedBottomZ - (input.height + input.zClearance)) < 1e-12)
        #expect(l.headBottomZ - input.height > input.hookLength)
    }

    @Test func `the pad stops short of the opposite jaw head by opening travel plus preload`() {
        let l = layout
        let headBackOuterB = l.headY(of: .b).lower
        #expect(abs((headBackOuterB - l.padFront) - (input.openingTravel + input.preload)) < 1e-9)
        #expect(l.padFront > input.spineThickness)
        // The B pad mirrors it
        #expect(abs(l.padY(of: .b).lower - (input.depth - l.padFront)) < 1e-9)
        let headBackOuterA = l.headY(of: .a).upper
        #expect(abs((l.padY(of: .b).lower - headBackOuterA) - (input.openingTravel + input.preload)) < 1e-9)
    }

    @Test func `the default depth is the head floor`() {
        let i = SprueHolderInput.defaults
        let floor = 2 * (i.spineThickness + i.springLength + i.insertThickness - i.preload / 2 + i.headWall)
        #expect(abs(floor - 56.5) < 1e-9)
        #expect(i.depth >= floor)
        #expect(i.validated().depth == i.depth)
    }

    @Test(arguments: 2...5)
    func `every head lies within its own arms in Y`(_ arms: Int) {
        for width in [40.0, 70.0, 160.0] {
            for openingTravel in [2.0, 6.0, 15.0] {
                for depth in [30.0, 50.0, 57.0] {
                    var i = SprueHolderInput.defaults
                    i.armsPerHalf = arms
                    i.width = width
                    i.openingTravel = openingTravel
                    i.depth = depth
                    let l = SprueHolderLayout(i.validated())
                    let label = "N \(arms) width \(width) opening travel \(openingTravel) depth \(depth)"
                    #expect(l.isFeasible, "\(label)")
                    for half in Half.allCases {
                        let head = l.headY(of: half), arm = l.armY(of: half)
                        #expect(head.lower >= arm.lower - 1e-9 && head.upper <= arm.upper + 1e-9, "half \(half) \(label)")
                    }
                }
            }
        }
    }

    @Test func `a head that reaches past its arm tip is infeasible`() {
        // Positive control for the check: at the old default depth the back wall overhangs the tip
        var i = SprueHolderInput.defaults
        i.depth = 50
        let l = SprueHolderLayout(i)
        #expect(l.headY(of: .a).upper > l.armY(of: .a).upper + 1)
        #expect(!l.isFeasible)
        #expect(i.validated().depth >= 56.5)
    }

    @Test func `the pad meets the opposite head's back wall in Z even with a low thumbrest and long hooks`() {
        var i = SprueHolderInput.defaults
        i.thumbrestHeight = 3
        i.hookLength = 3
        let v = i.validated()
        let l = SprueHolderLayout(v)
        let wall = Interval(l.headBottomZ, l.headTopZ)
        let pad = Interval(0, l.raisedTopZ)
        #expect(l.raisedTopZ >= l.ledgeTopZ - 1e-9)
        #expect(pad.intersection(wall) != nil)
        #expect(abs(v.thumbrestHeight - (l.hookRoom + v.ledgeThickness - v.zClearance)) < 1e-9)
        // Positive control: without the floor the pad top is below the head bottom
        let raw = SprueHolderLayout(i)
        #expect(raw.raisedTopZ < raw.headBottomZ)
        // The default thumbrest height is kept
        #expect(SprueHolderInput.defaults.validated().thumbrestHeight == SprueHolderInput.defaults.thumbrestHeight)
    }

    @Test func `validated raises the depth when the opening travel is long`() {
        var i = SprueHolderInput.defaults
        i.depth = 30
        i.openingTravel = 15
        let v = i.validated()
        #expect(SprueHolderLayout(v).isFeasible)
        #expect(v.depth > 30)
    }

    @Test func `the spring runs stay inside their arm by the margin`() {
        for margin in [0.2, 0.5, 3.0] {
            var i = SprueHolderInput.defaults
            i.springMargin = margin
            let v = i.validated()
            let l = SprueHolderLayout(v)
            let span = l.armWidth - 2 * v.springMargin
            #expect(span > 0 && span <= l.armWidth - 0.4 + 1e-9)
            #expect(abs(span - (l.armWidth - 2 * margin)) < 1e-9)
        }
    }
}
