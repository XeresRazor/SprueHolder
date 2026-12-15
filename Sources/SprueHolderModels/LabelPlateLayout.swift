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
    /// One plate of the page's label text, with one to three tails.
    case label

    public var displayName: String {
        switch self {
        case .letters: "Letters"
        case .numbers: "Numbers"
        case .character: "Character"
        case .label: "Label"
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
    public static let maximumLabelLength = 8
    /// The most tails a Label plate has: the slots of one spine.
    public static let maximumTails = 3

    public var profile: RearProfile { RearProfile(SprueHolderLayout(input)) }

    /// The text of each label of the bed, in order.
    public var texts: [String] {
        switch input.labelType {
        case .letters: (UnicodeScalar("A").value...UnicodeScalar("Z").value).map { String(UnicodeScalar($0)!) }
        case .numbers: (0...9).map(String.init)
        case .character: [input.labelCharacter]
        case .label: [input.labelText]
        }
    }

    // MARK: The Label type

    /// The number of tails of a Label plate for its text: the fewest whose plate holds the text at
    /// the character height (12, 28 and 44 mm at the defaults), or three, with the text scaled down.
    /// A text of one character has one tail and is narrowed like a Character label.
    public static func tails(for text: String, input: SprueHolderInput) -> Int {
        guard text.count > 1 else { return 1 }
        let width = LabelText.width(text, capHeight: input.characterHeight)
            * LabelDesign(input: input, text: text).heightScale
        for tails in 1..<maximumTails {
            if width <= LabelDesign(input: input, text: text, tails: tails).textWidthLimit + 1e-9 { return tails }
        }
        return maximumTails
    }

    /// The label of one text of the bed: a single character narrowed to its plate, also for a Label
    /// text of one character, or for the Label type a plate of as many tails as the text needs, its
    /// text scaled down when it is wider.
    public func label(_ text: String) -> LabelDesign {
        guard input.labelType == .label, text.count > 1 else { return LabelDesign(input: input, text: text) }
        return LabelDesign(input: input, text: text, tails: Self.tails(for: text, input: input), fit: .scaled)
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
    public var hasText: Bool { texts.contains(where: LabelText.isVisible) }

    /// The name of the part of the plates: Labels for a set, Label for one.
    public var partName: String {
        input.labelType == .letters || input.labelType == .numbers ? "Labels" : "Label"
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
    /// space, a blank plate, when nothing is left or the font has no glyph for it.
    public static func correctedCharacter(_ text: String) -> String {
        guard let first = text.trimmingCharacters(in: .whitespacesAndNewlines).first, LabelText.hasGlyph(first) else { return " " }
        return String(first)
    }

    /// The text of a Label plate: the characters of `text` the font has, trimmed of spaces at both
    /// ends, at most `maximumLabelLength` of them; empty gives a blank plate.
    public static func correctedText(_ text: String) -> String {
        let known = String(text.filter(LabelText.hasGlyph)).trimmingCharacters(in: .whitespaces)
        return String(known.prefix(maximumLabelLength)).trimmingCharacters(in: .whitespaces)
    }

    // MARK: The description

    /// A length in mm as the descriptions write it.
    static func mm(_ value: Double) -> String { SprueHolderDesign.mm(value) }

    /// The description of the Labels model: what the bed holds, how it prints and how a label fits,
    /// and how the page corrected `requested`, the page's settings before validation.
    public func description(requested: SprueHolderInput) -> String {
        let mm = Self.mm
        let style = input.textStyle == .inset ? "inset" : "raised"
        let s = size
        let bed = "\(mm(s.x)) x \(mm(s.y)) mm"
        var parts: [String] = []
        switch input.labelType {
        case .letters, .numbers:
            let range = input.labelType == .letters ? "A to Z" : "0 to 9"
            parts.append("\(texts.count) labels, \(range), with \(style) text, face down on a bed of \(bed) in \(columns) columns and \(rows) rows.")
        case .character:
            let what = LabelText.isVisible(input.labelCharacter) ? "of the character \(input.labelCharacter)" : "without text, a blank plate to close a slot"
            parts.append("One label \(what), with \(style) text, face down, \(bed).")
            parts += heightNote(label(input.labelCharacter))
        case .label:
            let label = label(input.labelText)
            let slots = switch label.tails {
            case 1: "one tail, for any one slot"
            case 2: "two tails, for two neighbor slots: the left and the middle one or the middle and the right one"
            default: "three tails, for the three slots of a spine"
            }
            let what = LabelText.isVisible(input.labelText) ? "of the text \(input.labelText)" : "without text"
            parts.append("One plate \(what), with \(style) text, face down, \(bed), with \(slots).")
            parts += heightNote(label)
            if label.textScale < label.heightScale - 1e-12 {
                let width = LabelText.width(input.labelText, capHeight: input.characterHeight) * label.heightScale
                parts.append("The text is \(mm(width)) mm wide at the \(mm(input.characterHeight)) mm character height, so it is scaled down to \(mm(label.textWidthLimit)) mm wide, \(mm(input.characterHeight * label.textScale)) mm high.")
            }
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
        parts.append("To fit a label, drop its tail into a label slot of the base from above and push it down until it clicks; to take it out, lift it by the top of its plate.")
        parts += corrections(requested: requested)
        return parts.joined(separator: " ")
    }

    /// The sentence that says a text taller than its face allows is scaled down, or none.
    func heightNote(_ label: LabelDesign) -> [String] {
        guard label.heightScale < 1 else { return [] }
        let mm = Self.mm
        let height = LabelText.height(label.text, capHeight: label.characterHeight)
        return ["The text is \(mm(height)) mm tall at the \(mm(label.characterHeight)) mm character height, more than the \(mm(label.textHeightLimit)) mm the face allows, so it is scaled down to fit."]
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

    /// A list as a sentence writes it: `a, b and c`.
    static func list(_ items: [String]) -> String {
        items.count > 1 ? items.dropLast().joined(separator: ", ") + " and " + items.last! : items.first ?? ""
    }

    /// The sentences that say how the page corrected the requested settings.
    func corrections(requested: SprueHolderInput) -> [String] {
        var result: [String] = []
        switch input.labelType {
        case .character:
            let raw = requested.labelCharacter, trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if raw.isEmpty {
                result.append("The Character is empty, so the label is a blank plate.")
            } else if let first = trimmed.first, !LabelText.hasGlyph(first) {
                result.append("The label font has no \(Self.name(first)), so the label is a blank plate.")
            } else if trimmed.count > 1 {
                result.append("The Character takes one character, so the label has the first, \(input.labelCharacter).")
            } else if !trimmed.isEmpty && trimmed != raw {
                result.append("The Character is trimmed of spaces, so the label has \(input.labelCharacter).")
            }
        case .label:
            let raw = requested.labelText
            var missing: [String] = []
            for c in raw where !LabelText.hasGlyph(c) && !missing.contains(Self.name(c)) { missing.append(Self.name(c)) }
            if !missing.isEmpty {
                result.append("The label font has no \(Self.list(missing)), so the text leaves \(missing.count > 1 ? "them" : "it") out.")
            }
            let known = String(raw.filter(LabelText.hasGlyph)).trimmingCharacters(in: .whitespaces)
            if known.isEmpty {
                result.append("The Label text is empty, so the label is a blank plate.")
            } else if known.count > Self.maximumLabelLength {
                let count = input.labelText.count
                result.append(count < Self.maximumLabelLength
                    ? "A Label text has at most \(Self.maximumLabelLength) characters, so the label has the first \(Self.maximumLabelLength), trimmed to the \(count) characters \(input.labelText)."
                    : "A Label text has at most \(Self.maximumLabelLength) characters, so the label has the first \(Self.maximumLabelLength), \(input.labelText).")
            }
        case .letters, .numbers:
            break
        }
        let height = clamp(requested.characterHeight, L.characterHeight)
        if input.characterHeight < height - 1e-9 {
            result.append("The character height is lowered to \(Self.mm(input.characterHeight)) mm, so the text keeps clear of the edge of the plate\(input.textStyle == .raised ? " and of the border" : "").")
        }
        return result
    }
}
