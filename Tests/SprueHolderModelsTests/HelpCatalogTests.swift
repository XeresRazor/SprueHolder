import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The per-parameter help: the catalog (texts, diagram ids, captions, alt texts), the link between
/// the catalog and the parameters on the page, the diagrams and the files. The dimensions of the
/// Springs diagrams are checked here, those of the other sections in `HelpDiagramTests`.
struct HelpCatalogTests {
    /// The sections that have help, with their parameters in page order.
    static let coveredSections: [(section: String, labels: [String])] = [
        ("Base frame", ["Width", "Spring sections", "Depth", "Height", "Arms per half", "Spine thickness", "Guide clearance",
                        "Relief clearance", "Thumbrest height", "Z clearance", "End arm width", "Rear radius",
                        "Pocket corner radius", "Arm tip radius"]),
        ("Springs", ["Beam lines", "Spring length", "Folds", "Spring edge margin", "Opening travel", "Spring root fillet"]),
        ("Rear skin", ["Skin thickness", "Skin keys", "Key depth"]),
        ("Jaw", ["Insert thickness", "Preload", "Jaw corner radius", "Face layer thickness",
                 "Pad style", "Pad slope", "Pad rows", "Pad columns", "Pad length", "Pad diameter", "Pad arrangement",
                 "Groove width", "Pad height", "Jaw code", "Pad height step"]),
        ("Jaw connection", ["Tab thickness", "Tab width", "Tab recess",
                            "Slot clearance", "Slot wall"]),
        // The sections below have text only: no diagram, caption or alt text
        ("Label connection", ["Label slots", "Label clearance"]),
        ("Printer", ["Nozzle size", "Line width"]),
        ("Colors", ["Core color", "Skin color", "Backbone color", "Face color"]),
        ("Output", ["Multi-material"]),
        ("Test spring grid", ["Label font weight", "Spring thickness minimum", "Spring thickness maximum",
                              "Base thickness start", "Base thickness end", "Base thickness variations"]),
        ("Assembly preview", ["Assembly opening"]),
        ("Labels", ["Label type", "Label font", "Character", "Label text", "Word wrap", "Text style", "Inset depth", "Raised height",
                    "Hull height", "Border width", "Character height"]),
        ("Test slot sweep", ["Slot sweep start", "Slot sweep step", "Slot sweep holes"]),
        ("Test label slots", ["Label slot sweep start", "Label slot sweep step", "Label slot sweep slots"]),
    ]

    /// The sections whose help is text only.
    static let textOnlySections = ["Label connection", "Printer", "Colors", "Output", "Test spring grid", "Assembly preview", "Labels", "Test slot sweep", "Test label slots"]

    /// The text-only entries of the sections with diagrams: the Jaw code, which is engraved text,
    /// and the development setting Pad height step, which the Pad height diagram shows.
    static let textOnlyOutsideSections = ["Jaw code", "Pad height step"]

    /// The entries with a diagram, which have a drawing, a resource file and a `Package.swift` line.
    static var drawn: [HelpCatalog.Entry] { HelpCatalog.entries.filter { $0.diagram != nil } }

    static var labels: [String] { coveredSections.flatMap(\.labels) }

