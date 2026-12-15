import Foundation
import Cadova

/// The text of a label in one of the label fonts (`LabelFont`), at the font size that makes its
/// capital letters `capHeight` tall, so every font has the same cap height and lowercase letters,
/// digits and punctuation keep their natural proportions, centered by its bounding box. A text
/// wider than `maxWidth` is narrowed along X only, so every label keeps the same cap height.
/// `LabelDesign` passes each font its own cap height, the character height times the font scale
/// that fits its capitals and digits together (`capitalsHeight(font:capHeight:)`) to the face.
///
/// `width(_:font:capHeight:)` and `height(_:font:capHeight:)` give the size of a text as plain
/// numbers, from the font's own tables (`Metrics`), so the page can size a Label plate, fit a tall
/// glyph to the face and describe it before any geometry is built. `hasGlyph(_:font:)` tells which
/// characters a font has.
public enum LabelText {
    /// The cap height of a label's text.
    public static let capHeight = 11.0
    /// The font size the outlines are read at before they are scaled to the cap height.
    static let referenceSize = 10.0
    /// The capital that sets the cap height: flat at its top and bottom in every label font.
    static let capitalReference = "H"

    /// The outline of `text` in `font` with capitals `capHeight` tall and at most `maxWidth` wide
    /// (nil for no cap), centered on the origin by its bounding box. A text with nothing to draw,
    /// such as a space, has an empty outline.
    public static func outline(_ text: String, font: LabelFont = .orbitron, capHeight: Double = capHeight,
                               maxWidth: Double? = SprueHolderLimits.labelWidthCap) -> any Geometry2D {
        guard isVisible(text, font: font) else { return Empty() }
        return fontOutline(capitalReference, font: font)
            .measuringBounds { _, capital -> any Geometry2D in
                let scale = capHeight / capital.size.y
                return fontOutline(text, font: font)
                    .measuringBounds { outline, box -> any Geometry2D in
                        let width = box.size.x * scale
                        let x = maxWidth.map { width > $0 ? $0 / box.size.x : scale } ?? scale
                        return outline
                            .translated(-box.center)
                            .scaled(x: x, y: scale)
                    }
            }
    }

    /// The outline of `text` set by Cadova in the font file of `font` at the reference size,
    /// centered on the origin, the same way `TestPieceDesign.labelOutline` sets Orbitron. A font
    /// that is missing stops the build, so a label is never blank by accident.
    static func fontOutline(_ text: String, font: LabelFont) -> any Geometry2D {
        guard let file = font.fileURL else {
            fatalError("The label font \(font.fileName).ttf is missing from the SprueHolderResources bundle")
        }
        return Text(text)
            .withFont(font.family, style: font.styleName, size: referenceSize, from: file)
            .withTextAlignment(horizontal: .center, vertical: .center)
    }

    // MARK: Plain numbers

    /// Whether `font` has a glyph for every scalar of `character`. Control characters, such as a
    /// tab or a line break, never count, even where a font maps them to an empty glyph.
    public static func hasGlyph(_ character: Character, font: LabelFont = .orbitron) -> Bool {
        let metrics = Metrics.of(font)
        return character.unicodeScalars.allSatisfy { $0.properties.generalCategory != .control && metrics.glyph(for: $0) != nil }
    }

    /// Whether `text` draws anything in `font`: some character of it has an outline there.
    public static func isVisible(_ text: String, font: LabelFont = .orbitron) -> Bool {
        let metrics = Metrics.of(font)
        return text.unicodeScalars.contains {
            $0.properties.generalCategory != .control && metrics.glyph(for: $0).flatMap(metrics.bounds(of:)) != nil
        }
    }

    /// The width of the bounding box of `text` set in `font` with capitals `capHeight` tall, in mm,
    /// as the font's tables give it: the advances and the kerning of the glyphs, and the extents of
    /// the first and the last outline. 0 for a text with nothing to draw.
    public static func width(_ text: String, font: LabelFont = .orbitron, capHeight: Double = capHeight) -> Double {
        let metrics = Metrics.of(font)
        return metrics.extent(of: text).map { ($0.upperBound - $0.lowerBound) * capHeight / metrics.capUnits } ?? 0
    }

