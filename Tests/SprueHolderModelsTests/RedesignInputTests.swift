import Testing
@testable import SprueHolderModels

struct RedesignInputTests {
    @Test func `new defaults have the specified values`() {
        let d = SprueHolderInput.defaults
        #expect(d.endArmWidth == 5.0)
        #expect(d.rearRadius == 4.0)
        #expect(d.skinThickness == 1.2)
        #expect(d.skinKeys == 5)
        #expect(d.keyDepth == 1.2)
        #expect(d.jawCornerRadius == 3.0)
        #expect(d.retention == .friction)
        #expect(d.retentionDepth == 0.15)
        #expect(d.tabThickness == 4.4)
        #expect(d.tabWidth == 6.0)
        #expect(d.tabRecess == 0.4)
        #expect(d.slotClearance == 0.15)
        #expect(d.slotWall == 3.0)
    }

    @Test func `every new limit contains its default`() {
        let d = SprueHolderInput.defaults
        let L = SprueHolderLimits.self
        #expect(L.endArmWidth == 2.0...12.0 && L.endArmWidth.contains(d.endArmWidth))
        #expect(L.rearRadius == 0.0...12.0 && L.rearRadius.contains(d.rearRadius))
        #expect(L.skinThickness == 0.8...3.0 && L.skinThickness.contains(d.skinThickness))
        #expect(L.skinKeys == 2...12 && L.skinKeys.contains(d.skinKeys))
        #expect(L.keyDepth == 0.6...3.0 && L.keyDepth.contains(d.keyDepth))
        #expect(L.jawCornerRadius == 0.0...10.0 && L.jawCornerRadius.contains(d.jawCornerRadius))
        #expect(L.retentionDepth == 0.05...0.5 && L.retentionDepth.contains(d.retentionDepth))
        #expect(L.tabThickness == 2.0...12.0 && L.tabThickness.contains(d.tabThickness))
        #expect(L.tabWidth == 4.0...20.0 && L.tabWidth.contains(d.tabWidth))
        #expect(L.tabRecess == 0.0...2.0 && L.tabRecess.contains(d.tabRecess))
        #expect(L.slotClearance == 0.05...0.4 && L.slotClearance.contains(d.slotClearance))
        #expect(L.slotWall == 1.5...6.0 && L.slotWall.contains(d.slotWall))
    }

    @Test func `validated moves out of range values into range`() {
        var low = SprueHolderInput()
        low.endArmWidth = 0; low.rearRadius = -1; low.skinThickness = 0; low.skinKeys = 0
        low.keyDepth = 0; low.jawCornerRadius = -1; low.retentionDepth = 0; low.tabThickness = 0
        low.tabWidth = 0; low.tabRecess = -1; low.slotClearance = 0; low.slotWall = 0
        let lo = low.validated()
        let L = SprueHolderLimits.self
        #expect(lo.endArmWidth == L.endArmWidth.lowerBound)
        #expect(lo.rearRadius == L.rearRadius.lowerBound)
        #expect(lo.skinThickness == L.skinThickness.lowerBound)
        #expect(lo.skinKeys == L.skinKeys.lowerBound)
        #expect(L.keyDepth.contains(lo.keyDepth))
        #expect(lo.jawCornerRadius == L.jawCornerRadius.lowerBound)
        #expect(lo.retentionDepth == L.retentionDepth.lowerBound)
        #expect(L.tabThickness.contains(lo.tabThickness))
        #expect(lo.tabWidth == L.tabWidth.lowerBound)
        #expect(lo.tabRecess == L.tabRecess.lowerBound)
        #expect(lo.slotClearance == L.slotClearance.lowerBound)
        #expect(lo.slotWall == L.slotWall.lowerBound)

        var high = SprueHolderInput()
        high.endArmWidth = 99; high.rearRadius = 99; high.skinThickness = 99; high.skinKeys = 99
        high.keyDepth = 99; high.jawCornerRadius = 99; high.retentionDepth = 99; high.tabThickness = 99
        high.tabWidth = 99; high.tabRecess = 99; high.slotClearance = 99; high.slotWall = 99
        let hi = high.validated()
        #expect(hi.endArmWidth == L.endArmWidth.upperBound)
        #expect(hi.rearRadius == L.rearRadius.upperBound)
        #expect(hi.skinThickness == L.skinThickness.upperBound)
        #expect(hi.skinKeys == L.skinKeys.upperBound)
        #expect(L.keyDepth.contains(hi.keyDepth))
        #expect(hi.jawCornerRadius == L.jawCornerRadius.upperBound)
        #expect(hi.retentionDepth == L.retentionDepth.upperBound)
        #expect(L.tabThickness.contains(hi.tabThickness))
        #expect(hi.tabWidth == L.tabWidth.upperBound)
        #expect(hi.tabRecess == L.tabRecess.upperBound)
        #expect(hi.slotClearance == L.slotClearance.upperBound)
        #expect(hi.slotWall == L.slotWall.upperBound)
    }

    @Test func `defaults survive validation unchanged`() {
        let v = SprueHolderInput.defaults.validated()
        let d = SprueHolderInput.defaults
        #expect(v.tabThickness == d.tabThickness)
        #expect(v.keyDepth == d.keyDepth)
        #expect(v.skinThickness == d.skinThickness)
    }

    @Test func `tab thickness stays within the insert behind the face layer`() {
        var input = SprueHolderInput()
        input.tabThickness = 9
        let v = input.validated()
        #expect(abs(v.tabThickness - (v.insertThickness - v.faceLayer)) < 1e-9)
        #expect(abs(v.tabThickness - 4.4) < 1e-9)
    }

    @Test func `key depth stays below twice the skin thickness`() {
        var input = SprueHolderInput()
        input.skinThickness = 0.8
        input.keyDepth = 3
        let v = input.validated()
        #expect(v.keyDepth < v.skinThickness * 2)
        #expect(SprueHolderLimits.keyDepth.contains(v.keyDepth))
    }

    @Test func `retention cases`() {
        #expect(Retention.allCases == [.friction, .detent])
    }
}
