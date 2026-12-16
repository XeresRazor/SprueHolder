import Cadova

/// Everything the customizer page sets. Every default lives in `defaults`, so the native build and
/// the page agree.
public struct SprueHolderInput: Sendable {
    // Base frame
    public var width = 47.35
    public var depth = 64.35
    public var height = 8.0
    public var armsPerHalf = 2
    public var spineThickness = 4.0
    public var guideClearance = 0.25
    public var reliefClearance = 0.8
    public var thumbrestHeight = 4.0
    public var zClearance = 0.4
    public var endArmWidth = 5.0
    public var rearRadius = 4.0
    /// The plan radius of the inside corners at the arm roots, where an arm meets its spine. The
    /// default is the largest `validated()` allows at the default margin and guide clearance.
    public var pocketCornerRadius = 0.65
    /// The plan radius of the two tip corners of every working arm.
    public var armTipRadius = 0.5

    // Springs
    public var beamThickness = 0.84
    /// The spring wall in printed lines. The page sets `beamThickness` from it with `beamThickness(forLines:)`.
    public var beamLines = 2
    public var springLength = 20.0
    public var folds = 6
    public var springMargin = 0.5
    public var openingTravel = 5.0
    /// The plan radius of the fillets where the end runs of a spring meet the arm tip and the spine.
    public var springRootFillet = 0.5

    // Rear skin
    public var skinThickness = 1.7
    public var skinKeys = 2
    public var keyDepth = 0.6

    // Jaw
    public var insertThickness = 6.0
    public var preload = 2.0
    /// How far the jaw bar rises above the arms. The page does not set it: `validated()` derives it
    /// from the pad rows, the pad size, the groove width and the Z clearance (`jawHeight(forRows:)`).
    /// The default is the height the default pads give.
    public var jawHeight = 12.0
    public var jawCornerRadius = 3.0
    public var faceLayer = 3.0
    /// The space between two neighbour pads of the face.
    public var grooveWidth = 2.5
    /// The height of the top row of pads above the base layer of the face: the row farthest from
    /// the tabs. Each lower row is `padHeightStep` lower (`JawDesign.rowHeight(_:)`).
    public var padHeight = 1.0
    /// How much lower each row of pads is than the row above it, toward the tabs. The clamping
    /// pressure is highest at the bottom of the jaws and tips their tops outward; shorter pads at
    /// the bottom counter it. The release page keeps it at its default.
    public var padHeightStep = 0.2
    /// Whether the jaw code (`JawCode`) is engraved into the back face of the jaw.
    public var jawCode = true
    /// The outline of the raised pads (`JawDesign.face()`).
    public var padStyle = PadStyle.square
    /// How far the pad walls lean inward from vertical; `validated()` lowers it when the top of
    /// the smallest pad would be narrower than `SprueHolderLimits.minimumPadTop`.
    public var padSlope = PadSlope.degrees0
    /// The rows of pads on the face, for every style; `validated()` lowers it when the jaw would be
    /// taller than its limit.
    public var padRows = 2
    /// The columns of pads of the Square and Rounded styles across the face. The pad width follows
    /// from them (`padWidth`), so the columns fill the face from edge to edge; `validated()` lowers
    /// them so a pad stays at least `SprueHolderLimits.minimumPadWidth` wide. The Circular style
    /// takes as many columns as fit (`PadLayout`).
    public var padColumns = 6
    /// The length of each pad of the Square and Rounded styles up the face.
    public var padLength = 4.55
    /// The diameter of each pad of the Circular style; `validated()` keeps it small enough for one
    /// pad to fit across the face.
    public var padDiameter = 5.0
    /// How the pads of the Circular style are placed (`PadLayout`).
    public var padArrangement = PadArrangement.square

    // Jaw connection
    public var tabThickness = 3.0
    public var tabWidth = 6.0
    public var tabRecess = 0.4
    public var slotClearance = 0.35
    public var slotWall = 3.0

    // Label connection
    /// Whether the base has the label slots of `LabelSlots`, with their strips and dimples.
    public var labelSlots = true
    /// The play between a label tail and its groove: the groove, its floor and its dimples are the
    /// tail and its detent bumps grown by half of it (`LabelSlots`). 0.25 mm, the clearance the
    /// Test: label slots sweep found good: a firm click.
    public var labelClearance = 0.25

