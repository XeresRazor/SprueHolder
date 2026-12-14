import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The jaw code engraved into the back face of the jaw: its text from the validated settings, its
/// fields by position, the rules that fit it to the bar, and the engraving on the backbone.
struct JawCodeTests {
    /// The defaults with the pads changed.
    static func input(_ change: (inout SprueHolderInput) -> Void = { _ in }) -> SprueHolderInput {
        var input = SprueHolderInput.defaults
        change(&input)
        return input
    }

    static func code(_ change: (inout SprueHolderInput) -> Void = { _ in }) -> String {
        JawCode.text(for: input(change))
    }

    /// The width per mm of letter height of a text in the code font, from its measured outline.
    static func aspect(_ text: String) async throws -> Double {
        let box = try #require(try await ModelFileGenerator.evaluate { e in await e.bounds(of: JawDesign.codeOutline(text)) })
        return box.size.x / box.size.y
    }

    /// The area of a 2D geometry.
    static func area(_ geometry: any Geometry2D) async throws -> Double {
        try await ModelFileGenerator.evaluate { e in await e.measurements(of: geometry).area }
    }

    static func bounds2D(_ geometry: any Geometry2D) async throws -> BoundingBox2D? {
        try await ModelFileGenerator.evaluate { e in await e.bounds(of: geometry) }
    }

    // MARK: Text

