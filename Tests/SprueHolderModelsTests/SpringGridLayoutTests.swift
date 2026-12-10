import Testing
@testable import SprueHolderModels

struct SpringGridLayoutTests {
    private func layout(
        _ nozzle: NozzleSize = .mm04, minLines: Int = 1, maxLines: Int = 3
    ) -> SpringGridLayout {
        var i = SprueHolderInput.defaults
        i.nozzle = nozzle
        i.springGridMinLines = minLines
        i.springGridMaxLines = maxLines
        return SpringGridLayout(i.validated())
    }

    private func layoutInput(_ nozzle: NozzleSize) -> SprueHolderInput {
        var i = SprueHolderInput.defaults
        i.nozzle = nozzle
        return i
    }

    private func heights(
        start: Double = 4, end: Double = 8, count: Int = 3
    ) -> [Double] {
        var i = SprueHolderInput.defaults
        i.springGridHeightStart = start
        i.springGridHeightEnd = end
        i.springGridHeightCount = count
        return SpringGridLayout(i.validated()).heights
    }

    private func expectEqual(_ a: [Double], _ b: [Double], _ message: String = "") {
        #expect(a.count == b.count, "\(message) \(a) vs \(b)")
        for (x, y) in zip(a, b) { #expect(abs(x - y) < 1e-9, "\(message) \(a) vs \(b)") }
    }

    // MARK: Spring thickness axis

    @Test func `the four nozzle sizes give the specified widths at the default line counts`() {
        let cases: [(NozzleSize, [Double])] = [
            (.mm04, [0.42, 0.84, 1.26]),
            (.mm02, [0.21, 0.42, 0.63]),
            (.mm06, [0.63, 1.26, 1.89]),
            (.mm08, [0.84, 1.68, 2.52]),
        ]
        for (nozzle, widths) in cases {
            let l = layout(nozzle)
            #expect(l.widthLines == [1, 2, 3], "\(nozzle)")
            expectEqual(l.widths, widths, "\(nozzle)")
        }
    }

    @Test func `a minimum of 2 and a maximum of 5 lines gives four columns`() {
        let l = layout(minLines: 2, maxLines: 5)
        #expect(l.widthLines == [2, 3, 4, 5])
        expectEqual(l.widths, [0.84, 1.26, 1.68, 2.10])
    }

    @Test func `a minimum equal to the maximum gives one column`() {
        let l = layout(minLines: 3, maxLines: 3)
        #expect(l.widthLines == [3])
        expectEqual(l.widths, [1.26])
    }

    @Test func `a maximum below the minimum is raised to it`() {
        var i = SprueHolderInput.defaults
        i.springGridMinLines = 4
        i.springGridMaxLines = 2
        let v = i.validated()
        #expect(v.springGridMaxLines == 4)
        #expect(SpringGridLayout(v).widthLines == [4])
        // Positive control: the input really was inverted
        #expect(i.springGridMaxLines < i.springGridMinLines)
    }

    @Test func `the thickest spring always fits in its arm for every base and nozzle`() {
        for width in [40.0, 55, 70, 100, 160] {
            for arms in SprueHolderLimits.armsPerHalf {
                for nozzle in NozzleSize.allCases {
                    var i = SprueHolderInput.defaults
                    i.width = width
                    i.armsPerHalf = arms
                    i.nozzle = nozzle
                    i.springGridMinLines = 1
                    i.springGridMaxLines = 8
                    let v = i.validated()
                    let armWidth = SprueHolderLayout(v).armWidth
                    #expect(Double(v.springGridMaxLines) * v.effectiveLineWidth <= armWidth - 1.0 + 1e-9,
                            "\(width) \(arms) \(nozzle)")
                    #expect(v.springGridMaxLines >= v.springGridMinLines)
                    #expect(SpringGridLayout(v).widths.last! <= armWidth - 1.0 + 1e-9)
                }
            }
        }
        // The narrowest valid arm (about 7.8 mm) leaves room for the 8 lines of the widest
        // nozzle, so the limits never lower the maximum on a valid base
        var narrow = SprueHolderInput.defaults
        narrow.width = SprueHolderLimits.width.lowerBound
        narrow.armsPerHalf = 4
        narrow.nozzle = .mm08
        narrow.springGridMaxLines = 8
        #expect(narrow.validated().springGridMaxLines == 8)
    }

