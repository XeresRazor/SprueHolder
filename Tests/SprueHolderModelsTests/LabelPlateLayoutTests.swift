import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The Labels model: the Label types and their beds (`LabelPlateLayout`), the Label plates of one
/// to three tails, the text rules and corrections, the inset and raised forms and the rule that
/// every form ends 0.3 mm under the crest, the parts and colors, the fit of every label in the real
/// base, the print and build times, and the parameters the page lists for each type and style.
struct LabelPlateLayoutTests {
    typealias L = SprueHolderLimits

    static func input(_ type: LabelType, _ style: LabelDesign.TextStyle = .inset, multiMaterial: Bool = true,
                      edit: (inout SprueHolderInput) -> Void = { _ in }) -> SprueHolderInput {
        var input = SprueHolderInput.defaults
        input.labelType = type
        input.textStyle = style
        input.multiMaterial = multiMaterial
        edit(&input)
        return input
    }

    static func sheet(_ type: LabelType, _ style: LabelDesign.TextStyle = .inset, multiMaterial: Bool = true,
                      edit: (inout SprueHolderInput) -> Void = { _ in }) -> LabelPlateLayout {
        LabelPlateLayout(input(type, style, multiMaterial: multiMaterial, edit: edit))
    }

    static let styles: [LabelDesign.TextStyle] = [.inset, .raised]

    // MARK: The font tables

    @Test func `the text width from the font tables is the width of the outline`() async throws {
        for text in ["H", "I", "W", "A1", "AV", "WAVE", "Ty", "LA", "SPRUE", "12345678", "Runner 3", "g", "a.b", "TOYOTA"] {
            let measured = try #require(try await measure(LabelText.outline(text, maxWidth: nil).extruded(height: 1)).bounds).size.x
            let width = LabelText.width(text)
            #expect(abs(width - measured) < 0.02, "\(text): \(width) from the tables, \(measured) measured")
        }
        // Kerning: the font kerns some pairs, and the tables take it
        let kerned = LabelText.Metrics.orbitron.kerningCounts
        print("LABEL FONT kerning pairs: \(kerned.pairs), class tables \(kerned.classTables)")
        #expect(LabelText.width("") == 0 && LabelText.width(" ") == 0)
    }

    @Test func `the font has the letters, digits and punctuation and no other scripts`() {
        for c in Array("ABCXYZabcxyz0123456789 .,-!?&#") {
            #expect(LabelText.hasGlyph(c), "\(c)")
        }
        for c: Character in ["\u{4E00}", "\n", "\u{1F600}", "\u{0000}"] {
            #expect(!LabelText.hasGlyph(c), "\(c.unicodeScalars.first!.value)")
        }
        #expect(!LabelText.isVisible(" ") && !LabelText.isVisible("") && LabelText.isVisible(" A"))
    }

    // MARK: Types and beds

    @Test func `the Label type and the Labels settings have their defaults and limits and are validated into them`() {
        let d = SprueHolderInput.defaults
        #expect(d.labelType == .letters && d.labelCharacter == "A" && d.labelText == "A1" && d.textStyle == .inset)
        #expect(d.insetDepth == 0.8 && d.raisedHeight == 0.6 && d.hullHeight == 0.4 && d.borderWidth == 0.8 && d.characterHeight == 11)
        #expect(L.insetDepth == 0.4...1.0 && L.raisedHeight == 0.4...1.2 && L.hullHeight == 0.2...0.8)
        #expect(L.borderWidth == 0.4...1.2 && L.characterHeight == 6...11)
        #expect(LabelType.allCases.map(\.displayName) == ["Letters", "Numbers", "Character", "Label"])
        #expect(LabelDesign.TextStyle.allCases.map(\.displayName) == ["Inset", "Raised"])
        var v = d
        v.insetDepth = 3; v.raisedHeight = 0; v.hullHeight = 9; v.borderWidth = 0; v.characterHeight = 40
        let w = v.validated()
        #expect(w.insetDepth == 1.0 && w.raisedHeight == 0.4 && w.hullHeight == 0.8 && w.borderWidth == 0.4 && w.characterHeight == 11)
        // validated() is idempotent on every Labels setting
        let again = w.validated()
        #expect(again.characterHeight == w.characterHeight && again.labelCharacter == w.labelCharacter && again.labelText == w.labelText)
    }

    @Test func `Letters make 26 labels A to Z on 6 columns by 5 rows and Numbers 10 labels 0 to 9 on 4 by 3`() {
        let letters = Self.sheet(.letters), numbers = Self.sheet(.numbers)
        #expect(letters.texts == Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ").map(String.init))
        #expect(numbers.texts == Array("0123456789").map(String.init))
        #expect(letters.columns == 6 && letters.rows == 5 && numbers.columns == 4 && numbers.rows == 3)
        #expect(abs(letters.size.x - 99.0) < 1e-9 && abs(letters.size.y - 80.7) < 0.01, "\(letters.size)")
        #expect(abs(numbers.size.x - 65.0) < 1e-9 && abs(numbers.size.y - 47.2) < 0.03, "\(numbers.size)")
        // Filled row by row from the top left: A at the top left, F at the top right, Z on the last row
        #expect(letters.center(0).x < letters.center(5).x && abs(letters.center(0).y - letters.center(5).y) < 1e-9)
        #expect(letters.center(6).y < letters.center(0).y && abs(letters.center(6).x - letters.center(0).x) < 1e-9)
        #expect(abs(letters.center(0).x + 99.0 / 2 - 7) < 1e-9)
        // The raised beds are as wide and shorter: the raised plate is shortened at its top edge
        let raised = Self.sheet(.letters, .raised), raisedNumbers = Self.sheet(.numbers, .raised)
        print("BED Letters inset \(letters.size), raised \(raised.size); Numbers inset \(numbers.size), raised \(raisedNumbers.size)")
        #expect(abs(raised.size.x - 99.0) < 1e-9 && raised.size.y < letters.size.y - 2)
        // Character: one label; Label: one plate
        #expect(Self.sheet(.character).texts == ["A"] && Self.sheet(.label).texts == ["A1"])
        let one = Self.sheet(.character)
        #expect(one.columns == 1 && one.rows == 1 && abs(one.size.x - 14) < 1e-9 && abs(one.size.y - 13.74) < 0.005)
    }

