import Cadova

/// Everything the customizer page sets. Every default lives in `defaults`, so the native build and
/// the page agree.
public struct SprueHolderInput: Sendable {
    // Base
    public var width = 70.0
    public var depth = 57.0
    public var height = 8.0
    public var armsPerHalf = 3
    public var spineThickness = 6.0
    public var guideClearance = 0.25
    public var reliefClearance = 0.8
    public var thumbrestHeight = 6.0
    public var zClearance = 0.4

    // Springs
    public var beamThickness = 1.2
    public var springLength = 14.0
    public var waves = 2
    public var waveAmplitude = 2.0
    public var stroke = 6.0

    // Spring grid
    public var nozzle = NozzleSize.mm04
    public var labelWeight = FontWeight.bold
    public var springGridMinLines = 1
    public var springGridMaxLines = 3
    public var springGridHeightStart = 4.0
    public var springGridHeightEnd = 8.0
    public var springGridHeightCount = 3

    // Jaws
    public var insertThickness = 6.0
    public var preload = 1.5
    public var faceWidth = 16.0
    public var jawHeight = 15.0
    public var pocketDepth = 8.0
    public var headWall = 3.0
    public var faceLayer = 1.6
    public var verticalGrooves = 5
    public var horizontalGrooves = 4
    public var grooveWidth = 1.0
    public var grooveDepth = 0.6

    // Retention
    public var neckThickness = 1.2
    public var hookDepth = 0.6
    public var prongThickness = 1.2
    public var prongGap = 1.5
    public var ledgeThickness = 2.0
    public var hookLength = 2.0
    public var hookClearance = 0.15
    public var reliefDepth = 4.0
    public var plugClearance = 0.2
    public var pocketClearance = 0.15

    // Colors
    public var baseColor = Color(hex: "#3A7CA5")
    public var backboneColor = Color(hex: "#E8E8E8")
    public var faceColor = Color(hex: "#D1495B")

    public init() {}

    public static let defaults = SprueHolderInput()

