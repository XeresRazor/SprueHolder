import Foundation

/// The short code engraved into the back face of a jaw, so jaws of different settings can be told
/// apart and paired. It is built from the validated settings, what the jaw is built with, as four
/// fields in a fixed order with nothing between them: `<style><grid>H<height>S<slope>`.
///
/// - The style: `S` Square, `R` Rounded, `C` Circular on the square grid, `D` Circular on the
///   diamond.
/// - The grid: the pad columns and rows for Square and Rounded (`6x2`), the pad diameter in mm and
///   the rows for Circular (`5x2`, `4.5x2`). The diameter is a whole number when it is one and has
///   one decimal otherwise, rounded half up to the tenth.
/// - The pad height of the top row: `H` and the height in tenths of a mm, rounded half up to a
///   whole tenth (1 mm is `H10`, 0.8 mm `H8`, 1.25 mm `H13`).
/// - The pad slope: `S` and the degrees (`S0`, `S15`, `S30`, `S45`).
///
/// The default jaw is `S6x2H10S0`. A Square code has `S` twice, the style and the slope, which
/// the fixed order tells apart (`fields(from:)`). The slot clearance and the pad height step are
/// not part of the code.
public enum JawCode {
    /// How deep the code is engraved into the back face, in mm.
    public static let depth = 0.6
    /// The least backbone left between the bottom of the engraving and the face layer, in mm.
    public static let backboneLeft = 1.0
    /// The least distance from the text to the edges of the bar's back face and to its rounded
    /// top corners, in mm.
    public static let margin = 2.0
    /// The letter height of the code, the height of its capitals and digits, in mm.
    public static let letterHeight = 3.0
    /// The least letter height: a code that does not fit at it is not engraved.
    public static let minimumLetterHeight = 2.0
    /// The weight of the Orbitron font the code is engraved in.
    public static let weight = FontWeight.bold

    // MARK: Text

    /// The code of a jaw with these settings, from `input.validated()`.
    public static func text(for input: SprueHolderInput) -> String {
        let v = input.validated()
        let style: String
        let grid: String
        switch v.padStyle {
        case .square, .rounded:
            style = v.padStyle == .square ? "S" : "R"
            grid = "\(v.padColumns)x\(v.padRows)"
        case .circular:
            style = v.padArrangement == .square ? "C" : "D"
            grid = "\(tenthsText(v.padDiameter))x\(v.padRows)"
        }
        return "\(style)\(grid)H\(tenths(v.padHeight))S\(v.padSlope.rawValue)"
    }

    /// A value in whole tenths, rounded half up: 1.25 is 13. The value is raised by 1e-9 tenth
    /// first, so a half that binary floating point holds a hair low, such as 1.15, rounds up too.
    static func tenths(_ value: Double) -> Int {
        Int((value * 10 + 1e-9).rounded(.toNearestOrAwayFromZero))
    }

    /// A value to the tenth, rounded half up, without the decimal when it is whole: 5 is `5`,
    /// 4.5 is `4.5`.
    static func tenthsText(_ value: Double) -> String {
        let t = tenths(value)
        return t % 10 == 0 ? "\(t / 10)" : "\(t / 10).\(t % 10)"
    }

    /// The four fields of a code, read by their position.
    public struct Fields: Equatable, Sendable {
        /// The style letter: S, R, C or D.
        public var style: Character
        /// The pad columns, for Square and Rounded.
        public var columns: Int?
        /// The pad diameter in mm, for Circular.
        public var diameter: Double?
        public var rows: Int
        /// The pad height of the top row, in tenths of a mm.
        public var heightTenths: Int
        /// The pad slope in degrees.
        public var slope: Int
    }

