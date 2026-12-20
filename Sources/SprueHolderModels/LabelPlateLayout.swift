import Foundation
import Cadova

/// What the Labels tab makes.
public enum LabelType: String, CaseIterable, Sendable, ParameterChoice {
    /// 26 labels, A to Z.
    case letters
    /// 10 labels, 0 to 9.
    case numbers
    /// One label of the page's character.
    case character
    /// One plate of the page's label text, with one to three tails, as wide as its text needs.
    case label
    /// The standard set: half of the labels the Bandai kit manuals need, so two prints cover them.
    case standard

    public var displayName: String {
        switch self {
        case .letters: "Letters"
        case .numbers: "Numbers"
        case .character: "Character"
        case .label: "Label"
        case .standard: "Standard set"
        }
    }
}

/// The bed of the Labels model: the labels of the Label type in print orientation, face down, in a
/// grid of `ceil(sqrt(n))` columns and as many rows as they need, filled row by row from the top
/// left (seen from above, -X left and +Y up), `gap` apart, the bed centered on the origin. Every
/// label of a bed has the same plate, so the plate and the tails are one geometry for all of them.
///
/// The parts group the labels by material: with Multi-material on, the plates (the bodies) in the
/// backbone color and the text in the face color, as Labels and Label text for Letters and Numbers
/// and as Label and Label text for Character and Label; off, one part of fused labels in the
/// backbone color.
public struct LabelPlateLayout: Sendable {
    public let input: SprueHolderInput

    public init(_ input: SprueHolderInput) {
        self.input = input.validated()
    }

    typealias L = SprueHolderLimits

    /// The space between two labels on the bed, in mm.
    public static let gap = 3.0
    /// The most characters of a Label text.
    public static let maximumLabelLength = 16
    /// The most characters of a Label text with Word wrap on.
    public static let maximumWrappedLabelLength = 32
    /// The most tails a Label plate has: the slots of one spine.
    public static let maximumTails = 3

    public var profile: RearProfile { RearProfile(SprueHolderLayout(input)) }

    /// How many of each label the Bandai kit manuals need at most in one kit, found over the 1,935
    /// manuals of manual.bandai-hobby.net: the standard set prints half of each, so two prints
    /// cover the whole. Stands (B-prefixed), SB, PC, MP and other multi-letter sprues are left out,
    /// X is for the P-Bandai kits that reuse the runners of other kits.
    public static let standardTotals: [(text: String, count: Int)] = [
        ("A", 6), ("B", 7), ("C", 7), ("D", 6), ("E", 4), ("F", 4), ("G", 5), ("H", 4), ("I", 6),
        ("J", 6), ("K", 4), ("L", 4), ("M", 4), ("N", 4), ("O", 4), ("P", 3), ("Q", 6), ("R", 3),
        ("S", 3), ("T", 4), ("U", 2), ("V", 4), ("W", 3), ("X", 26), ("Y", 2), ("Z", 2),
        ("0", 0), ("1", 12), ("2", 13), ("3", 7), ("4", 2), ("5", 1), ("6", 1), ("7", 2), ("8", 1), ("9", 1),
    ]

    /// The labels of one print of the standard set: half of the total of each, rounded up, so an
    /// odd total prints one extra rather than one too few.
    public static func standardCount(_ total: Int) -> Int { (total + 1) / 2 }

    /// The text of each label of the bed, in order.
    public var texts: [String] {
        switch input.labelType {
        case .letters: (UnicodeScalar("A").value...UnicodeScalar("Z").value).map { String(UnicodeScalar($0)!) }
        case .numbers: (0...9).map(String.init)
        case .character: [input.labelCharacter]
        case .label: [input.labelText]
        case .standard: Self.standardTotals.flatMap { Array(repeating: $0.text, count: Self.standardCount($0.count)) }
        }
    }

    // MARK: The Label type

