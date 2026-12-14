import Testing
import Cadova
@testable import SprueHolderModels

struct InputValidationTests {
    @Test func `new defaults have the specified values`() {
        let d = SprueHolderInput.defaults
        #expect(d.endArmWidth == 5.0)
        #expect(d.rearRadius == 4.0)
        #expect(d.skinThickness == 1.7)
        #expect(d.skinKeys == 2)
        #expect(d.keyDepth == 0.6)
        #expect(d.jawCornerRadius == 3.0)
        #expect(d.tabThickness == 3.0)
        #expect(d.tabWidth == 6.0)
        #expect(d.tabRecess == 0.4)
        #expect(d.slotClearance == 0.35)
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
        #expect(L.tabThickness == 2.0...12.0 && L.tabThickness.contains(d.tabThickness))
        #expect(L.tabWidth == 4.0...20.0 && L.tabWidth.contains(d.tabWidth))
        #expect(L.tabRecess == 0.0...2.0 && L.tabRecess.contains(d.tabRecess))
        #expect(L.slotClearance == 0.05...0.6 && L.slotClearance.contains(d.slotClearance))
        #expect(L.slotWall == 1.5...6.0 && L.slotWall.contains(d.slotWall))
    }

    @Test func `validated moves out of range values into range`() {
        var low = SprueHolderInput()
        low.endArmWidth = 0; low.rearRadius = -1; low.skinThickness = 0; low.skinKeys = 0
        low.keyDepth = 0; low.jawCornerRadius = -1; low.tabThickness = 0
        low.tabWidth = 0; low.tabRecess = -1; low.slotClearance = 0; low.slotWall = 0
        let lo = low.validated()
        let L = SprueHolderLimits.self
        #expect(lo.endArmWidth == L.endArmWidth.lowerBound)
        #expect(lo.rearRadius == L.rearRadius.lowerBound)
        #expect(lo.skinThickness == L.skinThickness.lowerBound)
        #expect(lo.skinKeys == L.skinKeys.lowerBound)
        #expect(L.keyDepth.contains(lo.keyDepth))
        #expect(lo.jawCornerRadius == L.jawCornerRadius.lowerBound)
        #expect(L.tabThickness.contains(lo.tabThickness))
        #expect(lo.tabWidth == L.tabWidth.lowerBound)
        #expect(lo.tabRecess == L.tabRecess.lowerBound)
        #expect(lo.slotClearance == L.slotClearance.lowerBound)
        #expect(lo.slotWall == L.slotWall.lowerBound)

        var high = SprueHolderInput()
        high.endArmWidth = 99; high.rearRadius = 99; high.skinThickness = 99; high.skinKeys = 99
        high.keyDepth = 99; high.jawCornerRadius = 99; high.tabThickness = 99
        high.tabWidth = 99; high.tabRecess = 99; high.slotClearance = 99; high.slotWall = 99
        let hi = high.validated()
        // Clamped to its range, then to the widest end arm no wider than a working arm at the requested width
        #expect(L.endArmWidth.contains(hi.endArmWidth) && hi.endArmWidth < L.endArmWidth.upperBound)
        #expect(hi.endArmWidth <= SprueHolderLayout(hi).armWidth)
        #expect(hi.rearRadius == L.rearRadius.upperBound)
        // The thickest skin is lowered to the thickest the default pad takes
        #expect(hi.skinThickness == RearProfile.maximumSkinThickness(for: hi) && hi.skinThickness < L.skinThickness.upperBound)
        // Lowered so the keys leave core around them on the rear curve
        #expect(hi.skinKeys < L.skinKeys.upperBound && hi.skinKeys == RearProfile(SprueHolderLayout(hi)).maximumKeys(keyDepth: hi.keyDepth))
        #expect(hi.keyDepth <= 2 * hi.skinThickness - 0.1 + 1e-9)
        #expect(hi.jawCornerRadius == L.jawCornerRadius.upperBound)
        #expect(L.tabThickness.contains(hi.tabThickness))
        // The widest tab fits: the base is widened for it, short of the widest base
        #expect(hi.tabWidth == L.tabWidth.upperBound)
        #expect(hi.width > SprueHolderInput.defaults.width + 40 && hi.width < L.width.upperBound)
        #expect(SprueHolderLayout(hi).armWidth >= Self.slotNeed(hi) - 1e-9)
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
        #expect(abs(v.tabThickness - 3.0) < 1e-9)
    }

    @Test func `key depth stays below twice the skin thickness`() {
        var input = SprueHolderInput()
        input.skinThickness = 0.8
        input.keyDepth = 3
        let v = input.validated()
        #expect(v.keyDepth < v.skinThickness * 2)
        #expect(SprueHolderLimits.keyDepth.contains(v.keyDepth))
    }