    @Test(arguments: [(LabelType.letters, LabelDesign.TextStyle.inset), (.numbers, .raised), (.label, .inset), (.character, .raised)])
    func `the bed is the grid of the plates, centered, with 3 mm between labels`(_ type: LabelType, _ style: LabelDesign.TextStyle) async throws {
        let sheet = Self.sheet(type, style)
        let b = try #require(try await measure(sheet.bodies()).bounds)
        #expect(abs(b.size.x - sheet.size.x) < 1e-6 && abs(b.size.y - sheet.size.y) < 1e-6, "\(b.size) \(sheet.size)")
        #expect(abs(b.center.x) < 1e-6 && abs(b.center.y) < 1e-6 && abs(b.minimum.z) < 1e-6)
        // No two labels closer than 3 mm: each label's print covers its cell, and the cells are 3 mm apart
        let labels = sheet.labels
        for (i, label) in labels.enumerated() {
            let c = sheet.center(i)
            let one = try #require(try await measure(label.printOrientation(label.fused()).translated(x: c.x, y: c.y)).bounds)
            #expect(abs(one.size.x - sheet.cell.x) < 1e-6 && abs(one.size.y - sheet.cell.y) < 1e-6, "\(label.text)")
            if i % sheet.columns > 0 {
                let left = sheet.center(i - 1)
                #expect(abs(c.x - left.x - sheet.cell.x - LabelPlateLayout.gap) < 1e-9)
            }
        }
    }

    // MARK: The Label type

    @Test func `a Label plate has 1, 2 or 3 tails for a text up to 12, 28 or 44 mm wide, 14, 30 or 46 mm wide or wider`() {
        let d = SprueHolderInput.defaults
        // A text of one character is narrowed like a Character label, onto one tail
        for text in ["W", "M", "V", "Y", "Q", "I"] {
            let label = LabelPlateLayout(Self.input(.label) { $0.labelText = text }).label(text)
            #expect(label.tails == 1 && label.fit == .narrowed && LabelPlateLayout.tails(for: text, input: d) == 1, "\(text)")
        }
        #expect(LabelText.width("W") > 12)
        // A text wider than 44 mm keeps three tails on a plate as wide as the text and 1 mm each side
        for (text, tails, width) in [("A1", 2, 30.0), ("AB", 2, 30.0), ("WW", 3, 46.0), ("ABC", 3, 46.0),
                                     ("RUNNER", 3, LabelText.width("RUNNER") + 2), ("SPRUE 12", 3, LabelText.width("SPRUE 12") + 2)] {
            let label = LabelPlateLayout(Self.input(.label) { $0.labelText = text }).label(text)
            let w = LabelText.width(text)
            #expect(label.tails == tails && abs(label.plateWidth - width) < 1e-9, "\(text): \(w) mm, \(label.tails) tails")
            #expect(tails < 3 || width == 46 || w > 44, "\(text)")
            // The thresholds: the plate less 1 mm each side
            #expect(label.heightScale == 1, "\(text)")
            let expected = w <= 12 + 1e-9 ? 1 : w <= 28 + 1e-9 ? 2 : 3
            #expect(label.tails == expected, "\(text)")
            #expect(LabelPlateLayout.tails(for: text, input: d) == tails)
        }
        let two = LabelDesign(input: d, text: "AB", tails: 2), three = LabelDesign(input: d, text: "ABC", tails: 3)
        #expect(two.tailOffsets == [-8, 8] && three.tailOffsets == [-16, 0, 16])
        #expect(abs(two.textWidthLimit - 28) < 1e-9 && abs(three.textWidthLimit - 44) < 1e-9)
    }

    @Test func `a text wider than 44 mm keeps its size and grows the plate past its three tails, and the description says so`() async throws {
        let text = "WWWWWWWW"
        let sheet = Self.sheet(.label) { $0.labelText = text }
        let label = sheet.label(text)
        let natural = LabelText.width(text)
        #expect(label.tails == 3 && label.fit == .grown && natural > 44 && label.heightScale == 1)
        // The plate is the text and 1 mm each side, the three tails centered on it
        #expect(abs(label.plateWidth - (natural + 2)) < 1e-9 && abs(label.textWidthLimit - natural) < 1e-9)
        #expect(label.tailOffsets == [-16, 0, 16] && label.tailsPlateWidth == 46)
        let b = try #require(try await measure(label.textOutline.extruded(height: 1)).bounds)
        #expect(abs(b.size.x - natural) < 0.03 && abs(b.center.x) < 1e-6, "\(b.size.x)")
        // Not scaled: the capitals stay 11 mm tall
        #expect(abs(b.size.y - 11) < 0.02, "\(b.size.y)")
        // The plate grows symmetrically about the center of the tails
        let plate = try #require(try await measure(label.fused()).bounds)
        #expect(abs(plate.size.x - label.plateWidth) < 1e-6 && abs(plate.center.x) < 1e-6, "\(plate.size.x)")
        let description = sheet.description(requested: Self.input(.label) { $0.labelText = text })
        #expect(description.contains("so it keeps its size and the plate grows to \(SprueHolderDesign.mm(label.plateWidth)) mm, centered on the tails"), "\(description)")
        #expect(description.contains("a label this long overhangs the base") == (label.plateWidth > sheet.input.width) && label.plateWidth > sheet.input.width, "\(description)")
        #expect(!description.contains("scaled"), "\(description)")
        // A text that fits is on the plate of its tails, and the description does not say it grows
        let fits = Self.sheet(.label)
        #expect(fits.label("A1").plateWidth == 30 && !fits.description(requested: fits.input).contains("grows"))
    }

    @Test func `the inputs outside the rules are corrected and the description says how`() {
        #expect(LabelPlateLayout.correctedCharacter("") == " " && LabelPlateLayout.correctedCharacter("AB") == "A")
        #expect(LabelPlateLayout.correctedCharacter("\u{4E00}") == " " && LabelPlateLayout.correctedCharacter("g") == "g")
        #expect(LabelPlateLayout.correctedText("  ab  ") == "ab" && LabelPlateLayout.correctedText("ABCDEFGHIJKLMNOPQRST") == "ABCDEFGHIJKLMNOP")
        #expect(LabelPlateLayout.correctedText("A\u{4E00}1") == "A1" && LabelPlateLayout.correctedText("") == "")
        #expect(LabelPlateLayout.correctedText("ABCDEFGHIJKLMNO PQR") == "ABCDEFGHIJKLMNO")
        func description(_ type: LabelType, _ edit: (inout SprueHolderInput) -> Void) -> String {
            let requested = Self.input(type, edit: edit)
            return LabelPlateLayout(requested).description(requested: requested)
        }
        #expect(description(.character) { $0.labelCharacter = "" }.contains("The Character is empty, so the label is a blank plate."))
        #expect(description(.character) { $0.labelCharacter = "XY" }.contains("so the label has the first, X."))
        // Spaces around a Character are trimmed first; non-printing characters are named
        #expect(LabelPlateLayout.correctedCharacter(" A") == "A" && LabelPlateLayout.correctedCharacter("  ") == " ")
        #expect(description(.character) { $0.labelCharacter = " A" }.contains("The Character is trimmed of spaces, so the label has A."))
        #expect(description(.label) { $0.labelText = "A\tB" }.contains("The label font, Orbitron, has no a tab, so the text leaves it out."))
        #expect(description(.label) { $0.labelText = "A\u{4E00}\tB" }.contains("has no \u{4E00} and a tab, so the text leaves them out."))
        #expect(description(.label) { $0.labelText = "ABCDEFGHIJKLMNO PQ" }.contains("so the label has the first 16, trimmed to the 15 characters ABCDEFGHIJKLMNO."))
        #expect(description(.character) { $0.labelCharacter = "\u{4E00}" }.contains("so the label is a blank plate."))
        #expect(description(.character) { $0.labelCharacter = " " }.contains("a blank plate to close a slot"))
        #expect(description(.label) { $0.labelText = "ABCDEFGHIJKLMNOPQRST" }.contains("at most 16 characters, so the label has the first 16, ABCDEFGHIJKLMNOP."))
        #expect(description(.label) { $0.labelText = "A\u{4E00}1" }.contains("so the text leaves it out."))
        #expect(description(.label) { $0.labelText = "   " }.contains("The Label text is empty, so the label is a blank plate."))
        // At the defaults nothing is corrected
        for type in LabelType.allCases {
            let d = description(type) { _ in }
            #expect(!d.contains("so the label") && !d.contains("lowered") && !d.contains("\u{2014}"), "\(type): \(d)")
            #expect(d.contains("drop its tail into a label slot of the base from above and push it down until it clicks"), "\(type)")
        }
        #expect(description(.letters) { _ in }.contains("26 labels, A to Z, with inset text in Orbitron, face down on a bed of 99 x 80.7 mm in 6 columns and 5 rows."))
        #expect(description(.numbers) { $0.textStyle = .raised }.contains("10 labels, 0 to 9, with raised text"))
        #expect(description(.label) { _ in }.contains("One plate of the text A1, with inset text in Orbitron, face down, 30 x 13.74 mm, with two tails, for two neighbor slots"))
    }