    /// The number of tails of a Label plate for its text: the fewest whose plate holds the text, or
    /// its longer line when it wraps (`lines(for:input:)`), at its size (12, 28 and 44 mm at the
    /// defaults), or three, the slots of a spine, with the plate grown wider than the tails for a
    /// wider text. A text of one character has one tail and is narrowed like a Character label.
    public static func tails(for text: String, input: SprueHolderInput) -> Int {
        guard text.count > 1 else { return 1 }
        let width = LabelDesign(input: input, text: text, lines: lines(for: text, input: input)).naturalTextWidth
        for tails in 1..<maximumTails {
            if width <= LabelDesign(input: input, text: text, tails: tails).textWidthLimit + 1e-9 { return tails }
        }
        return maximumTails
    }

    /// The label of one text of the bed: a single character narrowed to its plate, also for a Label
    /// text of one character, or for the Label type a plate of as many tails as the text needs, the
    /// plate grown wider than its three tails when the text is wider, the text at its size.
    public func label(_ text: String) -> LabelDesign {
        guard input.labelType == .label, text.count > 1 else { return LabelDesign(input: input, text: text) }
        return LabelDesign(input: input, text: text, lines: Self.lines(for: text, input: input),
                           tails: Self.tails(for: text, input: input), fit: .grown)
    }

    /// The lines of a Label text: the text, or with Word wrap on, for a text wider at its size on
    /// one line than three tails hold (44 mm at the defaults), its two `wrappedLines(_:)`.
    public static func lines(for text: String, input: SprueHolderInput) -> [String] {
        guard input.labelWordWrap, text.count > 1 else { return [text] }
        let width = LabelDesign(input: input, text: text).naturalTextWidth
        guard width > LabelDesign(input: input, text: text, tails: maximumTails).textWidthLimit + 1e-9 else { return [text] }
        return wrappedLines(text)
    }

    /// The two lines of a wrapped text: split at the space nearest the middle of the text, by
    /// characters, the first on a tie, the space dropped; or with no space, after the middle
    /// character, the first line one longer for an odd count. Each line is trimmed of spaces.
    public static func wrappedLines(_ text: String) -> [String] {
        let characters = Array(text)
        let middle = Double(characters.count) / 2
        func distance(_ i: Int) -> Double { abs(Double(i) + 0.5 - middle) }
        let split: (head: Int, tail: Int)
        if let space = characters.indices.filter({ characters[$0] == " " }).min(by: { distance($0) < distance($1) }) {
            split = (space, space + 1)
        } else {
            let half = (characters.count + 1) / 2
            split = (half, half)
        }
        return [String(characters[..<split.head]), String(characters[split.tail...])]
            .map { $0.trimmingCharacters(in: .whitespaces) }
    }

    /// The labels of the bed, in order.
    public var labels: [LabelDesign] { texts.map(label) }

    // MARK: The grid

    /// The columns of the grid: `ceil(sqrt(n))`.
    public var columns: Int { Int(Double(texts.count).squareRoot().rounded(.up)) }
    /// The rows of the grid.
    public var rows: Int { (texts.count + columns - 1) / columns }

    /// The size of one label on the bed: its plate outline.
    public var cell: (x: Double, y: Double) {
        let label = label(texts[0])
        return (label.plateWidth, label.plateHeight)
    }

    /// The size of the bed: the cells and the gaps between them.
    public var size: (x: Double, y: Double) {
        let c = cell
        return (Double(columns) * c.x + Double(columns - 1) * Self.gap, Double(rows) * c.y + Double(rows - 1) * Self.gap)
    }

    /// The center of label `i` on the bed.
    public func center(_ i: Int) -> Vector2D {
        let c = cell, s = size
        let column = i % columns, row = i / columns
        return Vector2D(-s.x / 2 + c.x / 2 + Double(column) * (c.x + Self.gap),
                        s.y / 2 - c.y / 2 - Double(row) * (c.y + Self.gap))
    }

    /// A part of each label, laid face down on its place on the bed.
    func onBed(_ part: (LabelDesign) -> any Geometry3D) -> any Geometry3D {
        let placed = labels.enumerated().map { i, label -> any Geometry3D in
            let c = center(i)
            return label.printOrientation(part(label)).translated(x: c.x, y: c.y)
        }
        return Union {
            for geometry in placed { geometry }
        }
    }

