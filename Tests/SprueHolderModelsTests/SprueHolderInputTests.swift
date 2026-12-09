import Testing
@testable import SprueHolderModels

struct SprueHolderInputTests {
    @Test func `defaults are inside the limits`() {
        let d = SprueHolderInput.defaults
        #expect(SprueHolderLimits.width.contains(d.width))
        #expect(SprueHolderLimits.depth.contains(d.depth))
        #expect(SprueHolderLimits.height.contains(d.height))
        #expect(SprueHolderLimits.armsPerHalf.contains(d.armsPerHalf))
        #expect(SprueHolderLimits.stroke.contains(d.stroke))
        #expect(SprueHolderLimits.springLength.contains(d.springLength))
        #expect(SprueHolderLimits.preload.contains(d.preload))
        #expect(SprueHolderLimits.insertThickness.contains(d.insertThickness))
        #expect(SprueHolderLimits.hookDepth.contains(d.hookDepth))
        #expect(SprueHolderLimits.hookClearance.contains(d.hookClearance))
        #expect(SprueHolderLimits.reliefDepth.contains(d.reliefDepth))
        #expect(SprueHolderLimits.springGridMinLines.contains(d.springGridMinLines))
        #expect(SprueHolderLimits.springGridMaxLines.contains(d.springGridMaxLines))
        #expect(SprueHolderLimits.height.contains(d.springGridHeightStart))
        #expect(SprueHolderLimits.height.contains(d.springGridHeightEnd))
        #expect(SprueHolderLimits.springGridHeightCount.contains(d.springGridHeightCount))
    }

    @Test func `the label weight defaults to bold`() {
        #expect(SprueHolderInput.defaults.labelWeight == .bold)
        #expect(SprueHolderInput.defaults.validated().labelWeight == .bold)
        var i = SprueHolderInput.defaults
        i.labelWeight = .black
        #expect(i.validated().labelWeight == .black)
    }

    @Test func `the nozzle defaults to 0.4 mm`() {
        #expect(SprueHolderInput.defaults.nozzle == .mm04)
        #expect(SprueHolderInput.defaults.nozzle.diameter == 0.4)
    }

    @Test func `the defaults are already valid`() {
        let d = SprueHolderInput.defaults
        let v = d.validated()
        #expect(v.width == d.width)
        #expect(v.depth == d.depth)
        #expect(v.stroke == d.stroke)
        #expect(v.springLength == d.springLength)
        #expect(v.insertThickness == d.insertThickness)
        #expect(v.reliefClearance == d.reliefClearance)
        #expect(v.hookDepth == d.hookDepth)
        #expect(v.grooveDepth == d.grooveDepth)
    }

    @Test func `validated clamps out of range values`() {
        var input = SprueHolderInput.defaults
        input.width = 10_000
        input.height = -5
        input.armsPerHalf = 99
        let v = input.validated()
        #expect(v.width == SprueHolderLimits.width.upperBound)
        #expect(v.height == SprueHolderLimits.height.lowerBound)
        #expect(v.armsPerHalf == SprueHolderLimits.armsPerHalf.upperBound)
    }

    @Test func `the relief clearance stays larger than the guide clearance`() {
        var input = SprueHolderInput.defaults
        input.guideClearance = 0.5
        input.reliefClearance = 0.4
        let v = input.validated()
        #expect(v.reliefClearance >= v.guideClearance + 0.2 - 1e-12)
    }

    @Test func `the groove depth stays inside the face layer`() {
        var input = SprueHolderInput.defaults
        input.faceLayer = 0.8
        input.grooveDepth = 1.5
        let v = input.validated()
        #expect(v.grooveDepth <= v.faceLayer - 0.4 + 1e-12)
    }

    @Test func `stroke plus preload stays under 60 percent of the spring length`() {
        var input = SprueHolderInput.defaults
        input.springLength = 8
        input.stroke = 15
        input.preload = 4
        let v = input.validated()
        #expect(v.stroke + v.preload <= 0.6 * v.springLength + 1e-9)
    }

    @Test func `the hooks are deeper than the plug clearance and the prongs can close`() {
        var input = SprueHolderInput.defaults
        input.plugClearance = 0.5
        input.hookDepth = 0.3
        input.prongGap = 0.8
        let v = input.validated()
        #expect(v.hookDepth >= v.plugClearance + 0.2 - 1e-12)
        #expect(v.prongGap >= 2 * v.hookDepth - 1e-12)
    }

    @Test func `the plug stays clear of the head front edge and behind the face layer`() {
        var input = SprueHolderInput.defaults
        input.insertThickness = 3
        input.preload = 4
        input.plugClearance = 0.5
        input.faceLayer = 4
        let v = input.validated()
        let plugFront = v.insertThickness * (1 - SprueHolderLayout.plugFraction)
        #expect(plugFront >= SprueHolderLayout.headGap + v.preload / 2 + v.plugClearance - 1e-9)
        #expect(plugFront >= v.faceLayer + 0.9 - 1e-9)
        // Positive control: the inputs were short of both rules before validation
        #expect(input.insertThickness * (1 - SprueHolderLayout.plugFraction)
                < SprueHolderLayout.headGap + input.preload / 2 + input.plugClearance)
        // The defaults keep their thickness
        #expect(SprueHolderInput.defaults.validated().insertThickness == SprueHolderInput.defaults.insertThickness)
    }

    @Test func `a thick face layer raises the insert thickness so the plug stays behind it`() {
        var input = SprueHolderInput.defaults
        input.insertThickness = 3
        input.preload = 0.5
        input.plugClearance = 0.1
        input.faceLayer = 4
        let v = input.validated()
        #expect(v.insertThickness * (1 - SprueHolderLayout.plugFraction) >= v.faceLayer + 0.9 - 1e-9)
        // The head-edge rule alone would have allowed a thinner insert (positive control)
        let headRule = (SprueHolderLayout.headGap + 0.25 + 0.1) / (1 - SprueHolderLayout.plugFraction)
        #expect(headRule < 3.5)
        #expect(v.insertThickness > 3.5)
    }

    @Test func `hook clearance and relief depth are clamped`() {
        var input = SprueHolderInput.defaults
        input.hookClearance = 5
        input.reliefDepth = -1
        let v = input.validated()
        #expect(v.hookClearance == SprueHolderLimits.hookClearance.upperBound)
        #expect(v.reliefDepth == SprueHolderLimits.reliefDepth.lowerBound)
    }

    @Test func `the grooves fit on the face`() {
        var input = SprueHolderInput.defaults
        input.faceWidth = 10
        input.grooveWidth = 3
        input.verticalGrooves = 20
        let v = input.validated()
        #expect(Double(v.verticalGrooves) * 2 * v.grooveWidth <= v.faceWidth + 1e-9)
    }
}