    // Labels
    /// What the Labels tab makes: Letters, Numbers, one Character or one Label plate
    /// (`LabelPlateLayout`).
    public var labelType = LabelType.letters
    /// The character of a Character label; `validated()` keeps its first character, or a space
    /// for a blank plate (`LabelPlateLayout.correctedCharacter(_:font:)`).
    public var labelCharacter = "A"
    /// The font of the text of the Labels tab (`LabelText`); the jaw code and the test pieces keep
    /// Orbitron.
    public var labelFont = LabelFont.orbitron
    /// The text of a Label plate; `validated()` keeps at most 16 characters the label font has, or
    /// 32 with `labelWordWrap` on, trimmed (`LabelPlateLayout.correctedText(_:font:wordWrap:)`).
    public var labelText = "A1"
    /// Whether a Label text wider than three tails hold on one line is set on two lines, smaller,
    /// and may have 32 characters (`LabelPlateLayout.lines(for:input:)`).
    public var labelWordWrap = false
    /// Whether the label text is cut into the face or stands on it (`LabelDesign`).
    public var textStyle = LabelDesign.TextStyle.inset
    /// How deep the inset text is cut into the face, in mm.
    public var insetDepth = 0.8
    /// How far the raised text stands on its hull, in mm.
    public var raisedHeight = 0.6
    /// How high the hull under the raised text is, in mm.
    public var hullHeight = 0.4
    /// How wide the border of the raised form is, in mm.
    public var borderWidth = 0.8
    /// The cap height of the label text, in mm; `validated()` keeps the text clear of the plate
    /// edge and the border (`LabelDesign.textHeightLimit`).
    public var characterHeight = 11.0

    // Printer and spring grid
    public var nozzle = NozzleSize.mm04
    /// The width of one printed line of a spring wall in mm; 0 means automatic (see `effectiveLineWidth`).
    public var lineWidth = 0.0
    public var labelWeight = FontWeight.bold
    public var springGridMinLines = 1
    public var springGridMaxLines = 3
    public var springGridHeightStart = 4.0
    public var springGridHeightEnd = 8.0
    public var springGridHeightCount = 3

    // Slot sweep
    /// The clearance of the first hole of the slot sweep, in mm.
    public var slotSweepStart = 0.20
    /// How much the clearance grows from one hole of the slot sweep to the next, in mm.
    public var slotSweepStep = 0.05
    /// The holes of the slot sweep, in one row, one per clearance.
    public var slotSweepHoles = 7

    // Label slot sweep
    /// The Label clearance of the first slot of the label slot test piece, in mm.
    public var labelSlotSweepStart = 0.20
    /// How much the clearance grows from one slot of the label slot test piece to the next, in mm.
    public var labelSlotSweepStep = 0.05
    /// The slots of the label slot test piece, one per clearance.
    public var labelSlotSweepSlots = 7

    // Colors
    /// The PETG core of the base, and the PETG test pieces.
    public var coreColor = Color(hex: "#3A7CA5")
    /// The TPU rear skin.
    public var skinColor = Color(hex: "#2E2E33")
    /// The PLA jaw backbone.
    public var backboneColor = Color(hex: "#E8E8E8")
    /// The TPU jaw face.
    public var faceColor = Color(hex: "#D1495B")

    // Output
    /// Whether the Base, the Jaw and the Assembly have a part for each material (on) or one fused
    /// part per piece in the core or backbone color (off). See `SprueHolderDesign.coloredBase()`.
    public var multiMaterial = true

    public init() {}

    public static let defaults = SprueHolderInput()

    /// The width of each pad of the Square and Rounded styles across the face, derived from the
    /// pad columns: the columns and the grooves between them fill the width exactly, so
    /// `(width - (padColumns - 1) * grooveWidth) / padColumns`. The defaults give
    /// (47.35 - 5 * 2.5) / 6 = 5.8083 mm.
    public var padWidth: Double { Self.padWidth(faceWidth: width, columns: padColumns, spacing: grooveWidth) }

    /// The width of each of `columns` pads `spacing` apart that fill a face `faceWidth` wide.
    public static func padWidth(faceWidth: Double, columns: Int, spacing: Double) -> Double {
        let n = Double(max(columns, 1))
        return (faceWidth - (n - 1) * spacing) / n
    }

    /// The most columns of pads `spacing` apart whose derived width on a face `faceWidth` wide is
    /// at least `SprueHolderLimits.minimumPadWidth`, within the column limits:
    /// `floor((faceWidth + spacing) / (minimumPadWidth + spacing))`. 11 at the defaults.
    public static func maximumPadColumns(faceWidth: Double, spacing: Double) -> Int {
        let limits = SprueHolderLimits.padColumns
        let fitting = Int(((faceWidth + spacing + 1e-9) / (SprueHolderLimits.minimumPadWidth + spacing)).rounded(.down))
        return clamp(fitting, limits)
    }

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

