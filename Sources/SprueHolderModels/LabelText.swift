import Foundation
import Cadova

/// The text of a label: Orbitron Bold at the font size that makes capital letters
/// `capHeight` tall, so lowercase letters, digits and punctuation keep their natural proportions,
/// centered by its bounding box. A text wider than `maxWidth` is narrowed along X only, so every
/// label keeps the same cap height.
///
/// `width(_:capHeight:)` and `height(_:capHeight:)` give the size of a text as plain numbers, from
/// the font's own tables (`Metrics`), so the page can choose the tails of a Label plate, fit a tall
/// glyph to the face and describe it before any geometry is built. `hasGlyph(_:)` tells which
/// characters the font has.
public enum LabelText {
    /// The weight of the label font.
    public static let weight = FontWeight.bold
    /// The cap height of a label's text.
    public static let capHeight = 11.0
    /// The font size the outlines are read at before they are scaled to the cap height.
    static let referenceSize = 10.0
    /// The capital that sets the cap height: flat at its top and bottom.
    static let capitalReference = "H"

    /// The outline of `text` with capitals `capHeight` tall and at most `maxWidth` wide (nil for no
    /// cap), centered on the origin by its bounding box. A text with nothing to draw, such as a
    /// space, has an empty outline.
    public static func outline(_ text: String, capHeight: Double = capHeight, maxWidth: Double? = SprueHolderLimits.labelWidthCap) -> any Geometry2D {
        guard isVisible(text) else { return Empty() }
        return TestPieceDesign.labelOutline(capitalReference, weight: weight, size: referenceSize)
            .measuringBounds { _, capital -> any Geometry2D in
                let scale = capHeight / capital.size.y
                return TestPieceDesign.labelOutline(text, weight: weight, size: referenceSize)
                    .measuringBounds { outline, box -> any Geometry2D in
                        let width = box.size.x * scale
                        let x = maxWidth.map { width > $0 ? $0 / box.size.x : scale } ?? scale
                        return outline
                            .translated(-box.center)
                            .scaled(x: x, y: scale)
                    }
            }
    }

    // MARK: Plain numbers

    /// Whether the font has a glyph for every scalar of `character`.
    public static func hasGlyph(_ character: Character) -> Bool {
        let metrics = Metrics.bold
        return character.unicodeScalars.allSatisfy { metrics.glyph(for: $0) != nil }
    }

    /// Whether `text` draws anything: some character of it has an outline in the font.
    public static func isVisible(_ text: String) -> Bool {
        let metrics = Metrics.bold
        return text.unicodeScalars.contains { metrics.glyph(for: $0).flatMap(metrics.bounds(of:)) != nil }
    }

    /// The width of the bounding box of `text` set with capitals `capHeight` tall, in mm, as the
    /// font's tables give it: the advances and the kerning of the glyphs, and the extents of the
    /// first and the last outline. 0 for a text with nothing to draw.
    public static func width(_ text: String, capHeight: Double = capHeight) -> Double {
        let metrics = Metrics.bold
        return metrics.extent(of: text).map { ($0.upperBound - $0.lowerBound) * capHeight / metrics.capUnits } ?? 0
    }

    /// The height of the bounding box of `text` set with capitals `capHeight` tall, in mm, from the
    /// glyph boxes of the font's tables: 11 mm for capitals, more for a glyph with a descender, an
    /// accent or a tall ascender, such as j, g, $ or an accented capital. 0 for a text with nothing to
    /// draw.
    public static func height(_ text: String, capHeight: Double = capHeight) -> Double {
        let metrics = Metrics.bold
        let boxes = text.unicodeScalars.compactMap { metrics.glyph(for: $0).flatMap(metrics.bounds(of:)) }
        guard let low = boxes.map(\.yMin).min(), let high = boxes.map(\.yMax).max() else { return 0 }
        return Double(high - low) * capHeight / metrics.capUnits
    }

    /// Every character the label font has a visible glyph for, in the order of its character map.
    public static var glyphCharacters: [Character] {
        let metrics = Metrics.bold
        return metrics.segments.flatMap { s -> [Character] in
            guard s.end >= s.start, s.end - s.start < 0x10000 else { return [] }
            return (s.start...s.end).compactMap { value -> Character? in
                guard let scalar = Unicode.Scalar(value), let glyph = metrics.glyph(for: scalar),
                      metrics.bounds(of: glyph) != nil else { return nil }
                return Character(scalar)
            }
        }
    }

    /// The tables of a TrueType font the label text needs: the character map, the advances, the
    /// glyph boxes and the pair kerning of the `kern` feature, in font units. The font has no
    /// default substitutions, so each character is one glyph, as the shaper sets it.
    struct Metrics: Sendable {
        let data: Data
        let tables: [String: Int]
        let indexToLocFormat: Int
        let numberOfHMetrics: Int
        /// The character map: the ranges of format 4 or the groups of format 12.
        let segments: [(start: UInt32, end: UInt32, delta: Int, rangeOffset: Int, glyphStart: Int?)]
        /// The kerning of a pair of glyphs: the change of the first glyph's advance.
        let kerning: [UInt32: Int]

