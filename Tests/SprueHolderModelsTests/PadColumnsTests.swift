import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The pad columns of the Square and Rounded styles: the columns fill the face from edge to edge,
/// the groove width apart, so the pad width is derived from them,
/// `(width - (columns - 1) * grooveWidth) / columns`. `validated()` lowers the columns to the most
/// that keep a pad at least `SprueHolderLimits.minimumPadWidth` wide, and the pad cap lowers the
/// rows first. The Circular style does not use them.
struct PadColumnsTests {
    static func input(_ style: PadStyle = .square, _ change: (inout SprueHolderInput) -> Void = { _ in }) -> SprueHolderInput {
        var v = SprueHolderInput.defaults
        v.padStyle = style
        change(&v)
        return v
    }

    /// The input of a base of `sections` spring sections at its page width.
    static func sections(_ sections: Int, _ style: PadStyle = .square, _ change: (inout SprueHolderInput) -> Void = { _ in }) -> SprueHolderInput {
        input(style) {
            $0.armsPerHalf = sections
            $0.width = SprueHolderInput.width(forSections: sections)
            change(&$0)
        }
    }

    // MARK: The derived width

    @Test func `the pad width is the width less the grooves divided by the columns`() {
        #expect(SprueHolderLimits.padColumns == 1...24 && SprueHolderLimits.minimumPadWidth == 2)
        let d = SprueHolderInput.defaults
        #expect(d.padColumns == 6 && d.padWidth == (47.35 - 5 * 2.5) / 6 && SVG.num(d.padWidth) == "5.81")
        #expect(abs(d.padWidth - 5.808333333333334) < 1e-12)
        for (width, columns, groove) in [(47.35, 1, 2.5), (47.35, 11, 2.5), (65.9, 6, 2.5), (85.0, 24, 0.4), (40.0, 8, 3.0)] {
            var v = d
            v.width = width; v.padColumns = columns; v.grooveWidth = groove
            let expected = (width - Double(columns - 1) * groove) / Double(columns)
            #expect(abs(v.padWidth - expected) < 1e-12, "\(width) \(columns) \(groove)")
            #expect(abs(Double(columns) * v.padWidth + Double(columns - 1) * groove - width) < 1e-9)
        }
        // No column counts as one, so an unvalidated input never divides by zero
        var none = d
        none.padColumns = 0
        #expect(none.padWidth == none.width)
    }