    /// The fields of a code, by position: the style is the first character, the grid runs up to
    /// the first `H` (the columns or the diameter, `x`, the rows), the height is the digits after
    /// that `H` up to the last `S`, and the slope the digits after the last `S`. A Square code
    /// starts with `S` too, so the style is read from the left and the slope from the right. Nil
    /// when a field is not what its position needs.
    public static func fields(from code: String) -> Fields? {
        guard let style = code.first, "SRCD".contains(style),
              let h = code.firstIndex(of: "H"), let s = code.lastIndex(of: "S"), h < s
        else { return nil }
        let grid = code[code.index(after: code.startIndex)..<h].split(separator: "x", omittingEmptySubsequences: false)
        let height = code[code.index(after: h)..<s], slope = code[code.index(after: s)...]
        func digits(_ text: Substring) -> Int? {
            text.isEmpty || !text.allSatisfy({ $0.isASCII && $0.isNumber }) ? nil : Int(text)
        }
        guard grid.count == 2, let rows = digits(grid[1]), let heightTenths = digits(height), let degrees = digits(slope)
        else { return nil }
        var fields = Fields(style: style, rows: rows, heightTenths: heightTenths, slope: degrees)
        if style == "S" || style == "R" {
            guard let columns = digits(grid[0]) else { return nil }
            fields.columns = columns
        } else {
            guard let diameter = Double(grid[0]) else { return nil }
            fields.diameter = diameter
        }
        return fields
    }

    // MARK: Fit

    /// How deep the engraving is in a backbone `thickness` thick: `depth`, but leaving at least
    /// `backboneLeft` of the backbone. At 0 or less the jaw has no engraving.
    public static func depth(backboneThickness thickness: Double) -> Double {
        min(depth, thickness - backboneLeft)
    }

    /// The widest text `height` high that fits on the back face of a bar `barWidth` by `barHeight`
    /// with its two top corners rounded with `cornerRadius`, centered on the face, keeping `margin`
    /// from every edge and from the rounded corners. Nil when no text that high fits.
    ///
    /// A top corner of the text at (x, z), with z above the start of the rounding, keeps the margin
    /// from the arc when it lies within `cornerRadius - margin` of the arc's center, or when it is
    /// not under the arc at all (x at least the corner radius from the side).
    public static func availableWidth(height: Double, barWidth: Double, barHeight: Double, cornerRadius: Double) -> Double? {
        guard height <= barHeight - 2 * margin + 1e-12 else { return nil }
        // How far the top of the text is above the start of the rounding of the top corners
        let rise = barHeight / 2 + height / 2 - (barHeight - cornerRadius)
        var left = margin
        if rise > 0 && cornerRadius > 0 {
            let reach = cornerRadius - margin
            left = max(left, reach >= rise ? cornerRadius - (reach * reach - rise * rise).squareRoot() : cornerRadius)
        }
        let width = barWidth - 2 * left
        return width > 0 ? width : nil
    }

    /// The letter height and the text of the engraving of `text` on that bar: `letterHeight` when
    /// it fits, else the largest height down to `minimumLetterHeight` that fits, rounded down to
    /// 0.01 mm, and nil when not even that fits. `aspect` is the width of the text per mm of its
    /// letter height.
    public static func layout(
        text: String, barWidth: Double, barHeight: Double, cornerRadius: Double, aspect: Double
    ) -> (size: Double, text: String)? {
        func fits(_ height: Double) -> Bool {
            guard let width = availableWidth(height: height, barWidth: barWidth, barHeight: barHeight, cornerRadius: cornerRadius)
            else { return false }
            return aspect * height <= width + 1e-9
        }
        if fits(letterHeight) { return (letterHeight, text) }
        guard fits(minimumLetterHeight) else { return nil }
        // A higher text is wider and has less room, so the heights that fit are one range from
        // the minimum up
        var low = minimumLetterHeight, high = letterHeight
        for _ in 0..<60 {
            let mid = (low + high) / 2
            if fits(mid) { low = mid } else { high = mid }
        }
        return (max(minimumLetterHeight, (low * 100).rounded(.down) / 100), text)
    }
}