    @Test func `a blank Character label is the plate alone, and a missing character gives a blank plate`() async throws {
        for raw in [" ", "", "\u{4E00}"] {
            for style in Self.styles {
                let sheet = Self.sheet(.character, style) { $0.labelCharacter = raw }
                #expect(sheet.input.labelCharacter == " " && !sheet.hasText)
                let parts = try await MultiMaterialTests.partInfos(of: sheet.colored())
                #expect(parts.keys.sorted() == ["Label"], "\(style)")
                let label = sheet.labels[0]
                let plain = try await measure(label.plateAndTail()).volume
                let body = try await measure(label.body()).volume
                #expect(style == .raised ? body > plain + 1 : abs(body - plain) < 1e-6, "\(style)")
            }
        }
    }

    // MARK: Forms and heights

    /// The raised settings at their largest: the tallest relief, the widest border.
    static func tallest(_ v: inout SprueHolderInput) {
        v.raisedHeight = L.raisedHeight.upperBound
        v.hullHeight = L.hullHeight.upperBound
        v.borderWidth = L.borderWidth.upperBound
    }

    @Test(arguments: [false, true])
    func `every form ends 0.3 mm under the crest at its top edge, the raised plate shortened, the text its size`(_ extreme: Bool) async throws {
        let crest = SprueHolderLayout(SprueHolderInput.defaults.validated()).crestZ
        for style in Self.styles {
            let v = Self.input(.character, style) { if extreme { Self.tallest(&$0) } }.validated()
            let label = LabelDesign(input: v, text: "H")
            let b = try #require(try await measure(label.fused()).bounds)
            #expect(b.maximum.z <= crest - L.labelCrestMargin + 1e-6 && abs(label.topZ - (crest - 0.3)) < 1e-9, "\(style) \(extreme): \(b.maximum.z)")
            // The plate is shortened at its top by the relief times tan 30; its bottom edge stays at z 0.2
            #expect(abs(label.plateHeight - (label.fullPlateHeight - label.relief * tan(Double.pi / 6))) < 1e-12)
            #expect(abs(b.minimum.z - 0.2) < 1e-9 && abs(label.faceBottom.z - 0.2) < 1e-12)
            // The border reaches the bed in print orientation, and the text keeps its cap height
            let body = try #require(try await measure(label.printOrientation(label.body())).bounds)
            #expect(abs(body.minimum.z) < 1e-6)
            let text = try #require(try await measure(label.printOrientation(label.textPart())).bounds)
            #expect(abs(text.minimum.z) < 1e-6 && abs(text.size.y - v.characterHeight) < 0.02, "\(style) \(extreme): \(text.size.y)")
            if style == .raised {
                let ring = try await overlapVolume(label.printOrientation(label.body()), box(Interval(-20, 20), Interval(-20, 20), Interval(0, 0.01)))
                #expect(ring > 0.01 * 30, "the border is on the bed: \(ring)")
                // The border keeps 0.2 mm from the text on every side
                let inner = label.plateHeight / 2 - label.borderWidth
                #expect(inner - text.size.y / 2 >= LabelDesign.borderGap - 0.02, "\(inner) \(text.size.y / 2)")
            }
            print("RAISED RULING \(style) \(extreme ? "tallest" : "defaults"): relief \(label.relief), plate \(label.plateHeight) (shortened \(label.topShortening)), top z \(b.maximum.z), crest \(crest), text \(text.size.y) high, character height \(v.characterHeight)")
        }
        // At the defaults the raised plate is 13.16 mm, 0.577 shorter, and the text stays 11 mm
        let raised = LabelDesign(input: Self.input(.letters, .raised).validated(), text: "A")
        #expect(abs(raised.plateHeight - 13.163) < 0.001 && raised.characterHeight == 11, "\(raised.plateHeight)")
    }

