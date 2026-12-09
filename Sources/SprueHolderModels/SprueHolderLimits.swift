/// The ranges the sprue holder accepts. The customizer offers the same ranges, so a visitor cannot
/// leave them. `SprueHolderInput.validated()` also keeps dependent values consistent.
public struct SprueHolderLimits: Sendable {
    // Base
    public static let width = 40.0...160.0
    public static let depth = 30.0...120.0
    public static let height = 4.0...15.0
    public static let armsPerHalf = 2...5
    public static let spineThickness = 3.0...15.0
    public static let guideClearance = 0.1...0.5
    public static let reliefClearance = 0.4...2.0
    public static let thumbrestHeight = 3.0...15.0
    public static let thumbrestOverhang = 3.0...20.0
    public static let thumbrestWidth = 10.0...60.0
    public static let zClearance = 0.15...0.6

    // Springs
    public static let beamThickness = 0.6...3.0
    public static let springLength = 8.0...40.0
    public static let waves = 1...5
    public static let waveAmplitude = 0.5...5.0
    public static let stroke = 2.0...15.0

    // Spring grid
    public static let springGridWidthCenter = 0.4...2.4
    public static let springGridHeightCenter = 5.0...14.0
    public static let springGridHeightStep = 1.0...4.0

    // Jaws
    public static let insertThickness = 3.0...15.0
    public static let preload = 0.5...4.0
    public static let faceWidth = 10.0...60.0
    public static let jawHeight = 5.0...30.0
    public static let pocketDepth = 4.0...20.0
    public static let headWall = 1.5...6.0
    public static let faceLayer = 0.8...4.0
    public static let grooves = 0...20
    public static let grooveWidth = 0.4...3.0
    public static let grooveDepth = 0.2...1.5

    // Retention
    public static let neckThickness = 0.6...3.0
    public static let hookDepth = 0.3...1.2
    public static let prongThickness = 0.8...2.5
    public static let prongGap = 0.8...3.0
    public static let ledgeThickness = 1.0...4.0
    public static let hookLength = 1.0...4.0
    public static let hookClearance = 0.0...0.5
    public static let reliefDepth = 0.0...8.0
    public static let plugClearance = 0.1...0.5
    public static let pocketClearance = 0.05...0.4
}

func clamp<T: Comparable>(_ value: T, _ range: ClosedRange<T>) -> T {
    min(max(value, range.lowerBound), range.upperBound)
}
