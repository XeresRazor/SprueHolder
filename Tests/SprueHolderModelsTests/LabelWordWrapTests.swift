import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// Word wrap on the Labels tab, for the Label type: off, a Label text is one line of at most 16
/// characters; on, a text wider than three tails hold on one line is set on two lines, split at the
/// space nearest its middle, smaller so both fit the face, and may have 32 characters.
struct LabelWordWrapTests {
    typealias L = SprueHolderLimits

    static func input(_ text: String, _ style: LabelDesign.TextStyle = .inset, wrap: Bool = true,
                      type: LabelType = .label, font: LabelFont = .orbitron) -> SprueHolderInput {
        var input = SprueHolderInput.defaults
        input.labelType = type
        input.textStyle = style
        input.labelFont = font
        input.labelText = text
        input.labelWordWrap = wrap
        return input
    }

    static func label(_ text: String, _ style: LabelDesign.TextStyle = .inset, wrap: Bool = true,
                      font: LabelFont = .orbitron) -> LabelDesign {
        let sheet = LabelPlateLayout(input(text, style, wrap: wrap, font: font))
        return sheet.label(sheet.input.labelText)
    }

    /// The widest text one line on three tails holds: 44 mm at the defaults.
    static func threeTailLimit(_ style: LabelDesign.TextStyle = .inset) -> Double {
        LabelDesign(input: input("", style).validated(), text: "", tails: 3).textWidthLimit
    }

    static let styles: [LabelDesign.TextStyle] = [.inset, .raised]

    /// Texts wider than three tails hold on one line at the defaults.
    static let wide = ["SPRUE RUNNER 12", "RUNNER", "ABCDEFGHIJKLMNOPQRST", "WWWWWWWWWWWWWWWW WWWWWWWWWWWWWWW"]

    // MARK: The setting and the limit

