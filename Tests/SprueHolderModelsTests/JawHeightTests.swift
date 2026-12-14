import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The jaw height follows the pads. `validated()` derives it from the pad rows, the pad size, the
/// groove width and the Z clearance (`SprueHolderInput.jawHeight(forRows:)`): Square and Rounded
/// rows are stacked with no margin, Circular rows keep half a groove width above and below
/// (`PadLayout.minimumFaceHeight(forRows:...)`). Below the jaw height minimum the jaw is 8 mm with
/// the rows centered on it; rows that would make it taller than 32 mm are lowered to the most that
/// fit.
struct JawHeightTests {
    static func input(_ style: PadStyle = .square, _ arrangement: PadArrangement = .square,
                      _ change: (inout SprueHolderInput) -> Void = { _ in }) -> SprueHolderInput {
        var v = SprueHolderInput.defaults
        v.padStyle = style
        v.padArrangement = arrangement
        change(&v)
        return v
    }

    /// The pad counts of each row of a jaw, from the bottom.
    static func rows(_ jaw: JawDesign) -> [Int] {
        let zs = jaw.layout.input.padStyle == .circular ? jaw.padCircleCenters.map(\.y) : jaw.padCells.map(\.z.center)
        return Dictionary(grouping: zs) { ($0 * 1e6).rounded() }.sorted { $0.key < $1.key }.map(\.value.count)
    }

    /// The styles with the arrangements they read.
    static let styles: [(PadStyle, PadArrangement)] = [(.square, .square), (.rounded, .square), (.circular, .square), (.circular, .diamond)]

    /// The jaw height of a face height and Z clearance, raised to the next 0.01 mm.
    static func rounded(_ face: Double, _ z: Double) -> Double { ((face + z) * 100 - 1e-6).rounded(.up) / 100 }

    // MARK: Defaults

    @Test func `the default jaw is 12 mm: two rows of 4.55 mm pads with a 2.5 mm groove and the Z clearance`() {
        let d = SprueHolderInput.defaults
        #expect(d.padRows == 2 && d.padColumns == 6 && d.padLength == 4.55 && d.grooveWidth == 2.5)
        #expect(d.jawHeight == 12 && d.neededJawHeight(forRows: 2) == 12 && d.jawHeight(forRows: 2) == 12)
        #expect(d.validated().jawHeight == 12)
        // Field by field the defaults are their own validation
        #expect(String(reflecting: d.validated()) == String(reflecting: d))
        for style in [PadStyle.square, .rounded] {
            let jaw = JawDesign(Self.input(style))
            #expect(SVG.num(jaw.barZ.length) == "11.6")
            #expect(Self.rows(jaw) == [6, 6], "\(style)")
            // The rows fill the bar from its bottom to its top
            #expect(abs(jaw.padCells.map(\.z.lower).min()! - jaw.barZ.lower) < 1e-9)
            #expect(abs(jaw.padCells.map(\.z.upper).max()! - jaw.barZ.upper) < 1e-9)
        }
    }

    @Test func `the default circular jaws are 15.4 mm on the square grid and 13.21 mm on the diamond`() {
        let square = Self.input(.circular, .square).validated(), diamond = Self.input(.circular, .diamond).validated()
        #expect(abs(square.jawHeight - 15.4) < 1e-9 && abs(diamond.jawHeight - 13.21) < 1e-9)
        #expect(Self.rows(JawDesign(square)) == [6, 6] && Self.rows(JawDesign(diamond)) == [4, 4])
        // The face of two rows: two pitches on the square grid, a pitch and a row step on the diamond
        #expect(abs(square.padFaceHeight(forRows: 2) - 15) < 1e-12)
        #expect(abs(diamond.padFaceHeight(forRows: 2) - (7.5 + 7.5 / 2.0.squareRoot())) < 1e-12)
        // The other fields are the defaults
        for (v, style, arrangement) in [(square, PadStyle.circular, PadArrangement.square), (diamond, .circular, .diamond)] {
            var same = v
            same.jawHeight = SprueHolderInput.defaults.jawHeight
            #expect(String(reflecting: same) == String(reflecting: Self.input(style, arrangement)))
        }
    }

