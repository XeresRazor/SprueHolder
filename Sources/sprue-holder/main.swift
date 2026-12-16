import Foundation
import Cadova
import SprueHolderModels

// The web customizer's project. Built natively (`swift run sprue-holder`), every parameter has its
// default value, so this writes one 3MF per model to `Models/` for the default holder.
//
// The page has these models:
// - "Base": the base in print position, in two parts: the PETG core (both halves and the springs)
//   and the TPU rear skin over the two pads. With the Label slots setting (the Label connection
//   section) on, each spine has three label slots in PETG strips; its description says when the
//   page leaves them out, and why.
// - "Jaw": one jaw in print orientation, on its back with the face up, with a PLA backbone and a
//   TPU face, and with the Jaw code setting on the jaw code of its pad settings engraved into its
//   back (`JawCode`). Print it twice: the same jaw fits both halves.
// - "Assembly": a preview with both jaws seated in the base, squeezed partly open (the "Assembly
//   opening" parameter, which only this tab shows). It is not for printing.
// - "Labels": the sprue labels for the label slots, face down on their bed (`LabelPlateLayout`):
//   Letters A to Z, Numbers 0 to 9, one Character or one Label plate of up to 16 characters with
//   one to three tails, as wide as its text, in the Label font (Orbitron, Noto Sans, Inter or
//   Liberation Mono) and the inset or the raised Text style. Its settings (the "Labels" section) appear
//   only on this tab, each setting of one Label type or Text style only while it applies; Hull
//   height, Border width and Character height are development settings. With Multi-material on it
//   has the parts Labels (or Label) and Label text, off one part.
//
// With the Multi-material setting (the Output section) off, the Base is one part named Base in the
// core color and the Jaw one part named Jaw in the backbone color, each the same geometry fused into
// one solid, and the Assembly has the parts Base and Jaws. The design builds these parts
// (`SprueHolderDesign.coloredBase()`, `coloredJaw()` and `coloredAssembly(opening:)`). The test
// models do not change.
// - "Test plate", "Test: rear skin", "Test: spring" and "Test: guides": small
//   test pieces that print in minutes and check one mechanism each, with the same parameters.
// - "Test: spring grid": a grid of two-spring samples with raised labels, to find the spring and
//   base thickness that work with your nozzle. Its six settings (the "Test spring grid" section) appear
//   only on this tab.
// - "Test: slot sweep": a plate with one row of through holes, each a tab slot of its own clearance, to choose
//   the slot clearance. Its three settings (the "Test slot sweep" section) appear only on this tab.
// - "Test: jaw": the plain test jaw with one tab of the real size, to try in the holes of the slot
//   sweep plate. It has no settings of its own.
// - "Test: label slots": a PETG section of the rear of a spine with a row of label slots, each the
//   dovetail groove of a sprue label at its own clearance and labelled with it on the crest, and one
//   test label printed beside it (`LabelSlotTestDesign`). Its three settings (the "Test label slots"
//   section) appear only on this tab.
//
// The development models ("Test plate", "Test: rear skin", "Test: spring", "Test: guides" and
// "Test: spring grid") are compiled in only with the TEST_MODELS condition: in debug builds and
// when the SPRUE_TEST_MODELS environment variable is set (see Package.swift). The deployed page
// has Base, Jaw, Assembly, Labels, "Test: slot sweep", "Test: jaw" and "Test: label slots".
//
// The same condition picks the settings of the page. A development build has every setting, with
// Width and Arms per half in the Base frame section. A release build has only the settings a user
// changes: Spring sections (which sets the arms per half and derives the width,
// `SprueHolderInput.width(forSections:)`), Pad style, Pad slope, Pad rows, the pad settings of the
// chosen style (Pad columns and Pad length for Square and Rounded, Pad diameter and Pad arrangement
// for Circular, in both builds), Groove width, Pad height, Slot clearance, Label slots and Label
// clearance, the Printer, Colors and Output sections, and the settings of the Assembly, Labels, Test: slot sweep and Test: label slots tabs. Pad height step, how
// much lower each row of pads is than the row above it, is a development setting. The jaw height
// follows the pads and the pad width follows the columns (`SprueHolderInput.validated()`), so
// neither is a setting. Every other setting has its own TEST_MODELS condition and is a constant at
// its default in a release build, so the assembly of the input below is the same in both builds.
// The Springs and Rear skin sections have no setting in a release build, so its page does not show
// them.
//
// Every default comes from `SprueHolderInput.defaults`, and every range from `SprueHolderLimits`.

