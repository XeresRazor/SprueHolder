import Cadova

/// How a jaw tab is held in its slot.
public enum Retention: String, Sendable, CaseIterable {
    case friction
    case detent
}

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
    public var beamThickness = 0.84
    /// The spring wall in printed lines. The page sets `beamThickness` from it with `beamThickness(forLines:)`.
    public var beamLines = 2
    public var springLength = 14.0
    public var folds = 6
    public var springMargin = 0.5
    public var openingTravel = 6.0

    // Spring grid
    public var nozzle = NozzleSize.mm04
    /// The width of one printed line of a spring wall in mm; 0 means automatic (see `effectiveLineWidth`).
    public var lineWidth = 0.0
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

    // Redesign: base frame
    public var endArmWidth = 5.0
    public var rearRadius = 4.0

    // Redesign: rear skin
    public var skinThickness = 1.2
    public var skinKeys = 5
    public var keyDepth = 1.2

    // Redesign: jaw
    public var jawCornerRadius = 3.0

    // Redesign: jaw connection
    public var retention = Retention.friction
    public var retentionDepth = 0.15
    public var tabThickness = 4.4
    public var tabWidth = 6.0
    public var tabRecess = 0.4
    public var slotClearance = 0.15
    public var slotWall = 3.0

    // Colors
    public var baseColor = Color(hex: "#3A7CA5")
    public var backboneColor = Color(hex: "#E8E8E8")
    public var faceColor = Color(hex: "#D1495B")
    /// The TPU rear skin.
    public var skinColor = Color(hex: "#2E2E33")

    public init() {}

    public static let defaults = SprueHolderInput()

    /// The width of one printed line of a spring wall: `lineWidth` when it is above 0, otherwise
    /// 1.05 times the nozzle diameter rounded to 0.01 mm (0.42 mm for a 0.4 mm nozzle), which is
    /// about what slicers print.
    public var effectiveLineWidth: Double {
        lineWidth > 0 ? lineWidth : (1.05 * nozzle.diameter * 100).rounded() / 100
    }

    /// The wall thickness of a number of printed lines: the lines times the effective line width.
    public func beamThickness(forLines lines: Int) -> Double {
        (Double(lines) * effectiveLineWidth * 1e9).rounded() / 1e9
    }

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
        v.beamLines = clamp(v.beamLines, L.beamLines)
        v.springLength = clamp(v.springLength, L.springLength)
        v.folds = clamp(v.folds, L.folds)
        v.springMargin = clamp(v.springMargin, L.springMargin)
        v.openingTravel = clamp(v.openingTravel, L.openingTravel)
        // A nonzero line width is at least 0.2 mm; 0 means automatic
        v.lineWidth = clamp(v.lineWidth, L.lineWidth)
        if v.lineWidth > 0 { v.lineWidth = max(v.lineWidth, L.minimumLineWidth) }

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

        v.endArmWidth = clamp(v.endArmWidth, L.endArmWidth)
        v.rearRadius = clamp(v.rearRadius, L.rearRadius)
        v.skinThickness = clamp(v.skinThickness, L.skinThickness)
        v.skinKeys = clamp(v.skinKeys, L.skinKeys)
        v.keyDepth = clamp(v.keyDepth, L.keyDepth)
        v.jawCornerRadius = clamp(v.jawCornerRadius, L.jawCornerRadius)
        v.retentionDepth = clamp(v.retentionDepth, L.retentionDepth)
        v.tabThickness = clamp(v.tabThickness, L.tabThickness)
        v.tabWidth = clamp(v.tabWidth, L.tabWidth)
        v.tabRecess = clamp(v.tabRecess, L.tabRecess)
        v.slotClearance = clamp(v.slotClearance, L.slotClearance)
        v.slotWall = clamp(v.slotWall, L.slotWall)

        // The tab is no thicker than the backbone (the insert behind the face layer), and a key is
        // shallower than twice the skin. These rules win over the limits' lower bounds, which an
        // insert at its minimum with a thick face layer cannot reach.
        v.tabThickness = min(v.tabThickness, v.insertThickness - v.faceLayer)
        v.keyDepth = min(v.keyDepth, v.skinThickness * 2 - 0.1)
        // A key is no deeper than 40 percent of the pad crest height, so the core keeps its strength
        v.keyDepth = min(v.keyDepth, (v.height + v.zClearance + v.thumbrestHeight) * 0.4)

        // The hooks catch under the ledge and the prongs have room to close
        v.hookDepth = max(v.hookDepth, v.plugClearance + 0.2)
        v.prongGap = max(v.prongGap, 2 * v.hookDepth)

        // The spring settings (length, folds, margin and beam) are made consistent after the width is
        // final, below, because they depend on the arm width.
        let squeeze = v.openingTravel + v.preload

        // The pad top reaches the ledge top, so the pad cannot slide under the opposite head's wall:
        // the pad top is `height + zClearance + thumbrestHeight` and the ledge top is
        // `height + hookRoom + ledgeThickness`
        let hookRoom = v.hookLength + v.hookClearance + 1
        v.thumbrestHeight = max(v.thumbrestHeight, hookRoom + v.ledgeThickness - v.zClearance)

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

        // The springs. The arm width is final here. A serpentine spring needs three things:
        // - it travels further than the opening travel plus the preload (`springLength >= squeeze / 0.6`);
        // - its folds do not touch before the full squeeze: `n t + squeeze + (n - 1) * 0.2 <= L`,
        //   so a 0.2 mm gap remains at the full squeeze;
        // - each U-turn is flush with the run ends: the turn's outer radius `g / 2 + t` is at
        //   most half the run span `W = armWidth - 2 * springMargin`, with the gap
        //   `g = (L - n t) / (n - 1)`. Otherwise the turns would overshoot into the next arm.
        // When the requested values break the turn rule, these steps apply in order, stopping at the
        // first that satisfies it: (a) raise the folds, which shrinks the gap, up to the
        // no-bottoming maximum (and 16); (b) lower the spring length to the largest value for which
        // some fold count satisfies both rules (never below the squeeze rules); (c) lower the
        // spring margin toward 0.2 mm, which widens the span; (d) lower the beam thickness toward
        // 0.6 mm, at most so that the span less two beams leaves 0.5 mm of run.
        let armWidth = SprueHolderLayout(v).armWidth
        let fit = Self.fitSpring(
            armWidth: armWidth, margin: v.springMargin, beam: v.beamThickness,
            length: v.springLength, folds: v.folds, squeeze: squeeze
        )
        (v.springMargin, v.beamThickness, v.springLength, v.folds) = (fit.margin, fit.beam, fit.length, fit.folds)

        // The depth is at least what the pad and the head posts need, and at least what keeps each
        // head within its own arms in Y: its back wall must not hang past the arm tip over the
        // opposing arm. The head floor wins over the depth limit, which an extreme combination of
        // spine, spring, insert and wall values can exceed.
        let s = v.spineThickness
        let pad = 2 * (s + 1 + v.openingTravel + v.preload + v.insertThickness - v.preload / 2 + v.headWall)
        let post = 2 * (s + v.springLength + SprueHolderLayout.headGap + 2)
        let head = 2 * (s + v.springLength + v.insertThickness - v.preload / 2 + v.headWall)
        v.depth = max(clamp(max(v.depth, pad, post), L.depth), head)

        // The thickest spring wall of the grid fits in its arm with 1 mm to spare
        (v.springGridMinLines, v.springGridMaxLines) = SpringGridLayout.fittingLines(
            min: v.springGridMinLines, max: v.springGridMaxLines,
            armWidth: armWidth, lineWidth: v.effectiveLineWidth
        )

        return v
    }

    /// The spring length and fold count that satisfy the squeeze and turn rules (see `validated()`)
    /// for a margin and a beam, or nil when no length and count do.
    static func fitSpringLength(
        armWidth: Double, margin: Double, beam t: Double, length: Double, folds: Int, squeeze s: Double
    ) -> (length: Double, folds: Int)? {
        let span = armWidth - 2 * margin
        guard span > t else { return nil }
        let limits = SprueHolderLimits.springLength
        let floorLength = max(limits.lowerBound, s / 0.6, 2 * t + s + 0.2)
        func range(_ length: Double) -> ClosedRange<Int>? {
            let upper = min(SprueHolderLimits.folds.upperBound, SpringDesign.maxFolds(thickness: t, length: length, squeeze: s))
            let lower = max(SprueHolderLimits.folds.lowerBound, SpringDesign.minFolds(thickness: t, length: length, span: span))
            return lower <= upper ? lower...upper : nil
        }
        let start = clamp(max(length, floorLength), limits)
        // (a) the folds, within the no-bottoming maximum
        if let r = range(start) { return (start, clamp(folds, r)) }
        // (b) the largest length at which some fold count satisfies both rules
        guard span >= 2 * t else { return nil }
        var best: Double?
        for n in SprueHolderLimits.folds {
            let count = Double(n)
            let upper = min(start, count * t + (count - 1) * (span - 2 * t))
            let lower = max(floorLength, count * t + s + (count - 1) * 0.2)
            if upper >= lower - 1e-9, range(upper) != nil { best = max(best ?? 0, upper) }
        }
        if let best, let r = range(best) { return (best, clamp(folds, r)) }
        return nil
    }

    /// All four spring settings made consistent: see `validated()` for the order of the steps.
    static func fitSpring(
        armWidth: Double, margin: Double, beam: Double, length: Double, folds: Int, squeeze: Double
    ) -> (margin: Double, beam: Double, length: Double, folds: Int) {
        let marginLimits = SprueHolderLimits.springMargin, beamLimits = SprueHolderLimits.beamThickness
        func attempt(_ m: Double, _ t: Double) -> (margin: Double, beam: Double, length: Double, folds: Int)? {
            fitSpringLength(armWidth: armWidth, margin: m, beam: t, length: length, folds: folds, squeeze: squeeze)
                .map { (m, t, $0.length, $0.folds) }
        }
        if let fit = attempt(margin, beam) { return fit }
        // (c) lower the margin in 0.01 mm steps
        var k = Int(((margin - 1e-9) * 100).rounded(.down))
        while Double(k) / 100 >= marginLimits.lowerBound - 1e-9 {
            if let fit = attempt(Double(k) / 100, beam) { return fit }
            k -= 1
        }
        // (d) lower the beam in 0.01 mm steps at the smallest margin, keeping 0.5 mm of run
        let span = armWidth - 2 * marginLimits.lowerBound
        var j = Int(((min(beam, (span - 0.5) / 2) - 1e-9) * 100).rounded(.down))
        while Double(j) / 100 >= beamLimits.lowerBound - 1e-9 {
            if let fit = attempt(marginLimits.lowerBound, Double(j) / 100) { return fit }
            j -= 1
        }
        // Nothing fits, which the width and arm limits make unreachable: keep the limits' bounds
        return (clamp(margin, marginLimits), clamp(beam, beamLimits), clamp(length, SprueHolderLimits.springLength),
                clamp(folds, SprueHolderLimits.folds))
    }
}