    /// The deepest groove the jaw face takes: the face layer less one printed line, so the TPU
    /// keeps at least one line under every groove. `validated()` holds the pad height to it and
    /// `JawDesign.padHeight` cuts no deeper, so the page and the jaw follow the same rule.
    public var maximumPadHeight: Double { faceLayer - effectiveLineWidth }

    /// The width of a base with `sections` spring sections, one working arm per half each, at which
    /// every working arm keeps the working arm width of the defaults (8.75 mm): the working arms,
    /// the two end arms and the gaps of the symmetric pattern, all at their defaults, rounded to
    /// 0.01 mm. With the default 2 sections it is the default width, 47.35 mm; 3 sections give
    /// 65.9 mm and 4 give 85 mm.
    public static func width(forSections sections: Int) -> Double {
        let d = defaults
        let arm = SprueHolderLayout(d).armWidth
        var input = d
        input.armsPerHalf = sections
        let gaps = SprueHolderLayout(input).gaps.reduce(0, +)
        return ((Double(2 * sections) * arm + gaps + 2 * d.endArmWidth) * 100).rounded() / 100
    }

    /// The narrowest working arm that holds its tab slot with 1.2 mm of arm on each side in X.
    static func slotArmNeed(tabWidth: Double, slotClearance: Double) -> Double {
        tabWidth + slotClearance + 2.4
    }

    /// The least core around a skin key slot: between two neighbor slots along the rear curve, and
    /// between a slot and the cuts under the pad, the bed, the pad front and the rounded rear corners.
    public static let keyWall = 1.0

    /// How far `validated()` keeps the arm root fillets from the spring beside the arm, and the
    /// spring root fillets from the neighbouring arm, at the least.
    public static let filletClearance = 0.1

    /// The shallowest key `validated()` makes when two keys do not fit at the requested depth.
    public static let minimumKeyDepth = 0.3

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
        v.endArmWidth = clamp(v.endArmWidth, L.endArmWidth)
        v.rearRadius = clamp(v.rearRadius, L.rearRadius)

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

        v.slotSweepStart = clamp(v.slotSweepStart, L.slotSweepStart)
        v.slotSweepStep = clamp(v.slotSweepStep, L.slotSweepStep)
        // The start keeps every hole at least 0.05 mm; the last hole may pass the Slot clearance
        // range, since the sweep shows where the fit gets loose.
        v.slotSweepHoles = clamp(v.slotSweepHoles, L.slotSweepHoles)

        v.labelClearance = clamp(v.labelClearance, L.labelClearance)
        v.insetDepth = clamp(v.insetDepth, L.insetDepth)
        v.raisedHeight = clamp(v.raisedHeight, L.raisedHeight)
        v.hullHeight = clamp(v.hullHeight, L.hullHeight)
        v.borderWidth = clamp(v.borderWidth, L.borderWidth)
        v.characterHeight = clamp(v.characterHeight, L.characterHeight)
        v.labelCharacter = LabelPlateLayout.correctedCharacter(v.labelCharacter, font: v.labelFont)
        v.labelText = LabelPlateLayout.correctedText(v.labelText, font: v.labelFont, wordWrap: v.labelWordWrap)
        // Like the slot sweep, the last slot may pass the Label clearance range
        v.labelSlotSweepStart = clamp(v.labelSlotSweepStart, L.labelSlotSweepStart)
        v.labelSlotSweepStep = clamp(v.labelSlotSweepStep, L.labelSlotSweepStep)
        v.labelSlotSweepSlots = clamp(v.labelSlotSweepSlots, L.labelSlotSweepSlots)

        v.skinThickness = clamp(v.skinThickness, L.skinThickness)
        v.skinKeys = clamp(v.skinKeys, L.skinKeys)
        v.keyDepth = clamp(v.keyDepth, L.keyDepth)

        v.insertThickness = clamp(v.insertThickness, L.insertThickness)
        v.preload = clamp(v.preload, L.preload)
        v.jawCornerRadius = clamp(v.jawCornerRadius, L.jawCornerRadius)
        v.faceLayer = clamp(v.faceLayer, L.faceLayer)
        v.grooveWidth = clamp(v.grooveWidth, L.grooveWidth)
        v.padHeight = clamp(v.padHeight, L.padHeight)
        v.padHeightStep = clamp(v.padHeightStep, L.padHeightStep)
        v.padRows = clamp(v.padRows, L.padRows)
        v.padColumns = clamp(v.padColumns, L.padColumns)
        v.padLength = clamp(v.padLength, L.padLength)
        v.padDiameter = clamp(v.padDiameter, L.padDiameter)

