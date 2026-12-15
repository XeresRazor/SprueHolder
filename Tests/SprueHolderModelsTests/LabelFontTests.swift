import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The label fonts (`LabelFont`): the files and their licenses in the bundle, the character map of
/// each font, the cap height every font is normalized to, the width and height rules for every glyph
/// each font has, a sample of glyphs of each new font seated in the real slot, the beds and the
/// Label plates in every font, and that the jaw code and the test pieces keep Orbitron.
struct LabelFontTests {
    typealias L = SprueHolderLimits

    static let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    static let styles: [LabelDesign.TextStyle] = [.inset, .raised]
    /// The fonts the Labels tab adds to Orbitron.
    static let added: [LabelFont] = [.notoSans, .inter, .liberationMono]

    static func input(_ type: LabelType, _ font: LabelFont, _ style: LabelDesign.TextStyle = .inset,
                      edit: (inout SprueHolderInput) -> Void = { _ in }) -> SprueHolderInput {
        var input = SprueHolderInput.defaults
        input.labelType = type
        input.labelFont = font
        input.textStyle = style
        edit(&input)
        return input
    }

    // MARK: Files and licenses

    @Test func `the four fonts are Bold files in the bundle with their licenses, Orbitron the default`() throws {
        #expect(LabelFont.allCases.map(\.displayName) == ["Orbitron", "Noto Sans", "Inter", "Liberation Mono"])
        #expect(SprueHolderInput.defaults.labelFont == .orbitron && LabelFont.orbitron.fileName == FontWeight.bold.fileName)
        let package = try String(contentsOf: Self.root.appending(path: "Package.swift"), encoding: .utf8)
        let readme = try String(contentsOf: Self.root.appending(path: "README.md"), encoding: .utf8)
        // The copyright line of each license, as the font's own name table gives its project
        let copyright: [LabelFont: String] = [
            .orbitron: "The Orbitron Project Authors", .notoSans: "The Noto Project Authors",
            .inter: "The Inter Project Authors", .liberationMono: "Red Hat, Inc.",
        ]
        for font in LabelFont.allCases {
            #expect(font.styleName == "Bold" && font.fileName.hasSuffix("-Bold"), "\(font)")
            let file = try #require(font.fileURL, "\(font)")
            #expect(try Data(contentsOf: file).count > 20_000, "\(font)")
            let license = try String(contentsOf: try #require(font.licenseURL, "\(font)"), encoding: .utf8)
            #expect(license.contains("SIL OPEN FONT LICENSE Version 1.1") && license.contains(copyright[font]!), "\(font)")
            // Copied flat into the resources, and named in the README with its license file
            #expect(package.contains(".copy(\"\(font.fileName).ttf\")") && package.contains(".copy(\"\(font.licenseFileName).txt\")"), "\(font)")
            #expect(readme.contains("`\(font.licenseFileName).txt`") && readme.contains(font.displayName), "\(font)")
        }
    }

    // MARK: Character maps

    @Test func `each font reads its own character map, and Orbitron keeps its coverage`() {
        let formats = Dictionary(uniqueKeysWithValues: LabelFont.allCases.map { ($0, LabelText.Metrics.of($0).cmapFormat) })
        #expect(formats == [.orbitron: 4, .notoSans: 12, .inter: 12, .liberationMono: 4], "\(formats)")
        let latin = Array("ABCXYZabcxyz0123456789 .,-!?&#ÅÉÑÖßç")
        let greek = Array("ΑΒΓΔΩαβγδωάΆ"), cyrillic = Array("АБВЖЩЯабвжщяЁё")
        for font in Self.added {
            for c in latin + Array("øŁŒĞ") + greek + cyrillic { #expect(LabelText.hasGlyph(c, font: font), "\(font) \(c)") }
            #expect(LabelText.glyphCharacters(font: font).count > 2000, "\(font)")
        }
        // Orbitron: the Latin letters, digits and punctuation only, as the spec's character set
        let orbitron = LabelText.glyphCharacters(font: .orbitron)
        #expect(orbitron.count == 205, "\(orbitron.count)")
        for c in latin { #expect(LabelText.hasGlyph(c), "\(c)") }
        for c in greek + cyrillic { #expect(!LabelText.hasGlyph(c), "Orbitron \(c)") }
        // No font has CJK or an emoji; a control character never counts, even where a font maps it
        for font in LabelFont.allCases {
            for c: Character in ["\u{4E00}", "\u{1F600}", "\n", "\t", "\r", "\u{0000}"] {
                #expect(!LabelText.hasGlyph(c, font: font), "\(font) U+\(String(format: "%04X", c.unicodeScalars.first!.value))")
            }
            #expect(!LabelText.isVisible(" ", font: font) && LabelText.isVisible(" A", font: font))
        }
        // A character only some fonts have is a blank Character label in the others
        #expect(LabelPlateLayout.correctedCharacter("Ж", font: .notoSans) == "Ж" && LabelPlateLayout.correctedCharacter("Ж") == " ")
        #expect(LabelPlateLayout.correctedText("ΩA1", font: .inter) == "ΩA1" && LabelPlateLayout.correctedText("ΩA1") == "A1")
    }

    @Test func `a character map of format 6 is read too`() throws {
        // Liberation Mono's Macintosh subtable is of format 6; relabelled as the only Unicode
        // subtable it maps the ASCII letters to the same glyphs as the font's format 4
        let data = try Data(contentsOf: try #require(LabelFont.liberationMono.fileURL))
        var bytes = [UInt8](data)
        func u16(_ o: Int) -> Int { Int(bytes[o]) << 8 | Int(bytes[o + 1]) }
        func u32(_ o: Int) -> Int { u16(o) << 16 | u16(o + 2) }
        var cmap = 0
        for i in 0..<u16(4) where String(decoding: bytes[(12 + 16 * i)..<(16 + 16 * i)], as: UTF8.self) == "cmap" {
            cmap = u32(12 + 16 * i + 8)
        }
        let record = try #require((0..<u16(cmap + 2)).first { u16(cmap + u32(cmap + 8 + 8 * $0)) == 6 })
        for k in 0..<8 { bytes[cmap + 4 + k] = bytes[cmap + 4 + 8 * record + k] }
        bytes[cmap + 4] = 0; bytes[cmap + 5] = 0; bytes[cmap + 6] = 0; bytes[cmap + 7] = 3
        bytes[cmap + 2] = 0; bytes[cmap + 3] = 1
        let patched = try #require(LabelText.Metrics(Data(bytes)))
        let original = LabelText.Metrics.of(.liberationMono)
        #expect(patched.cmapFormat == 6)
        for c in "AZaz09&H".unicodeScalars {
            #expect(patched.glyph(for: c) != nil && patched.glyph(for: c) == original.glyph(for: c), "\(c)")
        }
    }

    // MARK: Sizes

    @Test(arguments: LabelFont.allCases)
    func `every font is normalized to the 11 mm cap height, and its widths are the widths of its outlines`(_ font: LabelFont) async throws {
        let metrics = LabelText.Metrics.of(font)
        print("LABEL FONT \(font.displayName): H \(metrics.capUnits) units, OS/2 cap height \(metrics.declaredCapHeight.map(String.init) ?? "none"), kerning \(metrics.kerningCounts)")
        if let declared = metrics.declaredCapHeight { #expect(abs(Double(declared) - metrics.capUnits) <= 0.01 * metrics.capUnits, "\(font)") }
        for c in ["H", "E", "T", "Z", "1"] {
            let b = try #require(try await measure(LabelText.outline(c, font: font, maxWidth: nil).extruded(height: 1)).bounds)
            #expect(abs(b.size.y - 11) < 0.05, "\(font) \(c): \(b.size.y)")
            #expect(abs(LabelText.height(c, font: font) - 11) < 0.05, "\(font) \(c)")
        }
        // The widths from the tables are the outlines' (the outlines are read at a 10 pt size, so a
        // long text may differ by 0.1 percent); text without contextual forms such as Inter's arrows
        for text in ["A1", "XC123", "WAVE", "Ty", "SPRUE 12", "Runner 3", "a.b", "AVATAR", "WWWWWWWWWWWWWWWW"] {
            let measured = try #require(try await measure(LabelText.outline(text, font: font, maxWidth: nil).extruded(height: 1)).bounds).size.x
            let width = LabelText.width(text, font: font)
            #expect(abs(width - measured) < 0.02 + 0.001 * width, "\(font) \(text): \(width) from the tables, \(measured) measured")
        }
    }

    /// A label of `text` like `base`, on the same profile, so many labels cost one profile.
    static func label(_ base: LabelDesign, _ text: String) -> LabelDesign {
        var label = LabelDesign(profile: base.profile, text: text, style: base.style)
        label.font = base.font
        label.insetDepth = base.insetDepth
        label.raisedHeight = base.raisedHeight
        label.hullHeight = base.hullHeight
        label.borderWidth = base.borderWidth
        label.characterHeight = base.characterHeight
        return label
    }

    @Test(arguments: LabelFont.allCases)
    func `every glyph of every font fits its face, by the numbers of the font tables`(_ font: LabelFont) {
        let glyphs = LabelText.glyphCharacters(font: font)
        var narrowed = 0, scaled = 0
        for style in Self.styles {
            let base = LabelDesign(input: Self.input(.character, font, style).validated(), text: "")
            #expect(base.font == font)
            for c in glyphs {
                let text = String(c), name = "\(font) U+\(String(format: "%04X", c.unicodeScalars.first!.value)) \(style)"
                let label = Self.label(base, text)
                let natural = LabelText.height(text, font: font, capHeight: label.characterHeight)
                // Every glyph at the font scale, and a glyph still taller than the face further, uniformly
                let expected = natural * label.fontScale > label.textHeightLimit + 1e-9 ? label.textHeightLimit / natural : label.fontScale
                #expect(abs(label.heightScale - expected) < 1e-12 && label.heightScale <= label.fontScale, "\(name)")
                // Within the height the face allows, and within the width after the narrowing along X
                let height = natural * label.heightScale
                let width = min(LabelText.width(text, font: font, capHeight: label.characterHeight) * label.heightScale, label.textWidthLimit)
                #expect(height <= label.textHeightLimit + 1e-9 && width <= label.textWidthLimit + 1e-9, "\(name): \(width) x \(height)")
                if style == .inset {
                    if LabelText.width(text, font: font) * label.heightScale > L.labelWidthCap { narrowed += 1 }
                    if label.heightScale < label.fontScale { scaled += 1 }
                }
            }
        }
        print("LABEL FONT \(font.displayName): \(glyphs.count) glyphs, \(narrowed) narrowed along X, \(scaled) scaled past the font scale for their height (inset)")
    }

    /// About ten glyphs of `font` the geometry checks build: the tallest and the widest by its
    /// tables, capitals (the widest one among them, and J and Q, which set the font scale of some
    /// fonts), digits, a descender, an accented capital, and a Greek and a Cyrillic capital.
    static func sample(_ font: LabelFont) -> [Character] {
        let all = LabelText.glyphCharacters(font: font)
        var sample: [Character] = []
        func add(_ cs: [Character]) { for c in cs where !sample.contains(c) && all.contains(c) { sample.append(c) } }
        add([all.max { LabelText.height(String($0), font: font) < LabelText.height(String($1), font: font) }!])
        add([all.max { LabelText.width(String($0), font: font) < LabelText.width(String($1), font: font) }!])
        add(Array("WAH08JQgÅΩЖ"))
        return sample
    }

    @Test(arguments: [LabelFont.notoSans, .inter, .liberationMono])
    func `a sample of the glyphs of each added font fits its face and seats in the real base slot`(_ font: LabelFont) async throws {
        let sample = Self.sample(font)
        #expect(sample.count >= 10, "\(String(sample))")
        let x = LabelPlateLayoutTests.slotCenters[1]
        for style in Self.styles {
            let v = Self.input(.character, font, style).validated()
            let crest = SprueHolderLayout(v).crestZ
            for c in sample {
                let name = "\(font) U+\(String(format: "%04X", c.unicodeScalars.first!.value)) \(style)"
                let label = LabelDesign(input: v, text: String(c))
                // The outlines are read at a 10 pt size in 1/64 pt steps, so a glyph scaled to the
                // height limit by its tables may pass it by a few thousandths of a mm
                let text = try #require(try await measure(label.textOutline.extruded(height: 1)).bounds, "\(name)")
                #expect(text.size.x <= label.textWidthLimit + 1e-6 && text.size.y <= label.textHeightLimit + 0.01, "\(name): \(text.size)")
                let seated = label.seated(label.fused(), at: x)
                let b = try #require(try await measure(seated).bounds)
                #expect(b.minimum.z >= L.labelBedMargin - 1e-6 && b.maximum.z <= crest - L.labelCrestMargin + 1e-6, "\(name): z \(b.minimum.z) to \(b.maximum.z)")
                #expect(abs(b.size.x - label.plateWidth) < 1e-6, "\(name): \(b.size.x)")
                #expect(try await overlapVolume(seated, LabelPlateLayoutTests.middleSlotCore) < 1e-6, "\(name) in the core")
            }
            print("LABEL FONT \(font.displayName) \(style) sample: \(String(sample))")
        }
    }

    // MARK: Beds

    @Test(arguments: LabelFont.allCases)
    func `the Letters and Numbers beds are the same in every font and every capital and digit fits its plate`(_ font: LabelFont) async throws {
        let letters = LabelPlateLayout(Self.input(.letters, font)), numbers = LabelPlateLayout(Self.input(.numbers, font))
        #expect(abs(letters.size.x - 99) < 1e-9 && abs(letters.size.y - 80.7) < 0.01 && abs(numbers.size.x - 65) < 1e-9)
        // The widest capital, narrowed along X, fits the 14 mm plate with 1 mm each side
        let widest = letters.texts.max { LabelText.width($0, font: font) < LabelText.width($1, font: font) }!
        print("LABEL FONT \(font.displayName): the widest capital is \(widest), \(SprueHolderDesign.mm(LabelText.width(widest, font: font))) mm at 11 mm")
        let scale = letters.labels[0].fontScale
        for label in letters.labels + numbers.labels {
            #expect(label.font == font && label.plateWidth == 14, "\(font) \(label.text)")
            let b = try #require(try await measure(label.textOutline.extruded(height: 1)).bounds)
            #expect(b.size.x <= 12 + 1e-6 && b.size.y <= label.textHeightLimit + 0.01, "\(font) \(label.text): \(b.size)")
            // Every capital and digit at the one scale of the font, none further
            #expect(label.heightScale == scale && label.fontScale == scale, "\(font) \(label.text)")
            #expect(b.size.y >= 11 * scale - 0.05, "\(font) \(label.text)")
        }
        print("LABEL FONT \(font.displayName): capitals and digits at the font scale \(scale), \(SprueHolderDesign.mm(11 * scale)) mm")
        // The description names the font
        #expect(letters.description(requested: letters.input).contains("with inset text in \(font.displayName), face down"))
    }

    // MARK: The font scale

    /// The text scale of each font at the defaults, inset and raised: the face limit over the
    /// height of A to Z and 0 to 9 together at 11 mm (from the tail of J to the top of O in Noto
    /// Sans, the Q in Inter and Liberation Mono).
    static let fontScales: [LabelFont: (inset: Double, raised: Double)] = [
        .orbitron: (1, 1), .notoSans: (0.81507, 0.77499), .inter: (0.97370, 0.92582), .liberationMono: (0.81211, 0.77217),
    ]

    @Test(arguments: LabelFont.allCases)
    func `each font has one text scale, set by its capitals and digits together, for every label`(_ font: LabelFont) {
        for style in Self.styles {
            let v = Self.input(.character, font, style).validated()
            let face = LabelDesign(input: v, text: "")
            // The formula: the face limit over the height of A to Z and 0 to 9 together, at most 1
            let tallest = LabelText.height(String(LabelText.fontScaleCharacters), font: font, capHeight: v.characterHeight)
            #expect(abs(LabelText.capitalsHeight(font: font, capHeight: v.characterHeight) - tallest) < 1e-12)
            #expect(tallest >= LabelText.fontScaleCharacters.map { LabelText.height(String($0), font: font, capHeight: v.characterHeight) }.max()!)
            #expect(abs(face.fontScale - min(1, face.textHeightLimit / tallest)) < 1e-12, "\(font) \(style)")
            let expected = style == .inset ? Self.fontScales[font]!.inset : Self.fontScales[font]!.raised
            #expect(abs(face.fontScale - expected) < 1e-5 && abs(face.fontCapHeight - 11 * face.fontScale) < 1e-12, "\(font) \(style): \(face.fontScale)")
            print("LABEL FONT SCALE \(font.displayName) \(style): limit \(SprueHolderDesign.mm(face.textHeightLimit)) mm, tallest \(SprueHolderDesign.mm(tallest)) mm, scale \(face.fontScale), capitals \(SprueHolderDesign.mm(face.fontCapHeight)) mm")
            // The same scale for every capital and digit, whatever the type and the text
            for c in LabelText.fontScaleCharacters {
                #expect(Self.label(face, String(c)).heightScale == face.fontScale, "\(font) \(c) \(style)")
            }
            for type in LabelType.allCases {
                let layout = LabelPlateLayout(Self.input(type, font, style) { $0.labelText = "ABC"; $0.labelCharacter = "H" })
                #expect(layout.labels.allSatisfy { $0.fontScale == face.fontScale && $0.heightScale == face.fontScale }, "\(font) \(type) \(style)")
            }
            for text in ["ABC", "ABCDEFGHIJKLMNOP", "H", "XC123"] {
                let label = LabelPlateLayout(Self.input(.label, font, style) { $0.labelText = text }).label(text)
                #expect(label.heightScale == face.fontScale, "\(font) \(text) \(style)")
            }
        }
        // Orbitron's capitals and digits all fit: 11 mm
        if font == .orbitron {
            #expect(LabelDesign(input: Self.input(.letters, font, .raised).validated(), text: "J").fontCapHeight == 11)
        }
    }

    /// The cap height a drawn glyph shows: its measured height over its height at a cap height of 1
    /// by the font's tables.
    static func drawnCapHeight(_ label: LabelDesign) async throws -> Double {
        let b = try #require(try await measure(label.textOutline.extruded(height: 1)).bounds)
        return b.size.y / LabelText.height(label.text, font: label.font, capHeight: 1)
    }

    @Test(arguments: LabelFont.allCases)
    func `every capital and digit of a font is drawn with the same cap height in both forms`(_ font: LabelFont) async throws {
        for style in Self.styles {
            let face = LabelDesign(input: Self.input(.character, font, style).validated(), text: "")
            var caps: [Double] = []
            for c in LabelText.fontScaleCharacters {
                caps.append(try await Self.drawnCapHeight(Self.label(face, String(c))))
            }
            #expect(caps.allSatisfy { abs($0 - face.fontCapHeight) < 0.01 }, "\(font) \(style): \(caps.min()!) to \(caps.max()!), \(face.fontCapHeight)")
            // A short and a long Label, with and without the tall J, have the same cap height
            var labels: [Double] = []
            for text in ["ABC", "ABCDEFGHIJKLMNOP"] {
                let label = LabelPlateLayout(Self.input(.label, font, style) { $0.labelText = text }).label(text)
                labels.append(try await Self.drawnCapHeight(label))
            }
            #expect(labels.allSatisfy { abs($0 - face.fontCapHeight) < 0.01 }, "\(font) \(style): \(labels)")
        }
    }

    @Test(arguments: LabelFont.allCases)
    func `a glyph outside A to Z and 0 to 9 still taller than the face at the font scale is scaled further`(_ font: LabelFont) async throws {
        for style in Self.styles {
            let face = LabelDesign(input: Self.input(.character, font, style).validated(), text: "")
            for text in ["j", "g", "$", "|", "\u{C5}"] {
                let requested = Self.input(.character, font, style) { $0.labelCharacter = text }
                let label = LabelPlateLayout(requested).labels[0]
                let natural = LabelText.height(text, font: font, capHeight: label.characterHeight)
                let description = LabelPlateLayout(requested).description(requested: requested)
                if natural * face.fontScale > face.textHeightLimit + 1e-9 {
                    #expect(abs(label.heightScale - face.textHeightLimit / natural) < 1e-12 && label.heightScale < face.fontScale, "\(font) \(text) \(style)")
                    #expect(description.contains("so it is scaled down to fit."), "\(font) \(text) \(style)")
                    let b = try #require(try await measure(label.textOutline.extruded(height: 1)).bounds)
                    #expect(b.size.y <= face.textHeightLimit + 0.01 && b.size.y > face.textHeightLimit - 0.3, "\(font) \(text) \(style): \(b.size.y)")
                } else {
                    #expect(label.heightScale == face.fontScale && !description.contains("scaled down"), "\(font) \(text) \(style)")
                }
            }
            // A Label with a descender is scaled further as a whole, its tails following its width
            let text = "Ajg"
            let input = Self.input(.label, font, style) { $0.labelText = text }
            let label = LabelPlateLayout(input).label(text)
            #expect(label.heightScale < face.fontScale, "\(font) \(style)")
            #expect(abs(label.naturalTextWidth - LabelText.width(text, font: font) * label.heightScale) < 1e-9)
        }
    }

    @Test(arguments: LabelFont.allCases)
    func `plates and tails follow the text width at the font scale`(_ font: LabelFont) {
        for style in Self.styles {
            let face = LabelDesign(input: Self.input(.character, font, style).validated(), text: "")
            for text in ["A1", "AB", "ABC", "AJQ", "XC123", "SPRUE 12", "ABCDEFGHIJKLMNOP", "WWWWWWWWWWWWWWWW"] {
                let input = Self.input(.label, font, style) { $0.labelText = text }
                let label = LabelPlateLayout(input).label(text)
                let width = LabelText.width(text, font: font) * face.fontScale
                #expect(abs(label.naturalTextWidth - width) < 1e-9, "\(font) \(text) \(style)")
                let tails = width <= 12 + 1e-9 ? 1 : width <= 28 + 1e-9 ? 2 : 3
                let plate = min(max(14 + 16 * Double(tails - 1), width + 2 * label.textMarginForStyle), L.labelPlateMaximum)
                #expect(label.tails == tails && abs(label.plateWidth - plate) < 1e-9, "\(font) \(text) \(style): \(label.tails) \(label.plateWidth)")
                if style == .inset {
                    print("LABEL SCALED \(font.displayName) \(text): text \(SprueHolderDesign.mm(width)) mm, \(tails) tails, plate \(SprueHolderDesign.mm(label.plateWidth)) mm")
                }
            }
        }
        // The description gives the cap height of a font drawn smaller, for every type
        for type in LabelType.allCases {
            let requested = Self.input(type, font) { $0.labelText = "ABC" }
            let description = LabelPlateLayout(requested).description(requested: requested)
            let cap = LabelDesign(input: requested.validated(), text: "").fontCapHeight
            let sentence = "Capitals are \(SprueHolderDesign.mm(cap)) mm tall in this font so that every letter fits."
            #expect(description.contains(sentence) == (font != .orbitron), "\(font) \(type): \(description)")
        }
    }

    // MARK: The Label type

    @Test(arguments: LabelFont.allCases)
    func `a Label plate grows with its text at its size, with 1 to 3 tails, up to the widest plate`(_ font: LabelFont) async throws {
        let d = Self.input(.label, font).validated()
        for text in ["AB", "XC123", "SPRUE 12", "ABCDEFGHIJ", "ABCDEFGHIJKLMNOP", "WWWWWWWWWWWWWWWW", "ШШШШШШШШШШШШШШШШ"]
        where text.allSatisfy({ LabelText.hasGlyph($0, font: font) }) {
            let label = LabelPlateLayout(Self.input(.label, font) { $0.labelText = text }).label(text)
            let width = LabelText.width(text, font: font)
            // Tails: 1 up to 12 mm, 2 up to 28, 3 beyond; never a fourth
            let scaled = width * label.heightScale
            let tails = scaled <= 12 + 1e-9 ? 1 : scaled <= 28 + 1e-9 ? 2 : 3
            #expect(label.tails == tails && LabelPlateLayout.tails(for: text, input: d) == tails, "\(font) \(text)")
            // The plate: the plate of the tails, or the text at the font scale and 1 mm each side,
            // at most 250 mm; capitals, digits and spaces at the font scale whether or not a J is there
            let plate = min(max(14 + 16 * Double(tails - 1), width * label.heightScale + 2), L.labelPlateMaximum)
            #expect(abs(label.plateWidth - plate) < 1e-9, "\(font) \(text): \(label.plateWidth)")
            let capitals = text.allSatisfy { $0 == " " || LabelText.fontScaleCharacters.contains($0) }
            #expect(capitals ? label.heightScale == label.fontScale : label.heightScale <= label.fontScale, "\(font) \(text)")
            print("LABEL PLATE \(font.displayName) \(text): text \(SprueHolderDesign.mm(width)) mm, \(tails) tails, plate \(SprueHolderDesign.mm(label.plateWidth)) mm")
        }
        // The capitals keep the cap height of the font whatever the length: measured on 2 and 16 characters
        for text in ["HE", "HEFTILNKXZHEFTIL"] {
            let label = LabelPlateLayout(Self.input(.label, font) { $0.labelText = text }).label(text)
            let b = try #require(try await measure(label.textOutline.extruded(height: 1)).bounds)
            #expect(abs(b.size.y - label.fontCapHeight) < 0.05 && b.size.x <= label.textWidthLimit + 1e-6, "\(font) \(text): \(b.size)")
        }
    }

    @Test(arguments: LabelFont.allCases)
    func `the widest possible Label plate is at most 250 mm in every font, so it fits a 256 mm bed`(_ font: LabelFont) {
        #expect(L.labelPlateMaximum == 250)
        // 16 of the widest glyph of the font, the longest text the Label type takes
        let widest = LabelText.glyphCharacters(font: font).max { LabelText.width(String($0), font: font) < LabelText.width(String($1), font: font) }!
        let text = String(repeating: widest, count: LabelPlateLayout.maximumLabelLength)
        let label = LabelPlateLayout(Self.input(.label, font) { $0.labelText = text }).label(text)
        #expect(label.plateWidth <= 250 + 1e-9 && label.plateWidth <= 256, "\(font) \(widest): \(label.plateWidth)")
        print("LABEL WIDEST GLYPH \(font.displayName) 16 \(widest): text \(SprueHolderDesign.mm(label.naturalTextWidth)) mm at the scale \(label.heightScale), plate \(SprueHolderDesign.mm(label.plateWidth)) mm")
    }

    @Test func `the widest Label of 16 characters in each font builds within a 256 mm bed, and the description says it is narrowed`() async throws {
        let text = "WWWWWWWWWWWWWWWW"
        for font in LabelFont.allCases {
            let requested = Self.input(.label, font) { $0.labelText = text }
            let sheet = LabelPlateLayout(requested)
            let label = sheet.labels[0]
            let natural = LabelText.width(text, font: font) * label.fontScale
            #expect(label.heightScale == label.fontScale)
            #expect(label.plateWidth <= L.labelPlateMaximum + 1e-9 && sheet.size.x <= 256 - 6 + 1e-9, "\(font): \(label.plateWidth)")
            let b = try #require(try await measure(sheet.fused()).bounds)
            #expect(abs(b.size.x - label.plateWidth) < 1e-6 && abs(b.minimum.z) < 1e-6, "\(font): \(b.size)")
            let description = sheet.description(requested: requested)
            #expect(description.contains("overhangs the base") && !description.contains("scaled down"), "\(font): \(description)")
            #expect(description.contains("Capitals are") == (font != .orbitron), "\(font): \(description)")
            // Narrowed along X only when the text is wider than the widest plate holds
            #expect(description.contains("the text is narrowed along X only") == (natural + 2 > L.labelPlateMaximum), "\(font): \(description)")
            print("LABEL WIDEST \(font.displayName) \(text): text \(SprueHolderDesign.mm(natural)) mm with capitals \(SprueHolderDesign.mm(label.fontCapHeight)) mm, plate \(SprueHolderDesign.mm(label.plateWidth)) mm")
        }
        // Liberation Mono gives every character one advance: the plates of 16 characters differ only
        // by the side bearings of their first and last glyphs
        let mono = ["WWWWWWWWWWWWWWWW", "MMMMMMMMMMMMMMMM", "ABCDEFGHIJKLMNOP", "ЖЖЖЖЖЖЖЖЖЖЖЖЖЖЖЖ"].map {
            LabelText.width($0, font: .liberationMono)
        }
        #expect(mono.max()! - mono.min()! < 2, "\(mono)")
    }

    @Test(arguments: LabelDesign.TextStyle.allCases)
    func `a 16 character Label seats its tails in the real base slots and only its tails touch the base`(_ style: LabelDesign.TextStyle) async throws {
        let text = "ABCDEFGHIJKLMNOP", font = LabelFont.notoSans
        let label = LabelPlateLayout(Self.input(.label, font, style) { $0.labelText = text }).label(text)
        #expect(label.tails == 3 && label.plateWidth > SprueHolderInput.defaults.validated().width + 20, "\(label.plateWidth)")
        let c = LabelPlateLayoutTests.slotCenters
        #expect(label.tailOffsets.enumerated().allSatisfy { abs(c[1] + $0.element - c[$0.offset]) < 1e-9 })
        // Half A of the whole default base: the plate overhangs its sides
        let base = SprueHolderDesign(SprueHolderInput.defaults).base()
        let seated = label.seated(label.fused(), at: c[1])
        let core = try await overlapVolume(seated, base.core), skin = try await overlapVolume(seated, base.skin)
        #expect(core < 1e-6 && skin < 1e-6, "\(style): \(core) \(skin)")
        let b = try #require(try await measure(seated).bounds)
        #expect(abs(b.size.x - label.plateWidth) < 1e-6 && abs(b.center.x - c[1]) < 1e-6 && abs(b.minimum.z - 0.2) < 1e-9)
    }

    @Test func `a character the font lacks is named with the font in the description`() {
        func description(_ type: LabelType, _ font: LabelFont, _ edit: (inout SprueHolderInput) -> Void) -> String {
            let requested = Self.input(type, font, edit: edit)
            return LabelPlateLayout(requested).description(requested: requested)
        }
        #expect(description(.character, .orbitron) { $0.labelCharacter = "Ж" }.contains("The label font, Orbitron, has no Ж, so the label is a blank plate."))
        #expect(description(.label, .liberationMono) { $0.labelText = "A\u{4E00}1" }.contains("The label font, Liberation Mono, has no \u{4E00}, so the text leaves it out."))
        #expect(!description(.character, .notoSans) { $0.labelCharacter = "Ж" }.contains("has no"))
        #expect(description(.character, .inter) { $0.labelCharacter = "Ω" }.contains("of the character Ω, with inset text in Inter"))
    }

    // MARK: Orbitron elsewhere

    @Test func `the jaw code, the slot sweep, the spring grid and the label slot test keep Orbitron`() throws {
        // Those modules never read the label font
        for file in ["JawCode.swift", "JawDesign.swift", "SlotSweepDesign.swift", "TestPieceDesign.swift", "LabelSlotTestDesign.swift"] {
            let source = try String(contentsOf: Self.root.appending(path: "Sources/SprueHolderModels/\(file)"), encoding: .utf8)
            #expect(!source.contains("labelFont") && !source.contains("LabelFont") && !source.contains("LabelText.Metrics"), "\(file)")
        }
        #expect(JawCode.weight == .bold && FontWeight.family == "Orbitron")
        // The test label of Test: label slots is Orbitron whatever the Label font
        var v = SprueHolderInput.defaults
        v.labelFont = .notoSans
        #expect(LabelSlotTestDesign(v).testLabel.font == .orbitron)
        // The page reads the font on the Labels tab only
        let page = try PageSectionTests.mainSource()
        let range = try #require(PageSectionTests.modelRanges(in: page).first { $0.name == "Labels" }?.range)
        let utf16 = page.utf16
        let model = String(utf16[utf16.index(utf16.startIndex, offsetBy: range.lowerBound)..<utf16.index(utf16.startIndex, offsetBy: range.upperBound)])!
        #expect(model.contains("var labelFont = defaults.labelFont") && model.contains("labelsInput.labelFont = labelFont\n"))
        #expect(page.components(separatedBy: "labelFont").count == model.components(separatedBy: "labelFont").count)
    }

    // MARK: Viewing

    /// Writes the beds and Labels of every font for the viewer when `SPRUE_RENDER_DIR` is set.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil))
    func `write the labels of each font for viewing`() async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        for font in LabelFont.allCases {
            let letters = LabelPlateLayout(Self.input(.letters, font))
            try await ModelFileGenerator.build(named: "letters") { letters.colored() }
                .write(to: directory.appending(path: "letters \(font).3mf"))
            for style in Self.styles {
                for text in ["XC123", "ABCDEFGHIJKLMNOP", "ABC", "AJQ"] {
                    let sheet = LabelPlateLayout(Self.input(.label, font, style) { $0.labelText = text })
                    try await ModelFileGenerator.build(named: "label") { sheet.colored() }
                        .write(to: directory.appending(path: "label \(text) \(font) \(style).3mf"))
                }
            }
        }
        for font in [LabelFont.notoSans, .inter] {
            for c in ["Ω", "Ж"] {
                let sheet = LabelPlateLayout(Self.input(.character, font) { $0.labelCharacter = c })
                try await ModelFileGenerator.build(named: "character") { sheet.colored() }
                    .write(to: directory.appending(path: "character \(c) \(font).3mf"))
            }
        }
        // A 16 character Label seated in the default base
        let d = SprueHolderInput.defaults
        let base = SprueHolderDesign(d).base(), c = LabelPlateLayoutTests.slotCenters
        let label = LabelPlateLayout(Self.input(.label, .notoSans) { $0.labelText = "ABCDEFGHIJKLMNOP" }).label("ABCDEFGHIJKLMNOP")
        try await ModelFileGenerator.build(named: "seated") {
            base.core.inPart(name: "Core", color: d.coreColor)
            base.skin.inPart(name: "Skin", color: d.skinColor)
            label.seated(label.body(), at: c[1]).inPart(name: "Label", color: d.backboneColor)
            label.seated(label.textPart(), at: c[1]).inPart(name: "Label text", color: d.faceColor)
        }
        .write(to: directory.appending(path: "seated 16 characters.3mf"))
    }
}