    static let expectedTexts: [String: String] = [
        "Beam lines": "The wall of the spring runs, in printed lines. The thickness is the number of lines times the line width set in the Printer section, so 2 lines of 0.42 mm is 0.84 mm. A thicker wall makes a much stiffer spring (the force grows with the cube of the thickness) and strains the material more for the same squeeze. The spring grid test prints different line counts side by side, labelled w1, w2 and w3, so you can compare.",
        "Spring length": "How long each spring is at rest: the gap between an arm tip and the opposite spine. A longer spring has room for more folds, so it is softer and can travel further, but it makes the base deeper. The page raises the length when the folds would touch before the full opening travel, and the base depth follows so each tab slot keeps its slot wall.",
        "Folds": "The number of straight runs in each serpentine spring. More folds share the squeeze between more bends, so each bend flexes less: the spring is softer and strains less. Fewer folds make a stiffer spring. The page lowers the count when the fold gaps could not close without touching, or when the turns would not fit inside the arm.",
        "Spring edge margin": "How far the spring runs stop short of the edge of their arm, in mm. The guide gap beside an arm is only a fraction of a millimetre, so a margin keeps the spring clear of the neighbouring arm. A larger margin makes the runs shorter and the spring stiffer; the smallest margin gives the longest, softest runs. At the defaults a working arm is 8.75 mm wide, so the runs span 7.75 mm. The end arms carry no spring.",
        "Opening travel": "How far the jaws can open when you squeeze the base, in mm, counted from the installed position where the jaws touch. It is the gap between the front face of a pad and the back of the other half's jaw bar: after this travel the pad stops against the bar, which also protects the springs from being squeezed too far. More travel opens the jaws wider for thicker sprues but strains the springs more, and the pads get shorter. The default is 5 mm.",
        "Spring root fillet": "The radius, in plan, of the fillets where each spring joins the base, in mm. The first run of a spring lies along its arm tip and the last run along the opposite spine, and each is blended into that face at both of its ends: at the free end of the run a fillet fills the inside corner between the run and the face, and where the run turns away from the face a fillet fills the narrow wedge under the turn. The fillet under a turn is at most a quarter of the outer radius of the turn, so it stays within the width of the spring (0.58 mm at the defaults, so the full fillet fits there). Beside a rounded arm tip corner the fillet at the free end runs into the rounded corner, and beside a square corner it is at most the spring edge margin. The page keeps the fillet at most the beam thickness and at least 0.1 mm clear of the neighbouring arm: at most the spring edge margin plus the guide clearance less 0.1 mm. 0 leaves the corners square. The default is 0.5 mm.",
        "Width": "The overall size of the base along X, in mm. The working arms of both halves, the two end arms and the gaps between them fill this width, and both jaws are as wide as the base. A wider base has wider arms with longer spring runs, which makes the springs softer; at the defaults a working arm is 8.75 mm wide. Each working arm holds its tab slot with 1.2 mm of arm on each side, so the page raises the width when the arm count or the tab needs more room: the default of 47.35 mm is the narrowest base for 2 arms per half, and 3 arms per half need 65.9 mm, 4 arms need 83.47 mm and 5 arms need 100.44 mm. The default is 47.35 mm.",
        "Spring sections": "The number of spring sections across the base, from 2 to 4. A section is one working arm of each half, each with its spring and its tab slot, so a jaw has one tab per section. The width of the base follows the count: every working arm keeps its width of 8.75 mm, so the springs, their travel and their strain are the same at every count, and each section adds two arms and their gaps. 2 sections make a base 47.35 mm wide, 3 sections 65.9 mm and 4 sections 85 mm. More sections put more springs side by side, so the base clamps harder in proportion to the count, and the jaws are as wide as the base. The default is 2 sections.",
        "Depth": "The overall size of the base along Y, the squeeze axis, from the back of one spine to the other. The arms get longer with the depth while the springs keep their length, and each pad grows by half the change. The page raises the depth when the tab slots need room: each slot keeps the slot wall between it and the tip of its arm, each working arm stays at least 4 mm long and each pad stays longer than its spine, so the base can be deeper than the value set. On a long pad the rear curve keeps 1 mm of core over the other half's arms and springs: the curve runs down over the back of the pad and the crest stays flat in front of it. The relief over the other half's end arm keeps 1 mm of core under the skin as well, so on a long pad it starts further forward and the end arms are shorter. The default of 64.35 mm is the shallowest base that keeps the slot walls at the defaults. The default is 64.35 mm.",
        "Height": "The thickness of the base plate along Z, in mm: the spines, the arms, the end arms and the springs are this tall, and the tab slots go through it. The pads rise above it and the jaw bars float the Z clearance above it. A taller base is sturdier, makes the jaw tabs longer and makes the springs stiffer in proportion, since their force grows with their height. The rear skin starts at half this height: below it the back of the base is PETG, so the skin's lowest point lies above the core's and the slicer keeps the core and the skin of the base together as one object. The spring grid test prints several base thicknesses side by side, so you can compare. The default is 8 mm.",
        "Arms per half": "The number of working arms on each E-shaped half. The working arms of the two halves interleave across the width between the two end arms, and the gaps between them follow a symmetric pattern of guide gaps and relief gaps. Each working arm carries one spring and one tab slot, so a jaw has one tab per working arm. More arms give more springs, so the base is stiffer, but each arm is narrower and its spring runs are shorter. Each working arm holds its tab slot with 1.2 mm of arm on each side, so the page raises the width when the arms get too narrow: 3 arms per half need 65.9 mm, 4 arms need 83.47 mm and 5 arms need 100.44 mm. The default is 2 arms on each half.",
        "Spine thickness": "The thickness along Y of the bar that joins the arms of each half, at the front and the back edge of the base. The pad and its rear skin cover the spine, and the rear curve runs down over its back to the bed. A thicker spine is stiffer and stronger, but it takes depth from the arms: the page makes the base deeper when the spines, the springs and the tab slots no longer fit. The default is 4 mm.",
        "Guide clearance": "The tight gap between two arms, in mm. Near each end of the base an arm lies between two guide gaps, held between two arms of the other half, which keeps the halves in line along X as they slide. A smaller gap guides more precisely but can bind or fuse if your printer prints wide; a larger one lets the halves wobble. The guides test piece prints this gap, so you can try it first. The default is 0.25 mm.",
        "Relief clearance": "The wider gap between two arms, in mm: beside each end arm and between the pairs of guide gaps. The guide gaps keep the halves in line, so a relief gap only has to keep two arms from touching: a wider one is more forgiving of a wide print but takes width from the arms. The page keeps it at least 0.2 mm wider than the guide clearance. The default is 0.8 mm.",
        "Thumbrest height": "How high the crest of each pad rises, in mm, counted from the top of the arms plus the Z clearance, so at the defaults the crest is 8 + 0.4 + 4 = 12.4 mm above the bed, and it always stands at least the Z clearance plus 3 mm above the arms. The page also keeps it at least the skin thickness plus 1 mm, so the core keeps 1 mm over the other half's arms and springs. On a low crest the rear curve starts nearer the back and the crest runs flat to the pad front, and the relief over the other half's end arm starts further forward, with shorter end arms, so its roof keeps 1 mm of core under the skin. You press the pads to open the jaws. From the crest the rear curve runs down over the spine to the bed, and at the end of the opening travel the front face of each pad stops against the back of the other half's jaw bar, which reaches below the crest. The default is 4 mm.",
        "Z clearance": "The vertical gap, in mm, between the arms and the parts that pass over them: each jaw bar floats this far above the arms, so it never rubs the arms of the other half, and each pad bridges over the arm tips and springs of the other half with this gap beneath it. The bridges of the guides test piece have the same gap. A smaller gap holds the halves together more tightly but a sagging bridge may touch an arm; a larger one is looser. It also lengthens the tabs and raises the pads: the crest is the base height plus this gap plus the thumbrest height. The default is 0.4 mm.",
        "Insert thickness": "The thickness of a jaw along the squeeze axis, in mm: the stiff backbone plus the TPU face layer. A thicker jaw is stiffer and leaves room for thicker tabs, but it moves the tab slots further from the clamp gap and can make the base deeper. A tab is at most as thick as the backbone, which is this thickness less the face layer. The default is 6 mm.",
        "Preload": "How far the installed jaws push the halves apart, in mm. As printed, the tab slots of the two halves are this much closer together than two jaws need, so the two jaw faces would overlap by the preload: you squeeze the base to seat the second jaw, and when you let go the springs press the faces together with that force at rest. More preload clamps harder but uses up spring travel: the springs must give the opening travel plus the preload. The default is 2 mm.",
        "Face layer thickness": "The thickness of the soft TPU layer on the clamping face, in mm. A thicker layer is softer and grips an uneven sprue better, but leaves less backbone in the jaw. The page keeps at least 1.5 mm of backbone and keeps each tab no thicker than the backbone, and the grooves always leave at least 0.4 mm of the layer. At the defaults the 6 mm jaw keeps a 3 mm backbone. The default is 3 mm.",
        "Groove width": "The space between two neighbour pads of the face, in mm, the same between the columns and between the rows: the grooves are the spaces between the pads. Wider grooves give the face more room to give around the sprue but leave narrower Square and Rounded pads, since the pad columns fill the jaw, and fewer Circular pads across it: at the defaults the 6 pads are 5.81 mm wide, and 6.64 mm with 1.5 mm grooves. They also make the jaw taller, since the bar holds a groove between each two pad rows: at the defaults 2 rows of pads 4.55 mm long with a 2.5 mm groove fill a bar 11.6 mm high. The grooves are as deep as the pads beside them are high, so they get shallower row by row toward the tabs. With Circular pads at least half of it stays between a pad and the edge of the face. The default is 2.5 mm.",
        "Pad height": "How high the pads of the top row, the row farthest from the tabs, stand above the base layer of the TPU face, in mm. Each lower row is 0.2 mm lower than the row above it, so the pads nearest the tabs are the shortest: at the defaults the 2 rows are 1 mm and 0.8 mm high, and 3 rows are 1, 0.8 and 0.6 mm. The clamping pressure is highest at the bottom of the jaws, near the tabs, and tips the tops of the jaws outward; the shorter pads at the bottom counter it, so the jaws grip along their whole height. A row is never lower than 0.4 mm unless the top row is, so with 6 rows the fourth, fifth and sixth rows are all 0.4 mm. Taller pads bend further and grip better, but leave less TPU under them. The page keeps at least one printed line of the face layer under the top row, so with a face layer of 1.6 mm and lines of 0.42 mm the pad height is at most 1.18 mm. The default face layer of 3 mm takes the tallest pads of the page, 1.5 mm. The pad slope insets the top of each pad by its height times the tangent of the slope. The default is 1 mm.",
        "Jaw code": "Whether a short code of the pad settings of the jaw is engraved into its back face, so jaws of different settings can be told apart and the two jaws of one configuration paired. The code has four fields in this order with nothing between them: the pad style (S Square, R Rounded, C Circular on the square grid, D Circular on the diamond), the grid (the pad columns and rows, or the pad diameter in mm and the rows), H and the pad height of the top row in tenths of a mm, and S and the pad slope in degrees. The default jaw is S6x2H10S0: Square, 6 columns and 2 rows, 1 mm pads and no slope. The code is inset 0.6 mm into the back face, the face that lies on the bed when the jaw prints, so it is in the first layers of the print, and it is made smaller or left out when it does not fit the jaw. Turning it off leaves the back face plain. The setting applies to the Jaw and to the jaws of the Assembly preview. The default is on.",
        "Pad height step": "How much lower each row of pads is than the row above it, in mm, from 0 to 0.5 mm in steps of 0.05 mm. The top row, the farthest from the tabs, has the pad height, and each row below it is one step lower, but never lower than 0.4 mm unless the top row is: at the defaults 2 rows are 1 mm and 0.8 mm high and 3 rows 1, 0.8 and 0.6 mm. The clamping pressure is highest at the bottom of the jaws and tips their tops outward; the shorter pads at the bottom counter it. 0 gives every row the pad height. The setting only appears on the development page, and the release page keeps it at its default. The default is 0.2 mm.",
        "Pad style": "The outline of the raised pads of the clamping face, the blocks of TPU that grip the sprue: Square, Rounded or Circular. Square pads are rectangles of the pad length, as wide as the pad columns make them. Rounded pads are capsules in those rectangles: the corners of each pad are rounded with half its smallest dimension, so a pad as tall as it is wide is a circle, and the pads under the rounded top corners of the jaw are cut to its outline. Circular pads are round pads of the pad diameter, on a square or diamond grid. Rounded pads leave the face more room to give where the grooves cross, square pads have more face to grip with, and circular pads grip at many small, separate points. Every style has the pad rows. Square and Rounded show the pad columns, which fill the jaw from end to end, and the pad length; Circular takes as many columns as fit and shows the pad diameter and the pad arrangement instead. Every style keeps the groove width as the space between the pads and the pad height as the height of the top row of pads, with each lower row 0.2 mm lower, and the jaw height follows from the rows and the pad size: 12 mm for the default Square and Rounded pads, 15.4 mm for the default Circular pads on the square grid and 13.21 mm on the diamond. The default is Square.",
        "Pad slope": "How far the walls of each pad lean inward from vertical: 0, 15, 30 or 45 degrees. A sloped pad keeps its outline at its base and narrows toward the face, so its top is the outline inset on every side by its height times the tangent of the slope: at the default pad height of 1 mm, the height of the top row, that is 0.27 mm at 15 degrees, 0.58 mm at 30 degrees and 1 mm at 45 degrees. The lower rows are lower, so their tops are inset less: the second row of the defaults, 0.8 mm high, is inset 0.46 mm at 30 degrees. A sloped pad is stiffer at its root and presses a smaller top into the sprue. The jaw prints on its back with the face up, so a pad that narrows upward never overhangs. The page lowers the slope to the steepest choice that leaves at least 0.4 mm on top of the smallest pad, the smaller of the pad width the pad columns give and the pad length, or the pad diameter for Circular, at the height of the top row, the tallest: pads 2 mm long with a pad height of 1 mm keep at most 30 degrees, and with a pad height of 1.5 mm at most 15 degrees, as round pads of 2 mm do. The pads under the rounded top corners of the jaw are cut to its outline, and a cut pad whose top, at the height of its row, would not hold a circle of 0.4 mm is left out of the face. 0 gives vertical walls. The default is 0°.",
        "Pad rows": "The number of rows of pads on the clamping face, from 1 to 6, for every pad style. Square and Rounded pads have the pad columns, which fill the width of the jaw, and Circular pads as many columns as fit across it, the groove width apart, with the pattern centered. The jaw height follows the rows. Square and Rounded pads fill the bar with no margin above or below, so the jaw height is the rows of the pad length, the grooves between them and the Z clearance: 2 rows of pads 4.55 mm long make 4.55 + 2.5 + 4.55 + 0.4 = 12 mm, 1 row makes 8 mm and 3 rows 19.05 mm. Circular pads keep half a groove width above and below them, so 2 rows of the default 5 mm pads make 15.4 mm on the square grid and 13.21 mm on the diamond. The jaw is at least 8 mm high, with the rows centered on the taller bar, and at most 32 mm: the page lowers the rows to the most that fit, so 6 rows of the default Square pads are lowered to 4, a jaw of 26.1 mm. The page also keeps the face at no more than 120 pads by lowering the rows: 20 columns keep 6 rows and 24 columns, the most, keep 5, and round pads of 2 mm 0.4 mm apart make 35 columns on the widest base of 85 mm, which keeps 3 rows. A taller jaw reaches further between the parts on a sprue but levers more on the tabs and on the arms around the slots. The top row, the farthest from the tabs, has the pad height, and each lower row is 0.2 mm lower, at least 0.4 mm: at the defaults 2 rows are 1 mm and 0.8 mm high and 3 rows 1, 0.8 and 0.6 mm. The default is 2 rows.",
        "Pad columns": "The number of columns of Square or Rounded pads across the face, from 1 to 24. The columns fill the jaw from end to end, the groove width apart, so the pad width follows from them: the width of the jaw less the grooves, divided by the columns. At the defaults the 47.35 mm jaw takes 6 columns of 5.81 mm pads with five 2.5 mm grooves, and the outer pads reach the ends of the jaw. More columns make narrower pads: a pad is at least 2 mm wide, so the page lowers the columns to the most that keep that width, 11 on the default jaw with 2.5 mm grooves and 19 on the widest base of 85 mm. A wider jaw with the same columns has wider pads. The page also keeps the face at no more than 120 pads by lowering the rows. The pad slope narrows the top of each pad, and its 0.4 mm rule uses the smaller of the pad width and the pad length. The setting only appears for the Square and Rounded styles. The default is 6 columns.",
        "Pad length": "The length of each Square or Rounded pad up the face, along the height of the jaw, in mm, from 2 to 20 mm. The pad rows are stacked the groove width apart with no margin above or below, so the pad length and the pad rows set the jaw height: at the defaults 2 rows of 4.55 mm with a 2.5 mm groove fill a bar 11.6 mm high, a jaw of 12 mm with the Z clearance, and 6 mm pads make 14.9 mm. A jaw lower than 8 mm is raised to 8 mm with the rows centered on it, and rows that would make it taller than 32 mm are lowered. The setting only appears for the Square and Rounded styles. The default is 4.55 mm.",
        "Pad diameter": "The diameter of each round pad of the Circular pad style, in mm, at its base, from 2 to 12 mm. The pads are spaced apart by the groove width, so neighbour pads have their centers the diameter plus the groove width apart, and as many columns fit across the face as leave at least half a groove width to its ends; the pattern is centered on the face. The bar holds the pad rows with half a groove width above and below them, so the diameter and the pad rows set the jaw height: at the defaults 2 rows of 5 mm pads on the square grid fill a bar 15 mm high, a jaw of 15.4 mm with two rows of 6 pads, and on the diamond a jaw of 13.21 mm with two rows of 4 pads. A larger diameter makes a taller jaw. Smaller pads grip at more points, larger pads are stiffer. The page keeps the diameter small enough for one pad to fit across the jaw: at most the width less the groove width. The pad slope narrows the top of each pad, and its 0.4 mm rule uses this diameter. The setting only appears for the Circular style. The default is 5 mm.",
        "Pad arrangement": "How the round pads of the Circular pad style are placed: Square or Diamond. Square puts them on a square grid along the edges of the face, the diameter plus the groove width apart in rows and columns. Diamond turns that grid 45 degrees: each pad has its nearest neighbours on the diagonals at the same distance, the pads of a row are that distance times the square root of 2 apart, every other row is shifted by half of that, and the rows are that distance divided by the square root of 2 apart. Both give each pad the same share of the face. The diamond rows are closer together, so the same rows make a lower jaw: at the defaults 2 rows make a jaw of 15.4 mm on the square grid and of 13.21 mm on the diamond, a bar 12.81 mm high with two rows of 4 pads, while pads of 3 mm make two diamond rows of 6 and 5. The setting only appears for the Circular style. The default is Square.",
        "Nozzle size": "The diameter of your printer's nozzle: 0.2, 0.4, 0.6 or 0.8 mm. The page uses it for one thing, the automatic line width, which is 1.05 times the nozzle diameter (0.42 mm for a 0.4 mm nozzle). That line width turns a number of printed lines into a wall thickness for the springs and for the spring grid, so the same number of lines gives a thicker wall with a bigger nozzle. It changes nothing when you set the line width yourself. The default is 0.4 mm.",
        "Line width": "The width of one printed line of a spring wall, in mm. With 0 it is automatic: 1.05 times the nozzle diameter, which is 0.42 mm for a 0.4 mm nozzle (0.21, 0.63 and 0.84 mm for the other nozzles). Any other value is used as it is, at least 0.2 mm and at most 1.2 mm. Set it to the wall line width of your slicer if that differs, so that a spring wall of n lines prints as n whole lines. A spring wall is the number of lines times this width, in the Springs section and in the spring grid. The default is 0, which is automatic.",
        "Core color": "The color of the PETG core of the base in the preview and in the downloaded 3MF, where the core is a named part so your slicer can give it its own filament. It also colors the PETG test pieces, the spring grid and the plate of the slot sweep. With Multi-material off it colors the whole base, skin included, as one part, and it then also colors the raised labels of the slot sweep plate. The color does not change the geometry. The default is blue (#3A7CA5).",
        "Backbone color": "The color of the stiff backbone of a jaw in the preview and in the downloaded 3MF, where the backbone is a named part so your slicer can give it its own filament. It also colors the backbones in the Assembly preview, the test jaw of the slot sweep and, with Multi-material on, the raised labels of the slot sweep plate. On the Labels tab it colors the label plates, and with Multi-material off the whole labels, text included. With Multi-material off it colors the whole jaw, face included, as one part. The color does not change the geometry. The default is light grey (#E8E8E8).",
        "Face color": "The color of the soft TPU face of a jaw in the preview and in the downloaded 3MF, where the face is a named part so your slicer can give it its own filament. It also colors the faces in the Assembly preview and, with Multi-material on, the label text on the Labels tab. With Multi-material off the jaw is one part in the backbone color, so this color is unused. The color does not change the geometry. The default is red (#D1495B).",
        "Label font weight": "The weight of the Orbitron lettering of the labels on the spring grid: Regular, Medium, SemiBold, Bold, ExtraBold or Black. The labels are raised 0.6 mm and name the sample, w1, w2 and w3 for the spring wall and t4.0 for the base thickness. Heavier weights have thicker letter lines, which print more reliably at this small size. The setting only appears on the spring grid tab. The default is Bold.",
        "Spring thickness minimum": "The fewest printed lines in a spring wall of the grid, from 1 to 8. The grid has one column for each line count from this minimum to the maximum. A column is labelled w and its line count, so w1 is a wall of one line, w2 of two lines and w3 of three lines. The wall thickness is the line count times the line width of the Printer section, which is 0.42 mm, 0.84 mm and 1.26 mm for w1 to w3 at the defaults. The maximum is raised to at least the minimum, and the counts are lowered when the thickest wall would not fit in its arm with 1 mm to spare. The setting only appears on the spring grid tab. The default is 1 line.",
        "Spring thickness maximum": "The most printed lines in a spring wall of the grid, from 1 to 8. The grid has one column for each line count from the minimum to this maximum, labelled w and its line count, so a maximum of 3 gives the columns w1, w2 and w3. More columns make a wider grid and a longer print. The page lowers the maximum, and if needed the minimum, when the thickest wall would not fit in its arm with 1 mm to spare. The setting only appears on the spring grid tab. The default is 3 lines.",
        "Base thickness start": "The base thickness of the first row of the grid, from 4 to 15 mm, the same range as the base height. Each row has one thickness, which is the height of its blocks and its springs, so a thicker row makes stiffer springs. The label t and the thickness with one decimal, such as t4.0, is raised on the upper block of each sample. The end thickness is raised to at least the start. The setting only appears on the spring grid tab. The default is 4 mm.",
        "Base thickness end": "The base thickness of the last row of the grid, from 4 to 15 mm. The rows step evenly from the start thickness to this one, and each row is labelled t and its thickness with one decimal, such as t8.0. The page raises it to at least the start thickness, and with equal values the grid has a single row. The setting only appears on the spring grid tab. The default is 8 mm.",
        "Base thickness variations": "How many rows of different base thickness the grid has, from 1 to 6, spaced evenly from the start to the end thickness: 3 rows at the defaults are t4.0, t6.0 and t8.0. Each thickness is rounded to 0.1 mm, as its label shows it, so a small range with many variations gives fewer rows. One variation gives a single row at the start thickness. The setting only appears on the spring grid tab. The default is 3.",
        "Assembly opening": "How far the Assembly preview is squeezed open, in percent of the opening travel. At 0 the jaws sit in their installed state and at 100 they are open by the full opening travel, so at the default travel of 5 mm, 50 percent shows the jaws open by 2.5 mm. The assembly is a preview and not a part to print, and this setting changes nothing in the printed parts. It only appears on the Assembly tab. The default is 50 percent.",
        "Label type": "What the Labels tab makes: the sprue labels that slide into the label slots of the base, to tell the runners in the holders apart. Letters is a set of 26 labels, A to Z, on one bed of 6 columns by 5 rows, 99 x 80.7 mm. Numbers is a set of 10 labels, 0 to 9, on 4 columns by 3 rows, 65 x 47.2 mm. Character is one label of the character you type, and Label one plate for a text of up to 16 characters, with one, two or three tails for neighbor slots, as wide as its text needs. A label is 14 mm wide, its face 13.74 mm tall (13.16 mm raised), and its capitals 11 mm tall in Orbitron; on a bed the labels lie 3 mm apart. Every label fits every slot of every base, on either half. A label prints face down with no supports; drop its tail into a slot from above and push it down until it clicks. The default is Letters.",
        "Label font": "The font of the label text, all in Bold: Orbitron, Noto Sans, Inter or Liberation Mono. Each font has one text size for all its labels, set so that its tallest capital fits the face: capitals 11 mm tall in Orbitron, 10.71 mm in Inter, 8.97 mm in Noto Sans and 8.93 mm in Liberation Mono, inset, where a J or a Q reaches below the baseline; the model description says so. The Letters and Numbers plates and beds do not change with the font. Orbitron has wide, geometric capitals and the Latin letters only. Noto Sans has the most characters: Latin with its accents, Greek and Cyrillic, and a serifed I that reads apart from l and 1. Inter has Latin, Greek and Cyrillic and arrows. Liberation Mono has Latin, Greek and Cyrillic and gives every character the same width, so its labels of the same length are the same width. A character the font does not have is left out of a Label text and gives a blank Character label; the model description names it. The font applies to the labels of this tab only: the jaw code and the test pieces stay in Orbitron. The default is Orbitron.",
        "Character": "The character of a Character label: any one character of the Label font, set at the text size of the font (capitals 11 mm tall in Orbitron), so lowercase letters, digits and punctuation keep their natural proportions. A character wider than 12 mm at that height is narrowed to 12 mm, so every label keeps its height, and a character still taller than the face allows at that size, such as j, g, $ or an accented capital, is scaled down uniformly so the whole glyph fits the face; the model description says so. Spaces around the character are left out, and only the first character is used. An empty field or a space gives a blank plate with no text, to close an empty slot, and so does a character the font does not have. The model description says when it changes what you typed. The setting only appears for the Character type. The default is A.",
        "Label text": "The text of a Label plate, 1 to 16 characters of the Label font, or 1 to 32 with Word wrap on, set at the text size of the font (capitals 11 mm tall in Orbitron); the widths below are at that size. A text of one character gets one tail on a plate 14 mm wide and is narrowed like a Character label. A longer text has as many tails as it needs, at the 16 mm pitch of the label slots: a text up to 12 mm wide gets one tail on a plate 14 mm wide, up to 28 mm two tails on 30 mm, for two neighbor slots (the left and the middle one or the middle and the right one), and up to 44 mm three tails on 46 mm, for the three slots of a spine. A text wider than 44 mm keeps its size: its plate grows to the text and 1 mm on each side, centered on its three tails, so a long label reaches past the outer slots and overhangs the base, which only its tails touch. A plate is at most 250 mm wide, so it prints on a 256 mm bed, and a text wider than that holds is narrowed along X only, its capitals keeping their height. A text still taller than the face allows at that size, with a j, g or $, is scaled down to fit it; the model description says so. With Word wrap on, a text wider than 44 mm on one line is set on two lines instead, split at the space nearest its middle, with smaller capitals, and its tails and plate follow its longer line. Spaces at both ends and characters the font does not have are left out, only the first 16 characters are used, or the first 32 with Word wrap on, and an empty text gives one blank plate 14 mm wide. The setting only appears for the Label type. The default is A1.",
        "Word wrap": "Whether a Label text wider than its three tails hold on one line, 44 mm, goes on two lines, split at the space nearest its middle, with capitals 5.36 mm tall in Orbitron, inset, so both lines fit the face; on, a Label text has up to 32 characters instead of 16. It only appears for the Label type. The default is off.",
        "Text style": "How the text stands on the face of a label: Inset or Raised. Inset cuts the text into the face; with Multi-material on the text is a second part, Label text, that fills the cut flush with the face, and with it off the cut stays open. Raised stands the text 0.6 mm on a hull 0.4 mm high, the convex outline of the text, inside a border 0.8 mm wide as tall as both, so the border reaches the bed with the text and the plate between them prints as a short bridge. Both print face down, so the face takes the finish of the print plate. Every form ends 0.3 mm under the crest at its top edge: the raised plate is 0.58 mm shorter at its top edge than the inset plate, 13.16 mm instead of 13.74 mm, and its text keeps its size, centered on the face. Where a corner of a character 12 mm wide reaches a rounded inner corner of the border, the border gives way to the text. The default is Inset.",
        "Inset depth": "How deep the inset text is cut into the face of a label, in mm, from 0.4 to 1 mm in steps of 0.1 mm. With Multi-material on the text fill is this deep, so a label has both filaments only in its first layers; with it off the cut stays open and its ceilings bridge the lines of the letters, about 2 mm wide. The plate is 1.6 mm at its thinnest, so the deepest cut leaves 0.6 mm of plate behind the text there. The setting only appears for the Inset style. The default is 0.8 mm.",
        "Raised height": "How far the raised text stands on its hull, in mm, from 0.4 to 1.2 mm in steps of 0.1 mm. The text stands on a hull 0.4 mm high inside a border as tall as both, so the face of the text and the border lie on the bed. The relief, the hull and the text together, shortens the plate at its top edge by the relief times the tangent of 30 degrees, so the label still ends 0.3 mm under the crest. Above 0.8 mm the page lowers the character height a little so the text keeps 0.2 mm from the border, to 10.81 mm at 1.2 mm, and the model description says so. The setting only appears for the Raised style. The default is 0.6 mm.",
        "Hull height": "How high the hull under the raised text is, in mm, from 0.2 to 0.8 mm in steps of 0.1 mm. The hull is the convex outline of the whole text, under the text, so in print it bridges the open spaces inside the letters, 6 to 7 mm in a G, and the plate goes on top of it. The border is as tall as the hull and the text together. Like the raised height, the hull shortens the plate at its top edge by its height times the tangent of 30 degrees. The setting only appears for the Raised style. The default is 0.4 mm.",
        "Border width": "How wide the border of the raised form is, in mm, from 0.4 to 1.2 mm in steps of 0.1 mm. The border is the rim of the plate, as tall as the hull and the text, so it reaches the bed with the text and the plate between the border and the hull prints as a short bridge instead of a flat overhang. The text keeps 1 mm from the edge of the plate, or the border width and 0.2 mm when that is more, so a border wider than 0.8 mm narrows a wide character and lowers the character height. The setting only appears for the Raised style. The default is 0.8 mm.",
        "Character height": "The height of the capital letters of the label text, in mm, from 6 to 11 mm in steps of 0.5 mm; lowercase letters, digits and punctuation keep their proportions to it. A font whose J or Q reaches below the baseline draws all its labels smaller by one factor, so that letter fits the face. The page keeps the text 1 mm from the top and the bottom of the face, or for the raised form the border width and 0.2 mm when that is more, so it lowers the height on a low crest, with a tall raised text or with a wide border. The default is 11 mm.",
        "Slot sweep start": "The smallest slot clearance of the slot sweep, in mm, from 0.05 to 0.6 mm. The slot sweep is one plate as high as the base with one row of through holes, each a tab slot of the real size: like the Slot clearance, the clearance of a hole is added to both the tab width and the tab thickness, so the hole is the tab width plus its clearance wide and the tab thickness plus its clearance long. The first hole, at the left, has this clearance, and each hole is labelled with its clearance behind it, such as 0.35, in raised text that is a part of its own with Multi-material on. With the defaults there is one row of 7 holes from 0.20 to 0.50 mm in 0.05 mm steps. The plate prints alone: the Test: jaw tab provides the plain test jaw, a 20 mm wide section of the jaw backbone with one tab of the real size. The setting only appears on the slot sweep tab. The default is 0.2 mm.",
        "Slot sweep step": "How much the clearance grows from one hole of the slot sweep to the next, in mm, from 0.02 to 0.2 mm. Hole i, counted from 0 at the left, has the start clearance plus i steps, so with the defaults the holes are labelled 0.20, 0.25, 0.30, 0.35, 0.40, 0.45 and 0.50. The default holes stay within the Slot clearance range of 0.05 to 0.6 mm; a larger start or step takes the last holes past the largest Slot clearance of 0.6 mm, to show where the fit gets loose. The setting only appears on the slot sweep tab. The default is 0.05 mm.",
        "Slot sweep holes": "How many holes the slot sweep has, from 1 to 12, in one row from left to right. Push the plain test jaw, tab first, into the holes: the best hole is the one the Test: jaw tab's jaw slides into by hand and holds without rattling; set Slot clearance to that hole's value, the number on its label. The default Slot clearance of 0.35 mm is the fourth hole of the default sweep. The setting only appears on the slot sweep tab. The default is 7 holes.",
        "Label slot sweep start": "The smallest clearance of the label slot test piece, in mm, from 0.05 to 0.6 mm. The piece is a section of the rear of a spine in PETG, the rear curve over the crest, with one row of label slots 12 mm apart: each is the dovetail groove of a sprue label, the fixed tail of a label grown by half its clearance on every face, with its detent dimples. The first slot, at the left, has this clearance, and each slot is labelled with its clearance in raised text on the crest, such as 0.35, a part of its own with Multi-material on. With the defaults there are 7 slots from 0.20 to 0.50 mm in 0.05 mm steps. One test label, a G, prints face down beside the section. The setting only appears on the label slot test tab. The default is 0.2 mm.",
        "Label slot sweep step": "How much the clearance grows from one label slot of the test piece to the next, in mm, from 0.02 to 0.2 mm. Slot i, counted from 0 at the left, has the start clearance plus i steps, so with the defaults the slots are labelled 0.20, 0.25, 0.30, 0.35, 0.40, 0.45 and 0.50. A larger start or step takes the last slots past 0.6 mm, to show where the fit gets loose; the slots stay 12 mm apart unless a groove gets so wide that the walls between them would be thinner than 2.5 mm. The setting only appears on the label slot test tab. The default is 0.05 mm.",
        "Label slot sweep slots": "How many label slots the test piece has, from 1 to 12, in one row from left to right. The piece is 12 mm long per slot plus 6 mm at each end, 96 mm with the default 7 slots. Drop the tail of the test label into the open top of each slot and push it down: the best slot is the one the label presses into by hand with a click of the detent and holds without rattling; note the clearance on its label. The setting only appears on the label slot test tab. The default is 7 slots.",
        "End arm width": "The width along X of the two end arms, in mm: half B's at the left edge of the base and half A's at the right edge. An end arm is solid, with no tab slot and no spring, and it covers the side of the outermost spring of the other half, so no spring shows from the side. Its tip is rounded with the rear radius. It is as long as a working arm, unless a long pad or a low crest moves the relief over it forward; then it stops short so that at the full squeeze it stays clear of the relief. The end arms take width from the working arms: the page widens the base when the working arms get too narrow for their tab slots, and keeps an end arm no wider than a working arm, which is 8.75 mm at the defaults. The default is 5 mm.",
        "Rear radius": "The radius, in plan, of the rear corners of the base and of the tips of the end arms, in mm. The rear corners are the four outer corners at the backs of the spines, and the rounding runs through the full height of the spine, the pad and its rear skin, so together with the rear curve it gives the back of the holder a rounded shape. Above half the base height, where the skin starts, the skin wraps each rounded corner a skin thickness deep, so the rounded faces are TPU there and PETG below. A tip takes at most half the end arm width, so at the defaults the tips have a radius of 2.5 mm, a full half circle. 0 gives square corners. The default is 4 mm.",
        "Pocket corner radius": "The radius, in plan, of the inside corners where each arm meets its own spine, in mm. Both sides of every working arm and the inner side of each end arm are rounded there, through the height of the arms, wherever the other half's arm and spring run beside them, so the printer never turns a sharp inside corner at an arm root. The rounding reaches across the gap toward the spring of the other half that stands on the spine, so the page keeps it at least 0.1 mm clear of that spring: at most the spring edge margin plus the guide clearance less 0.1 mm, and at most a quarter of the working arm width, which makes 0.65 mm at the defaults. 0 gives square corners. The default is 0.65 mm.",
        "Arm tip radius": "The radius, in plan, of the two corners at the tip of every working arm, in mm, through the height of the arm. A spring starts on each arm tip, so the page keeps the radius at most the spring edge margin (0.5 mm at the defaults): the first run of the spring then stands on the flat part of the tip over its whole width, and the spring root fillet at the free end of that run runs into the rounded corner. The end arm tips are rounded with the rear radius instead. 0 gives square corners. The default is 0.5 mm.",
        "Skin thickness": "The thickness of the soft TPU skin over each pad and the back of its spine, in mm, measured square to the rear curve. The skin runs the full width of the base and covers the rear curve from the crest down to half the base height, and the PETG core under it follows the rear curve offset inward by this thickness. Below the skin the core forms the rear curve down to the bed, so the skin rests on PETG. A thicker skin is softer under the thumb but leaves less core in the pad: the page raises the thumbrest height to at least the skin thickness plus 1 mm, and the rear curve and the end relief keep 1 mm of core under the skin over the other half's arms. Where the rear curve turns more tightly than the skin is thick, the core under it would run back on itself or come within 1 mm of the other half's arms, so the page lowers the skin thickness in 0.1 mm steps until it fits, and raises the thumbrest height in 0.5 mm steps only when even a 0.8 mm skin does not fit: the default pad takes a skin of up to 2.2 mm. The page keeps each skin key shallower than twice the skin thickness, so a thin skin makes the keys shallower: at 0.8 mm a key is at most 1.5 mm deep. The default of 1.7 mm is the thickest skin on the default pad that still takes 2 keys 0.6 mm deep, the shallowest key the page offers. The default is 1.7 mm.",
        "Skin keys": "The number of dovetail keys that lock the rear skin to the core, spread at equal steps along the parts of the rear curve where every key slot keeps at least 1 mm of core to the lane cut under the pad, to the relief over the other half's end arm, to the start of the skin at half the base height and to the pad front, so the keys skip the stretch of curve over the inner corner of the lane. Each key runs along X, stopping 2 mm short of each side of the base and 1 mm past the rounded rear corners (5 mm at the defaults), and is wider at its inner end than where it leaves the skin, so the skin cannot pull away from the core without breaking a key. More keys hold the skin at more places, but neighbor key slots keep at least 1 mm of core between them, so the page lowers the count when they do not fit: about 3 mm of the 11 mm of curve the skin covers takes keys at the defaults, so at most 2 keys fit. The default is 2 keys.",
        "Key depth": "How far each skin key reaches into the core, in mm, measured square to the rear curve. A key is as wide as its depth where it leaves the skin and 1.4 times as wide at its inner end, so a deeper key holds better but is also wider. The page keeps a key shallower than twice the skin thickness and no deeper than 40 percent of the crest height, and fits fewer keys when deeper keys no longer fit along the curve, making them shallower in 0.05 mm steps when fewer than two would fit: with the default skin a 3 mm key is lowered to 0.6 mm, and then 2 keys fit. The default is 0.6 mm.",
        "Jaw corner radius": "The radius of the two top corners of the jaw bar seen from the front, in mm. The rounding runs through the backbone and the face, and the grooves follow the rounded outline. A rounder corner is gentler on the hand and on the parts around the sprue, but leaves less face at the ends of the jaw. The jaw uses at most the bar height, which is the jaw height less the Z clearance, and 0 gives square corners. The default is 3 mm.",
        "Tab thickness": "The thickness of each tab along Y, the squeeze axis, in mm. The back face of a tab is flush with the back of the jaw, so the tabs lie on the bed when the jaw prints on its back, and each tab slot is this thickness plus the slot clearance long. A thicker tab is stiffer and holds the jaw upright more firmly. A tab is at most as thick as the backbone, the jaw thickness less the face layer, so the page lowers a thicker one: at the defaults that is 3 mm, and the tab is as thick as the backbone. The default is 3 mm.",
        "Tab width": "The width of each tab along X, in mm. Each working arm has one tab slot, the tab width plus the slot clearance wide and centered in the arm, and the page keeps at least 1.2 mm of arm on each side of it: at the defaults a working arm is 8.75 mm wide, so a 6 mm tab in its 6.35 mm slot leaves 1.2 mm on each side, the least the page allows. A wider tab is stronger and steadier but needs wider arms, so the page widens the base, to 55.35 mm for an 8 mm tab, and past the widest base of 160 mm it narrows the tab instead. The default is 6 mm.",
        "Tab recess": "How far the end of each tab stays above the bottom of the arms, in mm. The tabs reach down from the jaw bar through their slots and stop this far short of the bed, so they never stick out below the base and cannot catch on the table: 0 makes the tab ends flush with the arm bottom, and a tab never ends below it. A larger recess makes the tabs shorter: the bar starts at the base height plus the Z clearance, so at the defaults a tab is 8.4 - 0.4 = 8 mm long. The default is 0.4 mm.",
        "Slot clearance": "The play between a tab and its slot, in mm: each tab slot is the tab width plus this clearance wide and the tab thickness plus this clearance long, so a seated tab has half the clearance free on each side. The page accepts 0.05 to 0.6 mm. The tabs are plain blocks with nothing on their faces or edges, so the jaw slides in and out by hand. It does not need to fit tightly: the squeeze acts along Y, across the tab, and presses each tab against its slot wall, so even a loose jaw stays seated while the holder is in use. A larger clearance suits a printer that prints holes small; a smaller one makes the jaw rock less when the holder is open. To find the clearance for your printer, print the Test: slot sweep plate, one row of holes of several clearances, and the plain test jaw of the Test: jaw tab, and set this to the value of the hole the jaw slides into by hand and holds without rattling. The default is 0.35 mm.",
        "Slot wall": "The least arm material between a tab slot and the tip of its arm, along Y, in mm. The slots sit where the jaws need them, so the page makes the base deeper when the wall would be thinner: the defaults need a depth of 64.35 mm, which is the default depth, so at the defaults the wall is 3 mm. A thicker wall makes the arm stronger around the slot, where the jaw levers on it when it clamps; a thinner one lets the base be shallower. The default is 3 mm.",
        "Multi-material": "Whether the Base, the Jaw and the slot sweep plate come in two materials. On, the downloaded 3MF of the Base has two named parts, the PETG core and the TPU rear skin, and the Jaw has two, the PLA backbone and the TPU face, so your slicer can give each part its own filament. Off, each keeps the same shape as one solid part for a single filament: the Base is one part named Base in the core color and the Jaw one part named Jaw in the backbone color, so the skin color and the face color are unused. The Assembly preview follows the switch with the parts Base and Jaws. On the Test: slot sweep tab the plate has two parts with the switch on, Slot plate in the core color and Slot labels, the raised label text, in the backbone color, so the labels can be printed in another filament; off, the labels are fused into one part named Slot plate in the core color. On the Test: label slots tab the switch on gives four parts: Label slot core, the PETG section, in the core color, Label slot text, its raised clearance labels, in the backbone color, Test label in the backbone color and Test label text, the fill of its inset text, in the face color; off, the section and its labels are one part, Label slot section, in the core color, and the Test label is one part in the backbone color with its text cavities open. On the Labels tab the switch on gives two parts: Labels for the Letters and Numbers sets, or Label for one Character or Label plate, the plates in the backbone color, and Label text, the text in the face color; both lie on the bed, so keep them together as one object in the slicer. Off, the labels are one part, Labels or Label, in the backbone color, with the inset text cut open. The Test: jaw tab is one part either way. The default is on.",
        "Label slots": "Whether each spine of the base has three label slots, for the sprue labels that tell the runners in the holders apart. A label slot is a dovetail groove cut straight down into the rear curve. The three slots of a spine are 16 mm apart and centered on the width of the base, on every base size, so the labels keep the same spacing and one label fits every slot of either half; half B has the same slots, turned with the half. A groove stands on a 1 mm step of PETG at its bottom and is open at the top: a label drops in from above, slides down until its tail stands on the step and clicks into a shallow dimple in each side of the groove. Around each slot a strip of PETG 9 mm wide reaches out to the rear curve, from the start of the skin up to the point of the curve over the inner face of the spine, so the walls of the groove are PETG; the TPU skin is cut away there, and the skin keys end at the strips. The base keeps its size, and a seated label stands out behind its half by 5.4 mm at its lowest edge. The page leaves the slots out, and the Base description says why, when they do not fit the base: when it is narrower than the 46 mm the three label plates span, when the outer slots would reach into the rounded rear corners, when the spine is thinner than 4 mm, when the rear curve is too low for a tail 6 mm long or the crest too low for a plate that holds an 11 mm character, or when the curve leaves no room for the strip. At every spring section count of the release page they fit. Off gives the base without slots. The setting applies to the Base and to the base in the Assembly preview. The default is on.",
        "Label clearance": "The play between the tail of a label and its slot, in mm. A label has a fixed size, so one label fits every base: the groove is the tail grown by half this clearance on every face, its floor and its two flanks, and the dimples in the flanks are the bumps on the tail grown by half of it. A smaller clearance gives a firmer click: at 0.25 mm the bumps press 0.143 mm into each side of the groove while the label slides down, and from about 0.51 mm they do not touch, so the label is held by friction alone. The groove floor keeps at least 1 mm of PETG to the other half's arms and springs at every clearance. It is a setting of its own, apart from the Slot clearance of the jaw tabs, since a dovetail that slides along its length fits differently from a tab dropped into a hole. To find the clearance for your printer, print the Test: label slots piece and set this to the clearance of the slot the test label presses into by hand with a click and holds without rattling. The setting only appears while Label slots is on. The default is 0.25 mm.",
        "Skin color": "The color of the TPU rear skin in the preview and in the downloaded 3MF, where the skin is a named part so your slicer can give it its own filament. It also colors the skin in the Assembly preview and on the rear skin test piece. With Multi-material off the base is one part in the core color, so the Base and the Assembly preview do not use this color. The color does not change the geometry. The default is dark grey (#2E2E33).",
    ]