    @Test func `the character height keeps the text clear of the plate edge and the border, and the release text stays 11 mm up to a raised height of 0.8`() {
        for height in stride(from: 0.4, through: 1.2, by: 0.1) {
            let v = Self.input(.letters, .raised) { $0.raisedHeight = height }.validated()
            let limit = LabelDesign(input: v, text: "").textHeightLimit
            #expect(v.characterHeight == min(11, ((limit - 1e-9) * 100).rounded(.down) / 100), "\(height): \(v.characterHeight) \(limit)")
            if height <= 0.8 + 1e-9 { #expect(v.characterHeight == 11, "\(height)") }
            print("CHARACTER HEIGHT raised \(SprueHolderDesign.mm(height)): \(v.characterHeight)")
        }
        // The inset form keeps 11 mm at every inset depth
        for depth in stride(from: 0.4, through: 1.0, by: 0.1) {
            #expect(Self.input(.letters) { $0.insetDepth = depth }.validated().characterHeight == 11)
        }
        // The description says when it lowers the character height
        let requested = Self.input(.letters, .raised) { $0.raisedHeight = 1.2 }
        #expect(LabelPlateLayout(requested).description(requested: requested).contains("The character height is lowered to"))
    }

    @Test(arguments: styles)
    func `the inset depth and the raised heights are the depths of the text on the bed`(_ style: LabelDesign.TextStyle) async throws {
        for (a, b) in style == .inset ? [(0.4, 0.0), (1.0, 0.0)] : [(0.4, 0.2), (1.2, 0.8)] {
            let v = Self.input(.character, style) {
                if style == .inset { $0.insetDepth = a } else { $0.raisedHeight = a; $0.hullHeight = b }
            }.validated()
            let label = LabelDesign(input: v, text: "G")
            let text = try #require(try await measure(label.printOrientation(label.textPart())).bounds)
            #expect(abs(text.minimum.z) < 1e-6 && abs(text.maximum.z - a) < 1e-6, "\(style) \(a): \(text)")
            if style == .raised {
                // The hull lies on the text, the border reaches the bed and the hull's top
                let body = try #require(try await measure(label.printOrientation(label.body())).bounds)
                #expect(abs(body.minimum.z) < 1e-6)
                let hull = try await overlapVolume(label.printOrientation(label.body()), box(Interval(-5, 5), Interval(-5, 5), Interval(a, a + b)))
                #expect(hull > 0.5 * 10 * b, "\(hull)")
            }
        }
    }

    // MARK: Bodies, parts and colors

    @Test(arguments: [(LabelType.letters, LabelDesign.TextStyle.inset), (.letters, .raised), (.numbers, .inset), (.numbers, .raised)])
    func `every label body of a bed is one solid, and fused with its text too`(_ type: LabelType, _ style: LabelDesign.TextStyle) async throws {
        for label in Self.sheet(type, style).labels {
            #expect(try await solidVolumes(label.body()).count == 1, "\(label.text) \(style)")
            #expect(try await solidVolumes(label.fused()).count == 1, "\(label.text) \(style)")
        }
    }

    /// Four colors that differ from each other, so each part's color tells which setting it uses.
    static func colored(_ v: SprueHolderInput) -> SprueHolderInput { MultiMaterialTests.colored(v) }

    @Test(arguments: LabelType.allCases)
    func `the parts group the labels by material: Labels or Label and Label text, one part with Multi-material off`(_ type: LabelType) async throws {
        let name = type == .letters || type == .numbers ? "Labels" : "Label"
        for style in Self.styles {
            let on = LabelPlateLayout(Self.colored(Self.input(type, style)))
            let off = LabelPlateLayout(Self.colored(Self.input(type, style, multiMaterial: false)))
            let parts = try await MultiMaterialTests.partInfos(of: on.colored())
            #expect(Set(parts.keys) == [name, "Label text"], "\(type) \(style): \(parts.keys.sorted())")
            #expect(parts[name]?.material == .plain(on.input.backboneColor) && parts["Label text"]?.material == .plain(on.input.faceColor))
            // One body per label; both parts lie on the bed
            #expect(parts[name]?.solids == on.texts.count, "\(type) \(style)")
            let lows = parts.mapValues { $0.bounds!.minimum.z }
            #expect(lows.values.allSatisfy { abs($0) < 1e-6 }, "\(lows)")
            let overlap = try await overlapVolume(on.bodies(), on.text())
            #expect(overlap < 1e-5, "\(type) \(style): \(overlap)")
            let fused = try await MultiMaterialTests.partInfos(of: off.colored())
            #expect(fused.keys.sorted() == [name] && fused[name]?.material == .plain(off.input.backboneColor))
            #expect(fused[name]?.solids == on.texts.count, "one solid per label")
            let volume = try #require(fused[name]).volume, body = try #require(parts[name]).volume, text = try #require(parts["Label text"]).volume
            if style == .inset {
                #expect(abs(volume - body) < 1e-6, "the cavities stay open")
            } else {
                #expect(abs(volume - body - text) < 0.01, "\(type): \(volume) \(body + text)")
            }
            // Exported, each part is one object
            let file = try await ModelFileGenerator.build(named: "Labels") { on.colored() }
            let package = try MultiMaterialTests.objects(in: try await file.data())
            #expect(package.objects.filter(\.mesh).map(\.name).sorted() == parts.keys.sorted())
        }
    }

    // MARK: Printing

    @Test(arguments: [(LabelType.label, "SPRUE 12"), (.label, "AB"), (.character, "W"), (.character, "8")])
    func `nothing of a label hangs over in print orientation but the bumps and the bridged faces`(_ type: LabelType, _ text: String) async throws {
        for style in Self.styles {
            let sheet = Self.sheet(type, style) { $0.labelText = text; $0.labelCharacter = text }
            let label = sheet.labels[0]
            let centers = label.tailOffsets.flatMap { x in
                [1.0, -1.0].map { side -> Vector3D in
                    let c = LabelSlots.bumpFoot(side: side)
                    return label.printPoint(Vector3D(c.x + x, c.y, c.z))
                }
            }
            let bridged: [Double] = style == .inset ? [label.insetDepth] : [label.raisedHeight, label.relief]
            for geometry in [label.printOrientation(label.body()), label.printOrientation(label.fused())] {
                var worst = 0.0
                for t in try await MeshReader.triangles(of: geometry) {
                    let n = t.normal
                    guard n.z < -1e-6, t.area > 1e-8 else { continue }
                    let zs = [t.a.z, t.b.z, t.c.z]
                    if zs.allSatisfy({ abs($0) < 1e-6 }) { continue }
                    if bridged.contains(where: { h in zs.allSatisfy { abs($0 - h) < 1e-6 } }) { continue }
                    if [t.a, t.b, t.c].allSatisfy({ v in centers.contains { (v - $0).magnitude < LabelSlots.bumpReach + 0.01 } }) { continue }
                    worst = max(worst, asin(min(1, -n.z)) * 180 / .pi)
                }
                #expect(worst <= 45, "\(text) \(style): \(worst)")
            }
        }
    }

    @Test func `the beds print in the times of the spec and the Letters bed builds within the budget`() async throws {
        var times: [String] = []
        for type in LabelType.allCases {
            for style in Self.styles {
                let sheet = Self.sheet(type, style) { $0.labelText = "SPRUE 12" }
                var volume = 0.0
                let elapsed = try await ContinuousClock().measure {
                    volume = try await measure(sheet.fused()).volume
                }
                let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
                let minutes = volume / 6 / 60
                times.append("\(type) \(style) \(String(format: "%.1f", minutes)) min (build \(String(format: "%.2f", seconds)) s)")
                switch (type, style) {
                case (.letters, .inset): #expect(minutes > 35 && minutes < 50, "\(minutes)")
                case (.letters, .raised): #expect(minutes > 40 && minutes < 56, "\(minutes)")
                case (.numbers, .inset): #expect(minutes > 12 && minutes < 20, "\(minutes)")
                case (.character, .inset): #expect(minutes > 1.2 && minutes < 2.0, "\(minutes)")
                case (.label, _): #expect(minutes > 6 && minutes < 13, "\(minutes)")
                default: break
                }
            }
        }
        print("PRINT TIME labels (solid at 6 mm^3/s): " + times.joined(separator: "; "))
        // The Letters bed with both parts, as the page builds it, against a reference build of one
        // Character label made just before it under the same load: the suite slows every build by
        // the same factor, so the ratio is what stays meaningful there, as for the worst jaw
        func timed(_ g: any Geometry3D) async throws -> (seconds: Double, volume: Double) {
            var volume = 0.0
            let elapsed = try await ContinuousClock().measure {
                volume = try await ModelFileGenerator.evaluate { e in await e.measurements(of: g).volume }
            }
            return (Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18, volume)
        }
        let reference = try await timed(Self.sheet(.character) { $0.labelCharacter = "Q" }.colored())
        let bed = try await timed(Self.sheet(.letters).colored())
        print("BUILD TIME Letters bed, inset, multi-material: \(bed.seconds) s (one label \(reference.seconds) s)")
        #expect(bed.volume > 0)
        #expect(bed.seconds < 10 || bed.seconds < 60 * max(reference.seconds, 0.05),
                "the Letters bed took \(bed.seconds) s against one label's \(reference.seconds) s")
    }