    /// The bodies of the bed: plates, tails, and the hulls and borders of the raised form.
    public func bodies() -> any Geometry3D { onBed { $0.body() } }
    /// The text of the bed: the inset fill or the raised text.
    public func text() -> any Geometry3D { onBed { $0.textPart() } }
    /// The labels of the bed in one material.
    public func fused() -> any Geometry3D { onBed { $0.fused() } }

    /// Whether any label of the bed has text to draw.
    public var hasText: Bool { texts.contains { LabelText.isVisible($0, font: input.labelFont) } }

    /// The name of the part of the plates: Labels for a set, Label for one.
    public var partName: String {
        input.labelType == .letters || input.labelType == .numbers || input.labelType == .standard ? "Labels" : "Label"
    }

    /// The name of the part of the text.
    public static let textPartName = "Label text"

    /// The Labels model. With `multiMaterial` on: the plates in the backbone color, named Labels or
    /// Label, and the text in the face color, named Label text, left out when no label has text.
    /// Both reach the bed, so a slicer loads them as two objects at the same place. Off: one part of
    /// fused labels, Labels or Label, in the backbone color, the inset cavities open.
    public func colored() -> any Geometry3D {
        if input.multiMaterial {
            return Union {
                bodies().inPart(name: partName, color: input.backboneColor)
                if hasText {
                    text().inPart(name: Self.textPartName, color: input.faceColor)
                }
            }
        }
        return fused().inPart(name: partName, color: input.backboneColor)
    }

    // MARK: Corrections

    /// The character of a Character label: the first character of `text` trimmed of spaces, or a
    /// space, a blank plate, when nothing is left or `font` has no glyph for it.
    public static func correctedCharacter(_ text: String, font: LabelFont = .orbitron) -> String {
        guard let first = text.trimmingCharacters(in: .whitespacesAndNewlines).first, LabelText.hasGlyph(first, font: font) else { return " " }
        return String(first)
    }

    /// The text of a Label plate: the characters of `text` that `font` has, trimmed of spaces at
    /// both ends, at most `maximumLabelLength` of them, or `maximumWrappedLabelLength` with
    /// `wordWrap` on; empty gives a blank plate.
    public static func correctedText(_ text: String, font: LabelFont = .orbitron, wordWrap: Bool = false) -> String {
        let known = String(text.filter { LabelText.hasGlyph($0, font: font) }).trimmingCharacters(in: .whitespaces)
        return String(known.prefix(maximumLength(wordWrap: wordWrap))).trimmingCharacters(in: .whitespaces)
    }

    /// The most characters of a Label text with Word wrap on or off.
    public static func maximumLength(wordWrap: Bool) -> Int {
        wordWrap ? maximumWrappedLabelLength : maximumLabelLength
    }

    // MARK: The description

    /// A length in mm as the descriptions write it.
    static func mm(_ value: Double) -> String { SprueHolderDesign.mm(value) }

    /// The short directions the Labels description starts with: how to seat a label.
    public static let directions = "Drop a label's tail into a slot from above and push it down until it clicks. "
        + "Lift it by its plate to take it out."