    @Test func `the Jaw code text names the format, the unit, the depth and the plain back, and its numbers are the design's`() throws {
        let text = try #require(HelpCatalog.entries.first { $0.label == "Jaw code" }).text
        let d = SprueHolderInput.defaults
        #expect(text.contains("S6x2H10S0") && JawCode.text(for: d) == "S6x2H10S0")
        #expect(text.contains("tenths of a mm"))
        #expect(text.contains("inset \(SVG.num(JawCode.depth)) mm into the back face") && JawCode.depth == 0.6)
        #expect(text.contains("lies on the bed when the jaw prints"))
        #expect(text.contains("Turning it off leaves the back face plain."))
        // The fields in order: style, grid, height, slope
        let positions = ["pad style", "grid", "pad height", "pad slope"].map { text.range(of: $0)?.lowerBound }
        #expect(positions.allSatisfy { $0 != nil })
        #expect(positions.compactMap { $0 } == positions.compactMap { $0 }.sorted())
        #expect(HelpCatalog.entries.first { $0.label == "Jaw code" }?.diagram == nil)
        #expect(!text.contains("—"))
    }

    static let expectedAlts: [String: String] = [
        "Beam lines": "A serpentine spring run with its wall thickness marked in printed lines",
        "Spring length": "The gap between an arm tip and the opposite spine, marked as the spring length",
        "Folds": "A serpentine spring with its runs numbered and one fold gap marked",
        "Spring edge margin": "A spring run stopping short of the edge of its arm, with the margin marked",
        "Opening travel": "A section along a working arm of half A with both jaws installed, with the gap between the front face of the pad and the other half's jaw bar marked",
        "Spring root fillet": "Two close-ups from above: the free end of a spring run on the spine of half A, and the turn of a spring of half A leaving its arm tip, each with the radius of its fillet marked",
        "Width": "The base seen from above, with its end arms, its slotted arms and its pads, and its overall width along X marked",
        "Spring sections": "The base seen from above at 2, 3 and 4 spring sections side by side, with the sections numbered over each base and its width marked below it",
        "Depth": "The base seen from above, with its overall depth along the squeeze axis marked",
        "Height": "A section across the arms at the middle of the base, with the thickness of the base marked",
        "Arms per half": "The base seen from above, with the working arms of each half numbered and an end arm at each side",
        "Spine thickness": "The base seen from above, with the thickness of a spine marked",
        "Guide clearance": "A close-up of three arms from above, with the guide gap between two of them marked",
        "Relief clearance": "A close-up of three arms from above, with the relief gap between two of them marked",
        "Thumbrest height": "A section along a working arm of half A through its pad, with the height of the crest marked",
        "Z clearance": "A section across the arms through the tabs of the jaw of half A, with the gap under the jaw bar marked",
        "Insert thickness": "A section along a working arm of half A through the two installed jaws, with the thickness of a jaw marked",
        "Preload": "A section along a working arm of half A as printed, with both jaws drawn where they would sit, overlapping by the preload",
        "Face layer thickness": "A section through the two installed jaws, with the thickness of the face layer marked",
        "Groove width": "The top right corner of the face of the jaw of half A seen from the clamp gap, with the width of a groove marked",
        "Pad height": "A section up the face of the jaw of half A from the side, with the pads of three rows stepping down toward the tabs and the height of each row marked",
        "Pad style": "A few pads of the face seen from the clamp gap, square in one panel, rounded in the next and circular in the third, with the radius of the round end of a rounded pad marked",
        "Pad slope": "A section through the edge of a pad and the groove beside it, printed face up, with the wall of each slope choice drawn from the base corner of the pad and labelled with its angle",
        "Pad rows": "The jaw of half A seen from the clamp gap with its pads, with the rows numbered, the number of rows and the jaw height they give",
        "Pad columns": "The jaw of half A seen from the clamp gap with its pads, with the columns numbered above the jaw, the number of columns and the width of a pad marked below the jaw",
        "Pad length": "The right end of the jaw of half A seen from the clamp gap, with the length of a pad up the face marked at the right of the jaw",
        "Pad diameter": "The jaw of half A seen from the clamp gap with round pads on its face, with the diameter of a pad marked below the jaw and the number of pads",
        "Pad arrangement": "Round pads of the face seen from the clamp gap, on a square grid in one panel and on the same grid turned 45 degrees in the other, with dashed lines between neighbour pads",
        "End arm width": "Half A's end arm at the right edge of the base seen from above, with its width marked",
        "Rear radius": "Two close-ups from above, a rear corner of the base and the tip of an end arm, with their radii marked",
        "Pocket corner radius": "A close-up from above of the root of a working arm of half A at its spine, with the rounded inside corner and its radius marked, and the turn of a spring of half B beside it, 0.1 mm clear",
        "Arm tip radius": "A close-up from above of a corner of the tip of a working arm of half A, with the first run of its spring on the tip, the radius of the rounded corner marked and the spring edge margin beside it",
        "Skin thickness": "A close-up of a section through the pad of half A, with the thickness of the rear skin marked square to the rear curve",
        "Skin keys": "A section through the pad of half A with its rear skin, with the skin keys numbered along the rear curve",
        "Key depth": "A close-up of a section through the pad of half A at one skin key, with the depth of the key marked",
        "Jaw corner radius": "The top right corner of the jaw of half A seen from the clamp gap, with the radius of the corner marked",
        "Tab thickness": "A section from above through a tab of the jaw of half A in its slot, with the thickness of the tab marked",
        "Tab width": "A section from above through a tab of the jaw of half A in its slot, with the width of the tab marked",
        "Tab recess": "A section along a working arm of half A through the tab in its slot, with the gap between the tab end and the bed marked",
        "Slot clearance": "A close-up from above of a corner of a tab in its slot, with the gap on each side marked",
        "Slot wall": "A section along a working arm of half A as printed, with the arm between the tab slot and the arm tip marked",
    ]