    @Test func `the description shows the derived jaw`() {
        #expect(SprueHolderDesign(Self.input()).description.contains("jaws up to 20 mm"))
        #expect(SprueHolderDesign(Self.input(.circular, .square)).description.contains("jaws up to 23.4 mm"))
        #expect(SprueHolderDesign(Self.input(.circular, .diamond)).description.contains("jaws up to 21.21 mm"))
    }

    // MARK: The rule

    @Test(arguments: [PadStyle.square, .rounded])
    func `square and rounded rows need the rows of the pad length, the grooves between them and the Z clearance`(_ style: PadStyle) {
        for rows in 1...6 {
            for h in [2.0, 4.55, 10, 20] {
                for g in [0.4, 2.5, 3] {
                    for z in [0.15, 0.4, 0.6] {
                        let v = Self.input(style) { $0.padLength = h; $0.grooveWidth = g; $0.zClearance = z }
                        let face = Double(rows) * h + Double(rows - 1) * g
                        #expect(abs(v.padFaceHeight(forRows: rows) - face) < 1e-9)
                        #expect(abs(v.neededJawHeight(forRows: rows) - Self.rounded(face, z)) < 1e-9, "\(rows) \(h) \(g) \(z)")
                        #expect(v.neededJawHeight(forRows: rows) >= face + z - 1e-9 && v.neededJawHeight(forRows: rows) < face + z + 0.01)
                    }
                }
            }
        }
        // 1, 3 and 6 rows of the default pads
        #expect(Self.input(style) { $0.padRows = 1 }.validated().jawHeight == 8)
        #expect(abs(Self.input(style) { $0.padRows = 3 }.validated().jawHeight - 19.05) < 1e-9)
        let six = Self.input(style) { $0.padRows = 6 }.validated()
        #expect(six.padRows == 4 && abs(six.jawHeight - 26.1) < 1e-9)
    }

    @Test(arguments: [PadArrangement.square, .diamond])
    func `circular rows need the face of the pad layout and the Z clearance`(_ arrangement: PadArrangement) {
        for rows in 1...6 {
            for d in [2.0, 5, 12] {
                for g in [0.4, 2.5, 3] {
                    let v = Self.input(.circular, arrangement) { $0.padDiameter = d; $0.grooveWidth = g }
                    let face = PadLayout.minimumFaceHeight(forRows: rows, diameter: d, spacing: g, arrangement: arrangement)
                    #expect(abs(v.padFaceHeight(forRows: rows) - face) < 1e-12)
                    #expect(abs(v.neededJawHeight(forRows: rows) - Self.rounded(face, v.zClearance)) < 1e-9)
                }
            }
        }
        // The circular height is exactly the derived one, not a minimum above a requested height
        for requested in [8.0, 12, 20, 32] {
            let v = Self.input(.circular, arrangement) { $0.jawHeight = requested }.validated()
            #expect(abs(v.jawHeight - (arrangement == .square ? 15.4 : 13.21)) < 1e-9, "\(requested)")
        }
    }

    @Test(arguments: styles)
    func `a requested jaw height is replaced by the derived one`(_ style: PadStyle, _ arrangement: PadArrangement) {
        let derived = Self.input(style, arrangement).validated().jawHeight
        for requested in [0.0, 8, 12, 20, 32, 40] {
            #expect(Self.input(style, arrangement) { $0.jawHeight = requested }.validated().jawHeight == derived, "\(style) \(requested)")
        }
    }

    // MARK: The limits

    @Test(arguments: styles)
    func `a jaw lower than 8 mm is 8 mm with the rows centered on the bar`(_ style: PadStyle, _ arrangement: PadArrangement) {
        let v = Self.input(style, arrangement) { $0.padRows = 1; $0.padLength = 2; $0.padDiameter = 2; $0.grooveWidth = 0.4 }.validated()
        #expect(v.neededJawHeight(forRows: 1) < 8 && v.jawHeight == 8 && v.padRows == 1)
        let jaw = JawDesign(v)
        #expect(Self.rows(jaw).count == 1, "\(style) \(arrangement)")
        let bar = jaw.barZ
        if style == .circular {
            let r = v.padDiameter / 2
            let ys = jaw.padCircleCenters.map(\.y)
            #expect(abs((ys.min()! - r - bar.lower) - (bar.upper - ys.max()! - r)) < 1e-9)
        } else {
            let cells = jaw.padCells
            #expect(abs((cells.map(\.z.lower).min()! - bar.lower) - (bar.upper - cells.map(\.z.upper).max()!)) < 1e-9)
            #expect(abs(cells.map(\.z.lower).min()! - bar.lower - (7.6 - 2) / 2) < 1e-9)
        }
        // The default pads in one row: a 7.6 mm bar with 1.525 mm above and below the 4.55 mm row
        if style != .circular {
            let one = JawDesign(Self.input(style) { $0.padRows = 1 })
            #expect(abs(one.padCells[0].z.lower - one.barZ.lower - 1.525) < 1e-9 && one.padCells.count == 6)
        }
    }