    // MARK: The width follows the arms per half

    /// The narrowest working arm that holds a tab slot with 1.2 mm of arm on each side.
    static func slotNeed(_ v: SprueHolderInput) -> Double { v.tabWidth + v.slotClearance + 2.4 }

    @Test(arguments: 2...5)
    func `the width is raised so every arm holds its tab slot`(_ arms: Int) {
        var input = SprueHolderInput.defaults
        input.armsPerHalf = arms
        let v = input.validated()
        let layout = SprueHolderLayout(v)
        #expect(layout.armWidth >= Self.slotNeed(v) - 1e-9, "\(arms) arms")
        #expect(layout.isFeasible, "\(arms) arms: \(layout.failedChecks)")
        if SprueHolderLayout(input).armWidth >= Self.slotNeed(input) {
            // Already wide enough: the width is kept
            #expect(v.width == input.width, "\(arms) arms")
        } else {
            // Raised to the next 0.01 mm that fits, and no further
            #expect(v.width > input.width, "\(arms) arms")
            var narrower = v
            narrower.width = v.width - 0.01
            #expect(SprueHolderLayout(narrower).armWidth < Self.slotNeed(v), "\(arms) arms")
        }
    }

    @Test func `three, four and five arms do not fit the default width, two do`() {
        // Positive control for the test above: the rule has work to do
        for (arms, fits) in [(2, true), (3, false), (4, false), (5, false)] {
            var input = SprueHolderInput.defaults
            input.armsPerHalf = arms
            #expect((SprueHolderLayout(input).armWidth >= Self.slotNeed(input)) == fits, "\(arms) arms")
        }
    }

    @Test func `a tab too wide for the widest base is narrowed to fit its arm`() {
        var input = SprueHolderInput.defaults
        input.armsPerHalf = 5
        input.tabWidth = 20
        let v = input.validated()
        #expect(v.width == SprueHolderLimits.width.upperBound)
        #expect(v.tabWidth < 20)
        #expect(SprueHolderLayout(v).armWidth >= Self.slotNeed(v) - 1e-9)
        #expect(SprueHolderLayout(v).isFeasible)
    }

    @Test func `the end arm is no wider than a working arm`() {
        var input = SprueHolderInput.defaults
        input.endArmWidth = 12
        let v = input.validated()
        let layout = SprueHolderLayout(v)
        #expect(v.endArmWidth <= layout.armWidth + 1e-9)
        #expect(layout.isFeasible)
        // The default end arm is kept
        #expect(SprueHolderInput.defaults.validated().endArmWidth == 5)
    }

    @Test func `the end arm is clamped before the width is raised for the tab slots`() {
        var input = SprueHolderInput.defaults
        input.endArmWidth = 12
        let v = input.validated()
        let gaps = SprueHolderLayout(input).gaps.reduce(0, +)
        // The widest end arm no wider than a working arm at the requested width: all six arms equal
        let clamped = (input.width - gaps) / Double(2 * input.armsPerHalf + 2)
        #expect(abs(v.endArmWidth - clamped) < 1e-9)
        // Then the width is raised only as far as the slot rule needs with that end arm
        let needed = ((Double(2 * input.armsPerHalf) * Self.slotNeed(v) + gaps + 2 * clamped) * 100 - 1e-6).rounded(.up) / 100
        #expect(abs(v.width - needed) < 1e-9)
        #expect(v.width < input.width + 6, "width \(v.width)")
        #expect(SprueHolderLayout(v).armWidth >= Self.slotNeed(v) - 1e-9)
        // An end arm that fits is not touched and does not widen the base
        input.endArmWidth = 4
        let fits = input.validated()
        #expect(fits.endArmWidth == 4 && fits.width == input.width)
    }

    // MARK: The depth

    @Test func `the depth is raised to the minimum depth`() {
        for edit in [{ (i: inout SprueHolderInput) in i.depth = 30 },
                     { (i: inout SprueHolderInput) in i.slotWall = 6 },
                     { (i: inout SprueHolderInput) in i.insertThickness = 10; i.springLength = 20 }] {
            var input = SprueHolderInput.defaults
            edit(&input)
            let v = input.validated()
            let layout = SprueHolderLayout(v)
            #expect(v.depth >= layout.minimumDepth - 1e-9)
            #expect(layout.isFeasible, "\(layout.failedChecks)")
        }
        // The default depth already holds the slot walls and is kept
        let d = SprueHolderInput.defaults
        #expect(SprueHolderLayout(d).minimumDepth <= d.depth)
        #expect(d.validated().depth == d.depth)
    }