    // MARK: Fit in the base

    /// The core and the skin of half A of the default base around its three label slots.
    static let base: (core: any Geometry3D, skin: any Geometry3D) = {
        let base = SprueHolderDesign(SprueHolderInput.defaults).base()
        let window = box(Interval(-5, 55), Interval(-12, 10), Interval(-1, 16))
        return (Intersection { base.core; window }, Intersection { base.skin; window })
    }()

    static var slotCenters: [Double] { SprueHolderLayout(SprueHolderInput.defaults.validated()).labelSlotCenters }

    @Test(arguments: styles)
    func `every letter and digit seats in the real base slot at the default clearance without overlap`(_ style: LabelDesign.TextStyle) async throws {
        let v = Self.input(.letters, style).validated()
        #expect(v.labelClearance == 0.25)
        let x = Self.slotCenters[1]
        for text in Self.sheet(.letters, style).texts + Self.sheet(.numbers, style).texts {
            let label = LabelDesign(input: v, text: text)
            let seated = label.seated(label.fused(), at: x)
            #expect(try await overlapVolume(seated, Self.middleSlotCore) < 1e-6, "\(text) \(style) in the core")
            #expect(try await overlapVolume(seated, Self.base.skin) < 1e-6, "\(text) \(style) in the skin")
        }
    }

    /// The core of half A of the default base right around its middle slot, small, so each check
    /// of the glyph sample intersects little.
    static let middleSlotCore: any Geometry3D = {
        let x = SprueHolderLayout(SprueHolderInput.defaults.validated()).labelSlotCenters[1]
        let window = box(Interval(x - 8, x + 8), Interval(-1, 6), Interval(-1, 14))
        return Intersection { SprueHolderDesign(SprueHolderInput.defaults).base().core; window }
    }()

    @Test(arguments: [LabelDesign.TextStyle.inset, .raised])
    func `every glyph of the font fits its face, by the numbers of the font tables`(_ style: LabelDesign.TextStyle) {
        let glyphs = LabelText.glyphCharacters()
        #expect(glyphs.count > 200)
        let v = Self.input(.character, style).validated()
        for c in glyphs {
            let text = String(c), name = "U+\(String(format: "%04X", c.unicodeScalars.first!.value)) \(style)"
            #expect(LabelText.hasGlyph(c) && LabelText.isVisible(text), "\(name)")
            let label = LabelDesign(input: v, text: text)
            // The text box at the text scale: at most the height the face allows, and the width
            // allows after the narrowing along X, so within the margins and, raised, 0.2 mm inside
            // the border
            let height = LabelText.height(text, capHeight: v.characterHeight) * label.heightScale
            let width = min(LabelText.width(text, capHeight: v.characterHeight) * label.heightScale, label.textWidthLimit)
            #expect(height <= label.textHeightLimit + 1e-9 && width <= label.textWidthLimit + 1e-9, "\(name): \(width) x \(height)")
            // Only a glyph taller than the face is scaled, uniformly, and capitals keep their size
            let natural = LabelText.height(text, capHeight: v.characterHeight)
            #expect(natural > label.textHeightLimit ? abs(label.heightScale - label.textHeightLimit / natural) < 1e-12 : label.heightScale == 1, "\(name)")
        }
    }

    /// The glyphs whose labels the geometry checks build, about 24 per form, chosen from the font
    /// by rule: the 4 tallest glyphs and the tall j, Å, $ and |, the capitals narrowed along X (the 5 widest), the ascenders b d
    /// h k l, the descenders g p q y, the capitals and digits A G 7 0 8, the first combining mark and
    /// the first symbol (a math or currency symbol) of the character map.
    static let glyphSample: [Character] = {
        let all = LabelText.glyphCharacters()
        var sample: [Character] = []
        func add(_ cs: [Character]) { for c in cs where !sample.contains(c) && all.contains(c) { sample.append(c) } }
        add(Array(all.sorted { LabelText.height(String($0)) > LabelText.height(String($1)) }.prefix(4)))
        add(["j", "\u{C5}", "$", "|"])
        add(Array(all.filter { $0.isUppercase && $0.isASCII }.sorted { LabelText.width(String($0)) > LabelText.width(String($1)) }.prefix(5)))
        add(Array("bdhkl") + Array("gpqy") + Array("AG708"))
        add(Array(all.filter { $0.unicodeScalars.first!.properties.generalCategory == .nonspacingMark }.prefix(1)))
        add(Array(all.filter { [.mathSymbol, .currencySymbol].contains($0.unicodeScalars.first!.properties.generalCategory) }.prefix(1)))
        return sample
    }()

    @Test(arguments: [LabelDesign.TextStyle.inset, .raised])
    func `a sample of the glyphs fits its face and seats in the real base slot`(_ style: LabelDesign.TextStyle) async throws {
        let sample = Self.glyphSample
        #expect(sample.count >= 22 && sample.contains("j") && sample.contains("W") && sample.contains("\u{C5}"), "\(String(sample))")
        let v = Self.input(.character, style).validated()
        let crest = SprueHolderLayout(v).crestZ, x = Self.slotCenters[1]
        for c in sample {
            let text = String(c), name = "U+\(String(format: "%04X", c.unicodeScalars.first!.value)) \(style)"
            let label = LabelDesign(input: v, text: text)
            // The measured text box within the width and the height the face allows
            let box2 = try #require(try await measure(label.textOutline.extruded(height: 1)).bounds, "\(name)")
            #expect(box2.size.x <= label.textWidthLimit + 1e-6 && box2.size.y <= label.textHeightLimit + 1e-6, "\(name): \(box2.size)")
            // Seated: within the plate, above the bed margin, the top edge 0.3 under the crest
            let seated = label.seated(label.fused(), at: x)
            let b = try #require(try await measure(seated).bounds)
            #expect(b.minimum.z >= L.labelBedMargin - 1e-6 && b.maximum.z <= crest - L.labelCrestMargin + 1e-6, "\(name): z \(b.minimum.z) to \(b.maximum.z)")
            #expect(abs(b.size.x - label.plateWidth) < 1e-6, "\(name): \(b.size.x)")
            // The text part stays inside the body's outline: the fused label is no wider or taller
            let body = try #require(try await measure(label.seated(label.body(), at: x)).bounds)
            #expect((b.minimum - body.minimum).magnitude < 1e-6 && (b.maximum - body.maximum).magnitude < 1e-6, "\(name)")
            #expect(try await overlapVolume(seated, Self.middleSlotCore) < 1e-6, "\(name) in the core")
        }
    }