    /// The height of the bounding box of `text` set in `font` with capitals `capHeight` tall, in
    /// mm, from the glyph boxes of the font's tables: 11 mm for capitals, more for a glyph with a
    /// descender, an accent or a tall ascender, such as j, g, $ or an accented capital. 0 for a text
    /// with nothing to draw.
    public static func height(_ text: String, font: LabelFont = .orbitron, capHeight: Double = capHeight) -> Double {
        let metrics = Metrics.of(font)
        let boxes = text.unicodeScalars.compactMap { metrics.glyph(for: $0).flatMap(metrics.bounds(of:)) }
        guard let low = boxes.map(\.yMin).min(), let high = boxes.map(\.yMax).max() else { return 0 }
        return Double(high - low) * capHeight / metrics.capUnits
    }

    /// The capitals and digits of the Letters and Numbers types, A to Z and 0 to 9: their height
    /// together sets the text scale of a font (`LabelDesign.fontScale`).
    public static let fontScaleCharacters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")

    /// The height of `fontScaleCharacters` together in `font` with capitals `capHeight` tall, in mm,
    /// from the glyph boxes of the font's tables: from the lowest bottom to the highest top of their
    /// glyphs, `height(_:font:capHeight:)` of a text of all of them. It is the tallest any text of
    /// capitals and digits can be: more than the cap height for a capital with a tail below the
    /// baseline, such as J or Q in some fonts, and for the round tops of O or S.
    public static func capitalsHeight(font: LabelFont = .orbitron, capHeight: Double = capHeight) -> Double {
        let metrics = Metrics.of(font)
        return metrics.capitalsUnits * capHeight / metrics.capUnits
    }

    /// Every character `font` has a visible glyph for, in the order of its character map, without
    /// the control characters.
    public static func glyphCharacters(font: LabelFont = .orbitron) -> [Character] {
        let metrics = Metrics.of(font)
        var seen: Set<UInt32> = []
        return metrics.segments.flatMap { s -> [Character] in
            guard s.end >= s.start, s.end - s.start < 0x10000 else { return [] }
            return (s.start...s.end).compactMap { value -> Character? in
                guard let scalar = Unicode.Scalar(value), scalar.properties.generalCategory != .control,
                      seen.insert(value).inserted, let glyph = metrics.glyph(for: scalar),
                      metrics.bounds(of: glyph) != nil else { return nil }
                return Character(scalar)
            }
        }
    }

    /// The tables of a TrueType font the label text needs: the character map, the advances, the
    /// glyph boxes and the pair kerning of the `kern` feature, in font units. Each character is
    /// taken as one glyph, as the shaper sets the label fonts.
    struct Metrics: Sendable {
        /// One subtable of a pair kerning lookup.
        enum PairTable: Sendable {
            /// Format 1: the pairs of each first glyph and their change of its advance.
            case pairs([Int: [Int: Int]])
            /// Format 2: the classes of the first and the second glyph, and where the matrix of
            /// values lies in the font, one record of `recordSize` bytes per pair of classes, the
            /// advance `advance` bytes into it.
            case classes(first: [Int: Int], class1: [Int: Int], class2: [Int: Int], count1: Int, count2: Int,
                         matrix: Int, recordSize: Int, advance: Int)
        }

        let data: Data
        let tables: [String: Int]
        let indexToLocFormat: Int
        let numberOfHMetrics: Int
        /// The character map: the ranges of format 4 or 6 or the groups of format 12.
        let segments: [(start: UInt32, end: UInt32, delta: Int, rangeOffset: Int, glyphStart: Int?)]
        /// The format of the character map subtable the segments come from.
        let cmapFormat: Int
        /// The pair kerning lookups of the kern feature, each a list of subtables.
        let kernLookups: [[PairTable]]
        /// The height of the capital H in font units, which the cap height scales to.
        let capUnits: Double
        /// The cap height the font declares in its OS/2 table (version 2 or later), or nil.
        let declaredCapHeight: Int?
        /// The height of the glyph boxes of `LabelText.fontScaleCharacters` together in font units.
        private(set) var capitalsUnits = 0.0

        /// The tables of each label font, read once. Like `LabelText.fontOutline`, a font that is
        /// missing or cannot be read stops the build, so a label is never blank by accident.
        static let orbitron = load(.orbitron)
        static let notoSans = load(.notoSans)
        static let inter = load(.inter)
        static let liberationMono = load(.liberationMono)

