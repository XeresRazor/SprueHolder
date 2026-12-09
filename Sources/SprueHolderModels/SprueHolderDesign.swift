import Cadova

/// The sprue holder's geometry. The block is a placeholder that proves the package builds; the
/// real design replaces it.
public struct SprueHolderDesign: Sendable {
    public let input: SprueHolderInput

    public init(_ input: SprueHolderInput) {
        self.input = input.validated()
    }

    /// The holder, centered on the origin in X and Y with its bottom at z = 0.
    public func geometry() -> any Geometry3D {
        Box(x: input.width, y: input.depth, z: input.height)
            .aligned(at: .centerXY)
    }
}