    @Test func `a glyph taller than the face is scaled down uniformly and the description says so`() async throws {
        for (text, style) in [("j", LabelDesign.TextStyle.inset), ("j", .raised), ("$", .inset), ("g", .raised), ("\u{C5}", .raised), ("b", .raised)] {
            let v = Self.input(.character, style) { $0.labelCharacter = text }.validated()
            let label = LabelDesign(input: v, text: text)
            let natural = LabelText.height(text)
            #expect(natural > label.textHeightLimit && abs(label.heightScale - label.textHeightLimit / natural) < 1e-12, "\(text)")
            let b = try #require(try await measure(label.textOutline.extruded(height: 1)).bounds)
            #expect(b.size.y <= label.textHeightLimit + 1e-6 && b.size.y > label.textHeightLimit - 0.3, "\(text) \(style): \(b.size.y)")
            let requested = Self.input(.character, style) { $0.labelCharacter = text }
            #expect(LabelPlateLayout(requested).description(requested: requested).contains("so it is scaled down to fit."), "\(text)")
        }
        // Capitals and digits keep their size in both forms
        for style in Self.styles {
            let v = Self.input(.letters, style).validated()
            for text in Self.sheet(.letters).texts + Self.sheet(.numbers).texts {
                #expect(LabelDesign(input: v, text: text).heightScale == 1, "\(text) \(style)")
            }
        }
        // A Label text with a descender is scaled for its height, and its tails follow the scaled width
        let label = LabelPlateLayout(Self.input(.label) { $0.labelText = "jg" }).label("jg")
        #expect(label.heightScale < 1 && label.tails == LabelPlateLayout.tails(for: "jg", input: Self.input(.label) { $0.labelText = "jg" }.validated()))
    }

    @Test(arguments: styles)
    func `a Label of 1, 2 or 3 tails seats in one, two neighbor or all three slots of a spine`(_ style: LabelDesign.TextStyle) async throws {
        let v = Self.input(.label, style).validated(), c = Self.slotCenters
        #expect(c.count == 3 && abs(c[1] - c[0] - 16) < 1e-9 && abs(c[2] - c[1] - 16) < 1e-9)
        let cases: [(String, [Double])] = [("I", [c[0]]), ("I", [c[2]]), ("A1", [(c[0] + c[1]) / 2]), ("A1", [(c[1] + c[2]) / 2]), ("A12", [c[1]]), ("SPRUE 12", [c[1]])]
        for (text, places) in cases {
            let label = LabelPlateLayout(Self.input(.label, style) { $0.labelText = text }).label(text)
            for x in places {
                // Each tail lies on a slot center
                #expect(label.tailOffsets.allSatisfy { t in c.contains { abs($0 - (x + t)) < 1e-9 } }, "\(text)")
                let seated = label.seated(label.fused(), at: x)
                let core = try await overlapVolume(seated, Self.base.core), skin = try await overlapVolume(seated, Self.base.skin)
                #expect(core < 1e-6 && skin < 1e-6, "\(text) \(label.tails) tails at \(x), \(style): \(core) \(skin)")
                // It stands 0.2 above the bed and ends 0.3 under the crest
                let b = try #require(try await measure(seated).bounds)
                #expect(abs(b.minimum.z - 0.2) < 1e-9 && b.maximum.z <= SprueHolderLayout(v).crestZ - 0.3 + 1e-6)
                #expect(abs(b.size.x - label.plateWidth) < 1e-6)
            }
        }
    }

    // MARK: The page

