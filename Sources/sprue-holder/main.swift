import Foundation
import Cadova
import SprueHolderModels

// The web customizer's project. Built natively (`swift run sprue-holder`), every parameter has its
// default value, so this writes `Models/Base.3mf`, `Models/Jaw insert.3mf` and
// `Models/Assembly.3mf` for the default holder.
//
// The page has these models:
// - "Base": the PETG base, as printed.
// - "Jaw insert": one insert, with a PLA backbone and a TPU face, flat with the face up. Print it
//   twice.
// - "Assembly": a preview with both inserts seated in the squeezed base. It is not for printing.
// - "Test plate", "Test: snap fit", "Test: spring" and "Test: guides": small test pieces that print
//   in minutes and check one mechanism each, with the same parameters.
// - "Test: spring grid": a grid of two-spring samples with raised labels, to find the spring and
//   base thickness that work with your nozzle.
//
// Every default comes from `SprueHolderInput.defaults`, and every range from `SprueHolderLimits`.

let defaults = SprueHolderInput.defaults

await Project(packageRelative: "Models") {
    // Base
    @Parameter("Width", in: SprueHolderLimits.width, unit: "mm",
               description: "Overall size along X. The arms and their gaps fill this width.")
    var width = defaults.width

    @Parameter("Depth", in: SprueHolderLimits.depth, unit: "mm",
               description: "Overall size along Y, the squeeze axis. It is raised when the other settings need more room.")
    var depth = defaults.depth

    @Parameter("Height", in: SprueHolderLimits.height, unit: "mm",
               description: "Thickness of the base plate along Z. The jaws stand above it.")
    var height = defaults.height

    @Parameter("Arms per half", in: SprueHolderLimits.armsPerHalf, unit: "arms",
               description: "Arms on each E shaped half")
    var armsPerHalf = defaults.armsPerHalf

    @Parameter("Spine thickness", in: SprueHolderLimits.spineThickness, unit: "mm",
               description: "Thickness of the bar that joins the arms of each half")
    var spineThickness = defaults.spineThickness

    @Parameter("Guide clearance", in: SprueHolderLimits.guideClearance, step: 0.05, unit: "mm",
               description: "Gap on the guiding side of the arms. It holds the halves in line along X.")
    var guideClearance = defaults.guideClearance

    @Parameter("Relief clearance", in: SprueHolderLimits.reliefClearance, step: 0.05, unit: "mm",
               description: "Gap on the other side of the arms. Always wider than the guide clearance.")
    var reliefClearance = defaults.reliefClearance

    @Parameter("Thumbrest height", in: SprueHolderLimits.thumbrestHeight, unit: "mm",
               description: "Height of the thumbrest pads and wings")
    var thumbrestHeight = defaults.thumbrestHeight

    @Parameter("Thumbrest overhang", in: SprueHolderLimits.thumbrestOverhang, unit: "mm",
               description: "How far each wing reaches over the arms of the other half")
    var thumbrestOverhang = defaults.thumbrestOverhang

    @Parameter("Thumbrest width", in: SprueHolderLimits.thumbrestWidth, unit: "mm",
               description: "Width of the central pad you press along X")
    var thumbrestWidth = defaults.thumbrestWidth

    @Parameter("Z clearance", in: SprueHolderLimits.zClearance, step: 0.05, unit: "mm",
               description: "Gap between the thumbrests and the arms beneath them")
    var zClearance = defaults.zClearance

    // Springs
    @Parameter("Beam thickness", in: SprueHolderLimits.beamThickness, step: 0.1, unit: "mm",
               description: "Thickness of the spring beams. The main control of spring stiffness.")
    var beamThickness = defaults.beamThickness

    @Parameter("Spring length", in: SprueHolderLimits.springLength, unit: "mm",
               description: "Length of each spring at rest, the gap between an arm tip and the opposite spine")
    var springLength = defaults.springLength

    @Parameter("Waves", in: SprueHolderLimits.waves, unit: "waves",
               description: "Sine periods along each spring. More waves give more travel and a softer spring.")
    var waves = defaults.waves

    @Parameter("Wave amplitude", in: SprueHolderLimits.waveAmplitude, step: 0.1, unit: "mm",
               description: "Sideways swing of the spring. It is limited to the width of the arm.")
    var waveAmplitude = defaults.waveAmplitude

    @Parameter("Stroke", in: SprueHolderLimits.stroke, unit: "mm",
               description: "How far you can squeeze the jaws open, from the installed position")
    var stroke = defaults.stroke

    // Jaws
    @Parameter("Insert thickness", in: SprueHolderLimits.insertThickness, step: 0.1, unit: "mm",
               description: "Thickness of a jaw insert, the backbone plus the face layer")
    var insertThickness = defaults.insertThickness

    @Parameter("Preload", in: SprueHolderLimits.preload, step: 0.1, unit: "mm",
               description: "How far the installed jaws push the base halves apart. More preload clamps harder.")
    var preload = defaults.preload

    @Parameter("Face width", in: SprueHolderLimits.faceWidth, unit: "mm",
               description: "Width of the clamping face along X")
    var faceWidth = defaults.faceWidth

    @Parameter("Jaw height", in: SprueHolderLimits.jawHeight, unit: "mm",
               description: "How far the jaw rises above its head")
    var jawHeight = defaults.jawHeight

    @Parameter("Pocket depth", in: SprueHolderLimits.pocketDepth, unit: "mm",
               description: "How deep the insert sits in its head, above the ledge")
    var pocketDepth = defaults.pocketDepth

    @Parameter("Head wall thickness", in: SprueHolderLimits.headWall, step: 0.1, unit: "mm",
               description: "Thickness of the back and side walls of the jaw head")
    var headWall = defaults.headWall

    @Parameter("Face layer thickness", in: SprueHolderLimits.faceLayer, step: 0.1, unit: "mm",
               description: "Thickness of the soft TPU layer on the clamping face")
    var faceLayer = defaults.faceLayer

    @Parameter("Vertical grooves", in: SprueHolderLimits.grooves, unit: "grooves",
               description: "Grooves running up and down the clamping face")
    var verticalGrooves = defaults.verticalGrooves

    @Parameter("Horizontal grooves", in: SprueHolderLimits.grooves, unit: "grooves",
               description: "Grooves running across the clamping face")
    var horizontalGrooves = defaults.horizontalGrooves

    @Parameter("Groove width", in: SprueHolderLimits.grooveWidth, step: 0.1, unit: "mm",
               description: "Width of each groove")
    var grooveWidth = defaults.grooveWidth

    @Parameter("Groove depth", in: SprueHolderLimits.grooveDepth, step: 0.1, unit: "mm",
               description: "Depth of each groove. It always leaves at least 0.4 mm of the face layer.")
    var grooveDepth = defaults.grooveDepth

    // Retention
    @Parameter("Neck thickness", in: SprueHolderLimits.neckThickness, step: 0.1, unit: "mm",
               description: "Thickness of the thin neck where a jaw breaks if it is overloaded")
    var neckThickness = defaults.neckThickness

    @Parameter("Hook depth", in: SprueHolderLimits.hookDepth, step: 0.1, unit: "mm",
               description: "How far each hook reaches out past its prong")
    var hookDepth = defaults.hookDepth

    @Parameter("Prong thickness", in: SprueHolderLimits.prongThickness, step: 0.1, unit: "mm",
               description: "Thickness of each plug prong")
    var prongThickness = defaults.prongThickness

    @Parameter("Prong gap", in: SprueHolderLimits.prongGap, step: 0.1, unit: "mm",
               description: "The gap between the prongs that lets them close as the plug snaps in")
    var prongGap = defaults.prongGap

    @Parameter("Ledge thickness", in: SprueHolderLimits.ledgeThickness, step: 0.1, unit: "mm",
               description: "Thickness of the pocket floor that the hooks lock under")
    var ledgeThickness = defaults.ledgeThickness

    @Parameter("Hook length", in: SprueHolderLimits.hookLength, step: 0.1, unit: "mm",
               description: "How far the plug reaches below the ledge")
    var hookLength = defaults.hookLength

    @Parameter("Hook clearance", in: SprueHolderLimits.hookClearance, step: 0.05, unit: "mm",
               description: "Gap between the hook's locking face and the underside of the ledge. It keeps the hooks from binding on a sagging underside.")
    var hookClearance = defaults.hookClearance

    @Parameter("Prong relief depth", in: SprueHolderLimits.reliefDepth, step: 0.5, unit: "mm",
               description: "How far the slots beside the prongs reach up into the insert. A longer relief lets the prongs flex further without cracking.")
    var reliefDepth = defaults.reliefDepth

    @Parameter("Plug clearance", in: SprueHolderLimits.plugClearance, step: 0.05, unit: "mm",
               description: "Gap between the plug and the slot in the ledge")
    var plugClearance = defaults.plugClearance

    @Parameter("Pocket clearance", in: SprueHolderLimits.pocketClearance, step: 0.05, unit: "mm",
               description: "Gap between the insert and the walls of the pocket")
    var pocketClearance = defaults.pocketClearance

    // Spring grid
    @Parameter("Nozzle size", description: "The nozzle diameter. The spring grid steps the spring thickness in whole multiples of it, so each spring wall prints as complete lines.")
    var nozzle = defaults.nozzle

    @Parameter("Spring grid thickness center", in: SprueHolderLimits.springGridWidthCenter, step: 0.1, unit: "mm",
               description: "The middle spring thickness of the spring grid. The columns step from it in nozzle widths.")
    var springGridWidthCenter = defaults.springGridWidthCenter

    @Parameter("Base thickness center", in: SprueHolderLimits.springGridHeightCenter, unit: "mm",
               description: "The middle base thickness (the height along Z) of the spring grid rows")
    var springGridHeightCenter = defaults.springGridHeightCenter

    @Parameter("Base thickness step", in: SprueHolderLimits.springGridHeightStep, unit: "mm",
               description: "How much the base thickness changes from one row of the spring grid to the next")
    var springGridHeightStep = defaults.springGridHeightStep

    // Colors
    @Parameter("Base color", description: "The color of the base in the downloaded 3MF. It does not change the geometry.")
    var baseColor = defaults.baseColor

    @Parameter("Backbone color", description: "The color of the PLA backbone of the jaw insert")
    var backboneColor = defaults.backboneColor

    @Parameter("Face color", description: "The color of the TPU face of the jaw insert")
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
    input.thumbrestOverhang = thumbrestOverhang
    input.thumbrestWidth = thumbrestWidth
    input.zClearance = zClearance
    input.beamThickness = beamThickness
    input.springLength = springLength
    input.waves = waves
    input.waveAmplitude = waveAmplitude
    input.stroke = stroke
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
    input.springGridWidthCenter = springGridWidthCenter
    input.springGridHeightCenter = springGridHeightCenter
    input.springGridHeightStep = springGridHeightStep
    input.baseColor = baseColor
    input.backboneColor = backboneColor
    input.faceColor = faceColor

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
        let parts = design.assembly()
        parts.base.inPart(name: "Base", semantic: .visual, color: design.input.baseColor)
        parts.backbones.inPart(name: "Backbones", semantic: .visual, color: design.input.backboneColor)
        parts.faces.inPart(name: "Faces", semantic: .visual, color: design.input.faceColor)
    }

    // Test models: small pieces that print in minutes and check one mechanism each, with the
    // page's settings. They share every parameter above, so the pieces use the same values as
    // the full holder. Parameters that a piece does not read have no effect on it.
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
        pieces.springGridColored()
    }
}