    @Test(arguments: [2, 3, 4])
    func `the columns fill the face exactly, the outer pads on its edges`(sections: Int) {
        for style in [PadStyle.square, .rounded] {
            let most = SprueHolderInput.maximumPadColumns(faceWidth: SprueHolderInput.width(forSections: sections), spacing: 2.5)
            for columns in 1...most {
                let v = Self.sections(sections, style) { $0.padColumns = columns }.validated()
                let jaw = JawDesign(v)
                let cells = jaw.padCells
                let xs = Set(cells.map(\.x.lower)).sorted()
                #expect(xs.count == columns && cells.count == columns * v.padRows, "\(sections) \(style) \(columns)")
                #expect(abs(xs[0]) < 1e-6 && abs(cells.map(\.x.upper).max()! - v.width) < 1e-6, "\(sections) \(columns)")
                #expect(cells.allSatisfy { abs($0.x.length - v.padWidth) < 1e-6 })
                for (a, b) in zip(xs, xs.dropFirst()) { #expect(abs(b - a - v.padWidth - v.grooveWidth) < 1e-9) }
                // So the face has no margin at either end
                let block = jaw.padBlock!
                #expect(abs(block.x.lower) < 1e-6 && abs(v.width - block.x.upper) < 1e-6)
            }
        }
    }

    // MARK: The column limits

    @Test func `the most columns keep the pads at least 2 mm wide at each page width`() {
        let d = SprueHolderInput.defaults
        let widths = SprueHolderLimits.springSections.map(SprueHolderInput.width(forSections:))
        #expect(widths == [47.35, 65.9, 85])
        #expect(widths.map { SprueHolderInput.maximumPadColumns(faceWidth: $0, spacing: d.grooveWidth) } == [11, 15, 19])
        #expect(widths.map { SprueHolderInput.maximumPadColumns(faceWidth: $0, spacing: 0.4) } == [19, 24, 24])
        for (sections, width) in zip(SprueHolderLimits.springSections, widths) {
            for groove in [0.4, 1.0, 2.5, 3.0] {
                let most = SprueHolderInput.maximumPadColumns(faceWidth: width, spacing: groove)
                let v = Self.sections(sections) { $0.grooveWidth = groove; $0.padColumns = 24 }.validated()
                #expect(v.width == width && v.padColumns == most, "\(width) \(groove)")
                #expect(v.padWidth >= 2 - 1e-9)
                // One more column would make the pads narrower than 2 mm, unless the limit stops it
                if most < 24 {
                    #expect(SprueHolderInput.padWidth(faceWidth: width, columns: most + 1, spacing: groove) < 2, "\(width) \(groove)")
                }
            }
        }
    }

    @Test func `validated lowers the columns on a narrow face or with wide grooves and never raises them`() {
        for width in [40.0, 47.35, 65.9, 85, 160] {
            for groove in [0.4, 1.0, 2.5, 3.0] {
                for asked in [-3, 0, 1, 6, 11, 19, 24, 99] {
                    let v = Self.input { $0.width = width; $0.grooveWidth = groove; $0.padColumns = asked }.validated()
                    let most = SprueHolderInput.maximumPadColumns(faceWidth: v.width, spacing: v.grooveWidth)
                    let name = "width \(width) groove \(groove) asked \(asked)"
                    #expect(v.padColumns == min(max(asked, 1), 24, most), "\(name): \(v.padColumns)")
                    #expect(v.padColumns <= max(asked, 1) && v.padWidth >= 2 - 1e-9, "\(name)")
                    #expect(String(reflecting: v.validated()) == String(reflecting: v), "\(name)")
                }
            }
        }
        // The narrowest base with the widest grooves: (40 + 3) / (2 + 3) = 8.6, so 8 columns. The
        // width of 2 arms per half is raised to fit their slots, so the arms per half go to 1 first.
        let narrow = Self.input { $0.width = 40; $0.armsPerHalf = 2; $0.grooveWidth = 3; $0.padColumns = 24 }.validated()
        #expect(narrow.padColumns == SprueHolderInput.maximumPadColumns(faceWidth: narrow.width, spacing: 3) && narrow.padWidth >= 2)
        #expect(SprueHolderInput.maximumPadColumns(faceWidth: 40, spacing: 3) == 8)
        #expect(SprueHolderInput.maximumPadColumns(faceWidth: 160, spacing: 0.4) == 24)
    }

    @Test func `the columns are monotone: more asked never gives fewer, and more columns make narrower pads`() {
        for sections in SprueHolderLimits.springSections {
            for groove in [0.4, 2.5, 3.0] {
                var previous = (columns: 0, width: Double.infinity, slope: 90.0)
                for asked in 1...24 {
                    let v = Self.sections(sections) { $0.grooveWidth = groove; $0.padColumns = asked; $0.padSlope = .degrees45 }.validated()
                    #expect(v.padColumns >= previous.columns, "\(sections) \(groove) \(asked)")
                    if v.padColumns > previous.columns { #expect(v.padWidth < previous.width) }
                    // Narrower pads never keep a steeper slope
                    #expect(v.padSlope.degrees <= previous.slope)
                    previous = (v.padColumns, v.padWidth, v.padSlope.degrees)
                }
            }
            // Wider grooves never allow more columns
            let most = [0.4, 1, 1.5, 2, 2.5, 3].map { SprueHolderInput.maximumPadColumns(faceWidth: SprueHolderInput.width(forSections: sections), spacing: $0) }
            #expect(zip(most, most.dropFirst()).allSatisfy { $0 >= $1 })
        }
    }

    @Test func `the pad cap lowers the rows first and keeps every column`() {
        for sections in SprueHolderLimits.springSections {
            for columns in 1...24 {
                for rows in 1...6 {
                    let v = Self.sections(sections) { $0.grooveWidth = 0.4; $0.padLength = 2; $0.padColumns = columns; $0.padRows = rows }.validated()
                    let name = "\(sections) sections, \(columns) columns, \(rows) rows"
                    #expect(v.padColumns == min(columns, SprueHolderInput.maximumPadColumns(faceWidth: v.width, spacing: 0.4)), "\(name)")
                    #expect(v.padColumns * v.padRows <= 120 && v.padRows <= rows, "\(name)")
                    if v.padRows < rows { #expect(v.padColumns * (v.padRows + 1) > 120, "\(name)") }
                    #expect(JawDesign(v).padCells.count == v.padColumns * v.padRows, "\(name)")
                }
            }
        }
    }

    // MARK: The geometry matrix

    @Test(arguments: [2, 3, 4])
    func `every column count, row count, style and slope makes a sound face`(sections: Int) {
        let most = SprueHolderInput.maximumPadColumns(faceWidth: SprueHolderInput.width(forSections: sections), spacing: 2.5)
        for style in [PadStyle.square, .rounded] {
            for slope in PadSlope.allCases {
                for columns in 1...most {
                    for rows in 1...6 {
                        let asked = Self.sections(sections, style) { $0.padColumns = columns; $0.padRows = rows; $0.padSlope = slope }
                        let v = asked.validated()
                        let name = "\(sections) sections \(style) \(slope) \(columns) columns \(rows) rows"
                        #expect(v.padColumns == columns && v.padRows <= rows && v.padSlope.degrees <= slope.degrees, "\(name)")
                        #expect(String(reflecting: v.validated()) == String(reflecting: v), "\(name)")
                        let jaw = JawDesign(v), layout = jaw.layout
                        let cells = jaw.padCells
                        // Face bounds: every cell on the bar, the outer columns on its ends
                        #expect(cells.allSatisfy { $0.x.lower >= -1e-9 && $0.x.upper <= v.width + 1e-9
                            && $0.z.lower >= jaw.barZ.lower - 1e-9 && $0.z.upper <= jaw.barZ.upper + 1e-9 }, "\(name)")
                        #expect(abs(cells.map(\.x.lower).min()!) < 1e-6 && abs(cells.map(\.x.upper).max()! - v.width) < 1e-6, "\(name)")
                        // No overlaps: neighbour columns and rows are a groove width apart
                        let xs = Set(cells.map(\.x.lower)).sorted(), zs = Set(cells.map(\.z.lower)).sorted()
                        #expect(xs.count == columns && zs.count == v.padRows, "\(name)")
                        #expect(zip(xs, xs.dropFirst()).allSatisfy { abs($1 - $0 - v.padWidth - v.grooveWidth) < 1e-9 }, "\(name)")
                        #expect(zip(zs, zs.dropFirst()).allSatisfy { abs($1 - $0 - v.padLength - v.grooveWidth) < 1e-9 }, "\(name)")
                        // Pad tops of at least 0.4 mm: the uncut pads by the slope rule, the corner pads kept by theirs
                        for pad in jaw.keptPads {
                            if jaw.isInsideCorners(pad.bounds) {
                                let top = min(pad.bounds.x.length, pad.bounds.z.length) - 2 * jaw.inset(height: pad.height)
                                #expect(top >= 0.4 - 1e-9, "\(name): \(pad.bounds) top \(top)")
                            } else {
                                #expect(jaw.topHoldsMinimumDisk(pad), "\(name)")
                            }
                        }
                        // The jaw height: the 8 mm floor and the 32 mm cap
                        #expect(v.jawHeight >= 8 && v.jawHeight <= 32 && abs(v.jawHeight - v.jawHeight(forRows: v.padRows)) < 1e-12, "\(name)")
                        if v.padRows < rows { #expect(v.neededJawHeight(forRows: v.padRows + 1) > 32 || v.padCount(forRows: v.padRows + 1) > 120, "\(name)") }
                        // The pad stop: the jaw bar overlaps the pad front by at least 3 mm in Z, and the layout is sound
                        #expect(min(layout.crestZ, layout.jawTopZ) - layout.jawBottomZ >= 3, "\(name)")
                        #expect(layout.isFeasible, "\(name): \(layout.failedChecks)")
                    }
                }
            }
        }
    }

    @Test(arguments: [(2, PadStyle.square, PadSlope.degrees0, 1), (2, .rounded, .degrees45, 11), (4, .square, .degrees30, 19),
                      (4, .rounded, .degrees15, 3), (3, .rounded, .degrees0, 15)])
    func `the built face has one solid pad per kept pad inside the face bounds`(_ sections: Int, _ style: PadStyle, _ slope: PadSlope,
                                                                             _ columns: Int) async throws {
        let v = Self.sections(sections, style) { $0.padColumns = columns; $0.padRows = 3; $0.padSlope = slope }.validated()
        let jaw = JawDesign(v)
        let pads = try await PadStyleTests.pads(jaw)
        #expect(pads.count == jaw.keptPads.count, "\(sections) \(style) \(slope) \(columns): \(pads.count)")
        let face = try await measure(jaw.face())
        let bounds = try #require(face.bounds)
        #expect(bounds.minimum.x >= -1e-6 && bounds.maximum.x <= v.width + 1e-6)
        #expect(bounds.minimum.z >= jaw.barZ.lower - 1e-6 && bounds.maximum.z <= jaw.barZ.upper + 1e-6)
        #expect(try await solidVolumes(jaw.face()).count == 1)
    }

    // MARK: The pad shapes with the derived width

    @Test func `a rounded pad has round ends of half its smallest dimension with the derived width`() {
        for (columns, length) in [(1, 4.55), (6, 4.55), (11, 4.55), (6, 9.0)] {
            let v = Self.input(.rounded) { $0.padColumns = columns; $0.padLength = length; $0.padHeightStep = 0 }.validated()
            let jaw = JawDesign(v)
            for pad in jaw.allPads {
                #expect(abs(pad.radius - min(v.padWidth, v.padLength) / 2) < 1e-9, "\(columns) \(length)")
            }
        }
        // 11 columns at the defaults: pads 2.03 mm wide, so the round ends are the width's
        let narrow = JawDesign(Self.input(.rounded) { $0.padColumns = 11 })
        #expect(SVG.num(narrow.allPads[0].radius) == "1.02" && abs(narrow.allPads[0].radius - narrow.layout.input.padWidth / 2) < 1e-12)
        // One column: pads as wide as the jaw, so the round ends are half the length
        let wide = JawDesign(Self.input(.rounded) { $0.padColumns = 1 })
        #expect(abs(wide.allPads[0].radius - 4.55 / 2) < 1e-12)
    }

    @Test func `square pads at 0 degrees are cut into the layer and at 45 degrees narrow by their height`() async throws {
        // At 0 degrees and one row height the face is the grooves cut into the layer, the same solid as the pad builder
        let flat = JawDesign(Self.input(.square) { $0.padHeightStep = 0; $0.padColumns = 8 })
        #expect(flat.droppedPadCount == 0 && flat.padInset == 0)
        #expect(abs(try await measure(flat.groovedFace()).volume - (try await measure(flat.padFace()).volume)) < 1e-6)
        // At 45 degrees the 1 mm pads keep a top 2 mm narrower than their base
        let steep = JawDesign(Self.input(.square) { $0.padHeightStep = 0; $0.padSlope = .degrees45 })
        let v = steep.layout.input
        #expect(v.padSlope == .degrees45 && abs(steep.padInset - 1) < 1e-12)
        #expect(steep.smallestPadDimension - 2 * steep.padInset >= 0.4)
        let cell = try #require(steep.padCells.first { $0.x.lower > 1 && $0.z.lower == steep.barZ.lower })
        let face = steep.face()
        let y = -0.005, z = cell.z.center
        #expect(try await PadStyleTests.probe(face, x: cell.x.lower + 1.03, y: y, z: z) > 0.9e-6)
        #expect(try await PadStyleTests.probe(face, x: cell.x.lower + 0.96, y: y, z: z) < 1e-12)
        // The base of the pad is its whole cell
        #expect(try await PadStyleTests.probe(face, x: cell.x.lower + 0.05, y: -steep.padHeight + 0.005, z: z) > 0.9e-6)
    }

    // MARK: Circular

    @Test func `the Circular pads do not use the columns`() {
        for arrangement in PadArrangement.allCases {
            let base = JawDesign(Self.input(.circular) { $0.padArrangement = arrangement })
            for columns in [1, 3, 11, 24] {
                let other = JawDesign(Self.input(.circular) { $0.padArrangement = arrangement; $0.padColumns = columns })
                #expect(other.padCircleCenters.map(\.x) == base.padCircleCenters.map(\.x), "\(arrangement) \(columns)")
                #expect(other.padCircleCenters.map(\.y) == base.padCircleCenters.map(\.y) && other.layout.input.jawHeight == base.layout.input.jawHeight)
            }
        }
    }
}