    @Test(arguments: styles)
    func `rows that would make the jaw taller than 32 mm are lowered to the most that fit`(_ style: PadStyle, _ arrangement: PadArrangement) {
        for size in [2.0, 4.55, 8, 12, 20] {
            for g in [0.4, 2.5, 3] {
                let asked = Self.input(style, arrangement) { $0.padRows = 6; $0.padLength = size; $0.padDiameter = min(size, 12); $0.grooveWidth = g }
                let v = asked.validated()
                let name = "\(style) \(arrangement) \(size) \(g)"
                #expect(v.padRows >= 1 && v.jawHeight <= 32 + 1e-9, "\(name)")
                // The most rows that fit: one more would be taller than 32 mm
                let most = (1...6).last { v.neededJawHeight(forRows: $0) <= 32 + 1e-9 } ?? 1
                #expect(v.padRows == most, "\(name)")
                if v.padRows < 6 { #expect(v.neededJawHeight(forRows: v.padRows + 1) > 32, "\(name)") }
                #expect(Self.rows(JawDesign(v)).count == v.padRows, "\(name)")
            }
        }
        // The largest pads of the page fit one row below 32 mm
        let largest = Self.input(style, arrangement) {
            $0.padLength = SprueHolderLimits.padLength.upperBound
            $0.padDiameter = SprueHolderLimits.padDiameter.upperBound
            $0.grooveWidth = SprueHolderLimits.grooveWidth.upperBound
            $0.zClearance = SprueHolderLimits.zClearance.upperBound
        }
        #expect(largest.neededJawHeight(forRows: 1) <= 32)
        #expect(largest.validated().padRows >= 1)
    }

    // MARK: The pad count

    /// The narrowest pads 0.4 mm apart in 6 rows, on a base of `sections` spring sections.
    static func many(_ style: PadStyle, _ arrangement: PadArrangement = .square, sections: Int, rows: Int = 6) -> SprueHolderInput {
        input(style, arrangement) {
            $0.armsPerHalf = sections
            $0.width = SprueHolderInput.width(forSections: sections)
            $0.padRows = rows; $0.padColumns = 24; $0.padLength = 2; $0.padDiameter = 2; $0.grooveWidth = 0.4
        }
    }

    @Test(arguments: styles)
    func `the rows are lowered to keep at most 120 pads, never raised, and validation stays idempotent`(_ style: PadStyle, _ arrangement: PadArrangement) {
        #expect(SprueHolderLimits.maximumPads == 120)
        for sections in SprueHolderLimits.springSections {
            for rows in 1...6 {
                let asked = Self.many(style, arrangement, sections: sections, rows: rows)
                let v = asked.validated()
                let name = "\(style) \(arrangement) \(sections) sections, \(rows) rows"
                let jaw = JawDesign(v)
                let count = style == .circular ? jaw.padCircleCenters.count : jaw.padCells.count
                #expect(count == v.padCount(forRows: v.padRows) && count <= 120, "\(name): \(count)")
                #expect(v.padRows <= rows, "\(name)")
                // The most rows that keep the count: one more would pass it
                if v.padRows < rows { #expect(v.padCount(forRows: v.padRows + 1) > 120, "\(name)") }
                #expect(String(reflecting: v.validated()) == String(reflecting: v), "\(name)")
            }
        }
    }

    @Test func `the cap keeps the defaults and the default width, and gives the widest page base 5 rows of 24 columns`() {
        // 6 x 2 at the defaults
        #expect(SprueHolderInput.defaults.padCount(forRows: 2) == 12 && SprueHolderInput.defaults.validated().padRows == 2)
        // 24 columns asked on 47.35 mm with 0.4 mm grooves are lowered to 19, which keep 6 rows, 114 pads
        for style in [PadStyle.square, .rounded] {
            let wide = Self.many(style, sections: 2).validated()
            #expect(wide.width == 47.35 && wide.padColumns == 19 && wide.padRows == 6 && wide.padCount(forRows: 6) == 114, "\(style)")
            // The 24 columns on the widest base of the release page, 85 mm, keep 5 rows, 120 pads
            let widest = Self.many(style, sections: 4).validated()
            #expect(widest.width == 85 && widest.padColumns == 24 && widest.padRows == 5 && widest.padCount(forRows: 5) == 120, "\(style)")
            #expect(widest.padCount(forRows: 6) == 144)
            // 20 columns keep 6 rows, 21 keep 5
            for (columns, rows) in [(20, 6), (21, 5)] {
                var asked = Self.many(style, sections: 4)
                asked.padColumns = columns
                #expect(asked.validated().padRows == rows, "\(style) \(columns)")
            }
        }
        // Circular: the circles of the layout, 2 mm pads on 85 mm
        let square = Self.many(.circular, sections: 4).validated(), diamond = Self.many(.circular, .diamond, sections: 4).validated()
        #expect(square.padRows == 3 && square.padCount(forRows: 3) == 105)
        #expect(diamond.padCount(forRows: diamond.padRows) <= 120 && diamond.padCount(forRows: diamond.padRows + 1) > 120)
    }

    // MARK: Over the inputs

    @Test(arguments: styles)
    func `the rule holds over the rows and pad sizes, monotone and idempotent`(_ style: PadStyle, _ arrangement: PadArrangement) {
        for g in [0.4, 2.5, 3] {
            for z in [0.15, 0.6] {
                for size in [2.0, 4.55, 9, 20] {
                    var previous = 0.0
                    for rows in 1...6 {
                        let v = Self.input(style, arrangement) {
                            $0.padRows = rows; $0.padLength = size; $0.padColumns = Self.columns(for: size); $0.padDiameter = min(size, 12)
                            $0.grooveWidth = g; $0.zClearance = z
                        }.validated()
                        let name = "\(style) \(arrangement) rows \(rows) size \(size) g \(g) z \(z)"
                        #expect(v.jawHeight >= 8 && v.jawHeight <= 32, "\(name)")
                        #expect(v.padRows <= rows, "\(name)")
                        #expect(abs(v.jawHeight - v.jawHeight(forRows: v.padRows)) < 1e-12, "\(name)")
                        // The face holds the rows of the validated input
                        #expect(Self.rows(JawDesign(v)).count == v.padRows, "\(name)")
                        // Monotone in the rows asked for
                        #expect(v.jawHeight >= previous - 1e-12, "\(name)")
                        previous = v.jawHeight
                        #expect(String(reflecting: v.validated()) == String(reflecting: v), "\(name)")
                        // The pad stop and the feasibility rules hold on these jaws
                        let layout = SprueHolderLayout(v)
                        #expect(min(layout.crestZ, layout.jawTopZ) - layout.jawBottomZ >= 3, "\(name)")
                        #expect(layout.isFeasible, "\(name): \(layout.failedChecks)")
                    }
                }
            }
        }
    }

    /// While the rows are kept, a larger pad or groove makes a taller jaw; where a row is cut to
    /// stay below 32 mm the jaw gets lower, and the rows never come back for a larger size.
    @Test(arguments: styles)
    func `the jaw height grows with the pad size and the groove width while the rows are kept`(_ style: PadStyle, _ arrangement: PadArrangement) {
        func check(_ inputs: [SprueHolderInput], _ name: String) {
            let v = inputs.map { $0.validated() }
            for (a, b) in zip(v, v.dropFirst()) {
                #expect(b.padRows <= a.padRows, "\(name)")
                if b.padRows == a.padRows { #expect(b.jawHeight >= a.jawHeight - 1e-12, "\(name)") }
            }
        }
        for rows in 1...6 {
            let sizes = style == .circular ? stride(from: 2.0, through: 12, by: 0.5).map { $0 } : stride(from: 2.0, through: 20, by: 1).map { $0 }
            check(sizes.map { size in Self.input(style, arrangement) { $0.padRows = rows; $0.padLength = size; $0.padDiameter = size } },
                  "\(style) \(rows) by size")
            check([0.4, 1, 1.5, 2.5, 3].map { g in Self.input(style, arrangement) { $0.padRows = rows; $0.grooveWidth = g } },
                  "\(style) \(rows) by groove")
        }
    }

    @Test(arguments: styles)
    func `every slope keeps at least 0.4 mm on top of the smallest pad over the derived jaws`(_ style: PadStyle, _ arrangement: PadArrangement) {
        for slope in PadSlope.allCases {
            for size in [2.0, 2.5, 3, 4.55, 8] {
                for depth in [0.2, 1, 1.5] {
                    for rows in [1, 2, 6] {
                        let v = Self.input(style, arrangement) {
                            $0.padSlope = slope; $0.padColumns = Self.columns(for: size); $0.padLength = size + 1; $0.padDiameter = size
                            $0.padHeight = depth; $0.padRows = rows
                        }.validated()
                        let jaw = JawDesign(v)
                        let top = jaw.smallestPadDimension - 2 * jaw.padInset
                        #expect(v.padSlope == .degrees0 || top >= 0.4 - 1e-9, "\(style) \(slope) \(size) \(depth) \(rows)")
                        #expect(v.padSlope.degrees <= slope.degrees)
                        #expect(abs(jaw.smallestPadDimension - (style == .circular ? size : min(v.padWidth, size + 1))) < 1e-9)
                    }
                }
            }
        }
    }

    /// The pad columns whose derived width at the default jaw and the default groove is nearest
    /// `size`, so the sweeps above cover narrow and wide pads.
    static func columns(for size: Double) -> Int {
        let d = SprueHolderInput.defaults
        return clamp(Int(((d.width + d.grooveWidth) / (size + d.grooveWidth)).rounded()), SprueHolderLimits.padColumns)
    }

    @Test func `the pad sizes are held to their limits and to the width`() {
        let v = Self.input { $0.padColumns = 30; $0.padLength = 30; $0.padDiameter = 30; $0.padRows = 9 }.validated()
        #expect(v.padColumns == 11 && v.padWidth >= 2 && v.padLength == 20 && v.padDiameter == 12)
        let w = Self.input { $0.padColumns = 0; $0.padLength = 1; $0.padDiameter = 1; $0.padRows = 0 }.validated()
        #expect(w.padColumns == 1 && w.padWidth == w.width && w.padLength == 2 && w.padDiameter == 2 && w.padRows == 1)
        #expect(SprueHolderLimits.padRows == 1...6 && SprueHolderLimits.padColumns == 1...24 && SprueHolderLimits.padLength == 2...20)
        #expect(SprueHolderLimits.jawHeight == 8...32)
        // At least one pad fits across the narrowest base
        let narrow = Self.input { $0.width = 40; $0.padColumns = 24; $0.padDiameter = 12; $0.grooveWidth = 3 }.validated()
        #expect(narrow.padColumns == SprueHolderInput.maximumPadColumns(faceWidth: narrow.width, spacing: 3) && narrow.padWidth >= 2 && narrow.padDiameter + narrow.grooveWidth <= narrow.width)
        #expect(!JawDesign(narrow).padCells.isEmpty)
    }
}

extension JawHeightTests {
    static let viewing: [(PadStyle, PadArrangement, Int)] = styles.flatMap { s in [1, 2, 3].map { (s.0, s.1, $0) } }

    /// Writes the jaw of each style and arrangement at 1, 2 and 3 pad rows in print orientation as
    /// 3MF files for the viewer when `SPRUE_RENDER_DIR` is set.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil), arguments: viewing)
    func `write the jaws of each row count for viewing`(_ style: PadStyle, _ arrangement: PadArrangement, _ rows: Int) async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        let jaw = JawDesign(Self.input(style, arrangement) { $0.padRows = rows })
        let name = "jaw \(style.rawValue) \(arrangement.rawValue) rows \(rows)"
        try await ModelFileGenerator.build(named: name) {
            jaw.printOrientation(jaw.backbone()).inPart(name: "Backbone", color: .lightGray)
            jaw.printOrientation(jaw.face()).inPart(name: "Face", color: .crimson)
        }
        .write(to: directory.appending(path: "\(name).3mf"))
    }
}