    /// The labels of the Labels section the executable `name` (in the build directory `configuration`)
    /// lists for the Labels model with `values` (labels and parameter strings), or nil when it is not
    /// built. The listing at the defaults gives the keys; one build with the values reports the
    /// parameters it used, as the customizer does.
    static func listedLabelSettings(_ executable: URL, values: [String: String]) throws -> [String]? {
        guard FileManager.default.isExecutableFile(atPath: executable.path) else { return nil }
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("sprue-labels-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        func run(_ request: [String: Any]) throws {
            let file = directory.appendingPathComponent("request.json")
            try JSONSerialization.data(withJSONObject: request).write(to: file)
            let process = Process()
            process.executableURL = executable
            process.environment = ProcessInfo.processInfo.environment.merging(["CADOVA_CUSTOMIZER_REQUEST": file.path]) { $1 }
            process.standardOutput = Pipe()
            process.standardError = Pipe()
            try process.run()
            process.waitUntilExit()
            #expect(process.terminationStatus == 0)
        }
        func section(_ parameters: [[String: Any]]) -> [String] {
            parameters.filter { $0["section"] as? String == "Labels" }.compactMap { $0["label"] as? String }
        }
        let listing = directory.appendingPathComponent("parameters.json")
        try run(["listParameters": listing.path])
        let catalog = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: listing)) as? [String: Any])
        let models = try #require(catalog["models"] as? [[String: Any]])
        // An executable built before the Labels model has none
        guard models.contains(where: { $0["name"] as? String == "Labels" }) else { return nil }
        // The Labels section is on the Labels tab only
        for model in models where model["name"] as? String != "Labels" {
            #expect(section(model["parameters"] as? [[String: Any]] ?? []).isEmpty, "\(model["name"] ?? "")")
        }
        let parameters = try #require(models.first { $0["name"] as? String == "Labels" }?["parameters"] as? [[String: Any]])
        if values.isEmpty { return section(parameters) }
        var keyed: [String: String] = [:]
        for (label, value) in values {
            keyed[try #require(parameters.first { $0["label"] as? String == label }?["key"] as? String)] = value
        }
        try run(["model": "Labels", "values": keyed, "output": directory.path, "preview": true])
        let info = try JSONSerialization.jsonObject(with: Data(contentsOf: directory.appendingPathComponent("Labels.parameters.json")))
        return section(try #require((info as? [String: Any])?["parameters"] as? [[String: Any]]))
    }

    /// The Labels settings the page lists for a type and a style, in a development or a release build.
    static func expectedLabelSettings(_ type: LabelType, _ style: LabelDesign.TextStyle, development: Bool) -> [String] {
        var labels = ["Label type", "Label font"]
        if type == .character { labels.append("Character") }
        if type == .label { labels += ["Label text", "Word wrap"] }
        labels.append("Text style")
        labels += style == .inset ? ["Inset depth"] : ["Raised height"] + (development ? ["Hull height", "Border width"] : [])
        if development { labels.append("Character height") }
        return labels
    }

    /// The executable next to the tests, a development build, and the release executable of the
    /// package, when it is built and is a release build (it has no Test plate model).
    static var executables: (development: URL, release: URL?) {
        let debug = Bundle(for: SVGReader.self).bundleURL.deletingLastPathComponent()
        let development = debug.appendingPathComponent("sprue-holder")
        // `.build/debug` or `.build/out/Products/Debug`, beside its release directory
        let releaseName = debug.lastPathComponent == "Debug" ? "Release" : "release"
        let release = debug.deletingLastPathComponent().appendingPathComponent(releaseName).appendingPathComponent("sprue-holder")
        return (development, FileManager.default.isExecutableFile(atPath: release.path) ? release : nil)
    }

    @Test func `the built page lists the Labels settings of each type and style, in the order of the spec`() throws {
        let (development, release) = Self.executables
        guard FileManager.default.isExecutableFile(atPath: development.path), try Self.listedLabelSettings(development, values: [:]) != nil else {
            Issue.record("the sprue-holder executable is not built next to the tests")
            return
        }
        var builds: [(URL, Bool)] = [(development, true)]
        // The release executable is a release build only when it was built without SPRUE_TEST_MODELS
        if let release, let listed = try Self.listedLabelSettings(release, values: [:]), !listed.contains("Character height") {
            builds.append((release, false))
        } else {
            print("PAGE LISTS the release executable is not a release build here; the release lists are checked from the source")
        }
        for (executable, isDevelopment) in builds {
            for (t, type) in LabelType.allCases.enumerated() {
                for (s, style) in Self.styles.enumerated() {
                    // Each build in another font, so every font is built through the page and Label
                    // font is listed for every type
                    let font = LabelFont.allCases[(2 * t + s) % LabelFont.allCases.count]
                    let listed = try #require(try Self.listedLabelSettings(executable, values: ["Label type": type.parameterString, "Text style": style.parameterString, "Label font": font.parameterString]))
                    #expect(listed == Self.expectedLabelSettings(type, style, development: isDevelopment), "\(isDevelopment ? "development" : "release") \(type) \(style) \(font): \(listed)")
                    if type == .letters || type == .character {
                        print("PAGE LISTS \(isDevelopment ? "development" : "release") \(type.displayName) \(style.displayName): \(listed.joined(separator: ", "))")
                    }
                }
            }
            // At the defaults: Letters, Inset
            #expect(try Self.listedLabelSettings(executable, values: [:]) == Self.expectedLabelSettings(.letters, .inset, development: isDevelopment))
        }
        // The release lists from the source: the development lists less the development settings
        let releaseSource = try PageSectionTests.release()
        let labels = PageSectionTests.declarations(in: releaseSource).filter { $0.section == "Labels" }.map(\.label)
        #expect(labels == ["Label type", "Label font", "Character", "Label text", "Word wrap", "Text style", "Inset depth", "Raised height"])
    }

    // MARK: Help

    static func help(_ label: String) throws -> String {
        try #require(HelpCatalog.entries.first { $0.label == label }).text
    }

    @Test func `the numbers the Labels help texts quote are the design's`() throws {
        func mm(_ x: Double) -> String { SVG.num(x) }
        let letters = Self.sheet(.letters), numbers = Self.sheet(.numbers)
        let inset = LabelDesign(input: SprueHolderInput.defaults.validated(), text: "A")
        let raised = LabelDesign(input: Self.input(.letters, .raised).validated(), text: "A")
        let type = try Self.help("Label type")
        #expect(type.contains("26 labels, A to Z, on one bed of \(letters.columns) columns by \(letters.rows) rows, \(mm(letters.size.x)) x \(SprueHolderDesign.mm((letters.size.y * 10).rounded() / 10)) mm"))
        #expect(type.contains("10 labels, 0 to 9, on \(numbers.columns) columns by \(numbers.rows) rows, \(mm(numbers.size.x)) x \(SprueHolderDesign.mm((numbers.size.y * 10).rounded() / 10)) mm"))
        #expect(type.contains("14 mm wide, its face \(SprueHolderDesign.mm(inset.plateHeight)) mm tall (\(SprueHolderDesign.mm(raised.plateHeight)) mm raised)"))
        #expect(type.contains("capitals 11 mm tall") && type.contains("3 mm apart") && LabelPlateLayout.gap == 3 && LabelText.capHeight == 11)
        let character = try Self.help("Character")
        #expect(character.contains("narrowed to 12 mm") && L.labelWidthCap == 12 && character.contains("of the Label font") && LabelFont.orbitron.fileName == "Orbitron-Bold")
        let text = try Self.help("Label text")
        #expect(text.contains("1 to 16 characters") && LabelPlateLayout.maximumLabelLength == 16 && L.labelPitch == 16)
        #expect(text.contains("at most \(mm(L.labelPlateMaximum)) mm wide, so it prints on a 256 mm bed") && L.labelPlateMaximum == 250)
        let font = try Self.help("Label font")
        #expect(LabelFont.allCases.allSatisfy { font.contains($0.displayName) } && font.contains("The default is Orbitron.") && font.contains("stay in Orbitron"))
        // The cap height of each font, inset
        var fonts = SprueHolderInput.defaults
        let caps = LabelFont.allCases.map { f -> String in
            fonts.labelFont = f
            return SprueHolderDesign.mm(LabelDesign(input: fonts.validated(), text: "").fontCapHeight)
        }
        #expect(font.contains("capitals \(caps[0]) mm tall in Orbitron, \(caps[2]) mm in Inter, \(caps[1]) mm in Noto Sans and \(caps[3]) mm in Liberation Mono, inset"), "\(caps)")
        for (width, tails, plate) in [(12.0, 1, 14.0), (28.0, 2, 30.0), (44.0, 3, 46.0)] {
            let label = LabelDesign(input: SprueHolderInput.defaults, text: "", tails: tails)
            #expect(abs(label.textWidthLimit - width) < 1e-9 && abs(label.plateWidth - plate) < 1e-9)
            #expect(text.contains("\(mm(width)) mm") && text.contains("\(mm(plate)) mm"), "\(width)")
        }
        let style = try Self.help("Text style")
        #expect(style.contains("0.6 mm on a hull 0.4 mm high") && style.contains("border 0.8 mm wide"))
        #expect(style.contains("ends 0.3 mm under the crest") && L.labelCrestMargin == 0.3)
        #expect(style.contains("\(SprueHolderDesign.mm(raised.topShortening)) mm shorter at its top edge than the inset plate, \(SprueHolderDesign.mm(raised.plateHeight)) mm instead of \(SprueHolderDesign.mm(inset.plateHeight)) mm"))
        let depth = try Self.help("Inset depth")
        #expect(depth.contains("from 0.4 to 1 mm in steps of 0.1 mm") && L.insetDepth == 0.4...1.0)
        #expect(depth.contains("1.6 mm at its thinnest") && depth.contains("leaves 0.6 mm") && abs(L.labelPlateMinimum - L.insetDepth.upperBound - 0.6) < 1e-9)
        let height = try Self.help("Raised height")
        let tallest = Self.input(.letters, .raised) { $0.raisedHeight = 1.2 }.validated().characterHeight
        let atEight = Self.input(.letters, .raised) { $0.raisedHeight = 0.8 }.validated().characterHeight
        let atNine = Self.input(.letters, .raised) { $0.raisedHeight = 0.9 }.validated().characterHeight
        #expect(height.contains("to \(SprueHolderDesign.mm(tallest)) mm at 1.2 mm") && atEight == 11 && atNine < 11, "\(tallest)")
        #expect(height.contains("from 0.4 to 1.2 mm in steps of 0.1 mm") && L.raisedHeight == 0.4...1.2 && height.contains("keeps 0.2 mm") && LabelDesign.borderGap == 0.2)
        let hull = try Self.help("Hull height"), border = try Self.help("Border width"), cap = try Self.help("Character height")
        #expect(hull.contains("from 0.2 to 0.8 mm") && L.hullHeight == 0.2...0.8)
        #expect(border.contains("from 0.4 to 1.2 mm") && L.borderWidth == 0.4...1.2 && border.contains("keeps 1 mm") && LabelDesign.textMargin == 1)
        #expect(cap.contains("from 6 to 11 mm in steps of 0.5 mm") && L.characterHeight == 6...11)
        // A border wider than 0.8 mm narrows a wide character and lowers the character height
        let wide = LabelDesign(input: Self.input(.letters, .raised) { $0.borderWidth = 1.0 }.validated(), text: "W")
        #expect(wide.textWidthLimit < 12 && LabelDesign(input: Self.input(.letters, .raised) { $0.borderWidth = 0.8 }.validated(), text: "W").textWidthLimit == 12)
        // The development settings say they appear for the Raised style
        for label in ["Raised height", "Hull height", "Border width"] {
            #expect(try Self.help(label).contains("The setting only appears for the Raised style."), "\(label)")
        }
        #expect(try Self.help("Inset depth").contains("The setting only appears for the Inset style."))
        for label in ["Label type", "Label font", "Character", "Label text", "Word wrap", "Text style", "Inset depth", "Raised height", "Hull height", "Border width", "Character height"] {
            #expect(!(try Self.help(label)).contains("\u{2014}"), "\(label)")
        }
    }

    // MARK: Documents

    @Test func `the README and the labels spec describe the Labels tab without em dashes`() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        for path in ["README.md", "docs/superpowers/specs/2026-12-14-sprue-labels-design.md"] {
            let text = try String(contentsOf: root.appending(path: path), encoding: .utf8)
            for phrase in ["Labels", "Label type", "Label font", "Letters", "Numbers", "Character", "Label text", "Word wrap", "Text style", "Inset depth", "Raised height",
                           "Hull height", "Border width", "Character height", "32 characters"] {
                #expect(text.contains(phrase), "\(path) \(phrase)")
            }
            #expect(text.contains("0.3 mm under the crest"), "\(path)")
            #expect(text.contains("accented capital"), "\(path): the height rule")
            #expect(!text.contains("\u{2014}"), "\(path)")
        }
    }

    @Test func `the Test: label slots description asks to keep the test label and its fill together with Multi-material on`() throws {
        let page = try PageSectionTests.mainSource()
        let range = try #require(PageSectionTests.modelRanges(in: page).first { $0.name == "Test: label slots" }?.range)
        let utf16 = page.utf16
        let model = String(utf16[utf16.index(utf16.startIndex, offsetBy: range.lowerBound)..<utf16.index(utf16.startIndex, offsetBy: range.upperBound)])!
        #expect(model.contains("slotsInput.multiMaterial ? \" The test label and its text fill both lie on the bed, so keep them together as one object in the slicer.\" : \"\""))
    }

    // MARK: Viewing

    /// Writes the beds and the seated labels for the viewer when `SPRUE_RENDER_DIR` is set.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"] != nil))
    func `write the labels for viewing`() async throws {
        let directory = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SPRUE_RENDER_DIR"]!)
        for type in LabelType.allCases {
            for style in Self.styles {
                for multiMaterial in [true, false] {
                    let sheet = Self.sheet(type, style, multiMaterial: multiMaterial)
                    let name = "labels \(type) \(style) \(multiMaterial ? "mm" : "single")"
                    try await ModelFileGenerator.build(named: name) { sheet.colored() }.write(to: directory.appending(path: "\(name).3mf"))
                }
            }
        }
        for text in ["I", "A1", "SPRUE 12"] {
            for style in Self.styles {
                let sheet = Self.sheet(.label, style) { $0.labelText = text }
                try await ModelFileGenerator.build(named: "label") { sheet.colored() }
                    .write(to: directory.appending(path: "label \(text) \(style).3mf"))
            }
        }
        // Seated in the base: half A with a 3-tail raised Label, half B side untouched; and singles
        let d = SprueHolderInput.defaults
        let base = SprueHolderDesign(d).base(), c = Self.slotCenters
        let label3 = LabelPlateLayout(Self.input(.label, .raised) { $0.labelText = "SPRUE 12" }).label("SPRUE 12")
        let label2 = LabelPlateLayout(Self.input(.label) { $0.labelText = "A1" }).label("A1")
        let single = LabelDesign(input: Self.input(.letters, .raised).validated(), text: "G")
        try await ModelFileGenerator.build(named: "seated") {
            base.core.inPart(name: "Core", color: d.coreColor)
            base.skin.inPart(name: "Skin", color: d.skinColor)
            label3.seated(label3.body(), at: c[1]).inPart(name: "Label", color: d.backboneColor)
            label3.seated(label3.textPart(), at: c[1]).inPart(name: "Label text", color: d.faceColor)
        }
        .write(to: directory.appending(path: "seated 3 tails raised.3mf"))
        try await ModelFileGenerator.build(named: "seated") {
            base.core.inPart(name: "Core", color: d.coreColor)
            base.skin.inPart(name: "Skin", color: d.skinColor)
            label2.seated(label2.body(), at: (c[0] + c[1]) / 2).inPart(name: "Label", color: d.backboneColor)
            label2.seated(label2.textPart(), at: (c[0] + c[1]) / 2).inPart(name: "Label text", color: d.faceColor)
            single.seated(single.body(), at: c[2]).inPart(name: "Single", color: d.backboneColor)
            single.seated(single.textPart(), at: c[2]).inPart(name: "Single text", color: d.faceColor)
        }
        .write(to: directory.appending(path: "seated 2 tails and 1.3mf"))
    }
}
