import Testing
@testable import SprueHolderModels

struct SprueHolderInputTests {
    @Test func `defaults are inside the limits`() {
        let d = SprueHolderInput.defaults
        #expect(SprueHolderLimits.width.contains(d.width))
        #expect(SprueHolderLimits.depth.contains(d.depth))
        #expect(SprueHolderLimits.height.contains(d.height))
        #expect(SprueHolderLimits.armsPerHalf.contains(d.armsPerHalf))
        #expect(SprueHolderLimits.openingTravel.contains(d.openingTravel))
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
        #expect(v.openingTravel == d.openingTravel)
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

    @Test func `opening travel plus preload stays under 60 percent of the spring length`() {
        var input = SprueHolderInput.defaults
        input.springLength = 8
        input.openingTravel = 15
        input.preload = 4
        let v = input.validated()
        #expect(v.openingTravel + v.preload <= 0.6 * v.springLength + 1e-9)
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

    // MARK: Serpentine springs

    @Test func `the spring defaults validate unchanged`() {
        let d = SprueHolderInput.defaults
        #expect(d.folds == 6 && d.beamThickness == 0.84 && d.springMargin == 0.5)
        let v = d.validated()
        #expect(v.folds == 6 && v.beamThickness == 0.84 && v.springMargin == 0.5)
        #expect(v.springLength == 14)
        // 6 folds of 0.84 mm leave 8.96 mm of gap for the 7.5 mm squeeze and 5 gaps of 0.2 mm
        #expect(abs((v.springLength - 6 * 0.84) - 8.96) < 1e-9)
        #expect(6 * 0.84 + 7.5 + 5 * 0.2 <= v.springLength)
    }

    @Test func `folds and margin are clamped to their limits`() {
        #expect(SprueHolderLimits.folds == 2...16)
        #expect(SprueHolderLimits.springMargin == 0.2...3.0)
        var i = SprueHolderInput.defaults
        i.springLength = 40
        i.beamThickness = 0.6
        i.folds = 99
        i.springMargin = 9
        var v = i.validated()
        #expect(v.folds <= 16 && v.folds > 6)
        #expect(v.springMargin == 3.0)
        i.folds = -3
        i.springMargin = 0
        v = i.validated()
        // The fold count is clamped to 2, then raised to what a flush turn needs at 40 mm
        let span = SprueHolderLayout(v).armWidth - 2 * 0.2
        #expect(v.folds == SpringDesign.minFolds(thickness: 0.6, length: 40, span: span))
        #expect(v.folds >= 2)
        #expect(v.springMargin == 0.2)
    }

    @Test func `a thick beam lowers the folds to the largest count that does not bottom`() {
        var i = SprueHolderInput.defaults
        i.beamThickness = 1.5
        let v = i.validated()
        let squeeze = v.openingTravel + v.preload
        let expected = Int(((v.springLength - squeeze + 0.2) / (1.5 + 0.2) + 1e-9).rounded(.down))
        #expect(expected == 3)
        #expect(v.folds == expected)
        #expect(Double(v.folds) * 1.5 + squeeze + Double(v.folds - 1) * 0.2 <= v.springLength + 1e-9)
        #expect(Double(v.folds + 1) * 1.5 + squeeze + Double(v.folds) * 0.2 > v.springLength)
        // Positive control: the thin default beam keeps all 6
        #expect(SprueHolderInput.defaults.validated().folds == 6)
    }

    @Test func `two folds that do not fit raise the spring length`() {
        var i = SprueHolderInput.defaults
        i.beamThickness = 3
        i.openingTravel = 2
        i.preload = 0.5
        i.springLength = 8
        let v = i.validated()
        #expect(v.folds == 2)
        // Two folds of 3 mm, the 2.5 mm squeeze and a 0.2 mm gap need 8.7 mm
        #expect(abs(v.springLength - (2 * 3 + 2.5 + 0.2)) < 1e-9)
        #expect(SprueHolderLimits.springLength.contains(v.springLength))
        // Positive control: the requested length was shorter than the need
        #expect(i.springLength < 2 * 3 + 2.5 + 0.2)
    }

    // MARK: Line width

    @Test func `the automatic line width is 1.05 times the nozzle rounded to 0.01 mm`() {
        let expected: [(NozzleSize, Double)] = [(.mm02, 0.21), (.mm04, 0.42), (.mm06, 0.63), (.mm08, 0.84)]
        for (nozzle, width) in expected {
            var i = SprueHolderInput.defaults
            i.nozzle = nozzle
            #expect(i.lineWidth == 0)
            #expect(abs(i.effectiveLineWidth - width) < 1e-9, "\(nozzle)")
        }
    }

    @Test func `a line width override wins over the nozzle`() {
        var i = SprueHolderInput.defaults
        i.lineWidth = 0.45
        #expect(i.effectiveLineWidth == 0.45)
        i.nozzle = .mm08
        #expect(i.effectiveLineWidth == 0.45)
        #expect(i.validated().effectiveLineWidth == 0.45)
    }

    @Test func `the line width is clamped to its limits`() {
        #expect(SprueHolderLimits.lineWidth == 0.0...1.2)
        var i = SprueHolderInput.defaults
        i.lineWidth = 5
        #expect(i.validated().lineWidth == 1.2)
        i.lineWidth = -1
        #expect(i.validated().lineWidth == 0)

        #expect(i.validated().effectiveLineWidth == 0.42)
        // A nonzero override is at least 0.2 mm
        i.lineWidth = 0.05
        #expect(i.validated().lineWidth == SprueHolderLimits.minimumLineWidth)
        #expect(SprueHolderLimits.minimumLineWidth == 0.2)
        i.lineWidth = 0.2
        #expect(i.validated().lineWidth == 0.2)
    }
}