let defaults = SprueHolderInput.defaults

await Project(packageRelative: "Models") {
    // Base frame. A development build sets the width and the arms per half; a release build sets the
    // spring sections, which give the arms per half and the width at which every working arm keeps
    // the default arm width.
    #if TEST_MODELS
    @Parameter("Width", in: SprueHolderLimits.width, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Width"))
    var width = defaults.width
    #else
    @Parameter("Spring sections", in: SprueHolderLimits.springSections, unit: "sections",
               section: "Base frame",
               help: HelpCatalog.help(for: "Spring sections"))
    var springSections = defaults.armsPerHalf
    let armsPerHalf = springSections
    let width = SprueHolderInput.width(forSections: springSections)
    #endif

    #if TEST_MODELS
    @Parameter("Depth", in: SprueHolderLimits.depth, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Depth"))
    var depth = defaults.depth
    #else
    let depth = defaults.depth
    #endif

    #if TEST_MODELS
    @Parameter("Height", in: SprueHolderLimits.height, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Height"))
    var height = defaults.height
    #else
    let height = defaults.height
    #endif

    #if TEST_MODELS
    @Parameter("Arms per half", in: SprueHolderLimits.armsPerHalf, unit: "arms",
               section: "Base frame",
               help: HelpCatalog.help(for: "Arms per half"))
    var armsPerHalf = defaults.armsPerHalf
    #endif

    #if TEST_MODELS
    @Parameter("Spine thickness", in: SprueHolderLimits.spineThickness, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Spine thickness"))
    var spineThickness = defaults.spineThickness
    #else
    let spineThickness = defaults.spineThickness
    #endif

    #if TEST_MODELS
    @Parameter("Guide clearance", in: SprueHolderLimits.guideClearance, step: 0.05, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Guide clearance"))
    var guideClearance = defaults.guideClearance
    #else
    let guideClearance = defaults.guideClearance
    #endif

    #if TEST_MODELS
    @Parameter("Relief clearance", in: SprueHolderLimits.reliefClearance, step: 0.05, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Relief clearance"))
    var reliefClearance = defaults.reliefClearance
    #else
    let reliefClearance = defaults.reliefClearance
    #endif

    #if TEST_MODELS
    @Parameter("Thumbrest height", in: SprueHolderLimits.thumbrestHeight, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Thumbrest height"))
    var thumbrestHeight = defaults.thumbrestHeight
    #else
    let thumbrestHeight = defaults.thumbrestHeight
    #endif

    #if TEST_MODELS
    @Parameter("Z clearance", in: SprueHolderLimits.zClearance, step: 0.05, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Z clearance"))
    var zClearance = defaults.zClearance
    #else
    let zClearance = defaults.zClearance
    #endif

    #if TEST_MODELS
    @Parameter("End arm width", in: SprueHolderLimits.endArmWidth, step: 0.1, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "End arm width"))
    var endArmWidth = defaults.endArmWidth
    #else
    let endArmWidth = defaults.endArmWidth
    #endif

    #if TEST_MODELS
    @Parameter("Rear radius", in: SprueHolderLimits.rearRadius, step: 0.5, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Rear radius"))
    var rearRadius = defaults.rearRadius
    #else
    let rearRadius = defaults.rearRadius
    #endif

    #if TEST_MODELS
    @Parameter("Pocket corner radius", in: SprueHolderLimits.pocketCornerRadius, step: 0.05, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Pocket corner radius"))
    var pocketCornerRadius = defaults.pocketCornerRadius
    #else
    let pocketCornerRadius = defaults.pocketCornerRadius
    #endif

    #if TEST_MODELS
    @Parameter("Arm tip radius", in: SprueHolderLimits.armTipRadius, step: 0.05, unit: "mm",
               section: "Base frame",
               help: HelpCatalog.help(for: "Arm tip radius"))
    var armTipRadius = defaults.armTipRadius
    #else
    let armTipRadius = defaults.armTipRadius
    #endif

    // Springs
    #if TEST_MODELS
    @Parameter("Beam lines", in: SprueHolderLimits.beamLines, unit: "lines",
               section: "Springs",
               help: HelpCatalog.help(for: "Beam lines"))
    var beamLines = defaults.beamLines
    #else
    let beamLines = defaults.beamLines
    #endif

    #if TEST_MODELS
    @Parameter("Spring length", in: SprueHolderLimits.springLength, unit: "mm",
               section: "Springs",
               help: HelpCatalog.help(for: "Spring length"))
    var springLength = defaults.springLength
    #else
    let springLength = defaults.springLength
    #endif

    #if TEST_MODELS
    @Parameter("Folds", in: SprueHolderLimits.folds, unit: "folds",
               section: "Springs",
               help: HelpCatalog.help(for: "Folds"))
    var folds = defaults.folds
    #else
    let folds = defaults.folds
    #endif

    #if TEST_MODELS
    @Parameter("Spring edge margin", in: SprueHolderLimits.springMargin, step: 0.1, unit: "mm",
               section: "Springs",
               help: HelpCatalog.help(for: "Spring edge margin"))
    var springMargin = defaults.springMargin
    #else
    let springMargin = defaults.springMargin
    #endif

    #if TEST_MODELS
    @Parameter("Opening travel", in: SprueHolderLimits.openingTravel, unit: "mm",
               section: "Springs",
               help: HelpCatalog.help(for: "Opening travel"))
    var openingTravel = defaults.openingTravel
    #else
    let openingTravel = defaults.openingTravel
    #endif

    #if TEST_MODELS
    @Parameter("Spring root fillet", in: SprueHolderLimits.springRootFillet, step: 0.05, unit: "mm",
               section: "Springs",
               help: HelpCatalog.help(for: "Spring root fillet"))
    var springRootFillet = defaults.springRootFillet
    #else
    let springRootFillet = defaults.springRootFillet
    #endif

    // Rear skin
    #if TEST_MODELS
    @Parameter("Skin thickness", in: SprueHolderLimits.skinThickness, step: 0.1, unit: "mm",
               section: "Rear skin",
               help: HelpCatalog.help(for: "Skin thickness"))
    var skinThickness = defaults.skinThickness
    #else
    let skinThickness = defaults.skinThickness
    #endif

    #if TEST_MODELS
    @Parameter("Skin keys", in: SprueHolderLimits.skinKeys, unit: "keys",
               section: "Rear skin",
               help: HelpCatalog.help(for: "Skin keys"))
    var skinKeys = defaults.skinKeys
    #else
    let skinKeys = defaults.skinKeys
    #endif

    #if TEST_MODELS
    @Parameter("Key depth", in: SprueHolderLimits.keyDepth, step: 0.1, unit: "mm",
               section: "Rear skin",
               help: HelpCatalog.help(for: "Key depth"))
    var keyDepth = defaults.keyDepth
    #else
    let keyDepth = defaults.keyDepth
    #endif

    // Jaw
    #if TEST_MODELS
    @Parameter("Insert thickness", in: SprueHolderLimits.insertThickness, step: 0.1, unit: "mm",
               section: "Jaw",
               help: HelpCatalog.help(for: "Insert thickness"))
    var insertThickness = defaults.insertThickness
    #else
    let insertThickness = defaults.insertThickness
    #endif

    #if TEST_MODELS
    @Parameter("Preload", in: SprueHolderLimits.preload, step: 0.1, unit: "mm",
               section: "Jaw",
               help: HelpCatalog.help(for: "Preload"))
    var preload = defaults.preload
    #else
    let preload = defaults.preload
    #endif

    #if TEST_MODELS
    @Parameter("Jaw corner radius", in: SprueHolderLimits.jawCornerRadius, step: 0.5, unit: "mm",
               section: "Jaw",
               help: HelpCatalog.help(for: "Jaw corner radius"))
    var jawCornerRadius = defaults.jawCornerRadius
    #else
    let jawCornerRadius = defaults.jawCornerRadius
    #endif

    #if TEST_MODELS
    @Parameter("Face layer thickness", in: SprueHolderLimits.faceLayer, step: 0.1, unit: "mm",
               section: "Jaw",
               help: HelpCatalog.help(for: "Face layer thickness"))
    var faceLayer = defaults.faceLayer
    #else
    let faceLayer = defaults.faceLayer
    #endif

    @Parameter("Pad style",
               section: "Jaw",
               help: HelpCatalog.help(for: "Pad style"))
    var padStyle = defaults.padStyle

    @Parameter("Pad slope",
               section: "Jaw",
               help: HelpCatalog.help(for: "Pad slope"))
    var padSlope = defaults.padSlope

    @Parameter("Pad rows", in: SprueHolderLimits.padRows, unit: "rows",
               section: "Jaw",
               help: HelpCatalog.help(for: "Pad rows"))
    var padRows = defaults.padRows

    // The pad settings of one style. A project-level parameter is on the page only while the
    // project reads it, so the input assembly below reads these four inside an `if` on the pad
    // style: the pad columns and length for Square and Rounded, the pad diameter and arrangement
    // for Circular.
    @Parameter("Pad columns", in: SprueHolderLimits.padColumns, unit: "columns",
               section: "Jaw",
               help: HelpCatalog.help(for: "Pad columns"))
    var padColumns = defaults.padColumns

    @Parameter("Pad length", in: SprueHolderLimits.padLength, step: 0.05, unit: "mm",
               section: "Jaw",
               help: HelpCatalog.help(for: "Pad length"))
    var padLength = defaults.padLength

    @Parameter("Pad diameter", in: SprueHolderLimits.padDiameter, step: 0.5, unit: "mm",
               section: "Jaw",
               help: HelpCatalog.help(for: "Pad diameter"))
    var padDiameter = defaults.padDiameter

    @Parameter("Pad arrangement",
               section: "Jaw",
               help: HelpCatalog.help(for: "Pad arrangement"))
    var padArrangement = defaults.padArrangement

    @Parameter("Groove width", in: SprueHolderLimits.grooveWidth, step: 0.1, unit: "mm",
               section: "Jaw",
               help: HelpCatalog.help(for: "Groove width"))
    var grooveWidth = defaults.grooveWidth

    @Parameter("Pad height", in: SprueHolderLimits.padHeight, step: 0.1, unit: "mm",
               section: "Jaw",
               help: HelpCatalog.help(for: "Pad height"))
    var padHeight = defaults.padHeight

    @Parameter("Jaw code",
               section: "Jaw",
               help: HelpCatalog.help(for: "Jaw code"))
    var jawCode = defaults.jawCode

    #if TEST_MODELS
    @Parameter("Pad height step", in: SprueHolderLimits.padHeightStep, step: 0.05, unit: "mm",
               section: "Jaw",
               help: HelpCatalog.help(for: "Pad height step"))
    var padHeightStep = defaults.padHeightStep
    #else
    let padHeightStep = defaults.padHeightStep
    #endif

    // Jaw connection
    #if TEST_MODELS
    @Parameter("Tab thickness", in: SprueHolderLimits.tabThickness, step: 0.1, unit: "mm",
               section: "Jaw connection",
               help: HelpCatalog.help(for: "Tab thickness"))
    var tabThickness = defaults.tabThickness
    #else
    let tabThickness = defaults.tabThickness
    #endif

    #if TEST_MODELS
    @Parameter("Tab width", in: SprueHolderLimits.tabWidth, step: 0.1, unit: "mm",
               section: "Jaw connection",
               help: HelpCatalog.help(for: "Tab width"))
    var tabWidth = defaults.tabWidth
    #else
    let tabWidth = defaults.tabWidth
    #endif

    #if TEST_MODELS
    @Parameter("Tab recess", in: SprueHolderLimits.tabRecess, step: 0.1, unit: "mm",
               section: "Jaw connection",
               help: HelpCatalog.help(for: "Tab recess"))
    var tabRecess = defaults.tabRecess
    #else
    let tabRecess = defaults.tabRecess
    #endif

    @Parameter("Slot clearance", in: SprueHolderLimits.slotClearance, step: 0.05, unit: "mm",
               section: "Jaw connection",
               help: HelpCatalog.help(for: "Slot clearance"))
    var slotClearance = defaults.slotClearance

    #if TEST_MODELS
    @Parameter("Slot wall", in: SprueHolderLimits.slotWall, step: 0.1, unit: "mm",
               section: "Jaw connection",
               help: HelpCatalog.help(for: "Slot wall"))
    var slotWall = defaults.slotWall
    #else
    let slotWall = defaults.slotWall
    #endif

    // Label connection. The Base reads both, so they are project-level; the clearance is read
    // only while the slots are on, so the page lists it only then.
    @Parameter("Label slots",
               section: "Label connection",
               help: HelpCatalog.help(for: "Label slots"))
    var labelSlots = defaults.labelSlots

    @Parameter("Label clearance", in: SprueHolderLimits.labelClearance, step: 0.05, unit: "mm",
               section: "Label connection",
               help: HelpCatalog.help(for: "Label clearance"))
    var labelClearance = defaults.labelClearance

    // Printer
    @Parameter("Nozzle size",
               section: "Printer",
               help: HelpCatalog.help(for: "Nozzle size"))
    var nozzle = defaults.nozzle

    @Parameter("Line width", in: SprueHolderLimits.lineWidth, step: 0.01, unit: "mm",
               section: "Printer",
               help: HelpCatalog.help(for: "Line width"))
    var lineWidth = defaults.lineWidth

    // Colors
    @Parameter("Core color",
               section: "Colors",
               help: HelpCatalog.help(for: "Core color"))
    var coreColor = defaults.coreColor

    @Parameter("Skin color",
               section: "Colors",
               help: HelpCatalog.help(for: "Skin color"))
    var skinColor = defaults.skinColor

    @Parameter("Backbone color",
               section: "Colors",
               help: HelpCatalog.help(for: "Backbone color"))
    var backboneColor = defaults.backboneColor

    @Parameter("Face color",
               section: "Colors",
               help: HelpCatalog.help(for: "Face color"))
    var faceColor = defaults.faceColor

    // Output
    @Parameter("Multi-material",
               section: "Output",
               help: HelpCatalog.help(for: "Multi-material"))
    var multiMaterial = defaults.multiMaterial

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
    input.endArmWidth = endArmWidth
    input.rearRadius = rearRadius
    input.pocketCornerRadius = pocketCornerRadius
    input.armTipRadius = armTipRadius
    input.springLength = springLength
    input.folds = folds
    input.springMargin = springMargin
    input.openingTravel = openingTravel
    input.springRootFillet = springRootFillet
    input.skinThickness = skinThickness
    input.skinKeys = skinKeys
    input.keyDepth = keyDepth
    input.insertThickness = insertThickness
    input.preload = preload
    input.jawCornerRadius = jawCornerRadius
    input.faceLayer = faceLayer
    input.padStyle = padStyle
    input.padSlope = padSlope
    input.padRows = padRows
    // Read only for the style they apply to, so the page shows them only for it. The other two
    // keep their defaults, which the face of this style does not use.
    if padStyle == .circular {
        input.padDiameter = padDiameter
        input.padArrangement = padArrangement
    } else {
        input.padColumns = padColumns
        input.padLength = padLength
    }
    input.grooveWidth = grooveWidth
    input.padHeight = padHeight
    input.jawCode = jawCode
    input.padHeightStep = padHeightStep
    input.tabThickness = tabThickness
    input.tabWidth = tabWidth
    input.tabRecess = tabRecess
    input.slotClearance = slotClearance
    input.slotWall = slotWall
    input.labelSlots = labelSlots
    if labelSlots {
        input.labelClearance = labelClearance
    }
    input.nozzle = nozzle
    input.lineWidth = lineWidth
    input.coreColor = coreColor
    input.skinColor = skinColor
    input.backboneColor = backboneColor
    input.faceColor = faceColor
    input.multiMaterial = multiMaterial
    input.beamLines = beamLines
    input.beamThickness = input.beamThickness(forLines: beamLines)

    // A constant copy, since a model's closure cannot capture the variable above
    let projectInput = input
    let design = SprueHolderDesign(input)

    Metadata(
        title: "Runner Clamp",
        description: """
        A clamping holder for model kit runners (sprues). Squeeze the base to open the jaws, \
        release to clamp. \
        The base prints in one piece and must be printed in PETG. A multimaterial version can be \
        generated which allows for a soft TPU skin. The jaw is a separate part, two must be printed per clamp. \
        The jaw also supports multi-material to allow the clamping face to be printed in TPU. The jaw itself \
        may be printed in any material, PLA or PETG recommended. \
        Test Fitting: \
        Before printing the clamp it is recommended to print one of each "Test: " parts. \
        The slot sweep and jaw test parts can then be checked to find the optimal clearance setting. \
        The jaw should fit snugly while still being easy to remove. Clamping pressure will hold the jaw in place in use. \
        Assembly: \
        Insert the first jaw into the upper row of slots in the base with the face of the jaw pointing down towards the second row of slots. \
        The base must then be squeezed, partially opening the jaws before the second jaw is inserted, face towards the previously inserted jaw. \
        This will introduce a small amount of preload into the clamp, allowing it to hold runners securely.
        """,
        author: "David Green",
        license: "MIT"
    )

    await Model("Base") {
        Metadata(description: design.baseDescription(labelSlotsRequested: labelSlots))
        design.coloredBase()
    }

    await Model("Jaw") {
        let codeNote = jawCode ? """
        The code engraved on the back of the jaw gives, in \
        order, its pad style, its pad columns and rows (or pad diameter and rows), its pad height \
        in tenths of a mm and its pad slope, so jaws of the same settings can be paired. This \
        jaw's code is \(design.jaw.code).
        """ : "The back of the jaw is plain: the Jaw code setting is off."
        Metadata(description: """
        One jaw, on its back with its padded face up: a PLA backbone with a TPU face. Print it \
        twice: the same jaw fits both halves. \(codeNote)
        """)
        design.coloredJaw()
    }

    await Model("Assembly") {
        // Read only here, so the parameter appears on this tab and no other
        @Parameter("Assembly opening", in: 0...100, step: 5, unit: "%",
                   section: "Assembly preview",
                   help: HelpCatalog.help(for: "Assembly opening"))
        var assemblyOpening = SprueHolderDesign.defaultPreviewOpening * 100

        design.coloredAssembly(opening: assemblyOpening / 100)
    }

    await Model("Labels") {
        // Read only here, so these parameters appear on this tab and no other. Each setting of one
        // Label type or one Text style is declared inside an `if` on it, so the page lists it only
        // while it applies.
        @Parameter("Label type",
                   section: "Labels",
                   help: HelpCatalog.help(for: "Label type"))
        var labelType = defaults.labelType

        var labelsInput = projectInput
        labelsInput.labelType = labelType

        // The font of the labels of this tab only: the jaw code and the test pieces keep Orbitron
        @Parameter("Label font",
                   section: "Labels",
                   help: HelpCatalog.help(for: "Label font"))
        var labelFont = defaults.labelFont
        labelsInput.labelFont = labelFont
        if labelType == .character {
            @Parameter("Character",
                       section: "Labels",
                       help: HelpCatalog.help(for: "Character"))
            var labelCharacter = defaults.labelCharacter
            labelsInput.labelCharacter = labelCharacter
        }
        if labelType == .label {
            @Parameter("Label text",
                       section: "Labels",
                       help: HelpCatalog.help(for: "Label text"))
            var labelText = defaults.labelText
            labelsInput.labelText = labelText

            @Parameter("Word wrap",
                       section: "Labels",
                       help: HelpCatalog.help(for: "Word wrap"))
            var labelWordWrap = defaults.labelWordWrap
            labelsInput.labelWordWrap = labelWordWrap
        }

        @Parameter("Text style",
                   section: "Labels",
                   help: HelpCatalog.help(for: "Text style"))
        var textStyle = defaults.textStyle
        labelsInput.textStyle = textStyle
        if textStyle == .inset {
            @Parameter("Inset depth", in: SprueHolderLimits.insetDepth, step: 0.1, unit: "mm",
                       section: "Labels",
                       help: HelpCatalog.help(for: "Inset depth"))
            var insetDepth = defaults.insetDepth
            labelsInput.insetDepth = insetDepth
        } else {
            @Parameter("Raised height", in: SprueHolderLimits.raisedHeight, step: 0.1, unit: "mm",
                       section: "Labels",
                       help: HelpCatalog.help(for: "Raised height"))
            var raisedHeight = defaults.raisedHeight
            labelsInput.raisedHeight = raisedHeight
            #if TEST_MODELS
            @Parameter("Hull height", in: SprueHolderLimits.hullHeight, step: 0.1, unit: "mm",
                       section: "Labels",
                       help: HelpCatalog.help(for: "Hull height"))
            var hullHeight = defaults.hullHeight
            labelsInput.hullHeight = hullHeight

            @Parameter("Border width", in: SprueHolderLimits.borderWidth, step: 0.1, unit: "mm",
                       section: "Labels",
                       help: HelpCatalog.help(for: "Border width"))
            var borderWidth = defaults.borderWidth
            labelsInput.borderWidth = borderWidth
            #endif
        }

        #if TEST_MODELS
        @Parameter("Character height", in: SprueHolderLimits.characterHeight, step: 0.5, unit: "mm",
                   section: "Labels",
                   help: HelpCatalog.help(for: "Character height"))
        var characterHeight = defaults.characterHeight
        labelsInput.characterHeight = characterHeight
        #endif

        let sheet = LabelPlateLayout(labelsInput)
        Metadata(description: sheet.description(requested: labelsInput))
        sheet.colored()
    }

    #if TEST_MODELS
    // Test models: small pieces that print in minutes and check one mechanism each, with the
    // page's settings. They share the project-level parameters above, so the pieces use the same
    // values as the full holder. Parameters that a piece does not read have no effect on it.
    let pieces = TestPieceDesign(input)

    await Model("Test plate") {
        pieces.coloredPlate()
    }

    await Model("Test: rear skin") {
        pieces.coloredPlate(of: [.rearSkin])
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
    #endif

    await Model("Test: slot sweep") {
        // Read only here, so these parameters appear on this tab and no other
        @Parameter("Slot sweep start", in: SprueHolderLimits.slotSweepStart, step: 0.01, unit: "mm",
                   section: "Test slot sweep",
                   help: HelpCatalog.help(for: "Slot sweep start"))
        var slotSweepStart = defaults.slotSweepStart

        @Parameter("Slot sweep step", in: SprueHolderLimits.slotSweepStep, step: 0.01, unit: "mm",
                   section: "Test slot sweep",
                   help: HelpCatalog.help(for: "Slot sweep step"))
        var slotSweepStep = defaults.slotSweepStep

        @Parameter("Slot sweep holes", in: SprueHolderLimits.slotSweepHoles, unit: "holes",
                   section: "Test slot sweep",
                   help: HelpCatalog.help(for: "Slot sweep holes"))
        var slotSweepHoles = defaults.slotSweepHoles

        var sweepInput = projectInput
        sweepInput.slotSweepStart = slotSweepStart
        sweepInput.slotSweepStep = slotSweepStep
        sweepInput.slotSweepHoles = slotSweepHoles
        SlotSweepDesign(sweepInput).colored()
    }

    await Model("Test: jaw") {
        Metadata(description: """
        The plain test jaw of the slot sweep: a 20 mm wide section of the jaw backbone with one tab \
        of the real width, thickness and length, with nothing on the tab, like the real jaw. Print it \
        once, then try its tab in the holes of the slot sweep plate (the Test: slot sweep tab). The \
        best hole is the one it slides into by hand and holds without rattling: set the Slot \
        clearance to the value on its label. It uses the Tab thickness, Tab width, Tab recess \
        and Jaw settings of the page.
        """)
        SlotSweepDesign(projectInput).coloredJaw()
    }

    await Model("Test: label slots") {
        // Read only here, so these parameters appear on this tab and no other
        @Parameter("Label slot sweep start", in: SprueHolderLimits.labelSlotSweepStart, step: 0.01, unit: "mm",
                   section: "Test label slots",
                   help: HelpCatalog.help(for: "Label slot sweep start"))
        var labelSlotSweepStart = defaults.labelSlotSweepStart

        @Parameter("Label slot sweep step", in: SprueHolderLimits.labelSlotSweepStep, step: 0.01, unit: "mm",
                   section: "Test label slots",
                   help: HelpCatalog.help(for: "Label slot sweep step"))
        var labelSlotSweepStep = defaults.labelSlotSweepStep

        @Parameter("Label slot sweep slots", in: SprueHolderLimits.labelSlotSweepSlots, unit: "slots",
                   section: "Test label slots",
                   help: HelpCatalog.help(for: "Label slot sweep slots"))
        var labelSlotSweepSlots = defaults.labelSlotSweepSlots

        var slotsInput = projectInput
        slotsInput.labelSlotSweepStart = labelSlotSweepStart
        slotsInput.labelSlotSweepStep = labelSlotSweepStep
        slotsInput.labelSlotSweepSlots = labelSlotSweepSlots
        let piece = LabelSlotTestDesign(slotsInput)
        Metadata(description: """
        A section of the rear of a spine in PETG with a row of label slots, each the dovetail groove \
        of a sprue label at its own clearance, labelled with that clearance in raised text on the \
        crest, and one test label, a G, printed face down beside it. The section has no TPU skin: \
        the walls of a label slot are PETG in the base too. Print it, then try the test label in \
        each slot: drop its tail into the open top of the slot and push it down. The best slot is \
        the one the label presses into by hand with a click of the detent and holds without \
        rattling: note the clearance on its label. This piece has \(piece.clearances.count) slots \
        from \(piece.labelText(0)) to \(piece.labelText(piece.clearances.count - 1)) mm.\(slotsInput.multiMaterial ? " The test label and its text fill both lie on the bed, so keep them together as one object in the slicer." : "")
        """)
        piece.colored()
    }
}