    static var repositoryRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    static func source(_ path: String) throws -> String {
        try String(contentsOf: repositoryRoot.appendingPathComponent(path), encoding: .utf8)
    }

    // MARK: Page

    @Test func `no page parameter repeats its help as a description`() throws {
        let page = try Self.source("Sources/sprue-holder/main.swift")
        let declarations = page.components(separatedBy: "@Parameter(").dropFirst()
        #expect(declarations.count == HelpCatalog.entries.count)
        for declaration in declarations {
            let head = declaration.components(separatedBy: "\n").prefix { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("var ") }.joined(separator: "\n")
            #expect(!head.contains("description:"), "\(head.prefix(40))")
            #expect(head.contains("help: HelpCatalog.help(for:"), "\(head.prefix(40))")
        }
    }

    // MARK: Catalog

    @Test func `the catalog has exactly the parameters of the covered sections in page order`() {
        #expect(HelpCatalog.entries.map(\.label) == Self.labels)
        for (section, labels) in Self.coveredSections {
            #expect(HelpCatalog.entries.filter { $0.section == section }.map(\.label) == labels, "\(section)")
        }
        #expect(Set(Self.drawn.compactMap(\.diagram)).count == Self.drawn.count, "one diagram per drawn entry")
        // Every parameter outside the text-only sections has a diagram, but the development
        // setting Pad height step, whose diagram is the one of Pad height
        let textOnly = HelpCatalog.entries.filter { $0.diagram == nil }
        #expect(textOnly.map(\.section).allSatisfy(Self.textOnlySections.contains) == false)
        #expect(textOnly.filter { !Self.textOnlySections.contains($0.section) }.map(\.label) == Self.textOnlyOutsideSections)
        #expect(textOnly.count == 35)
        #expect(HelpCatalog.entries.filter { !Self.textOnlySections.contains($0.section) && !Self.textOnlyOutsideSections.contains($0.label) }
            .allSatisfy { $0.diagram != nil })
        #expect(Set(HelpCatalog.entries.map(\.label)).count == HelpCatalog.entries.count)
        // Control: the order matters
        #expect(HelpCatalog.entries.map(\.label) != Self.labels.reversed())
    }

    /// The default each new text names, from `SprueHolderInput.defaults`.
    static var defaultSentences: [String: String] {
        let d = SprueHolderInput.defaults
        func mm(_ x: Double) -> String { "The default is \(SVG.num(x)) mm." }
        return [
            "Width": mm(d.width), "Depth": mm(d.depth), "Height": mm(d.height),
            "Arms per half": "The default is \(d.armsPerHalf) arms on each half.",
            "Spring sections": "The default is \(d.armsPerHalf) sections.",
            "Spine thickness": mm(d.spineThickness), "Guide clearance": mm(d.guideClearance),
            "Relief clearance": mm(d.reliefClearance), "Thumbrest height": mm(d.thumbrestHeight),
            "Z clearance": mm(d.zClearance), "Insert thickness": mm(d.insertThickness), "Preload": mm(d.preload),
            "Face layer thickness": mm(d.faceLayer),
            "Groove width": mm(d.grooveWidth), "Pad height": mm(d.padHeight), "Pad height step": mm(d.padHeightStep),
            "Jaw code": "The default is \(d.jawCode ? "on" : "off").",
            "Pad style": "The default is \(d.padStyle.displayName).",
            "Pad slope": "The default is \(d.padSlope.displayName).",
            "Pad rows": "The default is \(d.padRows) rows.",
            "Pad columns": "The default is \(d.padColumns) columns.", "Pad length": mm(d.padLength),
            "Pad diameter": mm(d.padDiameter),
            "Pad arrangement": "The default is \(d.padArrangement.displayName).",
            "Nozzle size": "The default is \(d.nozzle.displayName).",
            "Line width": "The default is \(SVG.num(d.lineWidth)), which is automatic.",
            "Core color": "The default is blue (#3A7CA5).",
            "Backbone color": "The default is light grey (#E8E8E8).",
            "Face color": "The default is red (#D1495B).",
            "Multi-material": "The default is \(d.multiMaterial ? "on" : "off").",
            "Label font weight": "The default is \(d.labelWeight.displayName).",
            "Spring thickness minimum": "The default is \(d.springGridMinLines) line.",
            "Spring thickness maximum": "The default is \(d.springGridMaxLines) lines.",
            "Base thickness start": mm(d.springGridHeightStart),
            "Base thickness end": mm(d.springGridHeightEnd),
            "Base thickness variations": "The default is \(d.springGridHeightCount).",
            "Slot sweep start": mm(d.slotSweepStart), "Slot sweep step": mm(d.slotSweepStep),
            "Slot sweep holes": "The default is \(d.slotSweepHoles) holes.",
            "Label slot sweep start": mm(d.labelSlotSweepStart), "Label slot sweep step": mm(d.labelSlotSweepStep),
            "Label slot sweep slots": "The default is \(d.labelSlotSweepSlots) slots.",
            "Assembly opening": "The default is \(SVG.num(SprueHolderDesign.defaultPreviewOpening * 100)) percent.",
            "Label type": "The default is \(d.labelType.displayName).", "Label font": "The default is \(d.labelFont.displayName).", "Character": "The default is \(d.labelCharacter).",
            "Label text": "The default is \(d.labelText).", "Word wrap": "The default is \(d.labelWordWrap ? "on" : "off").", "Text style": "The default is \(d.textStyle.displayName).",
            "Inset depth": mm(d.insetDepth), "Raised height": mm(d.raisedHeight), "Hull height": mm(d.hullHeight),
            "Border width": mm(d.borderWidth), "Character height": mm(d.characterHeight),
            "End arm width": mm(d.endArmWidth), "Rear radius": mm(d.rearRadius),
            "Pocket corner radius": mm(d.pocketCornerRadius), "Arm tip radius": mm(d.armTipRadius),
            "Skin thickness": mm(d.skinThickness), "Skin keys": "The default is \(d.skinKeys) keys.", "Key depth": mm(d.keyDepth),
            "Jaw corner radius": mm(d.jawCornerRadius),
            "Tab thickness": mm(d.tabThickness), "Tab width": mm(d.tabWidth), "Tab recess": mm(d.tabRecess),
            "Slot clearance": mm(d.slotClearance), "Slot wall": mm(d.slotWall),
            "Label slots": "The default is \(d.labelSlots ? "on" : "off").", "Label clearance": mm(d.labelClearance),
            "Skin color": "The default is dark grey (#2E2E33).",
        ]
    }

    @Test func `each text outside the Springs section ends with the default of its parameter, text-only ones too`() {
        let sentences = Self.defaultSentences
        for entry in HelpCatalog.entries where entry.section != "Springs" {
            let sentence = sentences[entry.label]
            #expect(sentence != nil, "\(entry.label) has a default")
            #expect(entry.text.hasSuffix(sentence ?? "?"), "\(entry.label): \(sentence ?? "")")
        }
        #expect(sentences.count == Self.labels.count - 6)
        // Control: another value is not the default
        #expect(!HelpCatalog.entries[0].text.hasSuffix("The default is 71 mm."))
    }

    @Test func `the numbers the texts quote agree with the layout at the defaults`() throws {
        let v = SprueHolderInput.defaults.validated()
        let layout = SprueHolderLayout(v)
        func text(_ label: String) throws -> String { try #require(HelpCatalog.entries.first { $0.label == label }).text }
        // The crest, from the thumbrest text, and the least crest the layout allows
        #expect(SVG.num(layout.crestZ) == "12.4")
        #expect(try text("Thumbrest height").contains("\(SVG.num(v.height)) + \(SVG.num(v.zClearance)) + \(SVG.num(v.thumbrestHeight)) = \(SVG.num(layout.crestZ)) mm"))
        var low = SprueHolderInput.defaults
        low.thumbrestHeight = 0
        let lowLayout = SprueHolderLayout(low.validated())
        #expect(abs(lowLayout.crestZ - low.height - (low.zClearance + 3)) < 1e-9)
        #expect(try text("Thumbrest height").contains("at least the Z clearance plus 3 mm above the arms"))
        // The working arm and the run span, as the texts quote them
        #expect(SVG.num(layout.armWidth) == "8.75" && SVG.num(layout.armWidth - 2 * v.springMargin) == "7.75")
        #expect(try text("Width").contains("at the defaults a working arm is \(SVG.num(layout.armWidth)) mm wide"))
        #expect(try text("Spring edge margin").contains("At the defaults a working arm is \(SVG.num(layout.armWidth)) mm wide, so the runs span \(SVG.num(layout.armWidth - 2 * v.springMargin)) mm."))
        // The widths the page raises the base to for 3, 4 and 5 arms per half, and the default
        // width is the narrowest for the default arms
        var widths: [String] = []
        for arms in [3, 4, 5] {
            var input = SprueHolderInput.defaults
            input.armsPerHalf = arms
            widths.append(SVG.num(input.validated().width))
        }
        #expect(widths.allSatisfy { Double($0)! > SprueHolderInput.defaults.width })
        for label in ["Width", "Arms per half"] {
            #expect(try text(label).contains("3 arms per half need \(widths[0]) mm, 4 arms need \(widths[1]) mm and 5 arms need \(widths[2]) mm"), "\(label)")
        }
        var narrow = SprueHolderInput.defaults
        narrow.width = SprueHolderLimits.width.lowerBound
        #expect(narrow.validated().width == SprueHolderInput.defaults.width)
        #expect(try text("Width").contains("the default of \(SVG.num(SprueHolderInput.defaults.width)) mm is the narrowest base for \(v.armsPerHalf) arms per half"))
        // The default depth is the shallowest that keeps the slot walls
        #expect(layout.minimumDepth == v.depth)
        #expect(try text("Depth").contains("The default of \(SVG.num(v.depth)) mm is the shallowest base that keeps the slot walls at the defaults."))

        // The default depth already holds the slot walls and the arm and pad floors
        #expect(layout.minimumDepth <= v.depth && layout.armLength >= 4 && layout.padFront(of: .a) >= v.spineThickness + 1)
        // The opening travel is the gap between a pad front and the back of the other jaw bar, installed
        let installedGap = (layout.backY(of: .b) - v.preload / 2) - (layout.padFront(of: .a) + v.preload / 2)
        #expect(abs(installedGap - v.openingTravel) < 1e-9)
        #expect(try text("Opening travel").contains("the gap between the front face of a pad and the back of the other half's jaw bar"))
        // The bar is the jaw height less the Z clearance tall
        #expect(abs((layout.jawTopZ - layout.jawBottomZ) - (v.jawHeight - v.zClearance)) < 1e-9)
        // The defaults are not changed by validation, so the texts describe what the page builds
        let d = SprueHolderInput.defaults
        #expect(v.width == d.width && v.depth == d.depth && v.thumbrestHeight == d.thumbrestHeight)
        #expect(v.insertThickness == d.insertThickness && v.faceLayer == d.faceLayer)
        #expect(v.reliefClearance == d.reliefClearance && v.armsPerHalf == d.armsPerHalf)
        // Control: the crest is not the thumbrest height alone, and 3 arms do not fit the default width
        #expect(layout.crestZ != v.thumbrestHeight)
        #expect(widths[0] != SVG.num(d.width))
    }

    @Test func `the numbers the Spring sections text quotes agree with the derived width`() throws {
        let text = try Self.text("Spring sections")
        let widths = SprueHolderLimits.springSections.map { SVG.num(SprueHolderInput.width(forSections: $0)) }
        #expect(widths == ["47.35", "65.9", "85"])
        #expect(text.contains("2 sections make a base \(widths[0]) mm wide, 3 sections \(widths[1]) mm and 4 sections \(widths[2]) mm"))
        #expect(text.contains("from \(SprueHolderLimits.springSections.lowerBound) to \(SprueHolderLimits.springSections.upperBound)"))
        // Every working arm keeps the default arm width
        let arm = SprueHolderLayout(.defaults).armWidth
        #expect(text.contains("every working arm keeps its width of \(SVG.num(arm)) mm"))
        for n in SprueHolderLimits.springSections {
            var input = SprueHolderInput.defaults
            input.armsPerHalf = n
            input.width = SprueHolderInput.width(forSections: n)
            let v = input.validated()
            #expect(abs(SprueHolderLayout(v).armWidth - arm) < 1e-9 && v.width == input.width, "\(n)")
            // One tab per section
            #expect(JawDesign(v).tabCenters.count == n, "\(n)")
        }
        #expect(text.contains("a jaw has one tab per section"))
        // The default count is the default arm count
        #expect(SprueHolderInput.width(forSections: SprueHolderInput.defaults.armsPerHalf) == SprueHolderInput.defaults.width)
        // Control: the Width text quotes the widths validated() raises the base to, not these
        #expect(try !Self.text("Width").contains("85 mm"))
    }

    @Test func `no kept help text names a part of the jaw head holder`() {
        let removed = ["head", "pocket", "plug", "insert", "ledge", "back wall", "prong", "hook"]
        for entry in HelpCatalog.entries {
            for word in removed {
                for part in [entry.text, entry.caption ?? "", entry.alt ?? ""] {
                    #expect(!part.lowercased().contains(word), "\(entry.label): \(word)")
                }
            }
        }
        // Control: the check sees a removed word
        #expect("The jaw head".lowercased().contains("head"))
    }

    @Test func `the numbers the groove texts quote agree with the code`() throws {
        func text(_ label: String) throws -> String { try #require(HelpCatalog.entries.first { $0.label == label }).text }
        let d = SprueHolderInput.defaults
        // The bar of two rows with a groove between them
        #expect(SVG.num(d.padFaceHeight(forRows: 2)) == "11.6" && SVG.num(JawDesign(d).barZ.length) == "11.6")
        #expect(try text("Groove width").contains("at the defaults 2 rows of pads 4.55 mm long with a 2.5 mm groove fill a bar 11.6 mm high"))
        #expect(try text("Groove width").contains("The grooves are as deep as the pads beside them are high, so they get shallower row by row toward the tabs."))
        // Wider grooves make a taller jaw, narrower Square and Rounded pads and fewer round pads
        var wide = d
        wide.grooveWidth = 3
        #expect(wide.validated().jawHeight > d.jawHeight && wide.validated().padWidth < d.padWidth)
        var wider = d
        wider.grooveWidth = 1.5
        #expect(SVG.num(d.padWidth) == "5.81" && SVG.num(wider.validated().padWidth) == "6.64" && wider.validated().padColumns == 6)
        #expect(try text("Groove width").contains("at the defaults the 6 pads are 5.81 mm wide, and 6.64 mm with 1.5 mm grooves"))
        #expect(PadLayout.fittingCount(length: d.width, size: 5, spacing: 3) < PadLayout.fittingCount(length: d.width, size: 5, spacing: 1))
        #expect(try text("Groove width").contains("the grooves are the spaces between the pads"))
        // The tallest top row at a face layer of 1.6 mm: one printed line stays under it
        var deep = SprueHolderInput.defaults
        deep.faceLayer = 1.6
        deep.padHeight = 1.5
        #expect(abs(deep.validated().padHeight - 1.18) < 1e-9)
        #expect(abs(JawDesign(deep).padHeight - 1.18) < 1e-9 && deep.effectiveLineWidth == 0.42)
        #expect(try text("Pad height").contains("with a face layer of 1.6 mm and lines of 0.42 mm the pad height is at most 1.18 mm"))
        // At the default face layer the tallest pads are the limit of the page
        var deepest = SprueHolderInput.defaults
        deepest.padHeight = SprueHolderLimits.padHeight.upperBound
        #expect(deepest.validated().padHeight == 1.5 && SprueHolderInput.defaults.maximumPadHeight > 1.5)
        #expect(try text("Pad height").contains("The default face layer of 3 mm takes the tallest pads of the page, 1.5 mm."))
        #expect(try text("Pad height").contains("How high the pads of the top row, the row farthest from the tabs, stand above the base layer"))
        // The groove defaults are not changed by validation
        let w = d.validated()
        #expect(w.grooveWidth == d.grooveWidth && w.padHeight == d.padHeight)
    }

    @Test func `the numbers the pad height and pad height step texts quote agree with the rows of the jaw`() throws {
        func text(_ label: String) throws -> String { try #require(HelpCatalog.entries.first { $0.label == label }).text }
        let height = try text("Pad height"), step = try text("Pad height step"), rows = try text("Pad rows"), style = try text("Pad style")
        let d = SprueHolderInput.defaults
        func heights(_ edit: (inout SprueHolderInput) -> Void) -> [String] {
            var input = d
            edit(&input)
            return JawDesign(input).rowHeights.map { SVG.num($0) }
        }
        // The step of the release page, and the heights of 2 and 3 rows at the defaults
        #expect(SVG.num(d.padHeightStep) == "0.2")
        for text in [height, style, rows] { #expect(text.contains("0.2 mm lower")) }
        #expect(heights { _ in } == ["1", "0.8"] && heights { $0.padRows = 3 } == ["1", "0.8", "0.6"])
        for text in [height, step, rows] {
            #expect(text.contains("2 rows are 1 mm and 0.8 mm high") && text.contains("3 rows") && text.contains("1, 0.8 and 0.6 mm"))
        }
        // The floor: with 6 rows the fourth to sixth rows are 0.4 mm
        #expect(SprueHolderLimits.minimumRowHeight == 0.4)
        #expect(heights { $0.padRows = 6; $0.padLength = 2; $0.padColumns = 24; $0.grooveWidth = 0.4 } == ["1", "0.8", "0.6", "0.4", "0.4", "0.4"])
        #expect(height.contains("A row is never lower than 0.4 mm unless the top row is, so with 6 rows the fourth, fifth and sixth rows are all 0.4 mm."))
        #expect(rows.contains("at least 0.4 mm") && step.contains("never lower than 0.4 mm unless the top row is"))
        // The reason
        for text in [height, step] {
            #expect(text.contains("The clamping pressure is highest at the bottom of the jaws") && text.contains("tips"))
        }
        // The step's range and its place on the pages
        #expect(SprueHolderLimits.padHeightStep == 0...0.5 && step.contains("from 0 to 0.5 mm in steps of 0.05 mm"))
        #expect(step.contains("0 gives every row the pad height") && heights { $0.padHeightStep = 0; $0.padRows = 3 } == ["1", "1", "1"])
        #expect(step.contains("The setting only appears on the development page"))
        let page = try Self.source("Sources/sprue-holder/main.swift")
        #expect(page.contains("#if TEST_MODELS\n    @Parameter(\"Pad height step\", in: SprueHolderLimits.padHeightStep, step: 0.05, unit: \"mm\""))
    }

    @Test func `the numbers the pad rows and pad size texts quote agree with the code`() throws {
        func text(_ label: String) throws -> String { try #require(HelpCatalog.entries.first { $0.label == label }).text }
        let rows = try text("Pad rows"), columns = try text("Pad columns"), height = try text("Pad length")
        let d = SprueHolderInput.defaults
        func edited(_ edit: (inout SprueHolderInput) -> Void) -> SprueHolderInput {
            var input = SprueHolderInput.defaults
            edit(&input)
            return input.validated()
        }
        // The ranges
        #expect(SprueHolderLimits.padRows == 1...6 && rows.contains("from 1 to 6, for every pad style"))
        #expect(SprueHolderLimits.padColumns == 1...24 && columns.contains("from 1 to 24"))
        #expect(SprueHolderLimits.padLength == 2...20 && height.contains("from 2 to 20 mm"))
        // The default jaw from its rows, and 1 and 3 rows
        #expect(d.validated().jawHeight == 12 && rows.contains("2 rows of pads 4.55 mm long make 4.55 + 2.5 + 4.55 + 0.4 = 12 mm"))
        #expect(edited { $0.padRows = 1 }.jawHeight == 8 && SVG.num(edited { $0.padRows = 3 }.jawHeight) == "19.05")
        #expect(rows.contains("1 row makes 8 mm and 3 rows 19.05 mm"))
        // The circular jaws of two rows
        let square = edited { $0.padStyle = .circular }, diamond = edited { $0.padStyle = .circular; $0.padArrangement = .diamond }
        #expect(SVG.num(square.jawHeight) == "15.4" && SVG.num(diamond.jawHeight) == "13.21")
        #expect(rows.contains("2 rows of the default 5 mm pads make 15.4 mm on the square grid and 13.21 mm on the diamond"))
        // The limits: 8 mm at least with centered rows, and 6 rows lowered to 4 at 26.1 mm
        #expect(SprueHolderLimits.jawHeight == 8...32 && rows.contains("at least 8 mm high") && rows.contains("at most 32 mm"))
        let six = edited { $0.padRows = 6 }
        #expect(six.padRows == 4 && SVG.num(six.jawHeight) == "26.1")
        #expect(rows.contains("6 rows of the default Square pads are lowered to 4, a jaw of 26.1 mm"))
        // The cap of 120 pads: 20 columns keep 6 rows and 24 keep 5; round 2 mm pads at 85 mm make 35 columns and keep 3 rows
        func small(_ sections: Int, _ style: PadStyle = .square, columns: Int = 24) -> SprueHolderInput {
            edited { $0.armsPerHalf = sections; $0.width = SprueHolderInput.width(forSections: sections); $0.padStyle = style
                $0.padRows = 6; $0.padColumns = columns; $0.padLength = 2; $0.padDiameter = 2; $0.grooveWidth = 0.4 }
        }
        #expect(SprueHolderLimits.maximumPads == 120 && rows.contains("no more than 120 pads"))
        #expect(small(4, columns: 20).padRows == 6 && small(4, columns: 24).padRows == 5 && small(4).padColumns == 24)
        #expect(JawDesign(small(4, .circular)).padLayout.columns == 35 && small(4, .circular).padRows == 3 && small(4).width == 85)
        #expect(rows.contains("20 columns keep 6 rows and 24 columns, the most, keep 5, and round pads of 2 mm 0.4 mm apart make 35 columns on the widest base of 85 mm, which keeps 3 rows"))
        #expect(rows.contains("Square and Rounded pads have the pad columns, which fill the width of the jaw"))
        // The columns of the defaults fill the face: 6 columns of 5.81 mm pads
        let cells = JawDesign(d).padCells
        #expect(Set(cells.map(\.x.lower)).count == 6 && cells[0].x.lower == 0 && cells.map(\.x.upper).max()! == d.width)
        #expect(SVG.num(d.padWidth) == "5.81" && d.padColumns == 6)
        #expect(columns.contains("At the defaults the 47.35 mm jaw takes 6 columns of 5.81 mm pads with five 2.5 mm grooves, and the outer pads reach the ends of the jaw"))
        // The most columns: 11 on the default jaw with 2.5 mm grooves, 19 on 85 mm
        #expect(SprueHolderLimits.minimumPadWidth == 2 && columns.contains("a pad is at least 2 mm wide"))
        #expect(SprueHolderInput.maximumPadColumns(faceWidth: 47.35, spacing: 2.5) == 11 && edited { $0.padColumns = 24 }.padColumns == 11)
        #expect(SprueHolderInput.maximumPadColumns(faceWidth: 85, spacing: 2.5) == 19 && small(4, columns: 24).padColumns == 24)
        #expect(edited { $0.armsPerHalf = 4; $0.width = 85; $0.padColumns = 24 }.padColumns == 19)
        #expect(columns.contains("11 on the default jaw with 2.5 mm grooves and 19 on the widest base of 85 mm"))
        // A wider jaw with the same columns has wider pads
        #expect(edited { $0.armsPerHalf = 4; $0.width = 85 }.padWidth > d.padWidth && columns.contains("A wider jaw with the same columns has wider pads."))
        #expect(columns.contains("its 0.4 mm rule uses the smaller of the pad width and the pad length"))
        // The bar of the default pads, and 6 mm pads
        #expect(height.contains("2 rows of 4.55 mm with a 2.5 mm groove fill a bar 11.6 mm high, a jaw of 12 mm"))
        #expect(SVG.num(edited { $0.padLength = 6 }.jawHeight) == "14.9" && height.contains("6 mm pads make 14.9 mm"))
        for label in ["Pad columns", "Pad length"] {
            #expect(try text(label).contains("The setting only appears for the Square and Rounded styles."), "\(label)")
        }
    }

    @Test func `the numbers the pad texts quote agree with the code`() throws {
        func text(_ label: String) throws -> String { try #require(HelpCatalog.entries.first { $0.label == label }).text }
        let slope = try text("Pad slope"), style = try text("Pad style")
        // The choices, with their names on the page
        #expect(PadStyle.allCases.map(\.displayName) == ["Square", "Rounded", "Circular"])
        #expect(style.contains("Square, Rounded or Circular"))
        #expect(PadSlope.allCases.map(\.degrees) == [0, 15, 30, 45])
        #expect(slope.contains("0, 15, 30 or 45 degrees"))
        // The insets at the default pad height
        let d = SprueHolderInput.defaults
        #expect(d.padHeight == 1 && JawDesign(d).padHeight == 1)
        let insets = [PadSlope.degrees15, .degrees30, .degrees45].map { SVG.num($0.inset(depth: d.padHeight)) }
        #expect(insets == ["0.27", "0.58", "1"])
        #expect(slope.contains("0.27 mm at 15 degrees, 0.58 mm at 30 degrees and 1 mm at 45 degrees"))
        // The least top and the examples where the page lowers the slope, for both rectangular styles
        #expect(SprueHolderLimits.minimumPadTop == 0.4 && slope.contains("at least 0.4 mm on top of the smallest pad"))
        for padStyle in [PadStyle.square, .rounded] {
            var narrow = d
            narrow.padStyle = padStyle
            narrow.padLength = 2
            narrow.padSlope = .degrees45
            #expect(abs(JawDesign(narrow.validated()).smallestPadDimension - 2) < 1e-9)
            #expect(narrow.validated().padSlope == .degrees30)
            narrow.padHeight = 1.5
            #expect(narrow.validated().padSlope == .degrees15)
            // The most columns of the default jaw, pads 2.03 mm wide, keep the same slopes
            var columns = d
            columns.padStyle = padStyle
            columns.padColumns = 11
            columns.padSlope = .degrees45
            #expect(SVG.num(JawDesign(columns.validated()).smallestPadDimension) == "2.03" && columns.validated().padSlope == .degrees30)
            columns.padHeight = 1.5
            #expect(columns.validated().padSlope == .degrees15)
        }
        #expect(slope.contains("the smaller of the pad width the pad columns give and the pad length"))
        #expect(slope.contains("pads 2 mm long with a pad height of 1 mm keep at most 30 degrees, and with a pad height of 1.5 mm at most 15 degrees, as round pads of 2 mm do"))
        // The lower rows are inset by their own height: the second row of the defaults at 30 degrees
        let second = JawDesign(d).rowHeight(1)
        #expect(second == 0.8 && SVG.num(PadSlope.degrees30.inset(depth: second)) == "0.46")
        #expect(slope.contains("the second row of the defaults, 0.8 mm high, is inset 0.46 mm at 30 degrees"))
        // The slope rule on the pad diameter of Circular pads
        var round = d
        round.padStyle = .circular
        round.padDiameter = 2
        round.padHeight = 1.5
        round.padSlope = .degrees45
        #expect(round.validated().padSlope == .degrees15)
        // The jaw heights of the defaults of each style
        var rounded = d
        rounded.padStyle = .rounded
        #expect(d.validated().jawHeight == 12 && rounded.validated().jawHeight == 12)
        #expect(style.contains("12 mm for the default Square and Rounded pads, 15.4 mm for the default Circular pads on the square grid and 13.21 mm on the diamond"))
        // The corner pads whose top would not hold 0.4 mm are left out
        var corner = d
        corner.padStyle = .rounded
        corner.padRows = 3; corner.padColumns = 24; corner.padLength = 2; corner.padSlope = .degrees30
        #expect(JawDesign(corner).droppedPadCount == 2 && JawDesign(d).droppedPadCount == 0)
        #expect(slope.contains("a cut pad whose top, at the height of its row, would not hold a circle of 0.4 mm is left out of the face"))
        // Control: the default slope is kept
        #expect(d.validated().padSlope == d.padSlope)
    }

    @Test func `the numbers the circular pad texts quote agree with the code`() throws {
        func text(_ label: String) throws -> String { try #require(HelpCatalog.entries.first { $0.label == label }).text }
        let diameter = try text("Pad diameter"), arrangement = try text("Pad arrangement"), style = try text("Pad style")
        let d = SprueHolderInput.defaults
        // The range and the jaws at the defaults
        #expect(SprueHolderLimits.padDiameter == 2...12 && diameter.contains("from 2 to 12 mm"))
        var circular = d
        circular.padStyle = .circular
        func rows(_ input: SprueHolderInput) -> [Int] {
            Dictionary(grouping: JawDesign(input).padCircleCenters) { ($0.y * 1e6).rounded() }.values.map(\.count).sorted()
        }
        let square = circular.validated()
        #expect(SVG.num(JawDesign(square).barZ.length) == "15" && SVG.num(square.jawHeight) == "15.4" && rows(circular) == [6, 6])
        #expect(diameter.contains("at the defaults 2 rows of 5 mm pads on the square grid fill a bar 15 mm high, a jaw of 15.4 mm with two rows of 6 pads"))
        circular.padArrangement = .diamond
        let diamond = circular.validated()
        #expect(SVG.num(diamond.jawHeight) == "13.21" && SVG.num(JawDesign(diamond).barZ.length) == "12.81" && rows(circular) == [4, 4])
        #expect(diameter.contains("on the diamond a jaw of 13.21 mm with two rows of 4 pads"))
        #expect(arrangement.contains("at the defaults 2 rows make a jaw of 15.4 mm on the square grid and of 13.21 mm on the diamond, a bar 12.81 mm high with two rows of 4 pads"))
        // A larger diameter makes a taller jaw
        var larger = circular
        larger.padDiameter = 6
        #expect(larger.validated().jawHeight > diamond.jawHeight && diameter.contains("A larger diameter makes a taller jaw."))
        // 3 mm pads in two diamond rows
        circular.padDiameter = 3
        #expect(rows(circular) == [5, 6] && arrangement.contains("pads of 3 mm make two diamond rows of 6 and 5"))
        // The largest pad fits across the narrowest base
        var largest = d
        largest.padStyle = .circular
        largest.padDiameter = 12
        largest.grooveWidth = 3
        #expect(largest.validated().padDiameter == 12 && diameter.contains("at most the width less the groove width"))
        #expect(PadArrangement.allCases.map(\.displayName) == ["Square", "Diamond"] && arrangement.contains("Square or Diamond"))
        // The style text says which settings each style shows
        #expect(style.contains("Square and Rounded show the pad columns, which fill the jaw from end to end, and the pad length; Circular takes as many columns as fit and shows the pad diameter and the pad arrangement instead"))
        for label in ["Pad diameter", "Pad arrangement"] {
            #expect(try text(label).contains("The setting only appears for the Circular style."), "\(label)")
        }
    }

    @Test func `the numbers the texts of the redesign parameters quote agree with the code`() throws {
        func text(_ label: String) throws -> String { try #require(HelpCatalog.entries.first { $0.label == label }).text }
        func edited(_ edit: (inout SprueHolderInput) -> Void) -> SprueHolderInput {
            var input = SprueHolderInput.defaults
            edit(&input)
            return input.validated()
        }
        let d = SprueHolderInput.defaults, v = d.validated(), layout = SprueHolderLayout(v)
        // End arm width: never wider than a working arm, which is 8.75 mm at the defaults
        let wide = edited { $0.endArmWidth = 12 }
        #expect(wide.endArmWidth <= SprueHolderLayout(wide).armWidth + 1e-9 && wide.endArmWidth < 12)
        #expect(try text("End arm width").contains("no wider than a working arm, which is \(SVG.num(layout.armWidth)) mm at the defaults"))
        // Rear radius: a tip takes at most half the end arm width
        #expect(SVG.num(min(v.rearRadius, v.endArmWidth / 2)) == "2.5" && v.endArmWidth / 2 < v.rearRadius)
        #expect(try text("Rear radius").contains("the tips have a radius of 2.5 mm, a full half circle"))
        #expect(try Self.source("Sources/SprueHolderModels/SprueHolderLayout.swift").contains("min(input.rearRadius, input.endArmWidth / 2)"))
        #expect(try Self.source("Sources/SprueHolderModels/BaseDesign.swift").contains("layout.endArmTipRadius"))
        #expect(try text("Rear radius").contains("Above half the base height, where the skin starts, the skin wraps each rounded corner a skin thickness deep"))
        // Height: the skin starts at half of it
        #expect(layout.skinStartZ == v.height / 2)
        #expect(try text("Height").contains("The rear skin starts at half this height"))
        // Skin thickness: a key is shallower than twice the skin; the default is the thickest skin
        // on the default pad that keeps 2 keys at the shallowest key depth of the page
        let thin = edited { $0.skinThickness = 0.8; $0.keyDepth = 3 }
        #expect(thin.keyDepth <= 1.5 + 1e-9)
        #expect(try Self.source("Sources/SprueHolderModels/SprueHolderInput.swift").contains("v.keyDepth = min(v.keyDepth, v.skinThickness * 2 - 0.1)"))
        #expect(try text("Skin thickness").contains("at 0.8 mm a key is at most 1.5 mm deep"))
        // The thickest skin the default pad takes, and the steps of the rule
        let most = RearProfile.maximumSkinThickness(for: d)
        #expect(most == 2.2 && edited { $0.skinThickness = 3 }.skinThickness == most)
        #expect(try text("Skin thickness").contains("lowers the skin thickness in 0.1 mm steps until it fits, and raises the thumbrest height in 0.5 mm steps only when even a 0.8 mm skin does not fit: the default pad takes a skin of up to \(SVG.num(most)) mm"))
        let thicker = edited { $0.skinThickness = d.skinThickness + 0.1 }
        #expect(d.keyDepth == SprueHolderLimits.keyDepth.lowerBound && d.skinKeys == SprueHolderLimits.skinKeys.lowerBound)
        #expect(thicker.keyDepth < SprueHolderLimits.keyDepth.lowerBound || thicker.skinKeys < SprueHolderLimits.skinKeys.lowerBound)
        #expect(try text("Skin thickness").contains("The default of 1.7 mm is the thickest skin on the default pad that still takes 2 keys 0.6 mm deep"))
        // Skin keys: about 3 mm of the 11 mm of curve the skin covers takes keys, at most 2 keys,
        // 2 mm short of each side and 1 mm past the rear corners
        let profile = RearProfile(layout)
        #expect(SVG.num(profile.skinArcLength.rounded()) == "11" && RearProfile.keyEndWall == 2 && SprueHolderInput.keyWall == 1)
        #expect(SVG.num(profile.usableLength(keyDepth: v.keyDepth).rounded()) == "3")
        #expect(edited { $0.skinKeys = 12 }.skinKeys == 2 && profile.teeth.count == d.skinKeys)
        #expect(try text("Skin keys").contains("about 3 mm of the 11 mm of curve the skin covers takes keys at the defaults, so at most 2 keys fit"))
        #expect(try text("Skin keys").contains("to the start of the skin at half the base height"))
        #expect(layout.keyX.lower == 5 && v.rearRadius + SprueHolderInput.keyWall == 5)
        #expect(try text("Skin keys").contains("stopping 2 mm short of each side of the base and 1 mm past the rounded rear corners (5 mm at the defaults)"))
        #expect(try text("Skin keys").contains("at least 1 mm of core"))
        // Key depth: the neck and the inner end, the two rules, a 3 mm key
        #expect(RearProfile.neckFactor == 1 && RearProfile.innerFactor == 1.4)
        let deep = edited { $0.keyDepth = 3 }
        #expect(abs(deep.keyDepth - 0.6) < 1e-9 && deep.skinKeys == 2)
        #expect(edited { $0.thumbrestHeight = 3; $0.height = 4; $0.skinThickness = 3; $0.keyDepth = 3 }.keyDepth
                <= (4 + d.zClearance + 3) * 0.4 + 1e-9)
        #expect(try text("Key depth").contains("with the default skin a 3 mm key is lowered to 0.6 mm, and then 2 keys fit"))
        #expect(try text("Key depth").contains("in 0.05 mm steps"))
        #expect(try text("Key depth").contains("1.4 times as wide") && text("Key depth").contains("40 percent of the crest height"))
        // Jaw corner radius: at most the bar height
        let low = edited { $0.padRows = 1; $0.jawCornerRadius = 10 }
        #expect(low.jawHeight == 8)
        #expect(abs(JawDesign(low).cornerRadius - (low.jawHeight - low.zClearance)) < 1e-9)
        #expect(JawDesign(d).cornerRadius == d.jawCornerRadius)
        // Tab thickness: at most the backbone
        #expect(abs(edited { $0.tabThickness = 9 }.tabThickness - layout.backboneThickness) < 1e-9 && layout.backboneThickness == 3)
        #expect(v.tabThickness == layout.backboneThickness)
        #expect(layout.tabY(of: .a).upper == layout.backY(of: .a) && abs(layout.slotY(of: .a).length - v.tabThickness - v.slotClearance) < 1e-9)
        // Tab width: the arm left on each side at the defaults, the width for an 8 mm tab, narrowed past 160 mm
        let side = (layout.armWidth - v.tabWidth - v.slotClearance) / 2
        #expect(abs(side - 1.2) < 1e-9)
        #expect(try text("Tab width").contains("a 6 mm tab in its \(SVG.num(v.tabWidth + v.slotClearance)) mm slot leaves \(SVG.num(side)) mm on each side, the least the page allows"))
        let wideTab = edited { $0.tabWidth = 8 }.width
        #expect(wideTab > d.width)
        #expect(try text("Tab width").contains("to \(SVG.num(wideTab)) mm for an 8 mm tab"))
        let narrowed = edited { $0.armsPerHalf = 5; $0.tabWidth = 20 }
        #expect(narrowed.width == SprueHolderLimits.width.upperBound && narrowed.tabWidth < 20)
        // Tab recess: the tab length, flush at 0
        #expect(abs(JawDesign(d).tabLength - 8) < 1e-9 && layout.jawBottomZ == 8.4 && layout.tabBottomZ == 0.4)
        #expect(try text("Tab recess").contains("8.4 - 0.4 = 8 mm long"))
        #expect(SprueHolderLayout(edited { $0.tabRecess = 0 }).tabBottomZ == 0 && SprueHolderLimits.tabRecess.lowerBound == 0)
        // Slot clearance: the slot is the tab plus the clearance both ways
        let k = layout.workingSlots(of: .a)[0]
        #expect(abs(layout.slotX(slot: k).length - v.tabWidth - v.slotClearance) < 1e-9)
        #expect(v.slotClearance == 0.35 && SprueHolderLimits.slotClearance.contains(v.slotClearance))
        #expect(try text("Slot clearance").contains("The default is 0.35 mm."))
        // Slot wall: the depth the defaults need and the wall at the default depth
        #expect(layout.minimumDepth == d.depth && v.depth == d.depth)
        let wall = layout.armY(of: .a).upper - layout.slotY(of: .a).upper
        #expect(abs(wall - v.slotWall) < 1e-9)
        #expect(try text("Slot wall").contains("the defaults need a depth of \(SVG.num(layout.minimumDepth)) mm, which is the default depth, so at the defaults the wall is \(SVG.num(wall)) mm"))
        #expect(edited { $0.slotWall = 6 }.depth > d.depth)
        // The redesign defaults are not changed by validation
        #expect(v.endArmWidth == d.endArmWidth && v.rearRadius == d.rearRadius && v.skinThickness == d.skinThickness)
        #expect(v.skinKeys == d.skinKeys && v.keyDepth == d.keyDepth && v.jawCornerRadius == d.jawCornerRadius)
        #expect(v.tabThickness == d.tabThickness && v.tabWidth == d.tabWidth)
        #expect(v.tabRecess == d.tabRecess && v.slotClearance == d.slotClearance && v.slotWall == d.slotWall)
        // Control: a thinner skin fits more keys than the default one
        #expect(edited { $0.skinThickness = 1.2; $0.skinKeys = 12; $0.keyDepth = 0.6 }.skinKeys > v.skinKeys)
    }

    @Test func `the numbers the fillet texts quote agree with the limits of validated`() throws {
        func text(_ label: String) throws -> String { try #require(HelpCatalog.entries.first { $0.label == label }).text }
        func asked(_ edit: (inout SprueHolderInput) -> Void) -> SprueHolderInput {
            var input = SprueHolderInput.defaults
            edit(&input)
            return input.validated()
        }
        let d = SprueHolderInput.defaults, v = d.validated(), layout = SprueHolderLayout(v)
        let clear = SprueHolderInput.filletClearance
        #expect(clear == 0.1)
        #expect(try Self.source("Sources/SprueHolderModels/SprueHolderInput.swift").contains("min(v.guideClearance, v.reliefClearance) - Self.filletClearance"))
        // Pocket corner radius: the largest radius is the margin plus the guide clearance less the
        // clearance, and a quarter of the arm, which the default is
        let pocket = asked { $0.pocketCornerRadius = SprueHolderLimits.pocketCornerRadius.upperBound }.pocketCornerRadius
        let side = v.springMargin + min(v.guideClearance, v.reliefClearance) - clear
        #expect(abs(pocket - min(side, layout.armWidth / 4)) < 1e-12 && pocket == d.pocketCornerRadius)
        #expect(try text("Pocket corner radius").contains("at least \(SVG.num(clear)) mm clear of that spring: at most the spring edge margin plus the guide clearance less \(SVG.num(clear)) mm, and at most a quarter of the working arm width, which makes \(SVG.num(pocket)) mm at the defaults"))
        // Arm tip radius: at most the spring edge margin
        let tip = asked { $0.armTipRadius = SprueHolderLimits.armTipRadius.upperBound }
        #expect(tip.armTipRadius == tip.springMargin && v.springMargin == 0.5)
        #expect(try text("Arm tip radius").contains("at most the spring edge margin (\(SVG.num(v.springMargin)) mm at the defaults)"))
        // Spring root fillet: under a turn a quarter of the outer turn radius, and at most the
        // beam thickness and the margin plus the guide clearance less the clearance
        #expect(layout.springLiftFillet == min(v.springRootFillet, layout.springTurnOuterRadius / 4))
        #expect(layout.springTurnOuterRadius / 4 > v.springRootFillet && layout.springLiftFillet == v.springRootFillet)
        #expect(try text("Spring root fillet").contains("(\(SVG.num(layout.springTurnOuterRadius / 4)) mm at the defaults, so the full fillet fits there)"))
        let root = asked { $0.springRootFillet = SprueHolderLimits.springRootFillet.upperBound }.springRootFillet
        #expect(abs(root - min(side, v.beamThickness)) < 1e-12)
        #expect(try text("Spring root fillet").contains("at most the beam thickness and at least \(SVG.num(clear)) mm clear of the neighbouring arm: at most the spring edge margin plus the guide clearance less \(SVG.num(clear)) mm"))
        // The three defaults are not changed by validation
        #expect(v.pocketCornerRadius == d.pocketCornerRadius && v.armTipRadius == d.armTipRadius && v.springRootFillet == d.springRootFillet)
        // Control: a radius over its limit is lowered
        #expect(asked { $0.armTipRadius = 2 }.armTipRadius < 2)
    }

    @Test func `each help text and alt text is exactly the agreed words`() throws {
        for entry in HelpCatalog.entries {
            #expect(entry.text == Self.expectedTexts[entry.label], "text of \(entry.label)")
            #expect(entry.alt == Self.expectedAlts[entry.label], "alt of \(entry.label)")
            let help = try #require(HelpCatalog.help(for: entry.label))
            #expect(help.text == entry.text)
            #expect(help.imageAlt == entry.alt)
            #expect(help.image == entry.file)
            if let diagram = entry.diagram {
                #expect(entry.file == "help-\(diagram).svg")
                #expect(entry.caption != nil && entry.alt != nil && help.imageAlt != nil, "\(entry.label)")
            } else {
                // Text only: no image, no alt, no caption, no file
                #expect(entry.file == nil && entry.caption == nil && entry.alt == nil, "\(entry.label)")
                #expect(help.image == nil && help.imageAlt == nil, "\(entry.label)")
            }
        }
        // Control: a text that differs by one word does not equal the expected one
        #expect(Self.expectedTexts["Folds"] != Self.expectedTexts["Folds"]?.replacingOccurrences(of: "straight", with: "curved"))
    }

    @Test func `no help text has an em dash or a trailing space`() {
        for entry in HelpCatalog.entries {
            #expect(!entry.text.contains("\u{2014}"), "\(entry.label)")
            #expect(!(entry.alt ?? "").contains("\u{2014}"), "\(entry.label)")
            #expect(!(entry.caption ?? "").contains("\u{2014}"), "\(entry.label)")
            #expect(entry.text == entry.text.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        // Control: the check does see an em dash
        #expect("a \u{2014} b".contains("\u{2014}"))
    }

    @Test func `an unknown label has no help`() {
        #expect(HelpCatalog.help(for: "Spine") == nil)
        #expect(HelpCatalog.help(for: "width") == nil)
        #expect(HelpCatalog.help(for: "") == nil)
        #expect(HelpCatalog.help(for: "beam lines") == nil)
        // Control: a known label has help
        #expect(HelpCatalog.help(for: "Beam lines") != nil)
    }

    // MARK: Text-only help

    static func text(_ label: String) throws -> String {
        try #require(HelpCatalog.entries.first { $0.label == label }).text
    }

    @Test func `the Printer texts agree with the nozzle sizes and the line width rules`() throws {
        // The automatic line width is 1.05 times the nozzle diameter, and 0 means automatic
        var widths: [Double] = []
        for nozzle in NozzleSize.allCases {
            var input = SprueHolderInput.defaults
            input.nozzle = nozzle
            #expect(input.lineWidth == 0)
            widths.append(input.effectiveLineWidth)
        }
        #expect(widths == [0.21, 0.42, 0.63, 0.84])
        #expect(NozzleSize.allCases.map(\.displayName) == ["0.2 mm", "0.4 mm", "0.6 mm", "0.8 mm"])
        let nozzle = try Self.text("Nozzle size"), line = try Self.text("Line width")
        #expect(nozzle.contains("0.2, 0.4, 0.6 or 0.8 mm") && nozzle.contains("1.05 times the nozzle diameter (0.42 mm for a 0.4 mm nozzle)"))
        #expect(line.contains("1.05 times the nozzle diameter, which is 0.42 mm for a 0.4 mm nozzle (0.21, 0.63 and 0.84 mm for the other nozzles)"))
        // A set line width wins over the nozzle, is at least 0.2 mm and at most 1.2 mm
        var set = SprueHolderInput.defaults
        set.lineWidth = 0.5
        set.nozzle = .mm08
        #expect(set.effectiveLineWidth == 0.5)
        set.lineWidth = 0.05
        #expect(set.validated().lineWidth == 0.2 && SprueHolderLimits.minimumLineWidth == 0.2)
        set.lineWidth = 3
        #expect(set.validated().lineWidth == 1.2 && SprueHolderLimits.lineWidth == 0...1.2)
        #expect(line.contains("at least 0.2 mm and at most 1.2 mm"))
        // The spring wall is the number of lines times the line width
        #expect(abs(SprueHolderInput.defaults.beamThickness(forLines: 2) - 0.84) < 1e-9)
        // Control: a bigger nozzle gives a wider automatic line
        #expect(widths[3] > widths[1])
    }

    @Test func `the Colors texts name the default colors and say they do not change the geometry`() throws {
        let source = try Self.source("Sources/SprueHolderModels/SprueHolderInput.swift")
        for (label, hex) in [("Core color", "#3A7CA5"), ("Skin color", "#2E2E33"), ("Backbone color", "#E8E8E8"), ("Face color", "#D1495B")] {
            #expect(source.contains("Color(hex: \"\(hex)\")"), "\(label)")
            let text = try Self.text(label)
            #expect(text.contains("(\(hex))") && text.contains("does not change the geometry"), "\(label)")
            #expect(text.contains("downloaded 3MF"), "\(label)")
        }
        let design = try Self.source("Sources/SprueHolderModels/TestPieceDesign.swift")
        #expect(design.contains("color: input.coreColor"))
        #expect(design.contains("Rear skin (TPU)\", color: input.skinColor"))
        // The page models get their parts from the design
        let holder = try Self.source("Sources/SprueHolderModels/SprueHolderDesign.swift")
        #expect(holder.contains("color: input.backboneColor") && holder.contains("color: input.faceColor"))
        #expect(holder.contains("base.skin.inPart(name: \"Skin\", color: input.skinColor)"))
        #expect(holder.contains("parts.skin.inPart(name: \"Skin\", semantic: .visual, color: input.skinColor)"))
        #expect(try Self.text("Skin color").contains("the skin in the Assembly preview and on the rear skin test piece"))
        #expect(try Self.text("Core color").contains("PETG test pieces, the spring grid and the plate of the slot sweep"))
        #expect(try Self.text("Backbone color").contains("the test jaw of the slot sweep and, with Multi-material on, the raised labels of the slot sweep plate"))
        let sweep = try Self.source("Sources/SprueHolderModels/SlotSweepDesign.swift")
        #expect(sweep.contains("plate().inPart(name: \"Slot plate\", color: input.coreColor)") && sweep.contains("labels().inPart(name: \"Slot labels\", color: input.backboneColor)"))
        #expect(sweep.contains("\"Test jaw (PLA)\", color: input.backboneColor"))
        // Control: a color text is not about line width
        #expect(try !Self.text("Core color").contains("line width"))
    }

    @Test func `the Multi-material and color texts agree with the parts the design makes`() throws {
        let holder = try Self.source("Sources/SprueHolderModels/SprueHolderDesign.swift")
        // Off, the fused parts and their colors
        #expect(holder.contains("Union { base.core; base.skin }.inPart(name: \"Base\", color: input.coreColor)"))
        #expect(holder.contains("Union { backbone; face }.inPart(name: \"Jaw\", color: input.backboneColor)"))
        #expect(holder.contains(".inPart(name: \"Base\", semantic: .visual, color: input.coreColor)"))
        #expect(holder.contains(".inPart(name: \"Jaws\", semantic: .visual, color: input.backboneColor)"))
        #expect(holder.components(separatedBy: "if input.multiMaterial {").count == 4)
        let text = try Self.text("Multi-material")
        #expect(text.contains("the Base is one part named Base in the core color and the Jaw one part named Jaw in the backbone color"))
        #expect(text.contains("so the skin color and the face color are unused"))
        #expect(text.contains("the PETG core and the TPU rear skin") && text.contains("the PLA backbone and the TPU face"))
        #expect(text.contains("with the parts Base and Jaws"))
        #expect(text.contains("The Test: jaw tab is one part either way") && text.contains("Slot labels, the raised label text, in the backbone color"))
        // The colors the switch leaves unused say so
        #expect(try Self.text("Skin color").contains("With Multi-material off the base is one part in the core color, so the Base and the Assembly preview do not use this color."))
        #expect(try Self.text("Face color").contains("With Multi-material off the jaw is one part in the backbone color, so this color is unused."))
        #expect(try Self.text("Core color").contains("With Multi-material off it colors the whole base, skin included, as one part, and it then also colors the raised labels of the slot sweep plate."))
        #expect(try Self.text("Backbone color").contains("With Multi-material off it colors the whole jaw, face included, as one part."))
        // The rear skin test piece keeps its skin color, so the Skin color text names the tabs it leaves
        let pieces = try Self.source("Sources/SprueHolderModels/TestPieceDesign.swift")
        #expect(!pieces.contains("multiMaterial"))
        #expect(SprueHolderInput.defaults.multiMaterial && text.hasSuffix("The default is on."))
        // Control: the jaw text is not the base text
        #expect(!holder.contains("inPart(name: \"Jaw\", color: input.coreColor)"))
    }

    @Test func `the spring grid texts agree with the grid layout and the limits`() throws {
        let d = SprueHolderInput.defaults
        let layout = SpringGridLayout(d)
        // w1, w2, w3 are the line counts; t4.0, t6.0, t8.0 the base thicknesses
        #expect(layout.widthLines.map { layout.widthLabel(lines: $0) } == ["w1", "w2", "w3"])
        #expect(layout.heights.map(layout.heightLabel) == ["t4.0", "t6.0", "t8.0"])
        #expect(layout.widths == [0.42, 0.84, 1.26])
        let minimum = try Self.text("Spring thickness minimum")
        #expect(minimum.contains("w1 is a wall of one line, w2 of two lines and w3 of three lines"))
        #expect(minimum.contains("0.42 mm, 0.84 mm and 1.26 mm for w1 to w3 at the defaults"))
        #expect(try Self.text("Base thickness variations").contains("t4.0, t6.0 and t8.0"))
        #expect(try Self.text("Base thickness start").contains("such as t4.0"))
        #expect(try Self.text("Base thickness end").contains("such as t8.0"))
        #expect(try Self.text("Label font weight").contains("w1, w2 and w3 for the spring wall and t4.0 for the base thickness"))
        // The ranges
        #expect(SprueHolderLimits.springGridMinLines == 1...8 && SprueHolderLimits.springGridMaxLines == 1...8)
        #expect(SprueHolderLimits.springGridHeightCount == 1...6 && SprueHolderLimits.height == 4.0...15.0)
        #expect(minimum.contains("from 1 to 8"))
        #expect(try Self.text("Spring thickness maximum").contains("from 1 to 8"))
        #expect(try Self.text("Base thickness start").contains("from 4 to 15 mm"))
        #expect(try Self.text("Base thickness end").contains("from 4 to 15 mm"))
        #expect(try Self.text("Base thickness variations").contains("from 1 to 6"))
        // The maximum is raised to the minimum, the end to the start
        var edit = d
        edit.springGridMinLines = 4
        edit.springGridMaxLines = 2
        edit.springGridHeightStart = 10
        edit.springGridHeightEnd = 6
        let v = edit.validated()
        #expect(v.springGridMaxLines >= v.springGridMinLines && v.springGridHeightEnd == 10)
        #expect(SpringGridLayout(edit).heights == [10])
        #expect(try Self.text("Base thickness end").contains("raises it to at least the start thickness, and with equal values the grid has a single row"))
        // One variation: one row at the start thickness
        var one = d
        one.springGridHeightCount = 1
        #expect(SpringGridLayout(one).heights == [4])
        // A small range with many variations gives fewer rows, rounded to 0.1 mm
        var small = d
        small.springGridHeightStart = 4
        small.springGridHeightEnd = 4.2
        small.springGridHeightCount = 6
        #expect(SpringGridLayout(small).heights.count < 6)
        #expect(SpringGridLayout(small).heights.allSatisfy { ($0 * 10).rounded() == $0 * 10 })
        // The thickest wall fits in its arm with 1 mm to spare: the maximum drops first, then the minimum
        let fit = SpringGridLayout.fittingLines(min: 1, max: 8, armWidth: 4, lineWidth: 0.42)
        #expect(fit.max == 7 && fit.min == 1)
        let tight = SpringGridLayout.fittingLines(min: 6, max: 8, armWidth: 4, lineWidth: 0.42)
        #expect(tight.max == 7 && tight.min == 6)
        #expect(SpringGridLayout.fittingLines(min: 5, max: 8, armWidth: 2.5, lineWidth: 0.42).min == 3)
        #expect(minimum.contains("with 1 mm to spare"))
        // The labels: raised 0.6 mm, six weights, bold by default
        #expect(TestPieceDesign.labelHeight == 0.6)
        #expect(FontWeight.allCases.map(\.displayName) == ["Regular", "Medium", "SemiBold", "Bold", "ExtraBold", "Black"])
        #expect(try Self.text("Label font weight").contains("Regular, Medium, SemiBold, Bold, ExtraBold or Black"))
        #expect(d.labelWeight == .bold)
        #expect(try Self.text("Label font weight").contains("Orbitron"))
        #expect(FontWeight.family == "Orbitron")
        // The grid parameters appear on the spring grid tab only
        for label in ["Label font weight", "Spring thickness minimum", "Spring thickness maximum",
                      "Base thickness start", "Base thickness end", "Base thickness variations"] {
            #expect(try Self.text(label).contains("The setting only appears on the spring grid tab."), "\(label)")
        }
        // Control: the grid starts at 1 line, not 2
        #expect(layout.widthLines.first == 1)
    }

    @Test func `the slot sweep texts agree with the sweep and the limits`() throws {
        let d = SprueHolderInput.defaults
        let sweep = SlotSweepDesign(d)
        let start = try Self.text("Slot sweep start"), step = try Self.text("Slot sweep step")
        let holes = try Self.text("Slot sweep holes")
        // The swept clearances at the defaults: one row of 7 holes, 0.20 to 0.50 at 0.05 steps
        let all = [0.20, 0.25, 0.30, 0.35, 0.40, 0.45, 0.50]
        #expect(sweep.clearances == all && d.slotSweepHoles == 7 && d.slotSweepStep == 0.05)
        #expect(start.contains("one row of 7 holes from 0.20 to 0.50 mm in 0.05 mm steps"))
        let labels = sweep.clearances.indices.map { sweep.labelText($0) }
        #expect(step.contains("the holes are labelled " + labels.dropLast().joined(separator: ", ") + " and " + labels.last!))
        #expect(sweep.labelText(3) == "0.35" && start.contains("such as 0.35"))
        // Each hole is the real slot of its clearance in both directions
        for (i, c) in sweep.clearances.enumerated() {
            #expect(abs(sweep.holeX(i).length - d.tabWidth - c) < 1e-9 && abs(sweep.holeY(i).length - d.tabThickness - c) < 1e-9)
        }
        #expect(start.contains("the clearance of a hole is added to both the tab width and the tab thickness"))
        #expect(sweep.plateHeight == d.height && start.contains("one plate as high as the base with one row of through holes"))
        #expect(sweep.holeX(1).center > sweep.holeX(0).center && start.contains("The first hole, at the left, has this clearance"))
        #expect(SlotSweepDesign.jawWidth == 20 && start.contains("a 20 mm wide section of the jaw backbone with one tab"))
        #expect(start.contains("The plate prints alone: the Test: jaw tab provides the plain test jaw"))
        #expect(HelpCatalog.help(for: "Slot sweep jaws") == nil)
        #expect(HelpCatalog.help(for: "Slot sweep rows") == nil && HelpCatalog.help(for: "Slot sweep columns") == nil)
        // The default sweep stays within the Slot clearance range, and a larger start or step passes it
        #expect(SprueHolderLimits.slotClearance == 0.05...0.6 && sweep.clearances.last! <= SprueHolderLimits.slotClearance.upperBound)
        #expect(step.contains("The default holes stay within the Slot clearance range of 0.05 to 0.6 mm"))
        #expect(step.contains("a larger start or step takes the last holes past the largest Slot clearance of 0.6 mm"))
        #expect(try Self.text("Slot clearance").contains("The page accepts 0.05 to 0.6 mm."))
        // How to read the result
        #expect(holes.contains("the best hole is the one the Test: jaw tab's jaw slides into by hand and holds without rattling; set Slot clearance to that hole's value"))
        #expect(d.slotClearance == 0.35 && sweep.clearances[3] == d.slotClearance)
        #expect(holes.contains("The default Slot clearance of 0.35 mm is the fourth hole of the default sweep"))
        #expect(try Self.text("Slot clearance").contains("print the Test: slot sweep plate"))
        // The ranges
        #expect(SprueHolderLimits.slotSweepStart == 0.05...0.6 && start.contains("from 0.05 to 0.6 mm"))
        #expect(SprueHolderLimits.slotSweepStep == 0.02...0.2 && step.contains("from 0.02 to 0.2 mm"))
        #expect(SprueHolderLimits.slotSweepHoles == 1...12 && holes.contains("from 1 to 12"))
        for text in [start, step, holes] {
            #expect(text.contains("The setting only appears on the slot sweep tab."))
            #expect(!text.contains("row j") && !text.contains("column"))
        }
        // Control: the first hole is not the default clearance
        #expect(sweep.clearances[0] != d.slotClearance)
    }

    @Test func `the label slot sweep texts agree with the test piece and the limits`() throws {
        let piece = LabelSlotTestDesign(SprueHolderInput.defaults)
        let start = try Self.text("Label slot sweep start"), step = try Self.text("Label slot sweep step")
        let slots = try Self.text("Label slot sweep slots")
        #expect(piece.clearances == [0.20, 0.25, 0.30, 0.35, 0.40, 0.45, 0.50])
        #expect(start.contains("With the defaults there are 7 slots from 0.20 to 0.50 mm in 0.05 mm steps"))
        let labels = piece.clearances.indices.map(piece.labelText)
        #expect(step.contains("the slots are labelled " + labels.dropLast().joined(separator: ", ") + " and " + labels.last!))
        #expect(start.contains("one row of label slots 12 mm apart") && piece.pitch == LabelSlotTestDesign.minimumPitch && piece.pitch == 12)
        #expect(step.contains("thinner than 2.5 mm") && LabelSlotTestDesign.wall == 2.5)
        #expect(slots.contains("12 mm long per slot plus 6 mm at each end, 96 mm with the default 7 slots") && piece.length == 96 && LabelSlotTestDesign.endMargin == 6)
        #expect(start.contains("such as 0.35") && piece.labelText(3) == "0.35")
        #expect(start.contains("One test label, a G") && LabelSlotTestDesign.testCharacter == "G")
        #expect(start.contains("in PETG") && !start.contains("TPU") && !step.contains("skin") && !slots.contains("skin"))
        #expect(slots.contains("presses into by hand with a click of the detent and holds without rattling; note the clearance on its label"))
        // The ranges
        #expect(SprueHolderLimits.labelSlotSweepStart == 0.05...0.6 && start.contains("from 0.05 to 0.6 mm"))
        #expect(SprueHolderLimits.labelSlotSweepStep == 0.02...0.2 && step.contains("from 0.02 to 0.2 mm"))
        #expect(SprueHolderLimits.labelSlotSweepSlots == 1...12 && slots.contains("from 1 to 12"))
        for text in [start, step, slots] {
            #expect(text.contains("The setting only appears on the label slot test tab."))
            #expect(!text.contains("Label clearance") && !text.contains("\u{2014}"))
        }
    }

    @Test func `the Assembly opening text agrees with the preview and its tab`() throws {
        let d = SprueHolderInput.defaults
        let text = try Self.text("Assembly opening")
        #expect(SprueHolderDesign.defaultPreviewOpening == 0.5 && d.openingTravel == 5)
        #expect(text.contains("at the default travel of 5 mm, 50 percent shows the jaws open by 2.5 mm"))
        let design = SprueHolderDesign(d)
        // The squeeze at 0 percent is the preload alone, and each percent adds travel
        #expect(design.assemblySqueeze(opening: 0) == d.preload)
        #expect(abs(design.assemblySqueeze(opening: 0.5) - (d.preload + 2.5)) < 1e-9)
        #expect(abs(design.assemblySqueeze(opening: 1) - (d.preload + d.openingTravel)) < 1e-9)
        #expect(text.hasSuffix("The default is 50 percent."))
        // Control: 100 percent is more than the default
        #expect(design.assemblySqueeze(opening: 1) > design.assemblySqueeze())
    }

    @Test func `the tabs the texts name are the models that declare the parameters`() throws {
        let page = try Self.source("Sources/sprue-holder/main.swift")
        func position(_ needle: String) throws -> String.Index { try #require(page.range(of: needle)?.lowerBound, "\(needle)") }
        let firstModel = try position("await Model(\"Base\")")
        let assembly = try position("await Model(\"Assembly\")"), grid = try position("await Model(\"Test: spring grid\")")
        // Printer, Colors and Output are project parameters, declared before the first model
        for label in ["Nozzle size", "Line width", "Core color", "Skin color", "Backbone color", "Face color", "Multi-material"] {
            #expect(try position("@Parameter(\"\(label)\"") < firstModel, "\(label)")
        }
        // Assembly opening is declared inside the Assembly model, and the grid parameters inside the grid model
        let afterAssembly = try position("@Parameter(\"Assembly opening\"")
        let testPlate = try position("await Model(\"Test plate\")")
        #expect(afterAssembly > assembly && afterAssembly < testPlate)
        for label in ["Label font weight", "Spring thickness minimum", "Spring thickness maximum",
                      "Base thickness start", "Base thickness end", "Base thickness variations"] {
            #expect(try position("@Parameter(\"\(label)\"") > grid, "\(label)")
        }
        let labelSlotsModel = try position("await Model(\"Test: label slots\")")
        for label in ["Label slot sweep start", "Label slot sweep step", "Label slot sweep slots"] {
            #expect(try position("@Parameter(\"\(label)\"") > labelSlotsModel, "\(label)")
        }
        let labelsModel = try position("await Model(\"Labels\")")
        for label in ["Label type", "Label font", "Character", "Label text", "Word wrap", "Text style", "Inset depth", "Raised height",
                      "Hull height", "Border width", "Character height"] {
            let declaration = try position("@Parameter(\"\(label)\"")
            #expect(declaration > labelsModel && declaration < testPlate, "\(label)")
        }
        let sweepModel = try position("await Model(\"Test: slot sweep\")")
        for label in ["Slot sweep start", "Slot sweep step", "Slot sweep holes"] {
            #expect(try position("@Parameter(\"\(label)\"") > sweepModel, "\(label)")
        }
        #expect(try Self.text("Assembly opening").contains("It only appears on the Assembly tab."))
        // Control: a project parameter is not inside the grid model
        #expect(try position("@Parameter(\"Width\"") < grid)
    }

    // MARK: The page

    /// The `@Parameter("label", ... section: "...", help: ...)` declarations in the page source, with
    /// the text of each declaration up to its `var`.
    static func declarations(in source: String) -> [(label: String, text: String)] {
        let regex = try! NSRegularExpression(pattern: #"@Parameter\(\s*"([^"]*)""#)
        let whole = NSRange(source.startIndex..., in: source)
        let matches = regex.matches(in: source, range: whole)
        return matches.enumerated().map { index, match in
            let label = String(source[Range(match.range(at: 1), in: source)!])
            let end = index + 1 < matches.count ? matches[index + 1].range.location : (source as NSString).length
            let text = (source as NSString).substring(with: NSRange(location: match.range.location, length: end - match.range.location))
            return (label, text)
        }
    }

    @Test func `each catalog label is a parameter of its section on the page and passes its help`() throws {
        let page = try Self.source("Sources/sprue-holder/main.swift")
        let declarations = Self.declarations(in: page)
        for entry in HelpCatalog.entries {
            let matching = declarations.filter { $0.label == entry.label }
            #expect(matching.count == 1, "\(entry.label) is declared once")
            guard let declaration = matching.first else { continue }
            #expect(declaration.text.contains("section: \"\(entry.section)\""), "\(entry.label) is in \(entry.section)")
            #expect(declaration.text.contains("help: HelpCatalog.help(for: \"\(entry.label)\")"),
                    "\(entry.label) passes its help")
        }
        // Control: a declaration without help, or in another section, fails the checks
        let sample = """
            @Parameter("Width", in: 1...2, description: "x", section: "Base frame")
            var width = 1
            """
        let width = try #require(Self.declarations(in: sample).first)
        #expect(!width.text.contains("help: HelpCatalog.help(for: \"Width\")"))
        #expect(!width.text.contains("section: \"Springs\""))
    }

    @Test func `every parameter that passes help names a catalog label`() throws {
        let page = try Self.source("Sources/sprue-holder/main.swift")
        let regex = try NSRegularExpression(pattern: #"help: HelpCatalog\.help\(for: "([^"]*)"\)"#)
        let whole = NSRange(page.startIndex..., in: page)
        let used = regex.matches(in: page, range: whole).map { String(page[Range($0.range(at: 1), in: page)!]) }
        #expect(used.sorted() == Self.labels.sorted())
        #expect(used.count == Set(used).count, "each label once")
        // Every parameter on the page has help: each label passes a catalog entry
        for label in used {
            #expect(HelpCatalog.help(for: label) != nil, "\(label)")
        }
        // Control: the redesign parameters are on the page
        #expect(used.contains("Slot wall") && used.contains("Skin color"))
    }

    // MARK: Files

    @Test func `every diagram file exists and is a package resource`() throws {
        let package = try Self.source("Package.swift")
        for entry in Self.drawn {
            let url = Self.repositoryRoot.appendingPathComponent("Sources/Resources/\(entry.file!)")
            #expect(FileManager.default.fileExists(atPath: url.path), "\(entry.file!) exists")
            #expect(package.contains(".copy(\"\(entry.file!)\")"), "\(entry.file!) is declared in Package.swift")
            #expect(!entry.file!.contains("/"), "\(entry.file!) is flat in the target root")
        }
        // Control: a file that is not a resource is not found
        #expect(!package.contains(".copy(\"help-nothing.svg\")"))
        #expect(!FileManager.default.fileExists(
            atPath: Self.repositoryRoot.appendingPathComponent("Sources/Resources/help-nothing.svg").path))
    }

    @Test func `every diagram file is in the built resource bundle`() {
        for entry in Self.drawn {
            #expect(ResourceCheck.inModuleBundle(entry.file!), "\(entry.file!)")
        }
        // Control: a missing file is not found
        #expect(!ResourceCheck.inModuleBundle("help-nothing.svg"))
    }

    @Test func `the committed help diagrams equal what the code generates`() throws {
        let command = "run `swift run sprue-holder-diagrams` and commit Sources/Resources/help-*.svg"
        for entry in Self.drawn {
            let expected = try #require(ParameterDiagrams.svg(for: entry.diagram!, input: .defaults))
            let url = Self.repositoryRoot.appendingPathComponent("Sources/Resources/\(entry.file!)")
            guard let committed = try? String(contentsOf: url, encoding: .utf8) else {
                Issue.record("\(entry.file!) is missing: \(command)")
                continue
            }
            #expect(committed == expected, "\(entry.file!) is out of date: \(command)")
        }
        // Control: another input gives another file
        var changed = SprueHolderInput.defaults
        changed.openingTravel = 8
        #expect(ParameterDiagrams.svg(for: "opening-travel", input: changed) != ParameterDiagrams.svg(for: "opening-travel", input: .defaults))
    }

    @Test func `the writer produces one file per entry`() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("sprue-help-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let written = try DiagramFiles.writeHelp(to: directory)
        #expect(written.map(\.lastPathComponent) == HelpCatalog.entries.compactMap(\.file))
        #expect(written.count == Self.drawn.count && written.count < HelpCatalog.entries.count)
        for entry in Self.drawn {
            let text = try String(contentsOf: directory.appendingPathComponent(entry.file!), encoding: .utf8)
            #expect(text == ParameterDiagrams.svg(for: entry.diagram!, input: .defaults))
        }
        #expect(throws: (any Error).self) { try DiagramFiles.writeHelp(to: URL(fileURLWithPath: "/dev/null/nope")) }
    }

    @Test func `the executable writes the docs and the help files`() throws {
        let executable = Bundle(for: SVGReader.self).bundleURL.deletingLastPathComponent().appendingPathComponent("sprue-holder-diagrams")
        guard FileManager.default.isExecutableFile(atPath: executable.path) else {
            Issue.record("the executable is not built next to the tests: \(executable.path)")
            return
        }
        let base = FileManager.default.temporaryDirectory.appendingPathComponent("sprue-exe-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: base) }
        let docs = base.appendingPathComponent("docs"), resources = base.appendingPathComponent("resources")
        let process = Process()
        process.executableURL = executable
        process.arguments = [docs.path, resources.path]
        process.standardOutput = Pipe()
        try process.run()
        process.waitUntilExit()
        #expect(process.terminationStatus == 0)
        for entry in Self.drawn {
            let text = try? String(contentsOf: resources.appendingPathComponent(entry.file!), encoding: .utf8)
            #expect(text == ParameterDiagrams.svg(for: entry.diagram!, input: .defaults), "\(entry.file!)")
        }
        #expect(FileManager.default.fileExists(atPath: docs.appendingPathComponent("glossary.md").path))
        // Control: nothing was written outside the two directories
        #expect(!FileManager.default.fileExists(atPath: base.appendingPathComponent("help-folds.svg").path))
    }

    // MARK: Every diagram

    static func root(_ id: String, _ input: SprueHolderInput = .defaults) -> SVGNode {
        SVGReader.parse(ParameterDiagrams.svg(for: id, input: input)!).root!
    }

    @Test func `each diagram is XML with a title, the sheet size and no external references`() throws {
        for entry in Self.drawn {
            let svg = try #require(ParameterDiagrams.svg(for: entry.diagram!, input: .defaults))
            let parsed = SVGReader.parse(svg)
            #expect(parsed.error == nil, "\(entry.diagram!) parses")
            let root = try #require(parsed.root)
            #expect(root.attributes["width"] == "560" && root.attributes["height"] == "360")
            #expect(root.attributes["viewBox"] == "0 0 560 360")
            #expect(root.attributes["font-family"] == "Helvetica, Arial, sans-serif")
            #expect(root.children.first { $0.name == "title" }?.allText == entry.label)
            #expect(root.all("image").isEmpty && root.all("script").isEmpty && root.all("a").isEmpty)
            #expect(!svg.contains("href") && !svg.contains("http://www.w3.org/1999") && !svg.contains("@import"))
            // The only address is the XML namespace
            #expect(svg.components(separatedBy: "http").count - 1 == 1)
            // A white background first
            let background = try #require(root.children.first { $0.name == "rect" })
            #expect(background.attributes["fill"] == "#FFFFFF" && background.number("width") == 560)
        }
        // Control: the checker sees a title that is not the label
        #expect(Self.root("folds").children.first { $0.name == "title" }?.allText != "Beam lines")
    }

    @Test func `no text is smaller than 19 px so it is at least 12 px at the popover size`() {
        for entry in Self.drawn {
            let sizes = Self.root(entry.diagram!).all("text").map { $0.number("font-size") ?? 0 }
            #expect(!sizes.isEmpty)
            #expect(sizes.min()! >= 12, "\(entry.diagram!)")
            // 360 / 560 of 19 px is 12.2 px
            #expect(sizes.min()! * 360 / 560 >= 12, "\(entry.diagram!) smallest \(sizes.min()!)")
        }
        // Control: an 18 px text would not pass
        #expect(!(18.0 * 360 / 560 >= 12))
    }

    @Test func `texts of a diagram do not overlap and stay inside the sheet`() {
        for entry in Self.drawn {
            let texts = Self.root(entry.diagram!).all("text")
            let boxes = texts.map { ($0.allText, textBox($0)) }
            #expect(firstPairOverlap(boxes) == nil, "\(entry.diagram!): \(String(describing: firstPairOverlap(boxes)))")
            for (text, box) in boxes {
                #expect(box.x0 >= 0 && box.x1 <= 560 && box.y0 >= 0 && box.y1 <= 360, "\(entry.diagram!): \(text) \(box)")
            }
        }
        // Control: two texts on top of each other are found
        let a = ("a", Box2(x0: 0, y0: 0, x1: 10, y1: 10)), b = ("b", Box2(x0: 5, y0: 5, x1: 15, y1: 15))
        #expect(firstPairOverlap([a, b]) != nil)
    }

    @Test func `each diagram has the caption written for its parameter`() {
        let captions: [String: String] = [
            "beam-lines": "The wall thickness of a run: a whole number of printed lines.",
            "spring-length": "The length of a spring at rest, from arm tip to opposite spine.",
            "folds": "How many runs the spring has; the gaps between them close as the base is squeezed.",
            "spring-edge-margin": "How far the runs stop short of the edge of their arm.",
            "opening-travel": "How far the jaws can open from the installed position.",
            "spring-root-fillet": "Where a spring's end runs meet the base.",
            "width": "The size of the base along X.",
            "depth": "The size of the base along the squeeze axis.",
            "height": "The thickness of the base plate along Z.",
            "arms-per-half": "How many arms each half has.",
            "spring-sections": "How many pairs of arms sit across the base.",
            "spine-thickness": "The thickness of the bar that joins the arms.",
            "guide-clearance": "The tight gap on the guiding side of an arm.",
            "relief-clearance": "The free gap that keeps an arm from rubbing.",
            "thumbrest-height": "The crest height above the Z clearance.",
            "z-clearance": "The gap between the arms and the jaw bar.",
            "insert-thickness": "The thickness of the jaw, back to face.",
            "preload": "How far two jaws overlap at rest.",
            "face-layer": "The thickness of the TPU layer on the face.",
            "pad-rows": "How many rows of pads the face has.",
            "pad-columns": "How many columns of pads fill the face.",
            "pad-length": "The length of one pad up the face.",
            "groove-width": "The space between two pads.",
            "pad-height": "The height of the pads of each row.",
            "pad-style": "The outline of the raised pads of the face.",
            "pad-diameter": "The diameter of each round pad.",
            "pad-arrangement": "How the round pads are placed on the face.",
            "pad-slope": "How far the pad walls lean in from vertical.",
            "end-arm-width": "The width of the solid arm at each side.",
            "rear-radius": "The plan radius of the rear corners and tips.",
            "arm-root-radius": "The inside corner radius at each arm root.",
            "arm-tip-radius": "The corner radius at each working arm tip.",
            "skin-thickness": "The skin thickness, square to the rear curve.",
            "skin-keys": "How many keys lock the skin to the core.",
            "key-depth": "How far a key reaches into the core.",
            "jaw-corner-radius": "The radius of the top corners of the jaw bar.",
            "tab-thickness": "A tab's thickness along the squeeze axis.",
            "tab-width": "The width of a tab along X.",
            "tab-recess": "How far the tab end stays above the bed.",
            "slot-clearance": "The play between a tab and its slot.",
            "slot-wall": "The arm left between the slot and the tip.",
        ]
        #expect(Set(captions.keys) == Set(HelpCatalog.entries.compactMap(\.diagram)))
        for entry in Self.drawn {
            #expect(entry.caption! == captions[entry.diagram!], "\(entry.diagram!)")
            let lines = Self.root(entry.diagram!).all("text").filter { $0.attributes["class"] == "caption" }.map(\.allText)
            #expect(lines.joined(separator: " ") == captions[entry.diagram!], "\(entry.diagram!)")
            #expect(lines.count <= 2 && !entry.caption!.contains("\u{2014}"), "\(entry.diagram!)")
        }
        // Control: the glossary summary of the part drawn is not the caption
        #expect(captions["beam-lines"] != HolderPart.run.summary)
        #expect(captions["folds"] != HolderPart.foldGap.summary)
    }

    // MARK: Dimensions

    static func dimension(_ root: SVGNode, _ name: String) -> SVGNode? {
        root.all("line").first { $0.attributes["data-dimension"] == name }
    }

    static func dimensionText(_ root: SVGNode, _ name: String) -> String? {
        root.all("text").first { $0.attributes["data-dimension"] == name }?.allText
    }

    static func length(_ line: SVGNode) -> Double {
        let dx = line.number("x2")! - line.number("x1")!, dy = line.number("y2")! - line.number("y1")!
        return (dx * dx + dy * dy).squareRoot()
    }

    /// Whether the dimension line has an arrowhead or a tick at each end and an extension line at each end.
    static func isComplete(_ root: SVGNode, _ name: String) -> Bool {
        root.all("polygon").filter { $0.attributes["data-dimension"] == name }.count >= 2
            && root.all("line").filter { $0.attributes["data-extension"] == name }.count >= 2
    }

    func changed(_ edit: (inout SprueHolderInput) -> Void) -> SprueHolderInput {
        var input = SprueHolderInput.defaults
        edit(&input)
        return input
    }

    @Test func `beam lines: the wall is thickness times scale and the label reads from the input`() throws {
        for input in [SprueHolderInput.defaults, changed { $0.beamThickness = 1.26 }] {
            let v = input.validated()
            let root = Self.root("beam-lines", input)
            let scale = ParameterDiagrams.beamScale
            let walls = root.all("rect").filter { $0.attributes["data-role"] == "wall" }
            #expect(walls.count == 2, "two runs")
            for wall in walls { #expect(abs(wall.number("height")! - v.beamThickness * scale) < 0.01) }
            let turns = root.all("path").filter { $0.attributes["data-role"] == "turn" }
            #expect(turns.count == 1, "the turn between the two runs")
            for turn in turns { #expect(abs(turn.number("stroke-width")! - v.beamThickness * scale) < 0.01) }
            let line = try #require(Self.dimension(root, "wall"))
            #expect(abs(Self.length(line) - v.beamThickness * scale) < 0.01)
            #expect(Self.dimensionText(root, "wall") == "t = \(SVG.num(v.beamThickness)) mm")
            #expect(Self.isComplete(root, "wall"))
            let lines = Int((v.beamThickness / v.effectiveLineWidth).rounded())
            #expect(root.all("text").contains { $0.allText == "\(lines) printed lines of \(SVG.num(v.effectiveLineWidth)) mm" })
            #expect(root.all("text").contains { $0.allText == "Run (\(HolderPart.run.number))" })
            #expect(root.all("text").contains { $0.allText == "Turn (\(HolderPart.turn.number))" })
        }
        // Control: the two inputs differ in number and geometry
        let a = Self.root("beam-lines"), b = Self.root("beam-lines", changed { $0.beamThickness = 1.26 })
        #expect(Self.dimensionText(a, "wall") != Self.dimensionText(b, "wall"))
        #expect(Self.length(Self.dimension(a, "wall")!) != Self.length(Self.dimension(b, "wall")!))
        #expect(Self.dimensionText(a, "wall") == "t = 0.84 mm")
    }

    @Test func `spring length: the dimension spans the spring from the arm tip to the spine`() throws {
        for input in [SprueHolderInput.defaults, changed { $0.springLength = 18 }] {
            let v = input.validated()
            let root = Self.root("spring-length", input)
            let scale = ParameterDiagrams.lengthScale
            let line = try #require(Self.dimension(root, "length"))
            #expect(abs(Self.length(line) - v.springLength * scale) < 0.01)
            #expect(Self.dimensionText(root, "length") == "L = \(SVG.num(v.springLength)) mm")
            #expect(Self.isComplete(root, "length"))
            // The dimension ends are on the arm tip and on the face of the spine
            let arm = try #require(root.all("rect").first { $0.attributes["data-role"] == "arm" })
            let spine = try #require(root.all("rect").first { $0.attributes["data-role"] == "spine" })
            let ends = [line.number("y1")!, line.number("y2")!].sorted()
            #expect(abs(ends[0] - (spine.number("y")! + spine.number("height")!)) < 0.01)
            #expect(abs(ends[1] - arm.number("y")!) < 0.01)
            #expect(abs((arm.number("y")! - (spine.number("y")! + spine.number("height")!)) - v.springLength * scale) < 0.01)
            for word in ["Arm (\(HolderPart.arm.number))", "Spring (\(HolderPart.spring.number))", "Spine (\(HolderPart.spine.number))"] {
                #expect(root.all("text").contains { $0.allText == word }, Comment(rawValue: word))
            }
        }
        // Control: the length changes the dimension
        let a = Self.dimension(Self.root("spring-length"), "length")!
        let b = Self.dimension(Self.root("spring-length", changed { $0.springLength = 18 }), "length")!
        #expect(abs(Self.length(b) - Self.length(a)) > 1)
    }

    @Test func `folds: one run element per fold, numbered, and one fold gap with its width`() throws {
        for folds in [6, 4] {
            let input = changed { $0.folds = folds }
            let v = input.validated()
            let spring = SpringDesign(thickness: v.beamThickness, length: v.springLength,
                                      width: SprueHolderLayout(v).armWidth - 2 * v.springMargin, folds: v.folds, height: v.height)
            let root = Self.root("folds", input)
            let runs = root.all("rect").filter { $0.attributes["data-run"] != nil }
            #expect(runs.count == v.folds)
            #expect(runs.compactMap { $0.attributes["data-run"] }.map { Int($0)! } == Array(1...v.folds))
            #expect(root.all("path").filter { $0.attributes["data-role"] == "turn" }.count == v.folds - 1)
            let gaps = root.all("line").filter { $0.attributes["data-dimension"] == "fold-gap" }
            #expect(gaps.count == 1)
            let scale = ParameterDiagrams.foldsScale
            #expect(abs(Self.length(gaps[0]) - spring.gap * scale) < 0.01)
            #expect(Self.dimensionText(root, "fold-gap") == "g = \(SVG.num(spring.gap)) mm")
            #expect(Self.isComplete(root, "fold-gap"))
            #expect(root.all("text").contains { $0.allText == "\(v.folds) folds" })
            // The run numbers 1 to n
            for number in 1...v.folds {
                #expect(root.all("text").contains { $0.attributes["data-run-number"] == String(number) && $0.allText == String(number) })
            }
            #expect(root.all("text").contains { $0.allText == "Fold gap (\(HolderPart.foldGap.number))" })
            // Run rectangles are one pitch apart
            let ys = runs.map { $0.number("y")! }
            for (a, b) in zip(ys, ys.dropFirst()) { #expect(abs((a - b) - spring.pitch * scale) < 0.01) }
        }
        // Control: 6 folds and 4 folds differ
        #expect(Self.root("folds").all("rect").filter { $0.attributes["data-run"] != nil }.count
                != Self.root("folds", changed { $0.folds = 4 }).all("rect").filter { $0.attributes["data-run"] != nil }.count)
    }

    @Test func `spring edge margin: the margin lines are margin times scale from the arm edge`() throws {
        for input in [SprueHolderInput.defaults, changed { $0.springMargin = 1.0 }] {
            let v = input.validated()
            let layout = SprueHolderLayout(v)
            let root = Self.root("spring-edge-margin", input)
            let scale = ParameterDiagrams.marginScale
            let arm = try #require(root.all("rect").first { $0.attributes["data-role"] == "arm" })
            #expect(abs(arm.number("width")! - layout.armWidth * scale) < 0.01)
            let run = try #require(root.all("rect").first { $0.attributes["data-run"] == "1" })
            let left = try #require(Self.dimension(root, "margin-left"))
            let right = try #require(Self.dimension(root, "margin-right"))
            #expect(abs(Self.length(left) - v.springMargin * scale) < 0.01)
            #expect(abs(Self.length(right) - v.springMargin * scale) < 0.01)
            // The left margin runs from the arm edge to the end of the first run
            let armLeft = arm.number("x")!, armRight = armLeft + arm.number("width")!
            #expect(abs(min(left.number("x1")!, left.number("x2")!) - armLeft) < 0.01)
            #expect(abs(max(left.number("x1")!, left.number("x2")!) - run.number("x")!) < 0.01)
            #expect(abs(run.number("x")! - armLeft - v.springMargin * scale) < 0.01)
            #expect(abs(max(right.number("x1")!, right.number("x2")!) - armRight) < 0.01)
            // The arm edges are drawn as lines
            let edges = root.all("line").filter { $0.attributes["data-arm-edge"] != nil }
            #expect(edges.count == 2)
            #expect(abs(edges.first { $0.attributes["data-arm-edge"] == "left" }!.number("x1")! - armLeft) < 0.01)
            #expect(abs(edges.first { $0.attributes["data-arm-edge"] == "right" }!.number("x1")! - armRight) < 0.01)
            #expect(Self.dimensionText(root, "margin-left") == "\(SVG.num(v.springMargin)) mm")
            #expect(Self.dimensionText(root, "margin-right") == "\(SVG.num(v.springMargin)) mm")
            #expect(Self.isComplete(root, "margin-left") && Self.isComplete(root, "margin-right"))
            // The guide gap is a thin gap of the width of the input beside the arm
            let guide = try #require(root.all("rect").first { $0.attributes["data-role"] == "guide-gap" })
            #expect(abs(guide.number("width")! - v.guideClearance * scale) < 0.01)
            #expect(root.all("text").contains { $0.allText == "Guide gap (\(HolderPart.guideGap.number))" })
        }
        // Control: the margin changes the lines
        let a = Self.dimension(Self.root("spring-edge-margin"), "margin-left")!
        let b = Self.dimension(Self.root("spring-edge-margin", changed { $0.springMargin = 1.0 }), "margin-left")!
        #expect(Self.length(a) != Self.length(b))
    }

    @Test func `opening travel: the gap between the pad front and the other jaw bar is travel times scale`() throws {
        for input in [SprueHolderInput.defaults, changed { $0.openingTravel = 8 }] {
            let v = input.validated()
            let root = Self.root("opening-travel", input)
            let scale = ParameterDiagrams.travelScale
            let stop = try #require(root.all("line").first { $0.attributes["data-role"] == "stop-face" })
            let bar = try #require(root.all("rect").first { $0.attributes["data-role"] == "backbone-b" })
            let gap = bar.number("x")! - stop.number("x1")!
            #expect(abs(gap - v.openingTravel * scale) < 0.01)
            let line = try #require(Self.dimension(root, "travel"))
            #expect(abs(Self.length(line) - v.openingTravel * scale) < 0.01)
            let ends = [line.number("x1")!, line.number("x2")!].sorted()
            #expect(abs(ends[0] - stop.number("x1")!) < 0.01 && abs(ends[1] - bar.number("x")!) < 0.01)
            #expect(Self.dimensionText(root, "travel") == "Opening travel = \(SVG.num(v.openingTravel)) mm")
            #expect(Self.isComplete(root, "travel"))
            // The jaws touch in the installed state: the two faces end on the same line
            let faceA = try #require(root.all("rect").first { $0.attributes["data-role"] == "face-a" })
            let faceB = try #require(root.all("rect").first { $0.attributes["data-role"] == "face-b" })
            #expect(abs((faceB.number("x")! + faceB.number("width")!) - faceA.number("x")!) < 0.01)
            #expect(abs(faceA.number("width")! - v.faceLayer * scale) < 0.01)
            // The pad stop face reaches from the bar bottom to the crest, so it meets the bar
            let layout = SprueHolderLayout(v)
            #expect(abs(abs(stop.number("y2")! - stop.number("y1")!) - (layout.crestZ - layout.jawBottomZ) * scale) < 0.01)
            #expect(root.all("text").contains { $0.allText == "Clamp gap (\(HolderPart.clampGap.number))" })
            #expect(root.all("text").contains { $0.allText == "Pad (\(HolderPart.pad.number))" })
            #expect(root.all("text").contains { $0.allText == "Jaw bar (\(HolderPart.jawBar.number))" })
        }
        // Control: the travel changes the gap and the number
        let a = Self.root("opening-travel"), b = Self.root("opening-travel", changed { $0.openingTravel = 8 })
        #expect(Self.dimensionText(a, "travel") != Self.dimensionText(b, "travel"))
        #expect(Self.length(Self.dimension(a, "travel")!) != Self.length(Self.dimension(b, "travel")!))
    }

    @Test func `the diagrams use the defaults the owner sees`() {
        #expect(Self.dimensionText(Self.root("beam-lines"), "wall") == "t = 0.84 mm")
        #expect(Self.dimensionText(Self.root("spring-length"), "length") == "L = 20 mm")
        #expect(Self.dimensionText(Self.root("spring-edge-margin"), "margin-left") == "0.5 mm")
        #expect(Self.dimensionText(Self.root("opening-travel"), "travel") == "Opening travel = 5 mm")
        #expect(Self.dimensionText(Self.root("folds"), "fold-gap") == "g = 2.99 mm")
        #expect(ParameterDiagrams.svg(for: "nothing", input: .defaults) == nil)
    }
}

enum ResourceCheck {
    /// Whether the package resource bundle of the models target has the file.
    static func inModuleBundle(_ name: String) -> Bool {
        HelpCatalog.resourceURL(of: name) != nil
    }
}