        static func of(_ font: LabelFont) -> Metrics {
            switch font {
            case .orbitron: orbitron
            case .notoSans: notoSans
            case .inter: inter
            case .liberationMono: liberationMono
            }
        }

        static func load(_ font: LabelFont) -> Metrics {
            guard let url = font.fileURL, let data = try? Data(contentsOf: url), let metrics = Metrics(data) else {
                fatalError("The label font \(font.fileName).ttf is missing from the SprueHolderResources bundle or cannot be read")
            }
            return metrics
        }

        init?(_ data: Data) {
            self.data = data
            let bytes = [UInt8](data)
            func u16(_ o: Int) -> Int { o >= 0 && o + 1 < bytes.count ? Int(bytes[o]) << 8 | Int(bytes[o + 1]) : 0 }
            func s16(_ o: Int) -> Int { Int(Int16(truncatingIfNeeded: u16(o))) }
            func u32(_ o: Int) -> UInt32 { UInt32(u16(o)) << 16 | UInt32(u16(o + 2)) }
            var tables: [String: Int] = [:]
            for i in 0..<u16(4) {
                let record = 12 + 16 * i
                guard record + 16 <= bytes.count else { return nil }
                let tag = String(decoding: bytes[record..<record + 4], as: UTF8.self)
                tables[tag] = Int(u32(record + 8))
            }
            guard let head = tables["head"], let hhea = tables["hhea"], let cmap = tables["cmap"],
                  tables["hmtx"] != nil, tables["loca"] != nil, tables["glyf"] != nil else { return nil }
            self.tables = tables
            indexToLocFormat = s16(head + 50)
            numberOfHMetrics = u16(hhea + 34)

            // The character map: a Unicode subtable of format 12, or else of format 4, or else of
            // format 6
            let rank = [12: 3, 4: 2, 6: 1]
            var best: (offset: Int, format: Int)?
            for i in 0..<u16(cmap + 2) {
                let platform = u16(cmap + 4 + 8 * i), encoding = u16(cmap + 6 + 8 * i)
                let offset = cmap + Int(u32(cmap + 8 + 8 * i)), format = u16(offset)
                let unicode = platform == 0 || (platform == 3 && (encoding == 1 || encoding == 10))
                guard unicode, let r = rank[format] else { continue }
                if best == nil || r > rank[best!.format]! { best = (offset, format) }
            }
            guard let table = best else { return nil }
            cmapFormat = table.format
            var segments: [(start: UInt32, end: UInt32, delta: Int, rangeOffset: Int, glyphStart: Int?)] = []
            switch table.format {
            case 12:
                for g in 0..<Int(u32(table.offset + 12)) {
                    let o = table.offset + 16 + 12 * g
                    segments.append((u32(o), u32(o + 4), 0, 0, Int(u32(o + 8))))
                }
            case 6:
                // One range from the first code, its glyphs in an array: a range offset with no delta
                let first = u16(table.offset + 6), count = u16(table.offset + 8)
                if count > 0 {
                    segments.append((UInt32(first), UInt32(first + count - 1), 0, table.offset + 10, nil))
                }
            default:
                let count = u16(table.offset + 6) / 2
                let ends = table.offset + 14, starts = ends + 2 * count + 2
                let deltas = starts + 2 * count, offsets = deltas + 2 * count
                for s in 0..<count {
                    // A range offset counts from where it is stored, so keep that position with it
                    let rangeOffset = u16(offsets + 2 * s)
                    segments.append((UInt32(u16(starts + 2 * s)), UInt32(u16(ends + 2 * s)), s16(deltas + 2 * s),
                                     rangeOffset == 0 ? 0 : offsets + 2 * s + rangeOffset, nil))
                }
            }
            self.segments = segments

            // The pair kerning of the lookups of the kern feature (PairPos formats 1 and 2)
            var lookupsOut: [[PairTable]] = []
            if let gpos = tables["GPOS"] {
                let features = gpos + u16(gpos + 6), lookups = gpos + u16(gpos + 8)
                var kernLookups: Set<Int> = []
                for f in 0..<u16(features) {
                    let tag = String(decoding: bytes[(features + 2 + 6 * f)..<(features + 6 + 6 * f)], as: UTF8.self)
                    guard tag == "kern" else { continue }
                    let feature = features + u16(features + 6 + 6 * f)
                    kernLookups.formUnion((0..<u16(feature + 2)).map { u16(feature + 4 + 2 * $0) })
                }
                func coverage(_ o: Int) -> [Int: Int] {
                    var result: [Int: Int] = [:]
                    if u16(o) == 1 {
                        for i in 0..<u16(o + 2) { result[u16(o + 4 + 2 * i)] = i }
                    } else {
                        for r in 0..<u16(o + 2) {
                            let range = o + 4 + 6 * r, start = u16(range), index = u16(range + 4)
                            for g in start...max(start, u16(range + 2)) { result[g] = index + g - start }
                        }
                    }
                    return result
                }
                func classes(_ o: Int) -> [Int: Int] {
                    var result: [Int: Int] = [:]
                    if u16(o) == 1 {
                        let start = u16(o + 2)
                        for i in 0..<u16(o + 4) { result[start + i] = u16(o + 6 + 2 * i) }
                    } else {
                        for r in 0..<u16(o + 2) {
                            let range = o + 4 + 6 * r, start = u16(range)
                            for g in start...max(start, u16(range + 2)) { result[g] = u16(range + 4) }
                        }
                    }
                    return result
                }
                /// The size of a value record and where its X advance lies in it, if it has one
                func record(_ format: Int) -> (size: Int, advance: Int?) {
                    let size = 2 * format.nonzeroBitCount
                    return (size, format & 4 != 0 ? 2 * (format & 3).nonzeroBitCount : nil)
                }
                for index in kernLookups.sorted() {
                    let lookup = lookups + u16(lookups + 2 + 2 * index)
                    var subtables: [PairTable] = []
                    for s in 0..<u16(lookup + 4) {
                        var type = u16(lookup)
                        var sub = lookup + u16(lookup + 6 + 2 * s)
                        if type == 9 { type = u16(sub + 2); sub += Int(u32(sub + 4)) }
                        guard type == 2 else { continue }
                        let first = coverage(sub + u16(sub + 2))
                        let v1 = record(u16(sub + 4)), v2 = record(u16(sub + 6))
                        guard let advance = v1.advance else { continue }
                        if u16(sub) == 1 {
                            var pairs: [Int: [Int: Int]] = [:]
                            for (glyph, i) in first {
                                let set = sub + u16(sub + 10 + 2 * i)
                                var seconds: [Int: Int] = [:]
                                for p in 0..<u16(set) {
                                    let pair = set + 2 + p * (2 + v1.size + v2.size)
                                    if seconds[u16(pair)] == nil { seconds[u16(pair)] = s16(pair + 2 + advance) }
                                }
                                pairs[glyph] = seconds
                            }
                            subtables.append(.pairs(pairs))
                        } else if u16(sub) == 2 {
                            subtables.append(.classes(first: first, class1: classes(sub + u16(sub + 8)),
                                                      class2: classes(sub + u16(sub + 10)),
                                                      count1: u16(sub + 12), count2: u16(sub + 14),
                                                      matrix: sub + 16, recordSize: v1.size + v2.size, advance: advance))
                        }
                    }
                    if !subtables.isEmpty { lookupsOut.append(subtables) }
                }
            }
            kernLookups = lookupsOut

            // The cap height: the height of the outline of H
            var cap = 1.0
            if let h = Self.glyph(for: "H", in: segments, u16: u16) {
                let loca = tables["loca"]!
                let (start, end) = indexToLocFormat == 0
                    ? (2 * u16(loca + 2 * h), 2 * u16(loca + 2 * h + 2))
                    : (Int(u32(loca + 4 * h)), Int(u32(loca + 4 * h + 4)))
                if end > start {
                    let o = tables["glyf"]! + start
                    cap = Double(s16(o + 8) - s16(o + 4))
                }
            }
            capUnits = cap
            if let os2 = tables["OS/2"], u16(os2) >= 2 { declaredCapHeight = s16(os2 + 88) } else { declaredCapHeight = nil }
            let capitals = LabelText.fontScaleCharacters.flatMap(\.unicodeScalars).compactMap { glyph(for: $0).flatMap(bounds(of:)) }
            if let low = capitals.map(\.yMin).min(), let high = capitals.map(\.yMax).max() {
                capitalsUnits = Double(high - low)
            } else {
                capitalsUnits = cap
            }
        }

