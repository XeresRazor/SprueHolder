import Foundation

/// The grid of spring samples: spring thickness along one axis, base thickness along the other.
/// The spring thickness takes every line count from a minimum to a maximum, each line being one
/// printed line wide (`SprueHolderInput.effectiveLineWidth`).
/// The base thickness takes a number of evenly spaced values from a start to an end. Pure
/// numbers, no geometry.
public struct SpringGridLayout: Sendable {
    public let nozzle: Double
    /// The width of one printed line of a spring wall.
    public let lineWidth: Double
    public let widthLines: [Int]
    public let widths: [Double]
    public let heights: [Double]
    /// The depth (along Y) of each sample's two end blocks: the base's spine thickness, but at
    /// least `minimumBlockDepth`, so the largest label always fits with its margin.
    public let blockDepth: Double

    /// The tallest label (3.95 mm in the heaviest weight) plus 0.8 mm of margin on each side,
    /// and 0.1 mm more because a label is centered on its line of text, whose middle lies about
    /// 0.05 mm above the middle of the letters.
    public static let minimumBlockDepth = 5.7

    public init(_ input: SprueHolderInput) {
        let v = input.validated()
        let n = v.nozzle.diameter
        nozzle = n
        let line = v.effectiveLineWidth
        lineWidth = line
        blockDepth = max(v.spineThickness, Self.minimumBlockDepth)
        let lines = Array(v.springGridMinLines...v.springGridMaxLines)
        widthLines = lines
        widths = lines.map { (Double($0) * line * 1e9).rounded() / 1e9 }

        let start = v.springGridHeightStart, end = v.springGridHeightEnd
        let count = v.springGridHeightCount
        if count == 1 || start == end {
            heights = [start]
        } else {
            // Each value is rounded to 0.1 mm, as the label shows it. A small range with many
            // variations gives fewer values.
            var values: [Double] = []
            for k in 0..<count {
                let value = start + (end - start) * Double(k) / Double(count - 1)
                let rounded = (value * 10).rounded() / 10
                if values.last.map({ rounded > $0 + 1e-9 }) ?? true { values.append(rounded) }
            }
            heights = values
        }
    }

    /// The line counts with the thickest spring wall (`max` lines) at most `armWidth - 1.0` mm, so
    /// a wall fits in its arm. The maximum drops first, never below the minimum. If even the
    /// minimum does not fit, the minimum drops to the largest count that fits, at least one line,
    /// and the maximum with it.
    static func fittingLines(min lo: Int, max hi: Int, armWidth: Double, lineWidth: Double) -> (min: Int, max: Int) {
        let fitting = Swift.max(1, Int(((armWidth - 1.0) / lineWidth + 1e-9).rounded(.down)))
        let newMin = Swift.min(lo, fitting)
        return (newMin, Swift.max(newMin, Swift.min(hi, fitting)))
    }

    /// The label of a column: the number of printed lines of the spring wall.
    public func widthLabel(lines: Int) -> String { "w\(lines)" }
    public func heightLabel(_ height: Double) -> String { "t" + String(format: "%.1f", height) }
}
