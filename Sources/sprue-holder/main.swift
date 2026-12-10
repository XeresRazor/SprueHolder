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
               description: "Overall size along X. The arms and their gaps fill this width.", section: "Base frame",
               help: HelpCatalog.help(for: "Width"))
    var width = defaults.width

    @Parameter("Depth", in: SprueHolderLimits.depth, unit: "mm",
               description: "Overall size along Y, the squeeze axis. It is raised when the other settings need more room.", section: "Base frame",
               help: HelpCatalog.help(for: "Depth"))
    var depth = defaults.depth

    @Parameter("Height", in: SprueHolderLimits.height, unit: "mm",
               description: "Thickness of the base plate along Z. The jaws stand above it.", section: "Base frame",
               help: HelpCatalog.help(for: "Height"))
    var height = defaults.height

    @Parameter("Arms per half", in: SprueHolderLimits.armsPerHalf, unit: "arms",
               description: "Arms on each E shaped half", section: "Base frame",
               help: HelpCatalog.help(for: "Arms per half"))
    var armsPerHalf = defaults.armsPerHalf

    @Parameter("Spine thickness", in: SprueHolderLimits.spineThickness, unit: "mm",
               description: "Thickness of the bar that joins the arms of each half", section: "Base frame",
               help: HelpCatalog.help(for: "Spine thickness"))
    var spineThickness = defaults.spineThickness

    @Parameter("Guide clearance", in: SprueHolderLimits.guideClearance, step: 0.05, unit: "mm",
               description: "Gap on the guiding side of the arms. It holds the halves in line along X.", section: "Base frame",
               help: HelpCatalog.help(for: "Guide clearance"))
    var guideClearance = defaults.guideClearance

    @Parameter("Relief clearance", in: SprueHolderLimits.reliefClearance, step: 0.05, unit: "mm",
               description: "Gap on the other side of the arms. Always wider than the guide clearance.", section: "Base frame",
               help: HelpCatalog.help(for: "Relief clearance"))
    var reliefClearance = defaults.reliefClearance

    @Parameter("Thumbrest height", in: SprueHolderLimits.thumbrestHeight, unit: "mm",
               description: "Height of the thumbrest pads", section: "Base frame",
               help: HelpCatalog.help(for: "Thumbrest height"))
    var thumbrestHeight = defaults.thumbrestHeight

    @Parameter("Z clearance", in: SprueHolderLimits.zClearance, step: 0.05, unit: "mm",
               description: "Gap between the bridges of the guides test piece and the arms beneath them", section: "Base frame",
               help: HelpCatalog.help(for: "Z clearance"))
    var zClearance = defaults.zClearance

    // Springs
    @Parameter("Beam lines", in: SprueHolderLimits.beamLines, unit: "lines",
               description: "The wall of a spring run in printed lines. The thickness is the number of lines times the line width (Printer section): 2 lines of 0.42 mm is 0.84 mm. It is limited to 3 mm.", section: "Springs",
               help: HelpCatalog.help(for: "Beam lines"))
    var beamLines = defaults.beamLines

    @Parameter("Spring length", in: SprueHolderLimits.springLength, unit: "mm",
               description: "Length of each spring at rest, the gap between an arm tip and the opposite spine", section: "Springs",
               help: HelpCatalog.help(for: "Spring length"))
    var springLength = defaults.springLength

    @Parameter("Folds", in: SprueHolderLimits.folds, unit: "folds",
               description: "The number of straight runs in each serpentine spring. More folds make a softer spring with more travel. The count is lowered automatically when the folds would touch before the full squeeze.", section: "Springs",
               help: HelpCatalog.help(for: "Folds"))
    var folds = defaults.folds

    @Parameter("Spring edge margin", in: SprueHolderLimits.springMargin, step: 0.1, unit: "mm",
               description: "How far the spring runs stop short of the edge of their arm", section: "Springs",
               help: HelpCatalog.help(for: "Spring edge margin"))
    var springMargin = defaults.springMargin

    @Parameter("Opening travel", in: SprueHolderLimits.openingTravel, unit: "mm",
               description: "How far the jaws can open when you squeeze the base, measured from the installed position with the jaws touching. It also sets how far the pad stops short of the other half's jaw head.", section: "Springs",
               help: HelpCatalog.help(for: "Opening travel"))
    var openingTravel = defaults.openingTravel

    // Jaw head and insert
    @Parameter("Insert thickness", in: SprueHolderLimits.insertThickness, step: 0.1, unit: "mm",
               description: "Thickness of a jaw insert, the backbone plus the face layer", section: "Jaw head and insert",
               help: HelpCatalog.help(for: "Insert thickness"))
    var insertThickness = defaults.insertThickness

    @Parameter("Preload", in: SprueHolderLimits.preload, step: 0.1, unit: "mm",
               description: "How far the installed jaws push the base halves apart. More preload clamps harder.", section: "Jaw head and insert",
               help: HelpCatalog.help(for: "Preload"))
    var preload = defaults.preload

    @Parameter("Face width", in: SprueHolderLimits.faceWidth, unit: "mm",
               description: "Width of the clamping face along X", section: "Jaw head and insert",
               help: HelpCatalog.help(for: "Face width"))
    var faceWidth = defaults.faceWidth

    @Parameter("Jaw height", in: SprueHolderLimits.jawHeight, unit: "mm",
               description: "How far the jaw rises above its head", section: "Jaw head and insert",
               help: HelpCatalog.help(for: "Jaw height"))
    var jawHeight = defaults.jawHeight

    @Parameter("Pocket depth", in: SprueHolderLimits.pocketDepth, unit: "mm",
               description: "How deep the insert sits in its head, above the ledge", section: "Jaw head and insert",
               help: HelpCatalog.help(for: "Pocket depth"))
    var pocketDepth = defaults.pocketDepth

    @Parameter("Head wall thickness", in: SprueHolderLimits.headWall, step: 0.1, unit: "mm",
               description: "Thickness of the back and side walls of the jaw head", section: "Jaw head and insert",
               help: HelpCatalog.help(for: "Head wall thickness"))
    var headWall = defaults.headWall

    @Parameter("Face layer thickness", in: SprueHolderLimits.faceLayer, step: 0.1, unit: "mm",
               description: "Thickness of the soft TPU layer on the clamping face", section: "Jaw head and insert",
               help: HelpCatalog.help(for: "Face layer thickness"))
    var faceLayer = defaults.faceLayer

    // Jaw face grooves
    @Parameter("Vertical grooves", in: SprueHolderLimits.grooves, unit: "grooves",
               description: "Grooves running up and down the clamping face", section: "Jaw face grooves",
               help: HelpCatalog.help(for: "Vertical grooves"))
    var verticalGrooves = defaults.verticalGrooves

    @Parameter("Horizontal grooves", in: SprueHolderLimits.grooves, unit: "grooves",
               description: "Grooves running across the clamping face", section: "Jaw face grooves",
               help: HelpCatalog.help(for: "Horizontal grooves"))
    var horizontalGrooves = defaults.horizontalGrooves

    @Parameter("Groove width", in: SprueHolderLimits.grooveWidth, step: 0.1, unit: "mm",
               description: "Width of each groove", section: "Jaw face grooves",
               help: HelpCatalog.help(for: "Groove width"))
    var grooveWidth = defaults.grooveWidth

    @Parameter("Groove depth", in: SprueHolderLimits.grooveDepth, step: 0.1, unit: "mm",
               description: "Depth of each groove. It always leaves at least 0.4 mm of the face layer.", section: "Jaw face grooves",
               help: HelpCatalog.help(for: "Groove depth"))
    var grooveDepth = defaults.grooveDepth

    // Snap fit
    @Parameter("Neck thickness", in: SprueHolderLimits.neckThickness, step: 0.1, unit: "mm",
               description: "Thickness of the thin neck where a jaw breaks if it is overloaded", section: "Snap fit",
               help: HelpCatalog.help(for: "Neck thickness"))
    var neckThickness = defaults.neckThickness

    @Parameter("Hook depth", in: SprueHolderLimits.hookDepth, step: 0.1, unit: "mm",
               description: "How far each hook reaches out past its prong", section: "Snap fit",
               help: HelpCatalog.help(for: "Hook depth"))
    var hookDepth = defaults.hookDepth

    @Parameter("Prong thickness", in: SprueHolderLimits.prongThickness, step: 0.1, unit: "mm",
               description: "Thickness of each plug prong", section: "Snap fit",
               help: HelpCatalog.help(for: "Prong thickness"))
    var prongThickness = defaults.prongThickness

    @Parameter("Prong gap", in: SprueHolderLimits.prongGap, step: 0.1, unit: "mm",
               description: "The gap between the prongs that lets them close as the plug snaps in", section: "Snap fit",
               help: HelpCatalog.help(for: "Prong gap"))
    var prongGap = defaults.prongGap

    @Parameter("Ledge thickness", in: SprueHolderLimits.ledgeThickness, step: 0.1, unit: "mm",
               description: "Thickness of the pocket floor that the hooks lock under", section: "Snap fit",
               help: HelpCatalog.help(for: "Ledge thickness"))
    var ledgeThickness = defaults.ledgeThickness

    @Parameter("Hook length", in: SprueHolderLimits.hookLength, step: 0.1, unit: "mm",
               description: "How far the plug reaches below the ledge", section: "Snap fit",
               help: HelpCatalog.help(for: "Hook length"))
    var hookLength = defaults.hookLength

    @Parameter("Hook clearance", in: SprueHolderLimits.hookClearance, step: 0.05, unit: "mm",
               description: "Gap between the hook's locking face and the underside of the ledge. It keeps the hooks from binding on a sagging underside.", section: "Snap fit",
               help: HelpCatalog.help(for: "Hook clearance"))
    var hookClearance = defaults.hookClearance

    @Parameter("Prong relief depth", in: SprueHolderLimits.reliefDepth, step: 0.5, unit: "mm",
               description: "How far the slots beside the prongs reach up into the insert. A longer relief lets the prongs flex further without cracking.", section: "Snap fit",
               help: HelpCatalog.help(for: "Prong relief depth"))
    var reliefDepth = defaults.reliefDepth

    @Parameter("Plug clearance", in: SprueHolderLimits.plugClearance, step: 0.05, unit: "mm",
               description: "Gap between the plug and the slot in the ledge", section: "Snap fit",
               help: HelpCatalog.help(for: "Plug clearance"))
    var plugClearance = defaults.plugClearance

    @Parameter("Pocket clearance", in: SprueHolderLimits.pocketClearance, step: 0.05, unit: "mm",
               description: "Gap between the insert and the walls of the pocket", section: "Snap fit",
               help: HelpCatalog.help(for: "Pocket clearance"))
    var pocketClearance = defaults.pocketClearance

    // Printer
    @Parameter("Nozzle size", description: "The nozzle diameter. It sets the automatic line width of the spring walls and the spring grid: 1.05 times the nozzle diameter.", section: "Printer",
               help: HelpCatalog.help(for: "Nozzle size"))
    var nozzle = defaults.nozzle

    @Parameter("Line width", in: SprueHolderLimits.lineWidth, step: 0.01, unit: "mm",
               description: "The width of one printed line of a spring wall. 0 means automatic: 1.05 times the nozzle diameter, which is 0.42 mm for a 0.4 mm nozzle. Otherwise it is at least 0.2 mm. Set it to your slicer's wall line width if it differs.", section: "Printer",
               help: HelpCatalog.help(for: "Line width"))
    var lineWidth = defaults.lineWidth

    // Colors
    @Parameter("Base color", description: "The color of the base in the downloaded 3MF. It does not change the geometry.", section: "Colors",
               help: HelpCatalog.help(for: "Base color"))
    var baseColor = defaults.baseColor

    @Parameter("Backbone color", description: "The color of the PLA backbone of the jaw insert", section: "Colors",
               help: HelpCatalog.help(for: "Backbone color"))
    var backboneColor = defaults.backboneColor

    @Parameter("Face color", description: "The color of the TPU face of the jaw insert", section: "Colors",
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
                   description: "How far the assembly preview is squeezed open, from the installed state (0) to the full opening travel (100). The assembly is a preview, not a part to print.", section: "Assembly preview",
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
        @Parameter("Label font weight", description: "The weight of the Orbitron lettering on the spring grid labels. Heavier weights print more reliably at small sizes.", section: "Test spring grid",
                   help: HelpCatalog.help(for: "Label font weight"))
        var labelWeight = defaults.labelWeight

        @Parameter("Spring thickness minimum", in: SprueHolderLimits.springGridMinLines, unit: "lines",
                   description: "The fewest printed lines in a spring wall. The spring thickness is the number of lines times the line width.", section: "Test spring grid",
                   help: HelpCatalog.help(for: "Spring thickness minimum"))
        var springGridMinLines = defaults.springGridMinLines

        @Parameter("Spring thickness maximum", in: SprueHolderLimits.springGridMaxLines, unit: "lines",
                   description: "The most printed lines in a spring wall. The grid has one column for every line count from the minimum to the maximum.", section: "Test spring grid",
                   help: HelpCatalog.help(for: "Spring thickness maximum"))
        var springGridMaxLines = defaults.springGridMaxLines

        @Parameter("Base thickness start", in: SprueHolderLimits.height, step: 0.5, unit: "mm",
                   description: "The thinnest base thickness in the spring grid (the first row). It is also the height of the blocks and the springs in that row.", section: "Test spring grid",
                   help: HelpCatalog.help(for: "Base thickness start"))
        var springGridHeightStart = defaults.springGridHeightStart

        @Parameter("Base thickness end", in: SprueHolderLimits.height, step: 0.5, unit: "mm",
                   description: "The thickest base thickness in the spring grid (the last row).", section: "Test spring grid",
                   help: HelpCatalog.help(for: "Base thickness end"))
        var springGridHeightEnd = defaults.springGridHeightEnd

        @Parameter("Base thickness variations", in: SprueHolderLimits.springGridHeightCount, unit: "count",
                   description: "How many base thicknesses the grid has, spaced evenly from the start to the end", section: "Test spring grid",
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
