import Testing
@testable import SprueHolderModels

struct SpringGridLayoutTests {
    private func layout(_ nozzle: NozzleSize, center: Double = 0.8) -> SpringGridLayout {
        var i = SprueHolderInput.defaults
        i.nozzle = nozzle
        i.springGridWidthCenter = center
        return SpringGridLayout(i)
    }

    @Test func `the four nozzle cases give the specified lines and widths`() {
        let cases: [(NozzleSize, [Int], [Double])] = [
            (.mm04, [1, 2, 3], [0.4, 0.8, 1.2]),
            (.mm02, [2, 3, 4, 5, 6], [0.4, 0.6, 0.8, 1.0, 1.2]),
            (.mm06, [1, 2, 3], [0.6, 1.2, 1.8]),
            (.mm08, [1, 2, 3], [0.8, 1.6, 2.4]),
        ]
        for (nozzle, lines, widths) in cases {
            let l = layout(nozzle)
            #expect(l.widthLines == lines, "\(nozzle) lines")
            #expect(l.widths.count == widths.count, "\(nozzle) count")
            for (a, b) in zip(l.widths, widths) { #expect(abs(a - b) < 1e-9, "\(nozzle)") }
        }
    }

    @Test func `every width is a whole number of nozzle lines and the center is in the middle`() {
        for nozzle in NozzleSize.allCases {
            for center in [0.4, 0.8, 1.5, 2.4] {
                let l = layout(nozzle, center: center)
                #expect(l.widths.count == l.widthLines.count)
                for (w, n) in zip(l.widths, l.widthLines) {
                    #expect(abs(w - Double(n) * nozzle.diameter) < 1e-9)
                    #expect(w >= nozzle.diameter - 1e-9)
                }
                for (a, b) in zip(l.widths, l.widths.dropFirst()) { #expect(a < b) }
                let c = max(2, Int((center / nozzle.diameter).rounded()))
                #expect(l.widthLines[l.widthLines.count / 2] == c)
            }
        }
    }

    @Test func `the heights at the defaults are 4, 6 and 8`() {
        let l = SpringGridLayout(.defaults)
        #expect(l.heights == [4, 6, 8])
        #expect(l.nozzle == 0.4)
    }

    @Test func `validated keeps the three heights inside the height limits`() {
        for center in [0.0, 5.0, 14.0, 100.0] {
            var i = SprueHolderInput.defaults
            i.springGridHeightCenter = center
            let l = SpringGridLayout(i.validated())
            #expect(l.heights.count == 3)
            #expect(l.heights.first! >= SprueHolderLimits.height.lowerBound - 1e-12, "center \(center)")
            #expect(l.heights.last! <= SprueHolderLimits.height.upperBound + 1e-12, "center \(center)")
        }
        var low = SprueHolderInput.defaults
        low.springGridHeightCenter = 5
        #expect(low.validated().springGridHeightCenter == 6)
        var high = SprueHolderInput.defaults
        high.springGridHeightCenter = 14
        #expect(high.validated().springGridHeightCenter == 13)
        // The step is clamped first, then the center
        var wide = SprueHolderInput.defaults
        wide.springGridHeightStep = 50
        wide.springGridHeightCenter = 5
        let v = wide.validated()
        #expect(v.springGridHeightStep == SprueHolderLimits.springGridHeightStep.upperBound)
        #expect(v.springGridHeightCenter - v.springGridHeightStep >= SprueHolderLimits.height.lowerBound)
    }

    @Test func `validated clamps the width center`() {
        var i = SprueHolderInput.defaults
        i.springGridWidthCenter = 10
        #expect(i.validated().springGridWidthCenter == SprueHolderLimits.springGridWidthCenter.upperBound)
        i.springGridWidthCenter = 0
        #expect(i.validated().springGridWidthCenter == SprueHolderLimits.springGridWidthCenter.lowerBound)
    }

    @Test func `labels have one decimal`() {
        let l = SpringGridLayout(.defaults)
        #expect(l.widthLabel(0.8) == "w0.8")
        #expect(l.widthLabel(1.0) == "w1.0")
        #expect(l.heightLabel(4) == "t4.0")
        #expect(l.heightLabel(6.5) == "t6.5")
    }

    @Test func `nozzle sizes have diameters and display names`() {
        #expect(NozzleSize.allCases.map(\.diameter) == [0.2, 0.4, 0.6, 0.8])
        #expect(NozzleSize.mm04.displayName == "0.4 mm")
        #expect(NozzleSize.mm02.displayName == "0.2 mm")
    }
}
