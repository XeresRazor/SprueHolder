/// The ranges the sprue holder accepts. The customizer offers the same ranges, so a visitor cannot
/// leave them. These are placeholders until the design is settled.
public struct SprueHolderLimits: Sendable {
    public static let width = 20.0...200.0
    public static let depth = 20.0...200.0
    public static let height = 5.0...100.0
}