    @Test func `the arm width lowers the maximum, then the minimum`() {
        // Positive controls with an arm that is narrower than any valid base has
        // Room for 1 mm less than the arm: (3.0 - 1.0) / 0.4 = 5 lines
        var r = SpringGridLayout.fittingLines(min: 1, max: 8, armWidth: 3.0, lineWidth: 0.4)
        #expect(r.min == 1 && r.max == 5)
        // The maximum never drops below the minimum while the minimum fits
        r = SpringGridLayout.fittingLines(min: 4, max: 8, armWidth: 3.0, lineWidth: 0.4)
        #expect(r.min == 4 && r.max == 5)
        // Even the minimum does not fit: both drop to the largest count that fits
        r = SpringGridLayout.fittingLines(min: 8, max: 8, armWidth: 3.0, lineWidth: 0.4)
        #expect(r.min == 5 && r.max == 5)
        // At least one line, however narrow the arm
        r = SpringGridLayout.fittingLines(min: 3, max: 4, armWidth: 1.2, lineWidth: 0.8)
        #expect(r.min == 1 && r.max == 1)
        // Nothing changes when everything fits
        r = SpringGridLayout.fittingLines(min: 1, max: 3, armWidth: 11.275, lineWidth: 0.4)
        #expect(r.min == 1 && r.max == 3)
        // An exact fit stays (2.2 mm of wall in a 3.2 mm arm)
        r = SpringGridLayout.fittingLines(min: 1, max: 8, armWidth: 3.2, lineWidth: 0.2 * 11)
        #expect(r.max == 1)
        r = SpringGridLayout.fittingLines(min: 1, max: 8, armWidth: 3.2, lineWidth: 0.4)
        #expect(r.max == 5)
    }

