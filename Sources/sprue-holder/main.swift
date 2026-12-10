import Foundation
import Cadova
import SprueHolderModels

// The web customizer's project. Built natively (`swift run sprue-holder`), every parameter has its
// default value, so this writes one 3MF per model to `Models/` for the default holder.
//
// The page has these models:
// - "Base": the PETG base, as printed.
// - "Jaw insert": one insert, with a PLA backbone and a TPU face, flat with the face up. Print it
//   twice.
// - "Assembly": a preview with both inserts seated in the base, squeezed partly open (the "Assembly
//   opening" parameter, which only this tab shows). It is not for printing.
// - "Test plate", "Test: snap fit", "Test: spring" and "Test: guides": small test pieces that print
//   in minutes and check one mechanism each, with the same parameters.
// - "Test: spring grid": a grid of two-spring samples with raised labels, to find the spring and
//   base thickness that work with your nozzle. Its six settings (the "Test spring grid" section) appear
//   only on this tab.
//
// Every default comes from `SprueHolderInput.defaults`, and every range from `SprueHolderLimits`.

let defaults = SprueHolderInput.defaults

await Project(packageRelative: "Models") {
    // Base frame
    @Parameter("Width", in: SprueHolderLimits.width, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Width"))
    var width = defaults.width

    @Parameter("Depth", in: SprueHolderLimits.depth, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Depth"))
    var depth = defaults.depth

    @Parameter("Height", in: SprueHolderLimits.height, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Height"))
    var height = defaults.height

    @Parameter("Arms per half", in: SprueHolderLimits.armsPerHalf, unit: "arms",
               section: "Base frame",
               help: HelpCatalog.help(for: "Arms per half"))
    var armsPerHalf = defaults.armsPerHalf

    @Parameter("Spine thickness", in: SprueHolderLimits.spineThickness, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Spine thickness"))
    var spineThickness = defaults.spineThickness

    @Parameter("Guide clearance", in: SprueHolderLimits.guideClearance, step: 0.05, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Guide clearance"))
    var guideClearance = defaults.guideClearance

    @Parameter("Relief clearance", in: SprueHolderLimits.reliefClearance, step: 0.05, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Relief clearance"))
    var reliefClearance = defaults.reliefClearance

    @Parameter("Thumbrest height", in: SprueHolderLimits.thumbrestHeight, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Thumbrest height"))
    var thumbrestHeight = defaults.thumbrestHeight

    @Parameter("Z clearance", in: SprueHolderLimits.zClearance, step: 0.05, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Z clearance"))
    var zClearance = defaults.zClearance

    // Springs
    @Parameter("Beam lines", in: SprueHolderLimits.beamLines, unit: "lines",
               section: "Springs",
               help: HelpCatalog.help(for: "Beam lines"))
    var beamLines = defaults.beamLines

    @Parameter("Spring length", in: SprueHolderLimits.springLength, unit: "mm",
               section: "Springs",
               help: HelpCatalog.help(for: "Spring length"))
    var springLength = defaults.springLength

    @Parameter("Folds", in: SprueHolderLimits.folds, unit: "folds",
               section: "Springs",
               help: HelpCatalog.help(for: "Folds"))
    var folds = defaults.folds

    @Parameter("Spring edge margin", in: SprueHolderLimits.springMargin, step: 0.1, unit: "mm",
               section: "Springs",
               help: HelpCatalog.help(for: "Spring edge margin"))
    var springMargin = defaults.springMargin

    @Parameter("Opening travel", in: SprueHolderLimits.openingTravel, unit: "mm",
               section: "Springs",
               help: HelpCatalog.help(for: "Opening travel"))
    var openingTravel = defaults.openingTravel

    // Jaw head and insert
    @Parameter("Insert thickness", in: SprueHolderLimits.insertThickness, step: 0.1, unit: "mm",
               section: "Jaw head and insert",
               help: HelpCatalog.help(for: "Insert thickness"))
    var insertThickness = defaults.insertThickness

    @Parameter("Preload", in: SprueHolderLimits.preload, step: 0.1, unit: "mm",
               section: "Jaw head and insert",
               help: HelpCatalog.help(for: "Preload"))
    var preload = defaults.preload

    @Parameter("Face width", in: SprueHolderLimits.faceWidth, unit: "mm",
               section: "Jaw head and insert",
               help: HelpCatalog.help(for: "Face width"))
    var faceWidth = defaults.faceWidth

    @Parameter("Jaw height", in: SprueHolderLimits.jawHeight, unit: "mm",
               section: "Jaw head and insert",
               help: HelpCatalog.help(for: "Jaw height"))
    var jawHeight = defaults.jawHeight

    @Parameter("Pocket depth", in: SprueHolderLimits.pocketDepth, unit: "mm",
               section: "Jaw head and insert",
               help: HelpCatalog.help(for: "Pocket depth"))
    var pocketDepth = defaults.pocketDepth

    @Parameter("Head wall thickness", in: SprueHolderLimits.headWall, step: 0.1, unit: "mm",
               section: "Jaw head and insert",
               help: HelpCatalog.help(for: "Head wall thickness"))
    var headWall = defaults.headWall

    @Parameter("Face layer thickness", in: SprueHolderLimits.faceLayer, step: 0.1, unit: "mm",
               section: "Jaw head and insert",
               help: HelpCatalog.help(for: "Face layer thickness"))
    var faceLayer = defaults.faceLayer

    // Jaw face grooves
    @Parameter("Vertical grooves", in: SprueHolderLimits.grooves, unit: "grooves",
               section: "Jaw face grooves",
               help: HelpCatalog.help(for: "Vertical grooves"))
    var verticalGrooves = defaults.verticalGrooves

    @Parameter("Horizontal grooves", in: SprueHolderLimits.grooves, unit: "grooves",
               section: "Jaw face grooves",
               help: HelpCatalog.help(for: "Horizontal grooves"))
    var horizontalGrooves = defaults.horizontalGrooves

    @Parameter("Groove width", in: SprueHolderLimits.grooveWidth, step: 0.1, unit: "mm",
               section: "Jaw face grooves",
               help: HelpCatalog.help(for: "Groove width"))
    var grooveWidth = defaults.grooveWidth

    @Parameter("Groove depth", in: SprueHolderLimits.grooveDepth, step: 0.1, unit: "mm",
               section: "Jaw face grooves",
               help: HelpCatalog.help(for: "Groove depth"))
    var grooveDepth = defaults.grooveDepth

    // Snap fit
    @Parameter("Neck thickness", in: SprueHolderLimits.neckThickness, step: 0.1, unit: "mm",
               section: "Snap fit",
               help: HelpCatalog.help(for: "Neck thickness"))
    var neckThickness = defaults.neckThickness

    @Parameter("Hook depth", in: SprueHolderLimits.hookDepth, step: 0.1, unit: "mm",
               section: "Snap fit",
               help: HelpCatalog.help(for: "Hook depth"))
    var hookDepth = defaults.hookDepth

    @Parameter("Prong thickness", in: SprueHolderLimits.prongThickness, step: 0.1, unit: "mm",
               section: "Snap fit",
               help: HelpCatalog.help(for: "Prong thickness"))
    var prongThickness = defaults.prongThickness

    @Parameter("Prong gap", in: SprueHolderLimits.prongGap, step: 0.1, unit: "mm",
               section: "Snap fit",
               help: HelpCatalog.help(for: "Prong gap"))
    var prongGap = defaults.prongGap

    @Parameter("Ledge thickness", in: SprueHolderLimits.ledgeThickness, step: 0.1, unit: "mm",
               section: "Snap fit",
               help: HelpCatalog.help(for: "Ledge thickness"))
    var ledgeThickness = defaults.ledgeThickness

    @Parameter("Hook length", in: SprueHolderLimits.hookLength, step: 0.1, unit: "mm",
               section: "Snap fit",
               help: HelpCatalog.help(for: "Hook length"))
    var hookLength = defaults.hookLength

    @Parameter("Hook clearance", in: SprueHolderLimits.hookClearance, step: 0.05, unit: "mm",
               section: "Snap fit",
               help: HelpCatalog.help(for: "Hook clearance"))
    var hookClearance = defaults.hookClearance

    @Parameter("Prong relief depth", in: SprueHolderLimits.reliefDepth, step: 0.5, unit: "mm",
               section: "Snap fit",
               help: HelpCatalog.help(for: "Prong relief depth"))
    var reliefDepth = defaults.reliefDepth

    @Parameter("Plug clearance", in: SprueHolderLimits.plugClearance, step: 0.05, unit: "mm",
               section: "Snap fit",
               help: HelpCatalog.help(for: "Plug clearance"))
    var plugClearance = defaults.plugClearance

    @Parameter("Pocket clearance", in: SprueHolderLimits.pocketClearance, step: 0.05, unit: "mm",
               section: "Snap fit",
               help: HelpCatalog.help(for: "Pocket clearance"))
    var pocketClearance = defaults.pocketClearance

    // Printer
    @Parameter("Nozzle size", section: "Printer",
               help: HelpCatalog.help(for: "Nozzle size"))
    var nozzle = defaults.nozzle

    @Parameter("Line width", in: SprueHolderLimits.lineWidth, step: 0.01, unit: "mm",
               section: "Printer",
               help: HelpCatalog.help(for: "Line width"))
    var lineWidth = defaults.lineWidth

    // Colors
    @Parameter("Base color", section: "Colors",
               help: HelpCatalog.help(for: "Base color"))
    var baseColor = defaults.baseColor

    @Parameter("Backbone color", section: "Colors",
               help: HelpCatalog.help(for: "Backbone color"))
    var backboneColor = defaults.backboneColor

    @Parameter("Face color", section: "Colors",
               help: HelpCatalog.help(for: "Face color"))
    var faceColor = defaults.faceColor

    var input = defaults
    input.width = width
    input.depth = depth
    input.height = height
    input.armsPerHalf = armsPerHalf
    input.spineThickness = spineThickness
    input.guideClearance = guideClearance
    input.reliefClearance = reliefClearance
    input.thumbrestHeight = thumbrestHeight
    input.zClearance = zClearance
    input.springLength = springLength
    input.folds = folds
    input.springMargin = springMargin
    input.openingTravel = openingTravel
    input.insertThickness = insertThickness
    input.preload = preload
    input.faceWidth = faceWidth
    input.jawHeight = jawHeight
    input.pocketDepth = pocketDepth
    input.headWall = headWall
    input.faceLayer = faceLayer
    input.verticalGrooves = verticalGrooves
    input.horizontalGrooves = horizontalGrooves
    input.grooveWidth = grooveWidth
    input.grooveDepth = grooveDepth
    input.neckThickness = neckThickness
    input.hookDepth = hookDepth
    input.prongThickness = prongThickness
    input.prongGap = prongGap
    input.ledgeThickness = ledgeThickness
    input.hookLength = hookLength
    input.hookClearance = hookClearance
    input.reliefDepth = reliefDepth
    input.plugClearance = plugClearance
    input.pocketClearance = pocketClearance
    input.nozzle = nozzle
    input.lineWidth = lineWidth
    input.beamLines = beamLines
    input.beamThickness = input.beamThickness(forLines: beamLines)
    input.baseColor = baseColor
    input.backboneColor = backboneColor
    input.faceColor = faceColor

    // A constant copy, since a model's closure cannot capture the variable above
    let projectInput = input
    let design = SprueHolderDesign(input)

    Metadata(
        title: "Model Kit Sprue Holder",
        description: """
        A holder for model kit sprues. It works like reversed tweezers: squeeze the base to open \
        the jaws, release to clamp. The base prints in one piece in PETG. The two jaw inserts \
        print in PLA with a soft TPU face, and snap into the base. Set the size, the springs, the \
        jaw grooves and the fits, then download the base and one insert (print the insert twice). \
        The Test tabs are small pieces that check the jaw connection, a spring and the arm guides \
        before you print the full base. The spring grid tab prints a grid of springs in several thicknesses \
        and heights, each labelled, to choose the spring values.

        \(design.description)
        """,
        author: "XeresRazor",
        license: "MIT"
    )

    await Model("Base") {
        design.base()
            .inPart(name: "Base", color: design.input.baseColor)
    }

    await Model("Jaw insert") {
        design.insert.printOrientation(design.insert.backbone())
            .inPart(name: "Backbone", color: design.input.backboneColor)
        design.insert.printOrientation(design.insert.face())
            .inPart(name: "Face", color: design.input.faceColor)
    }

    await Model("Assembly") {
        // Read only here, so the parameter appears on this tab and no other
        @Parameter("Assembly opening", in: 0...100, step: 5, unit: "%",
                    section: "Assembly preview",
                   help: HelpCatalog.help(for: "Assembly opening"))
        var assemblyOpening = SprueHolderDesign.defaultPreviewOpening * 100

        let parts = design.assembly(opening: assemblyOpening / 100)
        parts.base.inPart(name: "Base", semantic: .visual, color: design.input.baseColor)
        parts.backbones.inPart(name: "Backbones", semantic: .visual, color: design.input.backboneColor)
        parts.faces.inPart(name: "Faces", semantic: .visual, color: design.input.faceColor)
    }

    // Test models: small pieces that print in minutes and check one mechanism each, with the
    // page's settings. They share the project-level parameters above, so the pieces use the same
    // values as the full holder. Parameters that a piece does not read have no effect on it.
    let pieces = TestPieceDesign(input)

    await Model("Test plate") {
        pieces.coloredPlate()
    }

    await Model("Test: snap fit") {
        pieces.coloredPlate(of: [.snapFit])
    }

    await Model("Test: spring") {
        pieces.coloredPlate(of: [.spring])
    }

    await Model("Test: guides") {
        pieces.coloredPlate(of: [.guides])
    }

    await Model("Test: spring grid") {
        // Read only here, so these parameters appear on this tab and no other
        @Parameter("Label font weight", section: "Test spring grid",
                   help: HelpCatalog.help(for: "Label font weight"))
        var labelWeight = defaults.labelWeight

        @Parameter("Spring thickness minimum", in: SprueHolderLimits.springGridMinLines, unit: "lines",
                    section: "Test spring grid",
                   help: HelpCatalog.help(for: "Spring thickness minimum"))
        var springGridMinLines = defaults.springGridMinLines

        @Parameter("Spring thickness maximum", in: SprueHolderLimits.springGridMaxLines, unit: "lines",
                    section: "Test spring grid",
                   help: HelpCatalog.help(for: "Spring thickness maximum"))
        var springGridMaxLines = defaults.springGridMaxLines

        @Parameter("Base thickness start", in: SprueHolderLimits.height, step: 0.5, unit: "mm",
                    section: "Test spring grid",
                   help: HelpCatalog.help(for: "Base thickness start"))
        var springGridHeightStart = defaults.springGridHeightStart

        @Parameter("Base thickness end", in: SprueHolderLimits.height, step: 0.5, unit: "mm",
                    section: "Test spring grid",
                   help: HelpCatalog.help(for: "Base thickness end"))
        var springGridHeightEnd = defaults.springGridHeightEnd

        @Parameter("Base thickness variations", in: SprueHolderLimits.springGridHeightCount, unit: "count",
                    section: "Test spring grid",
                   help: HelpCatalog.help(for: "Base thickness variations"))
        var springGridHeightCount = defaults.springGridHeightCount

        var gridInput = projectInput
        gridInput.labelWeight = labelWeight
        gridInput.springGridMinLines = springGridMinLines
        gridInput.springGridMaxLines = springGridMaxLines
        gridInput.springGridHeightStart = springGridHeightStart
        gridInput.springGridHeightEnd = springGridHeightEnd
        gridInput.springGridHeightCount = springGridHeightCount
        TestPieceDesign(gridInput).springGridColored()
    }
}