    /// The description of the Labels model: how a label fits, what the bed holds and how it prints,
    /// and how the page corrected `requested`, the page's settings before validation.
    public func description(requested: SprueHolderInput) -> String {
        let mm = Self.mm
        let style = input.textStyle == .inset ? "inset" : "raised"
        let font = input.labelFont
        let s = size
        let bed = "\(mm(s.x)) x \(mm(s.y)) mm"
        var parts: [String] = [Self.directions]
        switch input.labelType {
        case .letters, .numbers:
            let range = input.labelType == .letters ? "A to Z" : "0 to 9"
            parts.append("\(texts.count) labels, \(range), with \(style) text in \(font.displayName), face down on a bed of \(bed) in \(columns) columns and \(rows) rows.")
            parts += fontNote(label(texts[0]))
        case .standard:
            let total = Self.standardTotals.reduce(0) { $0 + $1.count }
            parts.append("The standard set: \(texts.count) labels with \(style) text in \(font.displayName), face down on a bed of \(bed) in \(columns) columns and \(rows) rows. It has half of the labels the Bandai kit manuals need in one kit, an odd count rounded up, so print it twice to cover all \(total): \(Self.standardSummary).")
            parts += fontNote(label(texts[0]))
        case .character:
            let what = LabelText.isVisible(input.labelCharacter, font: font) ? "of the character \(input.labelCharacter)" : "without text, a blank plate to close a slot"
            parts.append("One label \(what), with \(style) text in \(font.displayName), face down, \(bed).")
            parts += fontNote(label(input.labelCharacter))
            parts += heightNote(label(input.labelCharacter))
        case .label:
            let label = label(input.labelText)
            let slots = switch label.tails {
            case 1: "one tail, for any one slot"
            case 2: "two tails, for two neighbor slots: the left and the middle one or the middle and the right one"
            default: "three tails, for the three slots of a spine"
            }
            let what = LabelText.isVisible(input.labelText, font: font) ? "of the text \(input.labelText)" : "without text"
            parts.append("One plate \(what), with \(style) text in \(font.displayName), face down, \(bed), with \(slots).")
            if label.isWrapped {
                parts += wrapNote(label)
            } else {
                parts += fontNote(label)
                parts += heightNote(label)
            }
            parts += growthNote(label)
        }
        if input.multiMaterial {
            parts.append(hasText
                ? "Print it with no supports, the text in a second filament: the part Label text, in the face color, beside the part \(partName), in the backbone color. Both parts lie on the bed, so keep them together as one object in the slicer."
                : "Print it with no supports.")
        } else {
            parts.append(input.textStyle == .inset
                ? "Print it in one filament with no supports: the text is cut into the face."
                : "Print it in one filament with no supports.")
        }
        parts += corrections(requested: requested)
        return parts.joined(separator: " ")
    }

    /// The sentences that say a Label plate grows wider than its three tails to hold its text, and
    /// that, seated, it overhangs the base when it is wider than the base, or none.
    func growthNote(_ label: LabelDesign) -> [String] {
        guard label.plateWidth > label.tailsPlateWidth + 1e-9 else { return [] }
        let mm = Self.mm
        let width = label.naturalTextWidth
        let past = (label.plateWidth - label.tailsPlateWidth) / 2
        var notes = ["\(label.isWrapped ? "The longer line" : "The text") is \(mm(width)) mm wide with its capitals \(mm(label.characterHeight * label.heightScale)) mm tall, more than the \(mm(label.tailsPlateWidth - 2 * label.textMarginForStyle)) mm its three tails hold, so it keeps its size and the plate grows to \(mm(label.plateWidth)) mm, centered on the tails."]
        if width > label.textWidthLimit + 1e-9 {
            notes.append("A Label plate is at most \(mm(L.labelPlateMaximum)) mm wide, so it prints on a 256 mm bed, so the text is narrowed along X only to \(mm(label.textWidthLimit)) mm, its capitals still \(mm(label.characterHeight * label.heightScale)) mm tall.")
        }
        let base = input.width
        notes.append(label.plateWidth > base + 1e-9
            ? "Seated in the three slots of a spine, a label this long overhangs the base: it reaches \(mm(past)) mm past the outer slots on each side and \(mm((label.plateWidth - base) / 2)) mm past each side of the base, which is \(mm(base)) mm wide. Only its tails touch the base."
            : "Seated in the three slots of a spine, it reaches \(mm(past)) mm past the outer slots on each side, within the \(mm(base)) mm width of the base.")
        return notes
    }

    /// The sentence that says Word wrap set the text on two lines, with their cap height.
    func wrapNote(_ label: LabelDesign) -> [String] {
        let mm = Self.mm
        let single = LabelDesign(input: input, text: label.text).naturalTextWidth
        let limit = LabelDesign(input: input, text: label.text, tails: Self.maximumTails).textWidthLimit
        return ["On one line the text is \(mm(single)) mm wide, more than the \(mm(limit)) mm three tails hold, so Word wrap sets it on two lines, \(Self.list(label.lines)), with capitals \(mm(label.characterHeight * label.heightScale)) mm tall so both fit the face."]
    }