        private func u16(_ o: Int) -> Int {
            o >= 0 && o + 1 < data.count ? Int(data[data.startIndex + o]) << 8 | Int(data[data.startIndex + o + 1]) : 0
        }
        private func s16(_ o: Int) -> Int { Int(Int16(truncatingIfNeeded: u16(o))) }
        private func u32(_ o: Int) -> Int { u16(o) << 16 | u16(o + 2) }

        /// The glyph of a scalar in `segments`, or nil when the font has none.
        private static func glyph(for scalar: Unicode.Scalar, in segments: [(start: UInt32, end: UInt32, delta: Int, rangeOffset: Int, glyphStart: Int?)],
                                  u16: (Int) -> Int) -> Int? {
            let c = scalar.value
            guard let s = segments.first(where: { c >= $0.start && c <= $0.end }) else { return nil }
            let glyph: Int
            if let start = s.glyphStart {
                glyph = start + Int(c - s.start)
            } else if s.rangeOffset == 0 {
                glyph = (Int(c) + s.delta) & 0xFFFF
            } else {
                let g = u16(s.rangeOffset + 2 * Int(c - s.start))
                glyph = g == 0 ? 0 : (g + s.delta) & 0xFFFF
            }
            return glyph == 0 ? nil : glyph
        }

        /// The glyph of a scalar, or nil when the font has none.
        func glyph(for scalar: Unicode.Scalar) -> Int? {
            Self.glyph(for: scalar, in: segments, u16: u16)
        }