        /// The Orbitron Bold of the labels, read once. Like `TestPieceDesign.labelOutline`, a font that
        /// is missing or cannot be read stops the build, so a label is never blank by accident.
        static let bold: Metrics = {
            guard let url = LabelText.weight.fileURL, let data = try? Data(contentsOf: url), let metrics = Metrics(data) else {
                fatalError("The label font \(LabelText.weight.fileName).ttf is missing from the SprueHolderResources bundle or cannot be read")
            }
            return metrics
        }()

        /// The height of the capital H in font units, which the cap height scales to.
        var capUnits: Double {
            guard let h = glyph(for: "H"), let box = bounds(of: h) else { return 1 }
            return Double(box.yMax - box.yMin)
        }

        init?(_ data: Data) {
            self.data = data
            let bytes = [UInt8](data)
            func u16(_ o: Int) -> Int { o + 1 < bytes.count ? Int(bytes[o]) << 8 | Int(bytes[o + 1]) : 0 }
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

            // The character map: the Unicode subtable of format 12, or else of format 4
            var best: (offset: Int, format: Int)?
            for i in 0..<u16(cmap + 2) {
                let platform = u16(cmap + 4 + 8 * i), encoding = u16(cmap + 6 + 8 * i)
                let offset = cmap + Int(u32(cmap + 8 + 8 * i)), format = u16(offset)
                let unicode = platform == 0 || (platform == 3 && (encoding == 1 || encoding == 10))
                guard unicode, format == 4 || format == 12 else { continue }
                if best == nil || format > best!.format { best = (offset, format) }
            }
            guard let table = best else { return nil }
            var segments: [(start: UInt32, end: UInt32, delta: Int, rangeOffset: Int, glyphStart: Int?)] = []
            if table.format == 12 {
                for g in 0..<Int(u32(table.offset + 12)) {
                    let o = table.offset + 16 + 12 * g
                    segments.append((u32(o), u32(o + 4), 0, 0, Int(u32(o + 8))))
                }
            } else {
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
            var kerning: [UInt32: Int] = [:]
            if let gpos = tables["GPOS"] {
                let features = gpos + u16(gpos + 6), lookups = gpos + u16(gpos + 8)
                var kernLookups: [Int] = []
                for f in 0..<u16(features) {
                    let tag = String(decoding: bytes[(features + 2 + 6 * f)..<(features + 6 + 6 * f)], as: UTF8.self)
                    guard tag == "kern" else { continue }
                    let feature = features + u16(features + 6 + 6 * f)
                    kernLookups += (0..<u16(feature + 2)).map { u16(feature + 4 + 2 * $0) }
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
                for index in Set(kernLookups) {
                    let lookup = lookups + u16(lookups + 2 + 2 * index)
                    var type = u16(lookup)
                    for s in 0..<u16(lookup + 4) {
                        var sub = lookup + u16(lookup + 6 + 2 * s)
                        if type == 9 { type = u16(sub + 2); sub += Int(u32(sub + 4)) }
                        guard type == 2 else { continue }
                        let first = coverage(sub + u16(sub + 2))
                        let v1 = record(u16(sub + 4)), v2 = record(u16(sub + 6))
                        guard let advance = v1.advance else { continue }
                        if u16(sub) == 1 {
                            for (glyph, i) in first {
                                let set = sub + u16(sub + 10 + 2 * i)
                                for p in 0..<u16(set) {
                                    let pair = set + 2 + p * (2 + v1.size + v2.size)
                                    let key = UInt32(glyph) << 16 | UInt32(u16(pair))
                                    if kerning[key] == nil { kerning[key] = s16(pair + 2 + advance) }
                                }
                            }
                        } else if u16(sub) == 2 {
                            let class1 = classes(sub + u16(sub + 8)), class2 = classes(sub + u16(sub + 10))
                            let count2 = u16(sub + 14)
                            let seconds = Dictionary(grouping: class2.keys) { class2[$0]! }
                            for glyph in first.keys {
                                let c1 = class1[glyph] ?? 0
                                for c2 in 0..<count2 {
                                    let value = s16(sub + 16 + (c1 * count2 + c2) * (v1.size + v2.size) + advance)
                                    guard value != 0 else { continue }
                                    for second in seconds[c2] ?? [] {
                                        let key = UInt32(glyph) << 16 | UInt32(second)
                                        if kerning[key] == nil { kerning[key] = value }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            self.kerning = kerning
        }

        private func u16(_ o: Int) -> Int {
            o >= 0 && o + 1 < data.count ? Int(data[data.startIndex + o]) << 8 | Int(data[data.startIndex + o + 1]) : 0
        }
        private func s16(_ o: Int) -> Int { Int(Int16(truncatingIfNeeded: u16(o))) }
        private func u32(_ o: Int) -> Int { u16(o) << 16 | u16(o + 2) }

        /// The glyph of a scalar, or nil when the font has none.
        func glyph(for scalar: Unicode.Scalar) -> Int? {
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

        /// The extent along X of the outlines of `text` set from the origin, in font units, or nil
        /// when nothing of it has an outline. Characters the font does not have are left out.
        func extent(of text: String) -> ClosedRange<Double>? {
            var x = 0, previous: Int?, low: Int?, high: Int?
            for scalar in text.unicodeScalars {
                guard let glyph = glyph(for: scalar) else { continue }
                if let previous { x += kerning[UInt32(previous) << 16 | UInt32(glyph)] ?? 0 }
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
