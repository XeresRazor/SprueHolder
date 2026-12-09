import Foundation

/// The grid of spring samples: spring thickness in whole nozzle lines along one axis, base
/// thickness along the other, both centered on the chosen values. Pure numbers, no geometry.
public struct SpringGridLayout: Sendable {
    public let nozzle: Double
    public let widthLines: [Int]
    public let widths: [Double]
    public let heights: [Double]

    public init(_ input: SprueHolderInput) {
        let n = input.nozzle.diameter
        nozzle = n
        let c = max(2, Int((input.springGridWidthCenter / n).rounded()))
        let k = min(2, c - 1)
        let lines = Array((c - k)...(c + k))
        widthLines = lines
        widths = lines.map { (Double($0) * n * 1e9).rounded() / 1e9 }
        let center = input.springGridHeightCenter, step = input.springGridHeightStep
        heights = [center - step, center, center + step]
    }

    public func widthLabel(_ width: Double) -> String { "w" + String(format: "%.1f", width) }
    public func heightLabel(_ height: Double) -> String { "t" + String(format: "%.1f", height) }
}