        /// The advance of a glyph.
        func advance(of glyph: Int) -> Int {
            u16(tables["hmtx"]! + 4 * min(glyph, numberOfHMetrics - 1))
        }

        /// The box of a glyph's outline, or nil for a glyph with no outline, such as a space.
        func bounds(of glyph: Int) -> (xMin: Int, yMin: Int, xMax: Int, yMax: Int)? {
            let loca = tables["loca"]!
            let (start, end) = indexToLocFormat == 0
                ? (2 * u16(loca + 2 * glyph), 2 * u16(loca + 2 * glyph + 2))
                : (u32(loca + 4 * glyph), u32(loca + 4 * glyph + 4))
            guard end > start else { return nil }
            let o = tables["glyf"]! + start
            return (s16(o + 2), s16(o + 4), s16(o + 6), s16(o + 8))
        }

        /// The change of the advance of `first` before `second`: the sum over the kern lookups of
        /// the value of the first subtable of each that applies to the pair, as the shaper does.
        func kerning(_ first: Int, _ second: Int) -> Int {
            var total = 0
            for lookup in kernLookups {
                search: for table in lookup {
                    switch table {
                    case .pairs(let pairs):
                        if let value = pairs[first]?[second] {
                            total += value
                            break search
                        }
                    case let .classes(covered, class1, class2, count1, count2, matrix, recordSize, advance):
                        guard covered[first] != nil else { continue }
                        let c1 = class1[first] ?? 0, c2 = class2[second] ?? 0
                        guard c1 < count1, c2 < count2 else { continue }
                        total += s16(matrix + (c1 * count2 + c2) * recordSize + advance)
                        break search
                    }
                }
            }
            return total
        }

        /// The number of kerned glyph pairs listed one by one, and of class pair subtables.
        var kerningCounts: (pairs: Int, classTables: Int) {
            var pairs = 0, classTables = 0
            for table in kernLookups.joined() {
                switch table {
                case .pairs(let p): pairs += p.values.reduce(0) { $0 + $1.count }
                case .classes: classTables += 1
                }
            }
            return (pairs, classTables)
        }

        /// The extent along X of the outlines of `text` set from the origin, in font units, or nil
        /// when nothing of it has an outline. Characters the font does not have are left out.
        func extent(of text: String) -> ClosedRange<Double>? {
            var x = 0, previous: Int?, low: Int?, high: Int?
            for scalar in text.unicodeScalars {
                guard scalar.properties.generalCategory != .control, let glyph = glyph(for: scalar) else { continue }
                if let previous { x += kerning(previous, glyph) }
                if let b = bounds(of: glyph) {
                    low = min(low ?? x + b.xMin, x + b.xMin)
                    high = max(high ?? x + b.xMax, x + b.xMax)
                }
                x += advance(of: glyph)
                previous = glyph
            }
            guard let low, let high else { return nil }
            return Double(low)...Double(high)
        }
    }
}