    // MARK: Slot clearance

    @Test func `the slot clearance default is 0.35 mm and the slot is the tab plus the clearance`() {
        let d = SprueHolderInput.defaults
        #expect(d.slotClearance == 0.35)
        #expect(SprueHolderLimits.slotClearance.contains(0.35))
        let v = d.validated(), layout = SprueHolderLayout(v)
        #expect(v.slotClearance == 0.35)
        let k = layout.workingSlots(of: .a)[0]
        #expect(abs(layout.slotX(slot: k).length - (v.tabWidth + 0.35)) < 1e-9)
        #expect(abs(layout.slotY(of: .a).length - (v.tabThickness + 0.35)) < 1e-9)
        // The default arm holds the larger slot with at least 1.2 mm on each side, at the default width
        #expect(layout.armWidth >= Self.slotNeed(v) - 1e-9)
        #expect(v.width == d.width)
        // Every clearance in the range is kept as given
        for c in [0.05, 0.2, 0.35, 0.4, 0.6] {
            var i = d
            i.slotClearance = c
            #expect(i.validated().slotClearance == c, "\(c)")
        }
    }

    @Test(arguments: [0.05, 0.35, 0.6])
    func `the base validates, is idempotent and seats the jaw tab with half the clearance per side`(_ c: Double) {
        var i = SprueHolderInput.defaults
        i.slotClearance = c
        let v = i.validated()
        #expect(v.slotClearance == c)
        let w = v.validated()
        #expect(w.width == v.width && w.depth == v.depth && w.tabWidth == v.tabWidth && w.endArmWidth == v.endArmWidth
                && w.slotClearance == v.slotClearance && w.springLength == v.springLength)
        let layout = SprueHolderLayout(v)
        #expect(layout.isFeasible, "\(layout.failedChecks)")
        #expect(layout.armWidth >= Self.slotNeed(v) - 1e-9)
        let k = layout.workingSlots(of: .a)[0]
        let side = (layout.slotX(slot: k).length - v.tabWidth) / 2
        #expect(abs(side - c / 2) < 1e-9)
        #expect(abs((layout.slotY(of: .a).length - v.tabThickness) / 2 - c / 2) < 1e-9)
        // Control: a request past the limit clamps to 0.6
        i.slotClearance = 0.9
        #expect(i.validated().slotClearance == 0.6)
    }

    // MARK: Skin keys

    @Test func `the keys leave at least 1 mm of core between them`() {
        var input = SprueHolderInput.keyed
        input.skinKeys = 12
        let v = input.validated()
        #expect(v.skinKeys < 12)
        // The count is the most that fit
        let profile = RearProfile(SprueHolderLayout(v))
        #expect(v.skinKeys == profile.maximumKeys(keyDepth: v.keyDepth))
        #expect(RearProfileTests.leastCore(v) >= SprueHolderInput.keyWall - 1e-6)
        // One key more would not leave the wall between neighbors
        var more = v
        more.skinKeys += 1
        let slots = RearProfile(SprueHolderLayout(more)).teeth
        #expect(zip(slots, slots.dropFirst()).map { RearProfileTests.gap($0, $1) }.min()! < SprueHolderInput.keyWall)
        // The keyed input and the defaults are kept
        for d in [SprueHolderInput.keyed, .defaults] {
            #expect(d.validated().skinKeys == d.skinKeys && d.validated().keyDepth == d.keyDepth)
        }
    }

    @Test func `deep keys on a short curve keep at least two keys`() {
        var input = SprueHolderInput.keyed
        input.height = 4
        input.thumbrestHeight = 3
        input.zClearance = 0.15
        input.skinThickness = 3
        input.keyDepth = 3
        input.skinKeys = 12
        let v = input.validated()
        // The keys got shallower to fit, and they keep their core
        #expect(v.keyDepth < 3 && v.keyDepth >= SprueHolderInput.minimumKeyDepth)
        #expect(v.skinKeys == RearProfile(SprueHolderLayout(v)).maximumKeys(keyDepth: v.keyDepth))
        #expect(RearProfileTests.leastCore(v) >= SprueHolderInput.keyWall - 1e-6)
        // With a thinner skin there is core over the lane and two keys fit
        input.skinThickness = 1.2
        let thinner = input.validated()
        #expect(thinner.skinKeys >= SprueHolderLimits.skinKeys.lowerBound)
        #expect(RearProfileTests.leastCore(thinner) >= SprueHolderInput.keyWall - 1e-6)
    }

    // MARK: Grooves

    @Test func `the vertical grooves default to 5 over the full width`() {
        let d = SprueHolderInput.defaults
        #expect(d.verticalGrooves == 5)
        #expect(SprueHolderLimits.verticalGrooves == 0...30)
        #expect(SprueHolderLimits.verticalGrooves.contains(d.verticalGrooves))
        #expect(d.validated().verticalGrooves == 5)
    }

    @Test func `the vertical groove pitch is at least twice the groove width plus 1 mm`() {
        var input = SprueHolderInput.defaults
        input.verticalGrooves = 30
        let v = input.validated()
        // 47.35 / (2 * 2.5 + 1) = 7.9
        #expect(v.verticalGrooves == 7)
        #expect(v.width / Double(v.verticalGrooves) >= 2 * v.grooveWidth + 1 - 1e-9)
        input.grooveWidth = 3
        let wide = input.validated()
        #expect(wide.verticalGrooves == 6)
        #expect(wide.width / Double(wide.verticalGrooves) >= 2 * wide.grooveWidth + 1 - 1e-9)
    }

    @Test func `the horizontal grooves fit the jaw bar`() {
        var input = SprueHolderInput.defaults
        input.horizontalGrooves = 20
        let v = input.validated()
        let jaw = JawDesign(v)
        #expect(v.horizontalGrooves == jaw.horizontalGrooveZ.count)
        // The 11.6 mm bar takes Int(11.6 / (2 * 2.5)) - 1 = 1, the default
        #expect(v.horizontalGrooves == 1)
        #expect(SprueHolderInput.defaults.validated().horizontalGrooves == SprueHolderInput.defaults.horizontalGrooves)
        // A taller bar takes more
        var tall = SprueHolderInput.defaults
        tall.horizontalGrooves = 20
        tall.jawHeight = 18
        #expect(tall.validated().horizontalGrooves == 2)
    }

    @Test func `the jaw height runs from 8 to 32 mm and the horizontal grooves from 0`() {
        #expect(SprueHolderLimits.jawHeight == 8...32)
        #expect(SprueHolderLimits.grooves.lowerBound == 0)
        var input = SprueHolderInput.defaults
        input.jawHeight = 5
        #expect(input.validated().jawHeight == 8)
        input.jawHeight = 40
        #expect(input.validated().jawHeight == 32)
        // No horizontal grooves is a valid choice at every jaw height, and stays 0
        for height in [8.0, 12, 32] {
            input.jawHeight = height
            input.horizontalGrooves = 0
            let v = input.validated()
            #expect(v.horizontalGrooves == 0 && JawDesign(v).horizontalGrooveZ.isEmpty, "\(height)")
        }
    }

    @Test(arguments: [(8.0, 0), (32.0, 5)])
    func `the horizontal groove cap at the ends of the jaw height range`(_ height: Double, _ cap: Int) {
        // The 7.6 mm bar takes Int(7.6 / (2 * 2.5)) - 1 = 0 grooves of the default width, the
        // 31.6 mm bar Int(31.6 / 5) - 1 = 5
        var input = SprueHolderInput.defaults
        input.jawHeight = height
        input.horizontalGrooves = 20
        let v = input.validated()
        #expect(v.horizontalGrooves == cap)
        #expect(JawDesign(v).horizontalGrooveZ.count == cap)
        // The default of 1 groove is lowered to what fits
        input.horizontalGrooves = SprueHolderInput.defaults.horizontalGrooves
        #expect(input.validated().horizontalGrooves == min(1, cap))
        // Narrower grooves fit the low bar: Int(7.6 / (2 * 1.2)) - 1 = 2
        input.horizontalGrooves = 20
        input.grooveWidth = 1.2
        let narrow = input.validated()
        #expect(narrow.horizontalGrooves == Int((height - narrow.zClearance) / 2.4) - 1)
        #expect(narrow.horizontalGrooves >= 2)
        // The grooves keep a groove width between them and from the bar edges
        let zs = JawDesign(narrow).horizontalGrooveZ
        for j in 1..<zs.count { #expect(zs[j] - zs[j - 1] >= 2 * narrow.grooveWidth - 1e-9) }
        // The rest of the input is the default: only the jaw height and the grooves moved
        var same = narrow
        same.jawHeight = SprueHolderInput.defaults.jawHeight
        same.horizontalGrooves = SprueHolderInput.defaults.horizontalGrooves
        same.grooveWidth = SprueHolderInput.defaults.grooveWidth
        // Every field, compared through its reflection (the input is not Equatable)
        #expect(String(reflecting: same) == String(reflecting: SprueHolderInput.defaults))
    }
}
