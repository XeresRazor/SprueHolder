/// The ranges the sprue holder accepts. The customizer offers the same ranges, so a visitor cannot
/// leave them. `SprueHolderInput.validated()` also keeps dependent values consistent.
public struct SprueHolderLimits: Sendable {
    // Base frame
    public static let width = 40.0...160.0
    public static let depth = 30.0...120.0
    public static let height = 4.0...15.0
    public static let armsPerHalf = 2...5
    /// The spring sections of the release page: each is one working arm per half, and the width
    /// follows the count (`SprueHolderInput.width(forSections:)`).
    public static let springSections = 2...4
    public static let spineThickness = 3.0...15.0
    public static let guideClearance = 0.1...0.5
    public static let reliefClearance = 0.4...2.0
    public static let thumbrestHeight = 3.0...15.0
    public static let zClearance = 0.15...0.6
    public static let endArmWidth = 2.0...12.0
    public static let rearRadius = 0.0...12.0
    public static let pocketCornerRadius = 0.0...1.5
    public static let armTipRadius = 0.0...2.0

    // Springs
    public static let beamThickness = 0.6...3.0
    public static let beamLines = 1...8
    public static let springLength = 8.0...40.0
    public static let folds = 2...16
    public static let springMargin = 0.2...3.0
    public static let openingTravel = 2.0...15.0
    public static let springRootFillet = 0.0...1.5
    /// 0 means automatic; any other value is at least `minimumLineWidth`.
    public static let lineWidth = 0.0...1.2
    public static let minimumLineWidth = 0.2

    // Spring grid
    public static let springGridMinLines = 1...8
    public static let springGridMaxLines = 1...8
    public static let springGridHeightCount = 1...6

    // Slot sweep
    public static let slotSweepStart = 0.05...0.6
    public static let slotSweepStep = 0.02...0.2
    public static let slotSweepHoles = 1...12

    // Rear skin
    public static let skinThickness = 0.8...3.0
    public static let skinKeys = 2...12
    public static let keyDepth = 0.6...3.0

    // Jaw
    public static let insertThickness = 3.0...15.0
    public static let preload = 0.5...4.0
    /// The jaw height `SprueHolderInput.validated()` derives from the pads: at least 8 mm, and the
    /// pad rows are lowered so it stays at most 32 mm.
    public static let jawHeight = 8.0...32.0
    public static let jawCornerRadius = 0.0...10.0
    public static let faceLayer = 0.8...4.0
    /// The rows of pads on the face, for every pad style.
    public static let padRows = 1...6
    /// The most pads a face has: `SprueHolderInput.validated()` lowers the pad rows to keep the
    /// count at or below it, so a page build stays quick.
    public static let maximumPads = 120
    /// The columns of Square or Rounded pads across the face. The pad width follows from them
    /// (`SprueHolderInput.padWidth`), and `SprueHolderInput.validated()` lowers them so it stays
    /// at least `minimumPadWidth`.
    public static let padColumns = 1...24
    /// The narrowest Square or Rounded pad across the face.
    public static let minimumPadWidth = 2.0
    /// The length of a Square or Rounded pad up the face.
    public static let padLength = 2.0...20.0
    public static let grooveWidth = 0.4...3.0
    /// The height of the top row of pads above the base layer.
    public static let padHeight = 0.2...1.5
    /// How much lower each row of pads is than the row above it.
    public static let padHeightStep = 0.0...0.5
    /// The lowest a row of pads gets from the pad height step: a lower row stops at this height,
    /// unless the top row is lower still (`JawDesign.rowHeight(_:)`).
    public static let minimumRowHeight = 0.4
    /// The narrowest top a sloped pad keeps, in its smallest dimension.
    public static let minimumPadTop = 0.4
    /// The diameter of a circular pad.
    public static let padDiameter = 2.0...12.0

    // Jaw connection
    public static let tabThickness = 2.0...12.0
    public static let tabWidth = 4.0...20.0
    public static let tabRecess = 0.0...2.0
    public static let slotClearance = 0.05...0.6
    public static let slotWall = 1.5...6.0
}

func clamp<T: Comparable>(_ value: T, _ range: ClosedRange<T>) -> T {
    min(max(value, range.lowerBound), range.upperBound)
}