    /// This input with every value moved into its range, and dependent values made consistent.
    public func validated() -> SprueHolderInput {
        var v = self
        let L = SprueHolderLimits.self

        v.width = clamp(v.width, L.width)
        v.depth = clamp(v.depth, L.depth)
        v.height = clamp(v.height, L.height)
        v.armsPerHalf = clamp(v.armsPerHalf, L.armsPerHalf)
        v.spineThickness = clamp(v.spineThickness, L.spineThickness)
        v.guideClearance = clamp(v.guideClearance, L.guideClearance)
        v.reliefClearance = clamp(v.reliefClearance, L.reliefClearance)
        v.thumbrestHeight = clamp(v.thumbrestHeight, L.thumbrestHeight)
        v.zClearance = clamp(v.zClearance, L.zClearance)

        v.beamThickness = clamp(v.beamThickness, L.beamThickness)
        v.springLength = clamp(v.springLength, L.springLength)
        v.waves = clamp(v.waves, L.waves)
        v.waveAmplitude = clamp(v.waveAmplitude, L.waveAmplitude)
        v.stroke = clamp(v.stroke, L.stroke)

        v.springGridMinLines = clamp(v.springGridMinLines, L.springGridMinLines)
        v.springGridMaxLines = clamp(v.springGridMaxLines, L.springGridMaxLines)
        v.springGridMaxLines = max(v.springGridMaxLines, v.springGridMinLines)
        v.springGridHeightStart = clamp(v.springGridHeightStart, L.height)
        v.springGridHeightEnd = clamp(v.springGridHeightEnd, L.height)
        v.springGridHeightEnd = max(v.springGridHeightEnd, v.springGridHeightStart)
        v.springGridHeightCount = clamp(v.springGridHeightCount, L.springGridHeightCount)

        v.insertThickness = clamp(v.insertThickness, L.insertThickness)
        v.preload = clamp(v.preload, L.preload)
        v.faceWidth = clamp(v.faceWidth, L.faceWidth)
        v.jawHeight = clamp(v.jawHeight, L.jawHeight)
        v.pocketDepth = clamp(v.pocketDepth, L.pocketDepth)
        v.headWall = clamp(v.headWall, L.headWall)
        v.faceLayer = clamp(v.faceLayer, L.faceLayer)
        v.verticalGrooves = clamp(v.verticalGrooves, L.grooves)
        v.horizontalGrooves = clamp(v.horizontalGrooves, L.grooves)
        v.grooveWidth = clamp(v.grooveWidth, L.grooveWidth)
        v.grooveDepth = clamp(v.grooveDepth, L.grooveDepth)

        v.neckThickness = clamp(v.neckThickness, L.neckThickness)
        v.hookDepth = clamp(v.hookDepth, L.hookDepth)
        v.prongThickness = clamp(v.prongThickness, L.prongThickness)
        v.prongGap = clamp(v.prongGap, L.prongGap)
        v.ledgeThickness = clamp(v.ledgeThickness, L.ledgeThickness)
        v.hookLength = clamp(v.hookLength, L.hookLength)
        v.hookClearance = clamp(v.hookClearance, L.hookClearance)
        v.reliefDepth = clamp(v.reliefDepth, L.reliefDepth)
        v.plugClearance = clamp(v.plugClearance, L.plugClearance)
        v.pocketClearance = clamp(v.pocketClearance, L.pocketClearance)

        // The relief gap is always wider than the guide gap
        v.reliefClearance = max(v.reliefClearance, v.guideClearance + 0.2)

        // The plug sits against the back face, so its front edge is `insertThickness * (1 - plugFraction)`
        // behind the face. That edge stays clear of the head's front edge and behind the face layer
        // by 0.9 mm: the relief cut reaches 0.5 mm in front of the plug and 0.4 mm of plate remains
        let plugBehind = 1 - SprueHolderLayout.plugFraction
        v.insertThickness = clamp(
            max(
                v.insertThickness,
                (SprueHolderLayout.headGap + v.preload / 2 + v.plugClearance) / plugBehind,
                (v.faceLayer + 0.9) / plugBehind
            ),
            L.insertThickness
        )

        // The backbone keeps at least 1.5 mm, and the grooves stay inside the face layer
        v.faceLayer = min(v.faceLayer, v.insertThickness - 1.5, v.insertThickness * plugBehind - 0.9)
        v.grooveDepth = min(v.grooveDepth, v.faceLayer - 0.4)

        // The hooks catch under the ledge and the prongs have room to close
        v.hookDepth = max(v.hookDepth, v.plugClearance + 0.2)
        v.prongGap = max(v.prongGap, 2 * v.hookDepth)

        // The springs travel further than the stroke plus the preload
        v.springLength = clamp(max(v.springLength, (v.stroke + v.preload) / 0.6), L.springLength)

        // The pad top reaches the ledge top, so the pad cannot slide under the opposite head's wall:
        // the pad top is `height + zClearance + thumbrestHeight` and the ledge top is
        // `height + hookRoom + ledgeThickness`
        let hookRoom = v.hookLength + v.hookClearance + 1
        v.thumbrestHeight = max(v.thumbrestHeight, hookRoom + v.ledgeThickness - v.zClearance)

        // The depth is at least what the pad and the head posts need, and at least what keeps each
        // head within its own arms in Y: its back wall must not hang past the arm tip over the
        // opposing arm. The head floor wins over the depth limit, which an extreme combination of
        // spine, spring, insert and wall values can exceed.
        let s = v.spineThickness
        let pad = 2 * (s + 1 + v.stroke + v.preload + v.insertThickness - v.preload / 2 + v.headWall)
        let post = 2 * (s + v.springLength + SprueHolderLayout.headGap + 2)
        let head = 2 * (s + v.springLength + v.insertThickness - v.preload / 2 + v.headWall)
        v.depth = max(clamp(max(v.depth, pad, post), L.depth), head)

        // The width leaves room between the head walls of the two central arms for the narrowest
        // face: the face limit's lower bound, and never less than the plug needs
        let narrowestFace = max(L.faceWidth.lowerBound, SprueHolderLayout(v).plugFaceNeed)
        while SprueHolderLayout(v).maxFaceWidth < narrowestFace, v.width < L.width.upperBound {
            v.width = min(v.width + 2, L.width.upperBound)
        }

        // The face fits between the head walls of the two central arms. The arm width, and so
        // the limit, depends on the width and the arm count, which are final here
        v.faceWidth = min(v.faceWidth, SprueHolderLayout(v).maxFaceWidth)

        // The grooves leave at least one groove width between them
        v.verticalGrooves = min(v.verticalGrooves, Int(v.faceWidth / (2 * v.grooveWidth)))
        v.horizontalGrooves = min(v.horizontalGrooves, Int((v.pocketDepth + v.jawHeight) / (2 * v.grooveWidth)))

        // The spring beam stays inside the width of its arm
        let armWidth = SprueHolderLayout(v).armWidth
        v.waveAmplitude = max(0, min(v.waveAmplitude, (armWidth - v.beamThickness) / 2 - 0.3))

        // The thickest spring wall of the grid fits in its arm with 1 mm to spare
        (v.springGridMinLines, v.springGridMaxLines) = SpringGridLayout.fittingLines(
            min: v.springGridMinLines, max: v.springGridMaxLines,
            armWidth: armWidth, nozzle: v.nozzle.diameter
        )

        return v
    }
}