    @Test func `the codes of the default jaw and the three styles`() {
        #expect(Self.code() == "S6x2H10S0")
        #expect(Self.code { $0.padSlope = .degrees15 } == "S6x2H10S15")
        #expect(Self.code {
            $0.padStyle = .rounded; $0.padColumns = 8; $0.padRows = 3; $0.padHeight = 1.2; $0.padSlope = .degrees15
        } == "R8x3H12S15")
        #expect(Self.code {
            $0.padStyle = .circular; $0.padArrangement = .square; $0.padDiameter = 5; $0.padRows = 2; $0.padSlope = .degrees30
        } == "C5x2H10S30")
        #expect(Self.code {
            $0.padStyle = .circular; $0.padArrangement = .diamond; $0.padDiameter = 4.5; $0.padRows = 3
            $0.padHeight = 1.2; $0.padSlope = .degrees45
        } == "D4.5x3H12S45")
        // The jaw carries the code of its settings
        #expect(JawDesign(SprueHolderInput.defaults).code == "S6x2H10S0")
    }

    @Test func `the code is built from the validated settings`() {
        // Rows above the range are lowered to 6, columns above what fits the width are lowered
        let rows = Self.code { $0.padRows = 9 }
        #expect(rows == "S6x\(Self.input { $0.padRows = 9 }.validated().padRows)H10S0")
        #expect(Self.input { $0.padRows = 9 }.validated().padRows < 9)
        let columns = Self.input { $0.padColumns = 24 }.validated().padColumns
        #expect(columns < 24)
        #expect(Self.code { $0.padColumns = 24 } == "S\(columns)x2H10S0")
        // Pads 2 mm long and 1.5 mm high keep at most 15 degrees: the code has the slope as built
        let steep = Self.input { $0.padLength = 2; $0.padHeight = 1.5; $0.padSlope = .degrees45 }
        #expect(steep.validated().padSlope == .degrees15)
        #expect(JawCode.text(for: steep).hasSuffix("H15S15"))
    }

    @Test func `the height is in tenths of a mm and the diameter has at most one decimal, rounded half up`() {
        #expect(Self.code { $0.padHeight = 0.8 } == "S6x2H8S0")
        #expect(Self.code { $0.padHeight = 1.2 } == "S6x2H12S0")
        #expect(Self.code { $0.padHeight = 1.25 } == "S6x2H13S0")
        #expect(JawCode.tenths(1.0) == 10 && JawCode.tenths(1.25) == 13 && JawCode.tenths(1.15) == 12)
        #expect(JawCode.tenths(1.24) == 12 && JawCode.tenths(0.2) == 2 && JawCode.tenths(1.5) == 15)
        #expect(JawCode.tenthsText(5) == "5" && JawCode.tenthsText(4.5) == "4.5" && JawCode.tenthsText(12) == "12")
        #expect(JawCode.tenthsText(4.26) == "4.3" && JawCode.tenthsText(4.25) == "4.3" && JawCode.tenthsText(4.96) == "5")
        #expect(Self.code { $0.padStyle = .circular; $0.padDiameter = 4.26 } == "C4.3x2H10S0")
    }

    @Test func `the slot clearance and the pad height step are not part of the code`() {
        let plain = Self.code()
        #expect(Self.code { $0.slotClearance = 0.5 } == plain)
        #expect(Self.code { $0.padHeightStep = 0 } == plain && Self.code { $0.padHeightStep = 0.5 } == plain)
        // Control: a setting of the code changes it
        #expect(Self.code { $0.padRows = 3 } != plain)
    }

    /// The four codes' styles: Square, Rounded, and Circular on each grid.
    static let styles: [(PadStyle, PadArrangement)] = [(.square, .square), (.rounded, .square), (.circular, .square), (.circular, .diamond)]

    /// Every slope and row count of a style, with columns across the range for Square and Rounded
    /// (from 1 to 24, which the 47.35 mm jaw lowers) and diameters across the range for Circular.
    /// A validation takes about 10 ms in a debug build, so the columns and the diameters are a
    /// sample of their ranges, the ends included.
    static func combinations(_ style: PadStyle, _ arrangement: PadArrangement) -> [SprueHolderInput] {
        var result: [SprueHolderInput] = []
        for slope in PadSlope.allCases {
            for rows in SprueHolderLimits.padRows {
                if style == .circular {
                    for diameter in [2.0, 4.5, 5, 8.5, 12] {
                        result.append(input {
                            $0.padStyle = style; $0.padArrangement = arrangement; $0.padSlope = slope
                            $0.padRows = rows; $0.padDiameter = diameter
                        })
                    }
                } else {
                    for columns in [1, 2, 3, 6, 8, 12, 16, 24] {
                        result.append(input { $0.padStyle = style; $0.padSlope = slope; $0.padRows = rows; $0.padColumns = columns })
                    }
                }
            }
        }
        return result
    }

    @Test(arguments: 0..<4)
    func `the code of every combination is stable under validation and reads back by position`(_ index: Int) {
        let (style, arrangement) = Self.styles[index]
        for input in Self.combinations(style, arrangement) {
            let code = JawCode.text(for: input)
            let v = input.validated()
            #expect(code == JawCode.text(for: v), "\(code)")
            // The fields, in their fixed order, give back the validated values
            guard let fields = JawCode.fields(from: code) else {
                Issue.record("\(code) does not parse")
                continue
            }
            let style: Character = switch v.padStyle {
            case .square: "S"
            case .rounded: "R"
            case .circular: v.padArrangement == .square ? "C" : "D"
            }
            #expect(fields.style == style && fields.rows == v.padRows, "\(code)")
            #expect(fields.heightTenths == JawCode.tenths(v.padHeight) && fields.slope == Int(v.padSlope.degrees), "\(code)")
            if v.padStyle == .circular {
                #expect(fields.columns == nil && fields.diameter.map { abs($0 - v.padDiameter) < 0.05 + 1e-9 } == true, "\(code)")
            } else {
                #expect(fields.diameter == nil && fields.columns == v.padColumns, "\(code)")
            }
            // No spaces and no letters but the field markers
            #expect(!code.contains(" ") && code.filter(\.isLetter).count == 4, "\(code)")
        }
    }

    @Test func `the fields are style, grid, height and slope, in that order`() throws {
        let square = try #require(JawCode.fields(from: "S6x2H10S15"))
        #expect(square == JawCode.Fields(style: "S", columns: 6, diameter: nil, rows: 2, heightTenths: 10, slope: 15))
        // A Square code has S twice: the style from the left, the slope from the right
        let flat = try #require(JawCode.fields(from: "S6x2H10S0"))
        #expect(flat.style == "S" && flat.slope == 0 && flat.heightTenths == 10)
        #expect(JawCode.fields(from: "R8x3H12S15") == JawCode.Fields(style: "R", columns: 8, diameter: nil, rows: 3, heightTenths: 12, slope: 15))
        #expect(JawCode.fields(from: "C5x2H10S30") == JawCode.Fields(style: "C", columns: nil, diameter: 5, rows: 2, heightTenths: 10, slope: 30))
        #expect(JawCode.fields(from: "D4.5x3H12S45") == JawCode.Fields(style: "D", columns: nil, diameter: 4.5, rows: 3, heightTenths: 12, slope: 45))
        // The tokens are in that order and nothing else: anything out of place does not parse
        for bad in ["", "X6x2H10S0", "S6x2S0H10", "S6x2H10", "S62H10S0", "S6x2H1.0S0", "S6x2HS0", "S6x2H10S", "S 6x2H10S0", "S6c2rH10S0"] {
            #expect(JawCode.fields(from: bad) == nil, "\(bad)")
        }
    }

    // MARK: Fit

    @Test func `the room for the text keeps the margin from the edges and from the rounded corners`() throws {
        // Below the rounding the room is the width less the margins
        #expect(JawCode.availableWidth(height: 3, barWidth: 47.35, barHeight: 12, cornerRadius: 3) == 47.35 - 4)
        // On an 8 mm bar the top of a 3 mm text is 0.5 mm into the rounding of 3 mm: its corner
        // keeps 2 mm from the arc, 1 mm from the arc's center
        let room = try #require(JawCode.availableWidth(height: 3, barWidth: 47.35, barHeight: 8, cornerRadius: 3))
        let left = (47.35 - room) / 2
        let corner = Vector2D(left, 4 + 1.5), arc = Vector2D(3, 8 - 3)
        #expect(abs((corner - arc).magnitude - (3 - 2)) < 1e-9)
        #expect(left > 2)
        // With a large radius, the corner is held further in
        let wide = try #require(JawCode.availableWidth(height: 3, barWidth: 47.35, barHeight: 12, cornerRadius: 10))
        let l = (47.35 - wide) / 2
        #expect(abs((Vector2D(l, 7.5) - Vector2D(10, 2)).magnitude - 8) < 1e-9)
        // A text higher than the bar less both margins has no room
        #expect(JawCode.availableWidth(height: 3, barWidth: 47.35, barHeight: 6.9, cornerRadius: 0) == nil)
        #expect(JawCode.availableWidth(height: 2, barWidth: 47.35, barHeight: 6, cornerRadius: 0) == 43.35)
    }

    static let barWidths = [47.35, 65.9, 85.0]
    static let barHeights = [8.0, 12.0, 20.0]

    @Test func `every real code fits at the full letter height on every jaw width and bar height`() async throws {
        let longest = ["S6x2H10S0", "R24x6H15S45", "D11.5x6H15S45", "D4.5x3H10S30", "C12x6H15S45"]
        for text in longest {
            let aspect = try await Self.aspect(text)
            #expect(aspect > 5 && aspect < 13, "\(text) \(aspect)")
            for width in Self.barWidths {
                for height in Self.barHeights {
                    let fit = JawCode.layout(text: text, barWidth: width, barHeight: height, cornerRadius: 3, aspect: aspect)
                    #expect(fit?.size == 3 && fit?.text == text, "\(text) \(width) \(height)")
                }
            }
        }
    }

    @Test func `a code too wide is scaled down to 2 mm, and is not engraved below that`() async throws {
        // A text 16 mm wide per mm of height: 48 mm at 3 mm
        for height in Self.barHeights {
            let narrow = try #require(JawCode.layout(text: "T", barWidth: 47.35, barHeight: height, cornerRadius: 3, aspect: 16))
            let room = try #require(JawCode.availableWidth(height: narrow.size, barWidth: 47.35, barHeight: height, cornerRadius: 3))
            #expect(narrow.size >= 2 && narrow.size < 3 && narrow.text == "T", "\(height)")
            // The largest height to 0.01 mm: it fits, and 0.01 mm more does not
            #expect(16 * narrow.size <= room + 1e-9)
            let more = JawCode.availableWidth(height: narrow.size + 0.01, barWidth: 47.35, barHeight: height, cornerRadius: 3) ?? 0
            #expect(16 * (narrow.size + 0.01) > more)
            #expect(JawCode.layout(text: "T", barWidth: 65.9, barHeight: height, cornerRadius: 3, aspect: 16)?.size == 3)
            #expect(JawCode.layout(text: "T", barWidth: 85, barHeight: height, cornerRadius: 3, aspect: 16)?.size == 3)
            // 25 per mm is 50 mm at 2 mm: not on the 47.35 mm jaw, at 2 mm or more on the wider ones
            #expect(JawCode.layout(text: "T", barWidth: 47.35, barHeight: height, cornerRadius: 3, aspect: 25) == nil)
            let wider = try #require(JawCode.layout(text: "T", barWidth: 65.9, barHeight: height, cornerRadius: 3, aspect: 25))
            #expect(wider.size >= 2 && wider.size < 3)
            #expect(JawCode.layout(text: "T", barWidth: 85, barHeight: height, cornerRadius: 3, aspect: 25)?.size == 3)
        }
        #expect(abs(JawCode.layout(text: "T", barWidth: 47.35, barHeight: 12, cornerRadius: 3, aspect: 16)!.size - 2.7) < 1e-9)
        // The real long diameter code on narrow bars: scaled on 30 mm, left out on 25 mm
        let text = "D11.5x6H15S45"
        let aspect = try await Self.aspect(text)
        let small = try #require(JawCode.layout(text: text, barWidth: 30, barHeight: 12, cornerRadius: 3, aspect: aspect))
        #expect(small.size > 2 && small.size < 3 && aspect * small.size <= 26 + 1e-9)
        #expect(JawCode.layout(text: text, barWidth: 25, barHeight: 12, cornerRadius: 3, aspect: aspect) == nil)
        // A bar too low for 2 mm and both margins has no code
        #expect(JawCode.layout(text: "S6x2H10S0", barWidth: 85, barHeight: 5.9, cornerRadius: 0, aspect: 9.5) == nil)
        #expect(JawCode.layout(text: "S6x2H10S0", barWidth: 85, barHeight: 6.5, cornerRadius: 0, aspect: 9.5)?.size == 2.5)
    }

    @Test func `the engraving is 0.6 mm deep and leaves at least 1 mm of the backbone`() {
        #expect(JawCode.depth(backboneThickness: 3) == 0.6)
        #expect(abs(JawCode.depth(backboneThickness: 1.5) - 0.5) < 1e-12)
        #expect(JawCode.depth(backboneThickness: 1) <= 0)
        #expect(JawDesign(SprueHolderInput.defaults).codeDepth == 0.6)
        // The thinnest backbone the page allows, 1.5 mm, takes an engraving 0.5 mm deep
        let thin = JawDesign(Self.input { $0.insertThickness = 3; $0.faceLayer = 1.5; $0.tabThickness = 1.5 })
        #expect(abs(thin.layout.backboneThickness - 1.5) < 1e-12 && abs(thin.codeDepth - 0.5) < 1e-12)
    }

    // MARK: Engraving

    static let jaws: [(name: String, input: SprueHolderInput)] = [
        ("Square", input()),
        ("Rounded, 3 rows", input { $0.padStyle = .rounded; $0.padRows = 3 }),
        ("Diamond, 3 rows of 4.5 mm at 30 degrees", input {
            $0.padStyle = .circular; $0.padArrangement = .diamond; $0.padDiameter = 4.5; $0.padRows = 3; $0.padSlope = .degrees30
        }),
    ]

    @Test(arguments: [0, 1, 2])
    func `the engraving removes the text area times the depth from the back of the bar`(_ index: Int) async throws {
        let jaw = JawDesign(Self.jaws[index].input)
        let input = jaw.layout.input
        // The area of the text as placed, from the measurement of its own outline
        let area = try await Self.area(jaw.codeOutline())
        let box = try #require(try await Self.bounds2D(jaw.codeOutline()))
        #expect(area > 0.1 * box.size.x * box.size.y && area < box.size.x * box.size.y)
        // The letters are 3 mm high and the text is centered on the bar
        #expect(abs(box.size.y - 3) < 1e-6)
        #expect(abs(box.center.x - input.width / 2) < 1e-6 && abs(box.center.y - jaw.barZ.center) < 1e-6)
        let engraved = try await measure(jaw.backbone()).volume, plain = try await measure(jaw.backbone(engraved: false)).volume
        let removed = plain - engraved, prism = area * jaw.codeDepth
        #expect(removed >= 0.2 * prism && removed <= prism * (1 + 1e-6), "\(removed) of \(prism)")
    }

    @Test(arguments: [0, 1, 2])
    func `the recess lies inside the back face of the bar, clear of the margins and the corners`(_ index: Int) async throws {
        let jaw = JawDesign(Self.jaws[index].input)
        let input = jaw.layout.input
        let b = try #require(try await measure(jaw.codeRecess()).bounds)
        let m = JawCode.margin
        #expect(b.minimum.x >= m - 1e-6 && b.maximum.x <= input.width - m + 1e-6)
        #expect(b.minimum.z >= jaw.barZ.lower + m - 1e-6 && b.maximum.z <= jaw.barZ.upper - m + 1e-6)
        // Above the tabs: the recess starts above the bar's lower edge, where the tabs join it
        #expect(b.minimum.z > jaw.tabLength + m - 1e-6)
        // From behind the back face into the backbone by the depth, far from the face layer
        #expect(abs(b.maximum.y - (-input.insertThickness + 0.6)) < 1e-9)
        #expect(b.maximum.y <= -input.faceLayer - 1 + 1e-9)
        // Clear of the rounded top corners: the text's top corners keep the margin from the arcs
        let r = jaw.cornerRadius
        for (x, cx) in [(b.minimum.x, r), (b.maximum.x, input.width - r)] where b.maximum.z > jaw.barZ.upper - r {
            #expect((Vector2D(x, b.maximum.z) - Vector2D(cx, jaw.barZ.upper - r)).magnitude <= r - m + 1e-6)
        }
    }

    @Test(arguments: [0, 1, 2])
    func `the engraving changes nothing else of the jaw`(_ index: Int) async throws {
        let jaw = JawDesign(Self.jaws[index].input)
        let input = jaw.layout.input
        let engraved = try #require(try await measure(jaw.backbone()).bounds)
        let plain = try #require(try await measure(jaw.backbone(engraved: false)).bounds)
        #expect((engraved.minimum - plain.minimum).magnitude < 1e-9 && (engraved.maximum - plain.maximum).magnitude < 1e-9)
        // The tabs, below the bar, are untouched
        let belowBar = box(Interval(-1, input.width + 1), Interval(-input.insertThickness - 1, 1), Interval(-1, jaw.barZ.lower))
        let tabs = try await measure(Intersection { jaw.backbone(); belowBar }).volume
        #expect(abs(tabs - Double(input.armsPerHalf) * input.tabWidth * input.tabThickness * jaw.tabLength) < 1e-6)
        // The face does not touch the engraving and lies on the clamping side, away from it
        #expect(try await overlapVolume(jaw.face(), jaw.codeRecess()) < 1e-12)
        // In print orientation the jaw still lies on the bed and has the same bounds
        let printed = try #require(try await measure(jaw.printOrientation(Union { jaw.backbone(); jaw.face() })).bounds)
        let printedPlain = try #require(try await measure(jaw.printOrientation(Union { jaw.backbone(engraved: false); jaw.face() })).bounds)
        #expect(abs(printed.minimum.z) < 1e-9)
        #expect((printed.minimum - printedPlain.minimum).magnitude < 1e-9 && (printed.maximum - printedPlain.maximum).magnitude < 1e-9)
        // Still one solid
        #expect(try await solidVolumes(jaw.backbone()).count == 1)
    }

    @Test(arguments: [0, 1, 2])
    func `in print orientation the engraving is on the bed side`(_ index: Int) async throws {
        let jaw = JawDesign(Self.jaws[index].input)
        let input = jaw.layout.input
        let area = try await Self.area(jaw.codeOutline())
        // The first layer, z in [0, 0.1], of the backbone printed on its back
        let slab = box(Interval(-1, input.width + 1), Interval(-100, 100), Interval(0, 0.1))
        #expect(jaw.layout.input.jawCode)
        let first = try await overlapVolume(jaw.printOrientation(jaw.backbone()), slab)
        let plainFirst = try await overlapVolume(jaw.printOrientation(jaw.backbone(engraved: false)), slab)
        #expect(first < plainFirst)
        #expect(abs((plainFirst - first) - area * 0.1) < 1e-3 * area)
        // The top of the backbone, toward the face, is whole
        let top = box(Interval(-1, input.width + 1), Interval(-100, 100), Interval(jaw.layout.backboneThickness - 0.1, jaw.layout.backboneThickness))
        #expect(abs(try await overlapVolume(jaw.printOrientation(jaw.backbone()), top)
            - (try await overlapVolume(jaw.printOrientation(jaw.backbone(engraved: false)), top))) < 1e-9)
    }

    @Test func `the code reads from left to right and upright seen from behind`() async throws {
        // Seen from behind, from negative Y, X runs to the right and Z up. The default code starts
        // with S6 and ends with S0: the glyphs of "S6" alone, drawn upright and read along +X at
        // the left end of the text, and of "S0" at its right end, must lie in the recess.
        let jaw = JawDesign(SprueHolderInput.defaults)
        let input = jaw.layout.input
        let back = Interval(-input.insertThickness, -input.insertThickness + 0.3)
        let box = try #require(try await Self.bounds2D(jaw.codeOutline()))
        let scale = 3 / (try #require(try await Self.bounds2D(JawDesign.codeOutline("S6x2H10S0")))).size.y
        /// The glyphs of `text` at the letter height, with their left or right end at `x`.
        func glyphs(_ text: String, left: Bool, at x: Double) async throws -> (any Geometry3D, Double) {
            let g = JawDesign.codeOutline(text)
            let b = try #require(try await Self.bounds2D(g))
            let w = b.size.x * scale
            let placed = g.translated(-b.center).scaled(scale).translated(x: left ? x + w / 2 : x - w / 2, y: box.center.y)
            return (extrudedXZ(placed, y: back), try await Self.area(placed) * back.length)
        }
        let recess = jaw.codeRecess()
        let (start, startVolume) = try await glyphs("S6", left: true, at: box.minimum.x)
        let (end, endVolume) = try await glyphs("S0", left: false, at: box.maximum.x)
        #expect(try await overlapVolume(recess, start) > 0.97 * startVolume)
        #expect(try await overlapVolume(recess, end) > 0.97 * endVolume)
        // Controls: the recess mirrored left to right, or turned upside down, does not hold them
        let mirrored = recess.flipped(along: .x).translated(x: input.width)
        let upsideDown = recess.flipped(along: .z).translated(z: 2 * jaw.barZ.center)
        for wrong in [mirrored, upsideDown] {
            #expect(try await overlapVolume(wrong, start) < 0.9 * startVolume)
        }
    }

    // MARK: The Jaw code setting

    @Test func `the jaw code is on by default, and validation keeps the setting`() {
        #expect(SprueHolderInput.defaults.jawCode)
        #expect(SprueHolderInput.defaults.validated().jawCode)
        #expect(!Self.input { $0.jawCode = false }.validated().jawCode)
        // The code text does not depend on the setting
        #expect(Self.code { $0.jawCode = false } == "S6x2H10S0")
    }

    @Test(arguments: [0, 1, 2])
    func `with the jaw code off the backbone is the plain one, with it on the engraved one`(_ index: Int) async throws {
        let on = JawDesign(Self.jaws[index].input)
        let off = JawDesign(Self.input { $0 = Self.jaws[index].input; $0.jawCode = false })
        let plain = try await measure(on.backbone(engraved: false)).volume
        let engraved = try await measure(on.backbone(engraved: true)).volume
        #expect(engraved < plain - 1)
        // The default argument follows the setting
        #expect(abs(try await measure(on.backbone()).volume - engraved) < 1e-9)
        #expect(abs(try await measure(off.backbone()).volume - plain) < 1e-9)
        // The back of the plain backbone is whole in the first layer on the bed
        let slab = box(Interval(-1, off.layout.input.width + 1), Interval(-100, 100), Interval(0, 0.1))
        let first = try await overlapVolume(off.printOrientation(off.backbone()), slab)
        let plainFirst = try await overlapVolume(off.printOrientation(off.backbone(engraved: false)), slab)
        #expect(abs(first - plainFirst) < 1e-9)
    }

    @Test func `the preview jaws and the jaw model honor the Jaw code setting`() async throws {
        for multiMaterial in [true, false] {
            let on = SprueHolderDesign(Self.input { $0.multiMaterial = multiMaterial })
            let off = SprueHolderDesign(Self.input { $0.multiMaterial = multiMaterial; $0.jawCode = false })
            let plain = try await measure(on.jaw.backbone(engraved: false)).volume, face = try await measure(on.jaw.face()).volume
            #expect(abs(try await measure(off.coloredJaw()).volume - (plain + face)) < 1e-3, "\(multiMaterial)")
            #expect(try await measure(on.coloredJaw()).volume < plain + face - 1, "\(multiMaterial)")
            #expect(abs(try await measure(off.assembly().backbones).volume - 2 * plain) < 1e-6, "\(multiMaterial)")
            #expect(try await measure(on.assembly().backbones).volume < 2 * plain - 2, "\(multiMaterial)")
            let off1 = try await measure(off.installedBackbone(of: .a)).volume
            #expect(abs(off1 - plain) < 1e-6, "\(multiMaterial)")
        }
    }

    // MARK: The page models

    @Test func `the Jaw model keeps its parts and has the engraving with the switch on and off`() async throws {
        for multiMaterial in [true, false] {
            let input = Self.input { $0.multiMaterial = multiMaterial }
            let design = SprueHolderDesign(input)
            let names = try await MultiMaterialTests.partNames(design.coloredJaw())
            #expect(names == (multiMaterial ? ["Backbone", "Face"] : ["Jaw"]))
            // The model has the engraved backbone: its solid parts are the backbone and the face,
            // and they hold less than the plain backbone and the face by the engraving
            let jaw = design.jaw
            let model = try await measure(design.coloredJaw()).volume
            let engraved = try await measure(jaw.backbone()).volume, face = try await measure(jaw.face()).volume
            let plain = try await measure(jaw.backbone(engraved: false)).volume
            #expect(abs(model - (engraved + face)) < 1e-3, "\(multiMaterial)")
            let area = try await Self.area(jaw.codeOutline())
            #expect(abs((engraved + face) + area * jaw.codeDepth - (plain + face)) < 1e-3, "\(multiMaterial)")
        }
    }

    @Test func `the assembly preview shows the jaws with their code, and the test jaw has none`() async throws {
        let design = SprueHolderDesign(SprueHolderInput.defaults)
        let parts = design.assembly()
        let one = try await measure(design.jaw.backbone()).volume
        #expect(abs(try await measure(parts.backbones).volume - 2 * one) < 1e-6)
        #expect(one < (try await measure(design.jaw.backbone(engraved: false)).volume) - 1)
        // The test jaw of the slot sweep is a plain section of the bar with one tab: its first
        // layer on the bed is whole
        let sweep = SlotSweepDesign(SprueHolderInput.defaults)
        let i = sweep.input
        let slab = box(Interval(-1, 100), Interval(-100, 100), Interval(0, 0.1))
        let first = try await overlapVolume(sweep.testJaw(), slab)
        let whole = 0.1 * (SlotSweepDesign.jawWidth * design.jaw.barZ.length + i.tabWidth * design.jaw.tabLength)
        #expect(abs(first - whole) < 1e-6)
    }

    // MARK: Viewing

    /// Writes the Jaw model of the default Square jaw, Rounded with 3 rows, Circular on the
    /// diamond and the Diamond jaw with 3 rows of 4.5 mm at 30 degrees as 3MF files for the viewer
    /// when `SPRUE_RENDER_DIR` is set, and each jaw upright in its jaw-local frame, to view from
    /// behind (the viewer's front view looks along +Y).
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil))
    func `write the jaws for viewing`() async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        let jaws = Self.jaws + [("Diamond", Self.input { $0.padStyle = .circular; $0.padArrangement = .diamond })]
        for (name, input) in jaws {
            let design = SprueHolderDesign(input)
            try await ModelFileGenerator.build(named: "Jaw \(design.jaw.code)") { design.coloredJaw() }
                .write(to: directory.appending(path: "jaw \(name).3mf"))
            try await ModelFileGenerator.build(named: "Upright jaw \(design.jaw.code)") {
                Union { design.jaw.backbone(); design.jaw.face() }.inPart(name: "Jaw", color: input.backboneColor)
            }
            .write(to: directory.appending(path: "upright jaw \(name).3mf"))
        }
    }
}