        v.tabThickness = clamp(v.tabThickness, L.tabThickness)
        v.tabWidth = clamp(v.tabWidth, L.tabWidth)
        v.tabRecess = clamp(v.tabRecess, L.tabRecess)
        v.slotClearance = clamp(v.slotClearance, L.slotClearance)
        v.slotWall = clamp(v.slotWall, L.slotWall)

        // The relief gap is always wider than the guide gap
        v.reliefClearance = max(v.reliefClearance, v.guideClearance + 0.2)

        // The face layer holds one printed line under the lowest pad height, the backbone keeps at
        // least 1.5 mm, and the top row of pads, the tallest, leaves at least one printed line of
        // the face layer under it (`maximumPadHeight`)
        v.faceLayer = max(v.faceLayer, v.effectiveLineWidth + L.padHeight.lowerBound)
        v.faceLayer = min(v.faceLayer, v.insertThickness - 1.5)
        v.padHeight = min(v.padHeight, v.maximumPadHeight)

        // The crest stands at least a skin thickness plus `keyWall` above the jaw bar bottom, so a
        // flat crest keeps that much core over the lanes under the pad (`RearProfile.shape`)
        v.thumbrestHeight = max(v.thumbrestHeight, v.skinThickness + Self.keyWall)

        // The tab is no thicker than the backbone (the insert behind the face layer), and a key is
        // shallower than twice the skin. These rules win over the limits' lower bounds, which an
        // insert at its minimum with a thick face layer cannot reach.
        v.tabThickness = min(v.tabThickness, v.insertThickness - v.faceLayer)
        v.keyDepth = min(v.keyDepth, v.skinThickness * 2 - 0.1)
        // A key is no deeper than 40 percent of the pad crest height, so the core keeps its strength
        v.keyDepth = min(v.keyDepth, (v.height + v.zClearance + v.thumbrestHeight) * 0.4)

        // The width follows the arms per half: every working arm holds its tab slot with 1.2 mm of
        // arm on each side. The width is raised to the next 0.01 mm that fits; past the widest base
        // the tab is narrowed instead. The end arm is clamped first, to the widest end arm no
        // wider than a working arm at the requested width (all arms equal), so an end arm too wide
        // for the base never widens it; raising the width only widens the working arms after that.
        let need = Self.slotArmNeed(tabWidth: v.tabWidth, slotClearance: v.slotClearance)
        let equalArm = (v.width - SprueHolderLayout(v).gaps.reduce(0, +)) / Double(2 * v.armsPerHalf + 2)
        v.endArmWidth = min(v.endArmWidth, equalArm)
        let others = SprueHolderLayout(v).gaps.reduce(0, +) + 2 * v.endArmWidth
        let needed = ((Double(2 * v.armsPerHalf) * need + others) * 100 - 1e-6).rounded(.up) / 100
        v.width = min(max(v.width, needed), L.width.upperBound)
        if SprueHolderLayout(v).armWidth < need - 1e-9 {
            v.tabWidth = ((SprueHolderLayout(v).armWidth - v.slotClearance - 2.4) * 100).rounded(.down) / 100
        }
        v.endArmWidth = min(v.endArmWidth, SprueHolderLayout(v).armWidth)

        // The pads, now that the width and the groove width are final. The Square and Rounded
        // columns fill the face, so their pad width follows from them (`padWidth`): the columns are
        // lowered to the most that keep it at least `minimumPadWidth` (`maximumPadColumns`). A
        // round pad fits across the face with half a groove width at each side, so the diameter
        // plus the groove width is at most the width. The limits keep one column and one round pad
        // well inside the narrowest base, and the rules hold for every style, so the sizes are
        // ready when the style changes.
        v.padColumns = min(v.padColumns, Self.maximumPadColumns(faceWidth: v.width, spacing: v.grooveWidth))
        v.padDiameter = min(v.padDiameter, v.width - v.grooveWidth)

