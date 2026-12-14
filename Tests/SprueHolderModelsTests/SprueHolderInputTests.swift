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
        #expect(SprueHolderLimits.jawHeight.contains(d.jawHeight))
        #expect(SprueHolderLimits.faceLayer.contains(d.faceLayer))
        #expect(SprueHolderLimits.padRows.contains(d.padRows))
        #expect(SprueHolderLimits.padWidth.contains(d.padWidth) && SprueHolderLimits.padHeight.contains(d.padHeight))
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
        #expect(v.grooveDepth == d.grooveDepth)
        #expect(v.padRows == d.padRows && v.padWidth == d.padWidth && v.padHeight == d.padHeight && v.jawHeight == d.jawHeight)
        #expect(v.faceLayer == d.faceLayer && v.tabWidth == d.tabWidth && v.skinKeys == d.skinKeys)
        // Every field, so no default is moved by `validated()`
        let fields = Mirror(reflecting: d).children.map { ($0.label ?? "", "\($0.value)") }
        let validatedFields = Mirror(reflecting: v).children.map { "\($0.value)" }
        for ((label, value), validatedValue) in zip(fields, validatedFields) {
            #expect(value == validatedValue, "\(label)")
        }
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
        #expect(v.grooveDepth <= v.faceLayer - v.effectiveLineWidth + 1e-12)
    }

    @Test func `the page and the jaw hold the groove depth to one rule`() {
        // One printed line of the face layer stays under a groove, for every nozzle and line width
        let edits: [(inout SprueHolderInput) -> Void] = [
            { _ in }, { $0.grooveDepth = 1.5 }, { $0.grooveDepth = 1.5; $0.faceLayer = 0.8 },
            { $0.grooveDepth = 1.5; $0.nozzle = .mm08 }, { $0.grooveDepth = 1.5; $0.lineWidth = 0.6; $0.faceLayer = 1 },
            { $0.grooveDepth = 1.5; $0.faceLayer = 4; $0.insertThickness = 15 },
        ]
        for edit in edits {
            var input = SprueHolderInput.defaults
            edit(&input)
            let v = input.validated()
            #expect(abs(v.maximumGrooveDepth - (v.faceLayer - v.effectiveLineWidth)) < 1e-12)
            #expect(abs(v.grooveDepth - min(input.grooveDepth, v.maximumGrooveDepth)) < 1e-12, "\(v.grooveDepth)")
            // The jaw cuts what the page allows, no less
            #expect(abs(JawDesign(v).grooveDepth - v.grooveDepth) < 1e-12)
            #expect(v.grooveDepth >= SprueHolderLimits.grooveDepth.lowerBound - 1e-12)
        }
        // A face layer too thin for a line under the shallowest groove is raised
        var thin = SprueHolderInput.defaults
        thin.lineWidth = 1.0
        thin.faceLayer = 0.8
        let v = thin.validated()
        #expect(abs(v.faceLayer - 1.2) < 1e-12 && abs(v.grooveDepth - 0.2) < 1e-12)
        // The defaults are kept
        #expect(SprueHolderInput.defaults.validated().grooveDepth == 1.0)
        #expect(SprueHolderInput.defaults.validated().faceLayer == 3.0)
    }

    @Test func `opening travel plus preload stays under 60 percent of the spring length`() {
        var input = SprueHolderInput.defaults
        input.springLength = 8
        input.openingTravel = 15
        input.preload = 4
        let v = input.validated()
        #expect(v.openingTravel + v.preload <= 0.6 * v.springLength + 1e-9)
    }

    @Test func `the backbone keeps at least 1.5 mm behind the face layer`() {
        var input = SprueHolderInput.defaults
        input.insertThickness = 3
        input.faceLayer = 4
        let v = input.validated()
        #expect(v.insertThickness - v.faceLayer >= 1.5 - 1e-9)
        #expect(v.tabThickness <= v.insertThickness - v.faceLayer + 1e-9)
        // The defaults keep their thickness
        #expect(SprueHolderInput.defaults.validated().insertThickness == SprueHolderInput.defaults.insertThickness)
    }

    // MARK: Serpentine springs

    @Test func `the spring defaults validate unchanged`() {
        let d = SprueHolderInput.defaults
        #expect(d.folds == 6 && d.beamThickness == 0.84 && d.springMargin == 0.5)
        let v = d.validated()
        #expect(v.folds == 6 && v.beamThickness == 0.84 && v.springMargin == 0.5)
        #expect(v.springLength == 20)
        // 6 folds of 0.84 mm leave 14.96 mm of gap for the 8 mm squeeze and 5 gaps of 0.2 mm
        #expect(abs((v.springLength - 6 * 0.84) - 14.96) < 1e-9)
        #expect(6 * 0.84 + 8 + 5 * 0.2 <= v.springLength)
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
        i.beamThickness = 2.0
        let v = i.validated()
        let squeeze = v.openingTravel + v.preload
        let expected = Int(((v.springLength - squeeze + 0.2) / (2.0 + 0.2) + 1e-9).rounded(.down))
        #expect(expected == 5)
        #expect(v.folds == expected)
        #expect(Double(v.folds) * 2.0 + squeeze + Double(v.folds - 1) * 0.2 <= v.springLength + 1e-9)
        #expect(Double(v.folds + 1) * 2.0 + squeeze + Double(v.folds) * 0.2 > v.springLength)
        // Positive control: the thin default beam keeps all 6
        #expect(SprueHolderInput.defaults.validated().folds == 6)
    }

    @Test func `two folds that do not fit raise the spring length`() {
        var i = SprueHolderInput.defaults
        // Arms wide enough for the turn of a 3 mm beam
        i.width = 52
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