    @Test func `every width is a whole number of printed lines, increasing, with stable labels`() {
        for nozzle in NozzleSize.allCases {
            for (lo, hi) in [(1, 3), (2, 5), (1, 8), (4, 4)] {
                let l = layout(nozzle, minLines: lo, maxLines: hi)
                #expect(l.widths.count == l.widthLines.count)
                #expect(!l.widths.isEmpty)
                for (w, n) in zip(l.widths, l.widthLines) {
                    #expect(abs(w - Double(n) * l.lineWidth) < 1e-9)
                    #expect(abs(l.lineWidth - layoutInput(nozzle).effectiveLineWidth) < 1e-9)
                }
                for (a, b) in zip(l.widths, l.widths.dropFirst()) { #expect(a < b) }
            }
        }
        let l = layout()
        #expect(l.widthLines.map { l.widthLabel(lines: $0) } == ["w1", "w2", "w3"])
    }

    @Test func `with a 0.6 mm nozzle the widths for 1 to 3 lines are 0.63, 1.26 and 1.89`() {
        expectEqual(layout(.mm06).widths, [0.63, 1.26, 1.89])
    }

    @Test func `a line width override sets the widths`() {
        var i = SprueHolderInput.defaults
        i.lineWidth = 0.45
        let l = SpringGridLayout(i)
        expectEqual(l.widths, [0.45, 0.90, 1.35])
        #expect(l.lineWidth == 0.45)
        // Positive control: the same input without the override gives the automatic widths
        expectEqual(SpringGridLayout(.defaults).widths, [0.42, 0.84, 1.26])
    }

    @Test func `a wide line width lowers the line count that fits a narrow arm`() {
        func maxLines(lineWidth: Double) -> (lines: Int, armWidth: Double) {
            var i = SprueHolderInput.defaults
            i.width = SprueHolderLimits.width.lowerBound
            i.armsPerHalf = 4
            i.lineWidth = lineWidth
            i.springGridMaxLines = 8
            let v = i.validated()
            return (v.springGridMaxLines, SprueHolderLayout(v).armWidth)
        }
        let wide = maxLines(lineWidth: 1.2), automatic = maxLines(lineWidth: 0)
        #expect(Double(wide.lines) * 1.2 <= wide.armWidth - 1.0 + 1e-9)
        // Positive control: the automatic line width fits more lines in the same arm
        #expect(automatic.lines > wide.lines)
    }

    // MARK: Base thickness axis

    @Test func `the heights at the defaults are 4, 6 and 8`() {
        let l = SpringGridLayout(.defaults)
        #expect(l.heights == [4, 6, 8])
        #expect(l.nozzle == 0.4)
        #expect(l.widths == [0.42, 0.84, 1.26])
    }

    @Test func `a count of 1 gives the start and a count of 2 gives the start and the end`() {
        expectEqual(heights(start: 5, end: 9, count: 1), [5])
        expectEqual(heights(start: 5, end: 9, count: 2), [5, 9])
    }

    @Test func `four variations from 4 to 9 are rounded to 0.1`() {
        expectEqual(heights(start: 4, end: 9, count: 4), [4.0, 5.7, 7.3, 9.0])
    }

    @Test func `a start equal to the end gives one value`() {
        expectEqual(heights(start: 6, end: 6, count: 5), [6])
    }

    @Test func `an end below the start is raised so the result is one value`() {
        var i = SprueHolderInput.defaults
        i.springGridHeightStart = 9
        i.springGridHeightEnd = 5
        i.springGridHeightCount = 4
        let v = i.validated()
        #expect(v.springGridHeightEnd == 9)
        expectEqual(SpringGridLayout(v).heights, [9])
    }

    @Test func `a tiny range with many variations has no duplicates and stays increasing`() {
        let h = heights(start: 5.0, end: 5.2, count: 6)
        #expect(h.count < 6)
        #expect(h.count >= 2)
        #expect(Set(h).count == h.count)
        for (a, b) in zip(h, h.dropFirst()) { #expect(a < b) }
        expectEqual(h, [5.0, 5.1, 5.2])
        // Positive control: without rounding, six evenly spaced values would all differ
        let raw = (0..<6).map { 5.0 + 0.2 * Double($0) / 5 }
        #expect(Set(raw).count == 6)
    }

    @Test func `all heights lie within the height limits and increase`() {
        for (start, end, count) in [(4.0, 15.0, 6), (0.0, 100.0, 6), (-3.0, 2.0, 3), (14.9, 15.0, 6), (4.0, 15.0, 1)] {
            let h = heights(start: start, end: end, count: count)
            for value in h {
                #expect(SprueHolderLimits.height.contains(value), "\(start) \(end) \(count): \(h)")
            }
            for (a, b) in zip(h, h.dropFirst()) { #expect(a < b) }
        }
    }

    @Test func `the height of the grid rows follows the validated count`() {
        #expect(heights(start: 4, end: 12, count: 5).count == 5)
        #expect(heights(start: 4, end: 12, count: 99).count == SprueHolderLimits.springGridHeightCount.upperBound)
        #expect(heights(start: 4, end: 12, count: 0).count == 1)
    }

    // MARK: Clamping

    @Test func `validated clamps the new fields to their limits`() {
        var i = SprueHolderInput.defaults
        i.springGridMinLines = 0
        i.springGridMaxLines = 99
        i.springGridHeightStart = 0
        i.springGridHeightEnd = 99
        i.springGridHeightCount = 99
        var v = i.validated()
        #expect(v.springGridMinLines == SprueHolderLimits.springGridMinLines.lowerBound)
        #expect(v.springGridMaxLines <= SprueHolderLimits.springGridMaxLines.upperBound)
        #expect(v.springGridMaxLines > 3)
        #expect(v.springGridHeightStart == SprueHolderLimits.height.lowerBound)
        #expect(v.springGridHeightEnd == SprueHolderLimits.height.upperBound)
        #expect(v.springGridHeightCount == SprueHolderLimits.springGridHeightCount.upperBound)
        i.springGridMinLines = 99
        i.springGridHeightStart = 99
        i.springGridHeightCount = -4
        v = i.validated()
        #expect(v.springGridMinLines <= SprueHolderLimits.springGridMinLines.upperBound)
        #expect(v.springGridMaxLines >= v.springGridMinLines)
        #expect(v.springGridHeightStart == SprueHolderLimits.height.upperBound)
        #expect(v.springGridHeightEnd >= v.springGridHeightStart)
        #expect(v.springGridHeightCount == SprueHolderLimits.springGridHeightCount.lowerBound)
    }

    @Test func `the defaults are inside the limits and already valid`() {
        let d = SprueHolderInput.defaults
        #expect(d.springGridMinLines == 1 && d.springGridMaxLines == 3)
        #expect(d.springGridHeightStart == 4 && d.springGridHeightEnd == 8 && d.springGridHeightCount == 3)
        #expect(SprueHolderLimits.springGridMinLines.contains(d.springGridMinLines))
        #expect(SprueHolderLimits.springGridMaxLines.contains(d.springGridMaxLines))
        #expect(SprueHolderLimits.height.contains(d.springGridHeightStart))
        #expect(SprueHolderLimits.height.contains(d.springGridHeightEnd))
        #expect(SprueHolderLimits.springGridHeightCount.contains(d.springGridHeightCount))
        let v = d.validated()
        #expect(v.springGridMinLines == 1 && v.springGridMaxLines == 3)
        #expect(v.springGridHeightStart == 4 && v.springGridHeightEnd == 8 && v.springGridHeightCount == 3)
    }

    @Test func `width labels are the line count and height labels have one decimal`() {
        let l = SpringGridLayout(.defaults)
        #expect(l.widthLabel(lines: 1) == "w1")
        #expect(l.widthLabel(lines: 2) == "w2")
        #expect(l.widthLabel(lines: 3) == "w3")
        #expect(l.widthLabel(lines: 8) == "w8")
        // Control: a width label is not the thickness in mm
        #expect(l.widthLabel(lines: 2) != "w0.84")
        #expect(l.heightLabel(4) == "t4.0")
        #expect(l.heightLabel(6.5) == "t6.5")
        #expect(l.heightLabel(5.7) == "t5.7")
    }

    @Test func `nozzle sizes have diameters and display names`() {
        #expect(NozzleSize.allCases.map(\.diameter) == [0.2, 0.4, 0.6, 0.8])
        #expect(NozzleSize.mm04.displayName == "0.4 mm")
        #expect(NozzleSize.mm02.displayName == "0.2 mm")
    }
}