        // The jaw height follows the pads of the chosen style (`jawHeight(forRows:)`): the face
        // the rows need plus the Z clearance, at least the jaw height minimum, where the rows sit
        // centered on the taller bar. Rows that would make the jaw taller than the maximum are
        // lowered to the most that fit, at least one, which every pad size of the page fits.
        while v.padRows > L.padRows.lowerBound && v.neededJawHeight(forRows: v.padRows) > L.jawHeight.upperBound + 1e-9 {
            v.padRows -= 1
        }
        // The face has at most `maximumPads` pads: the rows are lowered while the columns times the
        // rows (the circles of the layout for Circular) are more, and should one row of Square or
        // Rounded pads still be more, the columns are lowered. The column limit keeps 6 rows of 20
        // columns, and 5 rows of the most, 24.
        while v.padRows > L.padRows.lowerBound && v.padCount(forRows: v.padRows) > L.maximumPads {
            v.padRows -= 1
        }
        v.padColumns = min(v.padColumns, L.maximumPads)
        v.jawHeight = v.jawHeight(forRows: v.padRows)

        // The pad slope leaves at least `minimumPadTop` on top of the smallest pad (the smaller of
        // the derived pad width and the pad length, or the pad diameter for Circular), now that the pads, the
        // groove width and the pad heights are final: a steeper slope is lowered to the steepest
        // choice that does, and 0 degrees always does. The inset grows with the height, so the
        // rule uses the top row, the tallest.
        v.padSlope = JawDesign(layout: SprueHolderLayout(v)).steepestSlope(upTo: v.padSlope)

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
        let squeeze = v.openingTravel + v.preload
        let armWidth = SprueHolderLayout(v).armWidth
        let fit = Self.fitSpring(
            armWidth: armWidth, margin: v.springMargin, beam: v.beamThickness,
            length: v.springLength, folds: v.folds, squeeze: squeeze
        )
        (v.springMargin, v.beamThickness, v.springLength, v.folds) = (fit.margin, fit.beam, fit.length, fit.folds)

        // The depth holds the slot walls at both tips (`minimumDepth`), leaves each working arm at
        // least 4 mm long, and keeps each pad at least 1 mm longer than its spine. These floors win
        // over the depth limit, which an extreme combination of spine, spring, insert and wall
        // values can exceed.
        let s = v.spineThickness
        let arm = 2 * s + v.springLength + 4
        let pad = 2 * (s + 1 + v.openingTravel + v.insertThickness + v.preload / 2)
        v.depth = max(v.depth, SprueHolderLayout(v).minimumDepth, arm, pad)

        // The skin fits the pad, now that the depth and with it the pad are final: the core under
        // it runs without a loop and keeps `keyWall` over the lanes (`RearProfile.skinFits`). The
        // skin is lowered in 0.1 mm steps to the thickest that fits; when even the thinnest skin
        // does not, the thumbrest is raised in 0.5 mm steps, up to its limit. A key stays shallower
        // than twice the skin.
        v.skinThickness = RearProfile.maximumSkinThickness(for: v, upTo: v.skinThickness)
        while !RearProfile(SprueHolderLayout(v)).skinFits && v.thumbrestHeight < L.thumbrestHeight.upperBound - 1e-9 {
            v.thumbrestHeight = min(L.thumbrestHeight.upperBound, v.thumbrestHeight + 0.5)
        }
        v.keyDepth = min(v.keyDepth, v.skinThickness * 2 - 0.1)

        // The skin keys sit only where their slots keep `keyWall` of core to the lane and the
        // relief under the pad, the bed and the pad front (`RearProfile.keyRanges`), and leave at
        // least `keyWall` of core between neighbor slots (`RearProfile.maximumKeys`): the count is
        // lowered to fit, and with fewer than two keys left the keys get shallower, in 0.05 mm
        // steps down to `minimumKeyDepth`. The core rule wins over the lower bound of the limit.
        let profile = RearProfile(SprueHolderLayout(v))
        func fitting(_ depth: Double) -> Int { profile.maximumKeys(keyDepth: depth) }
        let lowest = L.skinKeys.lowerBound
        while fitting(v.keyDepth) < lowest && v.keyDepth > Self.minimumKeyDepth + 1e-9 {
            v.keyDepth = max(Self.minimumKeyDepth, ((v.keyDepth - 0.05) * 100).rounded() / 100)
        }
        // Only a pad with no room for two keys even at the shallowest depth gets fewer than two
        v.skinKeys = min(v.skinKeys, fitting(v.keyDepth))