    @Test func `word wrap is off by default and the limit is 16 characters off and 32 on`() {
        #expect(!SprueHolderInput.defaults.labelWordWrap)
        #expect(LabelPlateLayout.maximumLabelLength == 16 && LabelPlateLayout.maximumWrappedLabelLength == 32)
        let forty = String(repeating: "ABCDEFGHIJ", count: 4)
        #expect(LabelPlateLayout.correctedText(forty) == String(forty.prefix(16)))
        #expect(LabelPlateLayout.correctedText(forty, wordWrap: false) == String(forty.prefix(16)))
        #expect(LabelPlateLayout.correctedText(forty, wordWrap: true) == String(forty.prefix(32)))
        // Cut after the glyph filter and the trim, then trimmed again
        #expect(LabelPlateLayout.correctedText("  A\u{4E00}" + String(repeating: "B", count: 30) + " CD", wordWrap: true)
            == "A" + String(repeating: "B", count: 30))
        // validated() keeps 32 with the setting on and 16 with it off
        #expect(Self.input(forty).validated().labelText.count == 32)
        #expect(Self.input(forty, wrap: false).validated().labelText.count == 16)
        // Control: off is the rule of the Label text without the setting
        #expect(LabelPlateLayout.correctedText("ABCDEFGHIJKLMNO PQR") == "ABCDEFGHIJKLMNO")
    }

    // MARK: The split

    @Test func `a wrapped text splits at the space nearest its middle, or at its middle character`() {
        func split(_ text: String) -> [String] { LabelPlateLayout.wrappedLines(text) }
        // Spaces at 5 and 12 of 15 characters: 5 is nearer the middle
        #expect(split("SPRUE RUNNER 12") == ["SPRUE", "RUNNER 12"])
        #expect(split("RUNNER ONE TWO") == ["RUNNER", "ONE TWO"])
        // A tie goes to the first space; the space is dropped and each line trimmed
        #expect(split("ABCD  EFGH") == ["ABCD", "EFGH"])
        #expect(split("AB  CD EFGH") == ["AB  CD", "EFGH"])
        // No space: the first line has the first half, one more for an odd count
        #expect(split("ABCDEFGHIJKLMNOPQRST") == ["ABCDEFGHIJ", "KLMNOPQRST"])
        #expect(split("ABCDEFGHIJKLMNOPQRSTU") == ["ABCDEFGHIJK", "LMNOPQRSTU"])
        #expect(split("RUNNER") == ["RUN", "NER"])
        // A single space far from the middle is still the place to split
        #expect(split("A BCDEFGHIJKLMNOP") == ["A", "BCDEFGHIJKLMNOP"])
    }

    @Test(arguments: styles)
    func `a text that fits three tails on one line stays on one line at its size`(_ style: LabelDesign.TextStyle) {
        for text in ["A1", "AB", "WW", "ABC", "A12", "I"] {
            let on = Self.label(text, style), off = Self.label(text, style, wrap: false)
            #expect(LabelText.width(text) * off.heightScale <= Self.threeTailLimit(style) + 1e-9, "\(text)")
            #expect(on.lines == [text] && off.lines == [text], "\(text)")
            #expect(on.heightScale == off.heightScale && on.tails == off.tails && on.plateWidth == off.plateWidth, "\(text)")
        }
        // A text wider than that wraps only with the setting on
        for text in Self.wide {
            #expect(Self.label(text, style, wrap: false).lines.count == 1, "\(text)")
            #expect(Self.label(text, style).lines.count == 2, "\(text)")
        }
        // A text of 17 to 32 characters that fits on one line stays on one line
        let narrow = String(repeating: "1", count: 20)
        let long = Self.label(narrow, style)
        if LabelText.width(narrow) <= Self.threeTailLimit(style) {
            #expect(long.lines == [narrow] && long.text.count == 20)
        } else {
            #expect(long.lines.count == 2)
        }
    }

    // MARK: Two lines

    @Test(arguments: styles)
    func `two lines have one cap height of about 5 mm from the face, the margins and the line gap`(_ style: LabelDesign.TextStyle) {
        for font in LabelFont.allCases {
            let label = Self.label("SPRUE RUNNER 12", style, font: font)
            let single = Self.label("SPRUE RUNNER 12", style, wrap: false, font: font)
            #expect(label.lines.count == 2, "\(font)")
            let cap = label.characterHeight * label.heightScale
            // The size: two lines of the font's capitals and digits and the gap fill the face less its margins
            let capitals = LabelText.capitalsHeight(font: font, capHeight: 1)
            let expected = min(label.fontCapHeight, (label.textHeightLimit - LabelDesign.lineGap) / (2 * capitals))
            #expect(abs(label.wrappedCapHeight - expected) < 1e-9 && abs(cap - expected) < 1e-9, "\(font) \(style): \(cap)")
            // About 5 mm, less in the fonts whose capitals reach lower or higher than the cap height
            #expect(cap > 3.8 && cap < 5.6, "\(font) \(style): \(cap)")
            print("WORD WRAP cap \(font) \(style): \(cap), one line \(single.fontCapHeight)")
            #expect(cap < single.fontCapHeight, "\(font)")
            // The plate keeps its height
            #expect(label.plateHeight == single.plateHeight && label.textHeightLimit == single.textHeightLimit)
            // Both lines and the gap fit the face
            let heights = label.lines.map { LabelText.height($0, font: font, capHeight: cap) }
            #expect(heights.reduce(0, +) + LabelDesign.lineGap <= label.textHeightLimit + 1e-9, "\(font) \(style)")
        }
        #expect(LabelDesign.lineGap == 1)
        // In Orbitron: 5.36 mm inset, 5.07 mm raised
        let orbitron = Self.label("SPRUE RUNNER 12", style).wrappedCapHeight
        #expect(SprueHolderDesign.mm(orbitron) == (style == .inset ? "5.36" : "5.07"), "\(orbitron)")
    }

    @Test func `a glyph taller than two lines allow scales both lines down by one scale`() {
        let label = Self.label("jgjgjgjgjg QQQQQQQQ")
        #expect(label.lines == ["jgjgjgjgjg", "QQQQQQQQ"])
        let unit = label.lines.map { LabelText.height($0, font: label.font, capHeight: 1) }.reduce(0, +)
        let cap = label.characterHeight * label.heightScale
        #expect(unit * label.wrappedCapHeight + LabelDesign.lineGap > label.textHeightLimit)
        #expect(abs(unit * cap + LabelDesign.lineGap - label.textHeightLimit) < 1e-9, "\(cap)")
    }

    @Test(arguments: styles)
    func `the two lines are centered, one above the other, inside the face and the plate`(_ style: LabelDesign.TextStyle) async throws {
        let label = Self.label("HHHHHHH HHHHHHHHH", style)
        #expect(label.lines == ["HHHHHHH", "HHHHHHHHH"])
        let cap = label.characterHeight * label.heightScale
        // H is flat at its top and bottom: the block is two cap heights and the gap, centered
        let text = try #require(try await measure(label.textOutline.extruded(height: 1)).bounds)
        #expect(abs(text.size.y - (2 * cap + LabelDesign.lineGap)) < 0.02 && abs(text.center.y) < 0.01, "\(text.size.y)")
        #expect(abs(text.center.x) < 0.01 && text.size.x <= label.textWidthLimit + 0.02)
        #expect(abs(text.size.x - label.naturalTextWidth) < 0.03, "\(text.size.x) \(label.naturalTextWidth)")
        // Each line centered on X, the first above the second, the gap between them
        let upper = try #require(try await measure(label.textOutline.extruded(height: 1)
            .intersecting { Box(x: 400, y: 50, z: 10).aligned(at: .centerX, .minY).translated(z: -5) }).bounds)
        let lower = try #require(try await measure(label.textOutline.extruded(height: 1)
            .intersecting { Box(x: 400, y: 50, z: 10).aligned(at: .centerX, .maxY).translated(z: -5) }).bounds)
        #expect(abs(upper.center.x) < 0.01 && abs(lower.center.x) < 0.01)
        #expect(abs(upper.size.y - cap) < 0.02 && abs(lower.size.y - cap) < 0.02)
        #expect(abs(upper.minimum.y - LabelDesign.lineGap / 2) < 0.02 && abs(lower.maximum.y + LabelDesign.lineGap / 2) < 0.02)
        #expect(lower.size.x > upper.size.x)
        // Inside the face less its margins
        #expect(text.size.y <= label.textHeightLimit + 1e-6 && text.size.x <= label.plateWidth - 2 * label.textMarginForStyle + 0.02)
        // The label in print orientation is its plate, the text inside it
        let fused = try #require(try await measure(label.printOrientation(label.fused())).bounds)
        #expect(abs(fused.size.x - label.plateWidth) < 1e-6 && abs(fused.size.y - label.plateHeight) < 1e-6, "\(fused.size)")
        let part = try #require(try await measure(label.printOrientation(label.textPart())).bounds)
        #expect(part.minimum.x >= fused.minimum.x + label.textMarginForStyle - 0.02 && part.maximum.x <= fused.maximum.x - label.textMarginForStyle + 0.02)
        #expect(part.minimum.y >= fused.minimum.y + label.textMarginForStyle - 0.02 && part.maximum.y <= fused.maximum.y - label.textMarginForStyle + 0.02)
    }

    @Test func `tails and the plate width come from the longer line`() async throws {
        let d = SprueHolderInput.defaults
        for text in Self.wide {
            let label = Self.label(text)
            let cap = label.characterHeight * label.heightScale
            let longer = label.lines.map { LabelText.width($0, capHeight: cap) }.max()!
            #expect(abs(label.naturalTextWidth - longer) < 1e-9, "\(text)")
            let expected = longer <= 12 + 1e-9 ? 1 : longer <= 28 + 1e-9 ? 2 : 3
            #expect(label.tails == expected && label.fit == .grown, "\(text): \(longer) mm, \(label.tails) tails")
            #expect(LabelPlateLayout.tails(for: label.text, input: Self.input(text).validated()) == expected, "\(text)")
            let plate = min(max(label.tailsPlateWidth, longer + 2), L.labelPlateMaximum)
            #expect(abs(label.plateWidth - plate) < 1e-9, "\(text)")
            #expect(label.plateWidth < LabelDesign(input: d, text: text, fit: .grown).plateWidth || label.tails < 3, "\(text)")
        }
        // The longest text of the widest letter grows the plate past its three tails
        let widest = Self.label(Self.wide[3])
        #expect(widest.lines == ["WWWWWWWWWWWWWWWW", "WWWWWWWWWWWWWWW"] && widest.tails == 3 && widest.plateWidth > 46)
        let b = try #require(try await measure(widest.fused()).bounds)
        #expect(abs(b.size.x - widest.plateWidth) < 1e-6 && abs(b.center.x) < 1e-6)
        // Past the widest plate, the longer line is narrowed along X only to the text width limit
        let forced = LabelDesign(input: d, text: "W W", lines: [String(repeating: "W", count: 40), String(repeating: "W", count: 36)], tails: 3, fit: .grown)
        #expect(forced.plateWidth == L.labelPlateMaximum && forced.naturalTextWidth > forced.textWidthLimit)
        let narrowed = try #require(try await measure(forced.textOutline.extruded(height: 1)).bounds)
        #expect(narrowed.size.x <= forced.textWidthLimit + 0.02 && abs(narrowed.size.x - forced.textWidthLimit) < 0.05, "\(narrowed.size.x)")
    }

    // MARK: The description

    @Test func `the description says when the text wraps and when it is cut at 32`() {
        func description(_ text: String, _ style: LabelDesign.TextStyle = .inset, wrap: Bool = true) -> String {
            let requested = Self.input(text, style, wrap: wrap)
            return LabelPlateLayout(requested).description(requested: requested)
        }
        let mm = SprueHolderDesign.mm
        let label = Self.label("SPRUE RUNNER 12")
        let single = LabelText.width("SPRUE RUNNER 12")
        let wrapped = description("SPRUE RUNNER 12")
        #expect(wrapped.contains("On one line the text is \(mm(single)) mm wide, more than the \(mm(Self.threeTailLimit())) mm three tails hold, so Word wrap sets it on two lines, SPRUE and RUNNER 12, with capitals \(mm(label.wrappedCapHeight)) mm tall so both fit the face."), "\(wrapped)")
        #expect(wrapped.contains("One plate of the text SPRUE RUNNER 12,"))
        #expect(!wrapped.contains("\u{2014}") && !wrapped.contains("scaled down") && !wrapped.contains("so that every letter fits"), "\(wrapped)")
        // The plate grows from the longer line
        let long = Self.wide[3]
        let grown = description(long)
        let widest = Self.label(long)
        #expect(grown.contains("The longer line is \(mm(widest.naturalTextWidth)) mm wide with its capitals \(mm(widest.wrappedCapHeight)) mm tall, more than the 44 mm its three tails hold, so it keeps its size and the plate grows to \(mm(widest.plateWidth)) mm, centered on the tails."), "\(grown)")
        // Cut at 32 with the setting on
        let forty = String(repeating: "ABCDEFGHIJ", count: 4)
        #expect(description(forty).contains("A Label text has at most 32 characters with Word wrap on, so the label has the first 32, \(String(forty.prefix(32)))."), "\(description(forty))")
        #expect(description("ABCDEFGHIJKLMNOPQRSTUVWXYZABCDE FGHIJ").contains("A Label text has at most 32 characters with Word wrap on, so the label has the first 32, trimmed to the 31 characters ABCDEFGHIJKLMNOPQRSTUVWXYZABCDE."))
        // Off: the 16 rule, and nothing about wrapping
        let off = description(forty, wrap: false)
        #expect(off.contains("A Label text has at most 16 characters, so the label has the first 16, \(String(forty.prefix(16))).") && !off.contains("Word wrap") && !off.contains("two lines"), "\(off)")
        // A text that fits one line says nothing about wrapping, on or off
        for wrap in [true, false] {
            let fits = description("A1", wrap: wrap)
            #expect(!fits.contains("two lines") && !fits.contains("Word wrap"), "\(fits)")
        }
        #expect(description("SPRUE RUNNER 12", .raised).contains("with capitals \(mm(Self.label("SPRUE RUNNER 12", .raised).wrappedCapHeight)) mm tall so both fit the face."))
    }

    // MARK: The other types

    @Test(arguments: [LabelType.letters, .numbers, .character])
    func `the other Label types ignore the setting`(_ type: LabelType) {
        var on = Self.input("SPRUE RUNNER 12 WWWWWWWWWWWWWWW", type: type), off = on
        off.labelWordWrap = false
        on.labelCharacter = "W"
        off.labelCharacter = "W"
        let a = LabelPlateLayout(on), b = LabelPlateLayout(off)
        #expect(a.labels.map(\.lines) == b.labels.map(\.lines) && a.labels.allSatisfy { $0.lines.count == 1 })
        #expect(a.labels.map(\.plateWidth) == b.labels.map(\.plateWidth) && a.labels.map(\.heightScale) == b.labels.map(\.heightScale))
        #expect(a.description(requested: on) == b.description(requested: off))
    }

    // MARK: The help

    @Test func `the Word wrap and Label text help texts quote the design's numbers`() throws {
        let mm = SprueHolderDesign.mm
        let wrap = try #require(HelpCatalog.entries.first { $0.label == "Word wrap" })
        #expect(wrap.section == "Labels" && wrap.diagram == nil)
        let cap = Self.label("SPRUE RUNNER 12").wrappedCapHeight
        #expect(wrap.text.contains("\(mm(Self.threeTailLimit())) mm") && Self.threeTailLimit() == 44)
        #expect(wrap.text.contains("capitals \(mm(cap)) mm tall in Orbitron"), "\(cap)")
        #expect(wrap.text.contains("32 characters instead of 16") && wrap.text.contains("space nearest its middle"))
        #expect(wrap.text.contains("It only appears for the Label type.") && wrap.text.hasSuffix("The default is off."))
        let text = try #require(HelpCatalog.entries.first { $0.label == "Label text" }).text
        #expect(text.contains("1 to 16 characters of the Label font, or 1 to 32 with Word wrap on,"))
        #expect(text.contains("With Word wrap on, a text wider than 44 mm on one line is set on two lines instead"))
        #expect(text.contains("only the first 16 characters are used, or the first 32 with Word wrap on,"))
        for entry in [wrap.text, text] {
            #expect(!entry.contains("\u{2014}") && !entry.contains("used to") && !entry.contains("earlier"))
        }
    }
}
