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

    @Test func `each head overlaps its own arm so it has a post`() {
        let l = layout
        for half in [Half.a, Half.b] {
            let slot = l.slots[l.postSlot(of: half)]
            #expect(slot.intersection(l.headX) != nil)
            let overlap = l.armY(of: half).intersection(l.headY(of: half))
            #expect((overlap?.length ?? 0) >= 2)
        }
    }

    @Test func `the posts stand on opposite halves`() {
        let l = layout
        #expect(l.postSlot(of: .a) % 2 == 0)
        #expect(l.postSlot(of: .b) % 2 == 1)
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

    @Test func `the pad stops short of the opposite jaw head by stroke plus preload`() {
        let l = layout
        let headBackOuterB = l.headY(of: .b).lower
        #expect(abs((headBackOuterB - l.padFront) - (input.stroke + input.preload)) < 1e-9)
        #expect(l.padFront > input.spineThickness)
        // The B pad mirrors it
        #expect(abs(l.padY(of: .b).lower - (input.depth - l.padFront)) < 1e-9)
        let headBackOuterA = l.headY(of: .a).upper
        #expect(abs((l.padY(of: .b).lower - headBackOuterA) - (input.stroke + input.preload)) < 1e-9)
    }

    @Test func `each wing sits clear of the heads and over an arm of the other half`() {
        let l = layout
        for half in [Half.a, Half.b] {
            let wing = try! #require(l.wingX(of: half))
            #expect(wing.length >= SprueHolderLayout.minimumWing)
            #expect(wing.intersection(l.headX.expanded(by: SprueHolderLayout.wingMargin - 1e-9)) == nil)
            let otherSlots = l.slotIndices(of: half == .a ? .b : .a).map { l.slots[$0] }
            #expect(otherSlots.contains { $0.intersection(wing) != nil })
        }
    }

    @Test func `a wing overlaps the opposite arm tips by the overhang`() {
        let l = layout
        let wingA = l.wingY(of: .a)
        let tipB = l.armY(of: .b).lower
        #expect(abs((wingA.upper - tipB) - input.thumbrestOverhang) < 1e-9)
        let wingB = l.wingY(of: .b)
        let tipA = l.armY(of: .a).upper
        #expect(abs((tipA - wingB.lower) - input.thumbrestOverhang) < 1e-9)
    }

    @Test(arguments: 2...5)
    func `every arm count has wings after validation`(_ arms: Int) {
        var i = SprueHolderInput.defaults
        i.armsPerHalf = arms
        let l = SprueHolderLayout(i.validated())
        #expect(l.isFeasible)
        #expect(l.wingX(of: .a) != nil && l.wingX(of: .b) != nil)
    }

    @Test func `validated raises the depth when the stroke is long`() {
        var i = SprueHolderInput.defaults
        i.depth = 30
        i.stroke = 15
        let v = i.validated()
        #expect(SprueHolderLayout(v).isFeasible)
        #expect(v.depth > 30)
    }

    @Test func `validated keeps the spring beam inside the arm`() {
        var i = SprueHolderInput.defaults
        i.waveAmplitude = 5
        i.beamThickness = 3
        let v = i.validated()
        let l = SprueHolderLayout(v)
        #expect(v.waveAmplitude + v.beamThickness / 2 <= l.armWidth / 2 - 0.3 + 1e-9)
    }
}