    /// The sentence that says the font is drawn smaller than the character height so that its
    /// tallest capital or digit fits the face, or none.
    func fontNote(_ label: LabelDesign) -> [String] {
        guard label.fontScale < 1 else { return [] }
        return ["Capitals are \(Self.mm(label.fontCapHeight)) mm tall in this font so that every letter fits."]
    }

    /// The sentence that says a text still taller than its face allows at the font's cap height is
    /// scaled down further, or none.
    func heightNote(_ label: LabelDesign) -> [String] {
        guard label.heightScale < label.fontScale - 1e-12 else { return [] }
        let mm = Self.mm
        let height = LabelText.height(label.text, font: label.font, capHeight: label.fontCapHeight)
        return ["The text is \(mm(height)) mm tall with its capitals \(mm(label.fontCapHeight)) mm tall, more than the \(mm(label.textHeightLimit)) mm the face allows, so it is scaled down to fit."]
    }

    /// How a description names a character: itself, or in words when it does not print.
    static func name(_ c: Character) -> String {
        if c == "\t" { return "a tab" }
        if c.isNewline { return "a line break" }
        if c.unicodeScalars.allSatisfy({ $0.properties.isWhitespace || $0.properties.generalCategory == .control || $0.properties.generalCategory == .format }) {
            return "the character U+" + c.unicodeScalars.map { String(format: "%04X", $0.value) }.joined(separator: " U+")
        }
        return String(c)
    }

    /// The counts of one print of the standard set, such as `A 3, B 4`, without the letters and
    /// digits that are not needed.
    static var standardSummary: String {
        standardTotals.filter { $0.count > 0 }.map { "\($0.text) \(standardCount($0.count))" }.joined(separator: ", ")
    }

    /// A list as a sentence writes it: `a, b and c`.
    static func list(_ items: [String]) -> String {
        items.count > 1 ? items.dropLast().joined(separator: ", ") + " and " + items.last! : items.first ?? ""
    }

    /// The sentences that say how the page corrected the requested settings.
    func corrections(requested: SprueHolderInput) -> [String] {
        var result: [String] = []
        let font = input.labelFont
        func has(_ c: Character) -> Bool { LabelText.hasGlyph(c, font: font) }
        switch input.labelType {
        case .character:
            let raw = requested.labelCharacter, trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if raw.isEmpty {
                result.append("The Character is empty, so the label is a blank plate.")
            } else if let first = trimmed.first, !has(first) {
                result.append("The label font, \(font.displayName), has no \(Self.name(first)), so the label is a blank plate.")
            } else if trimmed.count > 1 {
                result.append("The Character takes one character, so the label has the first, \(input.labelCharacter).")
            } else if !trimmed.isEmpty && trimmed != raw {
                result.append("The Character is trimmed of spaces, so the label has \(input.labelCharacter).")
            }
        case .label:
            let raw = requested.labelText
            var missing: [String] = []
            for c in raw where !has(c) && !missing.contains(Self.name(c)) { missing.append(Self.name(c)) }
            if !missing.isEmpty {
                result.append("The label font, \(font.displayName), has no \(Self.list(missing)), so the text leaves \(missing.count > 1 ? "them" : "it") out.")
            }
            let known = String(raw.filter(has)).trimmingCharacters(in: .whitespaces)
            if known.isEmpty {
                result.append("The Label text is empty, so the label is a blank plate.")
            } else if known.count > Self.maximumLength(wordWrap: input.labelWordWrap) {
                let count = input.labelText.count, limit = Self.maximumLength(wordWrap: input.labelWordWrap)
                let rule = "A Label text has at most \(limit) characters\(input.labelWordWrap ? " with Word wrap on" : "")"
                result.append(count < limit
                    ? "\(rule), so the label has the first \(limit), trimmed to the \(count) characters \(input.labelText)."
                    : "\(rule), so the label has the first \(limit), \(input.labelText).")
            }
        case .letters, .numbers, .standard:
            break
        }
        let height = clamp(requested.characterHeight, L.characterHeight)
        if input.characterHeight < height - 1e-9 {
            result.append("The character height is lowered to \(Self.mm(input.characterHeight)) mm, so the text keeps clear of the edge of the plate\(input.textStyle == .raised ? " and of the border" : "").")
        }
        return result
    }
}
