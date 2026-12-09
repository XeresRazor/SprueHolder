import Cadova

/// Everything the customizer page sets. Every default lives in `defaults`, so the native build
/// and the page agree.
public struct SprueHolderInput: Sendable {
    public var width: Double
    public var depth: Double
    public var height: Double
    public var color: Color

    public static let defaults = SprueHolderInput(
        width: 60, depth: 40, height: 20, color: Color.gray
    )

    /// This input with every value moved into its range.
    public func validated() -> SprueHolderInput {
        var copy = self
        copy.width = min(max(width, SprueHolderLimits.width.lowerBound), SprueHolderLimits.width.upperBound)
        copy.depth = min(max(depth, SprueHolderLimits.depth.lowerBound), SprueHolderLimits.depth.upperBound)
        copy.height = min(max(height, SprueHolderLimits.height.lowerBound), SprueHolderLimits.height.upperBound)
        return copy
    }
}