        // The plan fillets, now that the arm width, the margin and the beam are final. The pocket
        // fillet at an arm root reaches into the gap beside the arm and past it toward the spring
        // of the other half: it stays 0.1 mm clear of that spring on the narrower (guide) side,
        // and within a quarter of the arm width. The arm tip corners stay inside the spring edge
        // margin, so the spring's end run stands on the flat tip. A spring root fillet stays 0.1 mm
        // clear of the neighbouring arm on a spine face and ends on the end face of its run, so it
        // is at most the beam thickness.
        let side = v.springMargin + min(v.guideClearance, v.reliefClearance) - Self.filletClearance
        let quarterArm = SprueHolderLayout(v).armWidth / 4
        v.pocketCornerRadius = max(0, min(clamp(v.pocketCornerRadius, L.pocketCornerRadius), side, quarterArm))
        v.armTipRadius = min(clamp(v.armTipRadius, L.armTipRadius), v.springMargin)
        v.springRootFillet = max(0, min(clamp(v.springRootFillet, L.springRootFillet), side, v.beamThickness))

        // The thickest spring wall of the grid fits in its arm with 1 mm to spare
        (v.springGridMinLines, v.springGridMaxLines) = SpringGridLayout.fittingLines(
            min: v.springGridMinLines, max: v.springGridMaxLines,
            armWidth: armWidth, lineWidth: v.effectiveLineWidth
        )

        // The label slots, now that the width, the spine, the rear curve and the skin are final:
        // they stay on only where they fit (`LabelSlots.misfits(_:)`): the plates within the width,
        // the outer grooves clear of the rear corners, the floor 1 mm from the lanes at the largest
        // clearance, a tail of 6 mm, a plate for the character height and a strip on the curve.
        // Nothing else follows them, so the base is the same with them off.
        if v.labelSlots && !LabelSlots.fits(SprueHolderLayout(v)) { v.labelSlots = false }

        // The label text, now that the crest is final: its cap height keeps the text clear of the
        // plate edge (1 mm) and, raised, of the border (its width and 0.2 mm) on the face of the
        // form, which the raised form shortens at its top edge. Rounded down to 0.01 mm.
        let face = LabelDesign(input: v, text: "")
        if v.characterHeight > face.textHeightLimit + 1e-9 {
            v.characterHeight = max(L.characterHeight.lowerBound, ((face.textHeightLimit - 1e-9) * 100).rounded(.down) / 100)
        }

        return v
    }

    /// The face height `rows` rows of pads of the pad style need. Square and Rounded: the rows
    /// stacked with the groove width between them and no margin at the top and the bottom
    /// (`PadLayout.rectangleFaceHeight`). Circular: a pitch for the first row and one row step for
    /// each next one, in the pad arrangement (`PadLayout.minimumFaceHeight(forRows:...)`), so half a
    /// groove width stays above and below the pads.
    public func padFaceHeight(forRows rows: Int) -> Double {
        switch padStyle {
        case .square, .rounded:
            PadLayout.rectangleFaceHeight(rows: rows, padLength: padLength, spacing: grooveWidth)
        case .circular:
            PadLayout.minimumFaceHeight(forRows: rows, diameter: padDiameter, spacing: grooveWidth, arrangement: padArrangement)
        }
    }

    /// The jaw height `rows` rows of pads need, before the jaw height limits: the face height of
    /// the rows plus the Z clearance, raised to the next 0.01 mm. At the defaults 2 rows of
    /// 4.55 mm pads 2.5 mm apart need 2 * 4.55 + 2.5 + 0.4 = 12 mm.
    public func neededJawHeight(forRows rows: Int) -> Double {
        ((padFaceHeight(forRows: rows) + zClearance) * 100 - 1e-6).rounded(.up) / 100
    }

    /// The number of pads `rows` rows of the pad style make across the width, before any are left
    /// out under the rounded top corners: the pad columns times the rows for Square and Rounded,
    /// the circles of the layout on the bar of those rows for Circular.
    public func padCount(forRows rows: Int) -> Int {
        switch padStyle {
        case .square, .rounded:
            return max(padColumns, 1) * rows
        case .circular:
            return PadLayout(faceWidth: width, faceHeight: jawHeight(forRows: rows) - zClearance, diameter: padDiameter,
                             spacing: grooveWidth, arrangement: padArrangement, rows: rows).centers.count
        }
    }

    /// The jaw height of `rows` rows of pads: `neededJawHeight(forRows:)`, at least the jaw height
    /// minimum and at most the maximum. `validated()` lowers the rows so the maximum is not reached
    /// by cutting a row.
    public func jawHeight(forRows rows: Int) -> Double {
        clamp(neededJawHeight(forRows: rows), SprueHolderLimits.jawHeight)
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
