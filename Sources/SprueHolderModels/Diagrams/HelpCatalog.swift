import Foundation
import Cadova
import SprueHolderResources

/// The help behind the `?` button of a parameter on the customizer page: a short text and, for most
/// parameters, one diagram. The page asks for it by the parameter's label with `HelpCatalog.help(for:)`.
///
/// To add help for another parameter, add an entry here, draw its diagram in `ParameterDiagrams`,
/// list the generated `help-<diagram>.svg` (in `Sources/Resources`) as a `.copy` resource of the `SprueHolderResources` target in `Package.swift`, and pass
/// `help: HelpCatalog.help(for: "<label>")` on the parameter. Tests check that each of those
/// agrees.
///
/// A parameter whose drawing would add nothing (a color, a font weight, a setting that only changes
/// the preview) has a text-only entry: leave out `diagram`, `caption` and `alt`. It needs no drawing,
/// resource or `Package.swift` line, and `help(for:)` gives it no image. It still needs its
/// `help:` on the parameter.
public enum HelpCatalog {
    public struct Entry: Sendable {
        /// The label of the parameter on the page.
        public let label: String
        public let section: String
        /// Plain text, one paragraph.
        public let text: String
        /// The id of the diagram in `ParameterDiagrams`, such as `beam-lines`; nil for a text-only entry.
        public let diagram: String?
        /// The caption under the diagram: one sentence written for this parameter.
        public let caption: String?
        /// A description of the diagram for people who cannot see it.
        public let alt: String?

        public init(label: String, section: String, text: String,
                    diagram: String? = nil, caption: String? = nil, alt: String? = nil) {
            self.label = label
            self.section = section
            self.text = text
            self.diagram = diagram
            self.caption = caption
            self.alt = alt
        }

        /// The diagram's file name in the package resources: flat, in the root of the target.
        /// Nil for a text-only entry.
        public var file: String? { diagram.map { "help-\($0).svg" } }
    }

    public static let entries: [Entry] = [
        // Base frame
        Entry(
            label: "Width", section: "Base frame",
            text: "The overall size of the base along X, in mm. The working arms of both halves, the two end arms and the gaps between them fill this width, and both jaws are as wide as the base. A wider base has wider arms with longer spring runs, which makes the springs softer; at the defaults a working arm is 8.75 mm wide. Each working arm holds its tab slot with 1.2 mm of arm on each side, so the page raises the width when the arm count or the tab needs more room: the default of 47.35 mm is the narrowest base for 2 arms per half, and 3 arms per half need 65.9 mm, 4 arms need 83.47 mm and 5 arms need 100.44 mm. The default is 47.35 mm.",
            diagram: "width",
            caption: "The size of the base along X.",
            alt: "The base seen from above, with its end arms, its slotted arms and its pads, and its overall width along X marked"),
        Entry(
            label: "Spring sections", section: "Base frame",
            text: "The number of spring sections across the base, from 2 to 4. A section is one working arm of each half, each with its spring and its tab slot, so a jaw has one tab per section. The width of the base follows the count: every working arm keeps its width of 8.75 mm, so the springs, their travel and their strain are the same at every count, and each section adds two arms and their gaps. 2 sections make a base 47.35 mm wide, 3 sections 65.9 mm and 4 sections 85 mm. More sections put more springs side by side, so the base clamps harder in proportion to the count, and the jaws are as wide as the base. The default is 2 sections.",
            diagram: "spring-sections",
            caption: "How many pairs of arms sit across the base.",
            alt: "The base seen from above at 2, 3 and 4 spring sections side by side, with the sections numbered over each base and its width marked below it"),
        Entry(
            label: "Depth", section: "Base frame",
            text: "The overall size of the base along Y, the squeeze axis, from the back of one spine to the other. The arms get longer with the depth while the springs keep their length, and each pad grows by half the change. The page raises the depth when the tab slots need room: each slot keeps the slot wall between it and the tip of its arm, each working arm stays at least 4 mm long and each pad stays longer than its spine, so the base can be deeper than the value set. On a long pad the rear curve keeps 1 mm of core over the other half's arms and springs: the curve runs down over the back of the pad and the crest stays flat in front of it. The relief over the other half's end arm keeps 1 mm of core under the skin as well, so on a long pad it starts further forward and the end arms are shorter. The default of 64.35 mm is the shallowest base that keeps the slot walls at the defaults. The default is 64.35 mm.",
            diagram: "depth",
            caption: "The size of the base along the squeeze axis.",
            alt: "The base seen from above, with its overall depth along the squeeze axis marked"),
        Entry(
            label: "Height", section: "Base frame",
            text: "The thickness of the base plate along Z, in mm: the spines, the arms, the end arms and the springs are this tall, and the tab slots go through it. The pads rise above it and the jaw bars float the Z clearance above it. A taller base is sturdier, makes the jaw tabs longer and makes the springs stiffer in proportion, since their force grows with their height. The rear skin starts at half this height: below it the back of the base is PETG, so the skin's lowest point lies above the core's and the slicer keeps the core and the skin of the base together as one object. The spring grid test prints several base thicknesses side by side, so you can compare. The default is 8 mm.",
            diagram: "height",
            caption: "The thickness of the base plate along Z.",
            alt: "A section across the arms at the middle of the base, with the thickness of the base marked"),
        Entry(
            label: "Arms per half", section: "Base frame",
            text: "The number of working arms on each E-shaped half. The working arms of the two halves interleave across the width between the two end arms, and the gaps between them follow a symmetric pattern of guide gaps and relief gaps. Each working arm carries one spring and one tab slot, so a jaw has one tab per working arm. More arms give more springs, so the base is stiffer, but each arm is narrower and its spring runs are shorter. Each working arm holds its tab slot with 1.2 mm of arm on each side, so the page raises the width when the arms get too narrow: 3 arms per half need 65.9 mm, 4 arms need 83.47 mm and 5 arms need 100.44 mm. The default is 2 arms on each half.",
            diagram: "arms-per-half",
            caption: "How many arms each half has.",
            alt: "The base seen from above, with the working arms of each half numbered and an end arm at each side"),
        Entry(
            label: "Spine thickness", section: "Base frame",
            text: "The thickness along Y of the bar that joins the arms of each half, at the front and the back edge of the base. The pad and its rear skin cover the spine, and the rear curve runs down over its back to the bed. A thicker spine is stiffer and stronger, but it takes depth from the arms: the page makes the base deeper when the spines, the springs and the tab slots no longer fit. The default is 4 mm.",
            diagram: "spine-thickness",
            caption: "The thickness of the bar that joins the arms.",
            alt: "The base seen from above, with the thickness of a spine marked"),
        Entry(
            label: "Guide clearance", section: "Base frame",
            text: "The tight gap between two arms, in mm. Near each end of the base an arm lies between two guide gaps, held between two arms of the other half, which keeps the halves in line along X as they slide. A smaller gap guides more precisely but can bind or fuse if your printer prints wide; a larger one lets the halves wobble. The guides test piece prints this gap, so you can try it first. The default is 0.25 mm.",
            diagram: "guide-clearance",
            caption: "The tight gap on the guiding side of an arm.",
            alt: "A close-up of three arms from above, with the guide gap between two of them marked"),
        Entry(
            label: "Relief clearance", section: "Base frame",
            text: "The wider gap between two arms, in mm: beside each end arm and between the pairs of guide gaps. The guide gaps keep the halves in line, so a relief gap only has to keep two arms from touching: a wider one is more forgiving of a wide print but takes width from the arms. The page keeps it at least 0.2 mm wider than the guide clearance. The default is 0.8 mm.",
            diagram: "relief-clearance",
            caption: "The free gap that keeps an arm from rubbing.",
            alt: "A close-up of three arms from above, with the relief gap between two of them marked"),
        Entry(
            label: "Thumbrest height", section: "Base frame",
            text: "How high the crest of each pad rises, in mm, counted from the top of the arms plus the Z clearance, so at the defaults the crest is 8 + 0.4 + 4 = 12.4 mm above the bed, and it always stands at least the Z clearance plus 3 mm above the arms. The page also keeps it at least the skin thickness plus 1 mm, so the core keeps 1 mm over the other half's arms and springs. On a low crest the rear curve starts nearer the back and the crest runs flat to the pad front, and the relief over the other half's end arm starts further forward, with shorter end arms, so its roof keeps 1 mm of core under the skin. You press the pads to open the jaws. From the crest the rear curve runs down over the spine to the bed, and at the end of the opening travel the front face of each pad stops against the back of the other half's jaw bar, which reaches below the crest. The default is 4 mm.",
            diagram: "thumbrest-height",
            caption: "The crest height above the Z clearance.",
            alt: "A section along a working arm of half A through its pad, with the height of the crest marked"),
        Entry(
            label: "Z clearance", section: "Base frame",
            text: "The vertical gap, in mm, between the arms and the parts that pass over them: each jaw bar floats this far above the arms, so it never rubs the arms of the other half, and each pad bridges over the arm tips and springs of the other half with this gap beneath it. The bridges of the guides test piece have the same gap. A smaller gap holds the halves together more tightly but a sagging bridge may touch an arm; a larger one is looser. It also lengthens the tabs and raises the pads: the crest is the base height plus this gap plus the thumbrest height. The default is 0.4 mm.",
            diagram: "z-clearance",
            caption: "The gap between the arms and the jaw bar.",
            alt: "A section across the arms through the tabs of the jaw of half A, with the gap under the jaw bar marked"),
        Entry(
            label: "End arm width", section: "Base frame",
            text: "The width along X of the two end arms, in mm: half B's at the left edge of the base and half A's at the right edge. An end arm is solid, with no tab slot and no spring, and it covers the side of the outermost spring of the other half, so no spring shows from the side. Its tip is rounded with the rear radius. It is as long as a working arm, unless a long pad or a low crest moves the relief over it forward; then it stops short so that at the full squeeze it stays clear of the relief. The end arms take width from the working arms: the page widens the base when the working arms get too narrow for their tab slots, and keeps an end arm no wider than a working arm, which is 8.75 mm at the defaults. The default is 5 mm.",
            diagram: "end-arm-width",
            caption: "The width of the solid arm at each side.",
            alt: "Half A's end arm at the right edge of the base seen from above, with its width marked"),
        Entry(
            label: "Rear radius", section: "Base frame",
            text: "The radius, in plan, of the rear corners of the base and of the tips of the end arms, in mm. The rear corners are the four outer corners at the backs of the spines, and the rounding runs through the full height of the spine, the pad and its rear skin, so together with the rear curve it gives the back of the holder a rounded shape. Above half the base height, where the skin starts, the skin wraps each rounded corner a skin thickness deep, so the rounded faces are TPU there and PETG below. A tip takes at most half the end arm width, so at the defaults the tips have a radius of 2.5 mm, a full half circle. 0 gives square corners. The default is 4 mm.",
            diagram: "rear-radius",
            caption: "The plan radius of the rear corners and tips.",
            alt: "Two close-ups from above, a rear corner of the base and the tip of an end arm, with their radii marked"),
        Entry(
            label: "Pocket corner radius", section: "Base frame",
            text: "The radius, in plan, of the inside corners where each arm meets its own spine, in mm. Both sides of every working arm and the inner side of each end arm are rounded there, through the height of the arms, wherever the other half's arm and spring run beside them, so the printer never turns a sharp inside corner at an arm root. The rounding reaches across the gap toward the spring of the other half that stands on the spine, so the page keeps it at least 0.1 mm clear of that spring: at most the spring edge margin plus the guide clearance less 0.1 mm, and at most a quarter of the working arm width, which makes 0.65 mm at the defaults. 0 gives square corners. The default is 0.65 mm.",
            diagram: "arm-root-radius",
            caption: "The inside corner radius at each arm root.",
            alt: "A close-up from above of the root of a working arm of half A at its spine, with the rounded inside corner and its radius marked, and the turn of a spring of half B beside it, 0.1 mm clear"),
        Entry(
            label: "Arm tip radius", section: "Base frame",
            text: "The radius, in plan, of the two corners at the tip of every working arm, in mm, through the height of the arm. A spring starts on each arm tip, so the page keeps the radius at most the spring edge margin (0.5 mm at the defaults): the first run of the spring then stands on the flat part of the tip over its whole width, and the spring root fillet at the free end of that run runs into the rounded corner. The end arm tips are rounded with the rear radius instead. 0 gives square corners. The default is 0.5 mm.",
            diagram: "arm-tip-radius",
            caption: "The corner radius at each working arm tip.",
            alt: "A close-up from above of a corner of the tip of a working arm of half A, with the first run of its spring on the tip, the radius of the rounded corner marked and the spring edge margin beside it"),
        // Springs
        Entry(
            label: "Beam lines", section: "Springs",
            text: "The wall of the spring runs, in printed lines. The thickness is the number of lines times the line width set in the Printer section, so 2 lines of 0.42 mm is 0.84 mm. A thicker wall makes a much stiffer spring (the force grows with the cube of the thickness) and strains the material more for the same squeeze. The spring grid test prints different line counts side by side, labelled w1, w2 and w3, so you can compare.",
            diagram: "beam-lines",
            caption: "The wall thickness of a run: a whole number of printed lines.",
            alt: "A serpentine spring run with its wall thickness marked in printed lines"),
        Entry(
            label: "Spring length", section: "Springs",
            text: "How long each spring is at rest: the gap between an arm tip and the opposite spine. A longer spring has room for more folds, so it is softer and can travel further, but it makes the base deeper. The page raises the length when the folds would touch before the full opening travel, and the base depth follows so each tab slot keeps its slot wall.",
            diagram: "spring-length",
            caption: "The length of a spring at rest, from arm tip to opposite spine.",
            alt: "The gap between an arm tip and the opposite spine, marked as the spring length"),
        Entry(
            label: "Folds", section: "Springs",
            text: "The number of straight runs in each serpentine spring. More folds share the squeeze between more bends, so each bend flexes less: the spring is softer and strains less. Fewer folds make a stiffer spring. The page lowers the count when the fold gaps could not close without touching, or when the turns would not fit inside the arm.",
            diagram: "folds",
            caption: "How many runs the spring has; the gaps between them close as the base is squeezed.",
            alt: "A serpentine spring with its runs numbered and one fold gap marked"),
        Entry(
            label: "Spring edge margin", section: "Springs",
            text: "How far the spring runs stop short of the edge of their arm, in mm. The guide gap beside an arm is only a fraction of a millimetre, so a margin keeps the spring clear of the neighbouring arm. A larger margin makes the runs shorter and the spring stiffer; the smallest margin gives the longest, softest runs. At the defaults a working arm is 8.75 mm wide, so the runs span 7.75 mm. The end arms carry no spring.",
            diagram: "spring-edge-margin",
            caption: "How far the runs stop short of the edge of their arm.",
            alt: "A spring run stopping short of the edge of its arm, with the margin marked"),
        Entry(
            label: "Opening travel", section: "Springs",
            text: "How far the jaws can open when you squeeze the base, in mm, counted from the installed position where the jaws touch. It is the gap between the front face of a pad and the back of the other half's jaw bar: after this travel the pad stops against the bar, which also protects the springs from being squeezed too far. More travel opens the jaws wider for thicker sprues but strains the springs more, and the pads get shorter. The default is 5 mm.",
            diagram: "opening-travel",
            caption: "How far the jaws can open from the installed position.",
            alt: "A section along a working arm of half A with both jaws installed, with the gap between the front face of the pad and the other half's jaw bar marked"),
        Entry(
            label: "Spring root fillet", section: "Springs",
            text: "The radius, in plan, of the fillets where each spring joins the base, in mm. The first run of a spring lies along its arm tip and the last run along the opposite spine, and each is blended into that face at both of its ends: at the free end of the run a fillet fills the inside corner between the run and the face, and where the run turns away from the face a fillet fills the narrow wedge under the turn. The fillet under a turn is at most a quarter of the outer radius of the turn, so it stays within the width of the spring (0.58 mm at the defaults, so the full fillet fits there). Beside a rounded arm tip corner the fillet at the free end runs into the rounded corner, and beside a square corner it is at most the spring edge margin. The page keeps the fillet at most the beam thickness and at least 0.1 mm clear of the neighbouring arm: at most the spring edge margin plus the guide clearance less 0.1 mm. 0 leaves the corners square. The default is 0.5 mm.",
            diagram: "spring-root-fillet",
            caption: "Where a spring's end runs meet the base.",
            alt: "Two close-ups from above: the free end of a spring run on the spine of half A, and the turn of a spring of half A leaving its arm tip, each with the radius of its fillet marked"),
        // Rear skin
        Entry(
            label: "Skin thickness", section: "Rear skin",
            text: "The thickness of the soft TPU skin over each pad and the back of its spine, in mm, measured square to the rear curve. The skin runs the full width of the base and covers the rear curve from the crest down to half the base height, and the PETG core under it follows the rear curve offset inward by this thickness. Below the skin the core forms the rear curve down to the bed, so the skin rests on PETG. A thicker skin is softer under the thumb but leaves less core in the pad: the page raises the thumbrest height to at least the skin thickness plus 1 mm, and the rear curve and the end relief keep 1 mm of core under the skin over the other half's arms. Where the rear curve turns more tightly than the skin is thick, the core under it would run back on itself or come within 1 mm of the other half's arms, so the page lowers the skin thickness in 0.1 mm steps until it fits, and raises the thumbrest height in 0.5 mm steps only when even a 0.8 mm skin does not fit: the default pad takes a skin of up to 2.2 mm. The page keeps each skin key shallower than twice the skin thickness, so a thin skin makes the keys shallower: at 0.8 mm a key is at most 1.5 mm deep. The default of 1.7 mm is the thickest skin on the default pad that still takes 2 keys 0.6 mm deep, the shallowest key the page offers. The default is 1.7 mm.",
            diagram: "skin-thickness",
            caption: "The skin thickness, square to the rear curve.",
            alt: "A close-up of a section through the pad of half A, with the thickness of the rear skin marked square to the rear curve"),
        Entry(
            label: "Skin keys", section: "Rear skin",
            text: "The number of dovetail keys that lock the rear skin to the core, spread at equal steps along the parts of the rear curve where every key slot keeps at least 1 mm of core to the lane cut under the pad, to the relief over the other half's end arm, to the start of the skin at half the base height and to the pad front, so the keys skip the stretch of curve over the inner corner of the lane. Each key runs along X, stopping 2 mm short of each side of the base and 1 mm past the rounded rear corners (5 mm at the defaults), and is wider at its inner end than where it leaves the skin, so the skin cannot pull away from the core without breaking a key. More keys hold the skin at more places, but neighbor key slots keep at least 1 mm of core between them, so the page lowers the count when they do not fit: about 3 mm of the 11 mm of curve the skin covers takes keys at the defaults, so at most 2 keys fit. The default is 2 keys.",
            diagram: "skin-keys",
            caption: "How many keys lock the skin to the core.",
            alt: "A section through the pad of half A with its rear skin, with the skin keys numbered along the rear curve"),
        Entry(
            label: "Key depth", section: "Rear skin",
            text: "How far each skin key reaches into the core, in mm, measured square to the rear curve. A key is as wide as its depth where it leaves the skin and 1.4 times as wide at its inner end, so a deeper key holds better but is also wider. The page keeps a key shallower than twice the skin thickness and no deeper than 40 percent of the crest height, and fits fewer keys when deeper keys no longer fit along the curve, making them shallower in 0.05 mm steps when fewer than two would fit: with the default skin a 3 mm key is lowered to 0.6 mm, and then 2 keys fit. The default is 0.6 mm.",
            diagram: "key-depth",
            caption: "How far a key reaches into the core.",
            alt: "A close-up of a section through the pad of half A at one skin key, with the depth of the key marked"),
        // Jaw
        Entry(
            label: "Insert thickness", section: "Jaw",
            text: "The thickness of a jaw along the squeeze axis, in mm: the stiff backbone plus the TPU face layer. A thicker jaw is stiffer and leaves room for thicker tabs, but it moves the tab slots further from the clamp gap and can make the base deeper. A tab is at most as thick as the backbone, which is this thickness less the face layer. The default is 6 mm.",
            diagram: "insert-thickness",
            caption: "The thickness of the jaw, back to face.",
            alt: "A section along a working arm of half A through the two installed jaws, with the thickness of a jaw marked"),
        Entry(
            label: "Preload", section: "Jaw",
            text: "How far the installed jaws push the halves apart, in mm. As printed, the tab slots of the two halves are this much closer together than two jaws need, so the two jaw faces would overlap by the preload: you squeeze the base to seat the second jaw, and when you let go the springs press the faces together with that force at rest. More preload clamps harder but uses up spring travel: the springs must give the opening travel plus the preload. The default is 2 mm.",
            diagram: "preload",
            caption: "How far two jaws overlap at rest.",
            alt: "A section along a working arm of half A as printed, with both jaws drawn where they would sit, overlapping by the preload"),
        Entry(
            label: "Jaw corner radius", section: "Jaw",
            text: "The radius of the two top corners of the jaw bar seen from the front, in mm. The rounding runs through the backbone and the face, and the grooves follow the rounded outline. A rounder corner is gentler on the hand and on the parts around the sprue, but leaves less face at the ends of the jaw. The jaw uses at most the bar height, which is the jaw height less the Z clearance, and 0 gives square corners. The default is 3 mm.",
            diagram: "jaw-corner-radius",
            caption: "The radius of the top corners of the jaw bar.",
            alt: "The top right corner of the jaw of half A seen from the clamp gap, with the radius of the corner marked"),
        Entry(
            label: "Face layer thickness", section: "Jaw",
            text: "The thickness of the soft TPU layer on the clamping face, in mm. A thicker layer is softer and grips an uneven sprue better, but leaves less backbone in the jaw. The page keeps at least 1.5 mm of backbone and keeps each tab no thicker than the backbone, and the grooves always leave at least 0.4 mm of the layer. At the defaults the 6 mm jaw keeps a 3 mm backbone. The default is 3 mm.",
            diagram: "face-layer",
            caption: "The thickness of the TPU layer on the face.",
            alt: "A section through the two installed jaws, with the thickness of the face layer marked"),
        Entry(
            label: "Pad style", section: "Jaw",
            text: "The outline of the raised pads of the clamping face, the blocks of TPU that grip the sprue: Square, Rounded or Circular. Square pads are rectangles of the pad length, as wide as the pad columns make them. Rounded pads are capsules in those rectangles: the corners of each pad are rounded with half its smallest dimension, so a pad as tall as it is wide is a circle, and the pads under the rounded top corners of the jaw are cut to its outline. Circular pads are round pads of the pad diameter, on a square or diamond grid. Rounded pads leave the face more room to give where the grooves cross, square pads have more face to grip with, and circular pads grip at many small, separate points. Every style has the pad rows. Square and Rounded show the pad columns, which fill the jaw from end to end, and the pad length; Circular takes as many columns as fit and shows the pad diameter and the pad arrangement instead. Every style keeps the groove width as the space between the pads and the pad height as the height of the top row of pads, with each lower row 0.2 mm lower, and the jaw height follows from the rows and the pad size: 12 mm for the default Square and Rounded pads, 15.4 mm for the default Circular pads on the square grid and 13.21 mm on the diamond. The default is Square.",
            diagram: "pad-style",
            caption: "The outline of the raised pads of the face.",
            alt: "A few pads of the face seen from the clamp gap, square in one panel, rounded in the next and circular in the third, with the radius of the round end of a rounded pad marked"),
        Entry(
            label: "Pad slope", section: "Jaw",
            text: "How far the walls of each pad lean inward from vertical: 0, 15, 30 or 45 degrees. A sloped pad keeps its outline at its base and narrows toward the face, so its top is the outline inset on every side by its height times the tangent of the slope: at the default pad height of 1 mm, the height of the top row, that is 0.27 mm at 15 degrees, 0.58 mm at 30 degrees and 1 mm at 45 degrees. The lower rows are lower, so their tops are inset less: the second row of the defaults, 0.8 mm high, is inset 0.46 mm at 30 degrees. A sloped pad is stiffer at its root and presses a smaller top into the sprue. The jaw prints on its back with the face up, so a pad that narrows upward never overhangs. The page lowers the slope to the steepest choice that leaves at least 0.4 mm on top of the smallest pad, the smaller of the pad width the pad columns give and the pad length, or the pad diameter for Circular, at the height of the top row, the tallest: pads 2 mm long with a pad height of 1 mm keep at most 30 degrees, and with a pad height of 1.5 mm at most 15 degrees, as round pads of 2 mm do. The pads under the rounded top corners of the jaw are cut to its outline, and a cut pad whose top, at the height of its row, would not hold a circle of 0.4 mm is left out of the face. 0 gives vertical walls. The default is 0°.",
            diagram: "pad-slope",
            caption: "How far the pad walls lean in from vertical.",
            alt: "A section through the edge of a pad and the groove beside it, printed face up, with the wall of each slope choice drawn from the base corner of the pad and labelled with its angle"),
        Entry(
            label: "Pad rows", section: "Jaw",
            text: "The number of rows of pads on the clamping face, from 1 to 6, for every pad style. Square and Rounded pads have the pad columns, which fill the width of the jaw, and Circular pads as many columns as fit across it, the groove width apart, with the pattern centered. The jaw height follows the rows. Square and Rounded pads fill the bar with no margin above or below, so the jaw height is the rows of the pad length, the grooves between them and the Z clearance: 2 rows of pads 4.55 mm long make 4.55 + 2.5 + 4.55 + 0.4 = 12 mm, 1 row makes 8 mm and 3 rows 19.05 mm. Circular pads keep half a groove width above and below them, so 2 rows of the default 5 mm pads make 15.4 mm on the square grid and 13.21 mm on the diamond. The jaw is at least 8 mm high, with the rows centered on the taller bar, and at most 32 mm: the page lowers the rows to the most that fit, so 6 rows of the default Square pads are lowered to 4, a jaw of 26.1 mm. The page also keeps the face at no more than 120 pads by lowering the rows: 20 columns keep 6 rows and 24 columns, the most, keep 5, and round pads of 2 mm 0.4 mm apart make 35 columns on the widest base of 85 mm, which keeps 3 rows. A taller jaw reaches further between the parts on a sprue but levers more on the tabs and on the arms around the slots. The top row, the farthest from the tabs, has the pad height, and each lower row is 0.2 mm lower, at least 0.4 mm: at the defaults 2 rows are 1 mm and 0.8 mm high and 3 rows 1, 0.8 and 0.6 mm. The default is 2 rows.",
            diagram: "pad-rows",
            caption: "How many rows of pads the face has.",
            alt: "The jaw of half A seen from the clamp gap with its pads, with the rows numbered, the number of rows and the jaw height they give"),
        Entry(
            label: "Pad columns", section: "Jaw",
            text: "The number of columns of Square or Rounded pads across the face, from 1 to 24. The columns fill the jaw from end to end, the groove width apart, so the pad width follows from them: the width of the jaw less the grooves, divided by the columns. At the defaults the 47.35 mm jaw takes 6 columns of 5.81 mm pads with five 2.5 mm grooves, and the outer pads reach the ends of the jaw. More columns make narrower pads: a pad is at least 2 mm wide, so the page lowers the columns to the most that keep that width, 11 on the default jaw with 2.5 mm grooves and 19 on the widest base of 85 mm. A wider jaw with the same columns has wider pads. The page also keeps the face at no more than 120 pads by lowering the rows. The pad slope narrows the top of each pad, and its 0.4 mm rule uses the smaller of the pad width and the pad length. The setting only appears for the Square and Rounded styles. The default is 6 columns.",
            diagram: "pad-columns",
            caption: "How many columns of pads fill the face.",
            alt: "The jaw of half A seen from the clamp gap with its pads, with the columns numbered above the jaw, the number of columns and the width of a pad marked below the jaw"),
        Entry(
            label: "Pad length", section: "Jaw",
            text: "The length of each Square or Rounded pad up the face, along the height of the jaw, in mm, from 2 to 20 mm. The pad rows are stacked the groove width apart with no margin above or below, so the pad length and the pad rows set the jaw height: at the defaults 2 rows of 4.55 mm with a 2.5 mm groove fill a bar 11.6 mm high, a jaw of 12 mm with the Z clearance, and 6 mm pads make 14.9 mm. A jaw lower than 8 mm is raised to 8 mm with the rows centered on it, and rows that would make it taller than 32 mm are lowered. The setting only appears for the Square and Rounded styles. The default is 4.55 mm.",
            diagram: "pad-length",
            caption: "The length of one pad up the face.",
            alt: "The right end of the jaw of half A seen from the clamp gap, with the length of a pad up the face marked at the right of the jaw"),
        Entry(
            label: "Pad diameter", section: "Jaw",
            text: "The diameter of each round pad of the Circular pad style, in mm, at its base, from 2 to 12 mm. The pads are spaced apart by the groove width, so neighbour pads have their centers the diameter plus the groove width apart, and as many columns fit across the face as leave at least half a groove width to its ends; the pattern is centered on the face. The bar holds the pad rows with half a groove width above and below them, so the diameter and the pad rows set the jaw height: at the defaults 2 rows of 5 mm pads on the square grid fill a bar 15 mm high, a jaw of 15.4 mm with two rows of 6 pads, and on the diamond a jaw of 13.21 mm with two rows of 4 pads. A larger diameter makes a taller jaw. Smaller pads grip at more points, larger pads are stiffer. The page keeps the diameter small enough for one pad to fit across the jaw: at most the width less the groove width. The pad slope narrows the top of each pad, and its 0.4 mm rule uses this diameter. The setting only appears for the Circular style. The default is 5 mm.",
            diagram: "pad-diameter",
            caption: "The diameter of each round pad.",
            alt: "The jaw of half A seen from the clamp gap with round pads on its face, with the diameter of a pad marked below the jaw and the number of pads"),
        Entry(
            label: "Pad arrangement", section: "Jaw",
            text: "How the round pads of the Circular pad style are placed: Square or Diamond. Square puts them on a square grid along the edges of the face, the diameter plus the groove width apart in rows and columns. Diamond turns that grid 45 degrees: each pad has its nearest neighbours on the diagonals at the same distance, the pads of a row are that distance times the square root of 2 apart, every other row is shifted by half of that, and the rows are that distance divided by the square root of 2 apart. Both give each pad the same share of the face. The diamond rows are closer together, so the same rows make a lower jaw: at the defaults 2 rows make a jaw of 15.4 mm on the square grid and of 13.21 mm on the diamond, a bar 12.81 mm high with two rows of 4 pads, while pads of 3 mm make two diamond rows of 6 and 5. The setting only appears for the Circular style. The default is Square.",
            diagram: "pad-arrangement",
            caption: "How the round pads are placed on the face.",
            alt: "Round pads of the face seen from the clamp gap, on a square grid in one panel and on the same grid turned 45 degrees in the other, with dashed lines between neighbour pads"),
        Entry(
            label: "Groove width", section: "Jaw",
            text: "The space between two neighbour pads of the face, in mm, the same between the columns and between the rows: the grooves are the spaces between the pads. Wider grooves give the face more room to give around the sprue but leave narrower Square and Rounded pads, since the pad columns fill the jaw, and fewer Circular pads across it: at the defaults the 6 pads are 5.81 mm wide, and 6.64 mm with 1.5 mm grooves. They also make the jaw taller, since the bar holds a groove between each two pad rows: at the defaults 2 rows of pads 4.55 mm long with a 2.5 mm groove fill a bar 11.6 mm high. The grooves are as deep as the pads beside them are high, so they get shallower row by row toward the tabs. With Circular pads at least half of it stays between a pad and the edge of the face. The default is 2.5 mm.",
            diagram: "groove-width",
            caption: "The space between two pads.",
            alt: "The top right corner of the face of the jaw of half A seen from the clamp gap, with the width of a groove marked"),
        Entry(
            label: "Pad height", section: "Jaw",
            text: "How high the pads of the top row, the row farthest from the tabs, stand above the base layer of the TPU face, in mm. Each lower row is 0.2 mm lower than the row above it, so the pads nearest the tabs are the shortest: at the defaults the 2 rows are 1 mm and 0.8 mm high, and 3 rows are 1, 0.8 and 0.6 mm. The clamping pressure is highest at the bottom of the jaws, near the tabs, and tips the tops of the jaws outward; the shorter pads at the bottom counter it, so the jaws grip along their whole height. A row is never lower than 0.4 mm unless the top row is, so with 6 rows the fourth, fifth and sixth rows are all 0.4 mm. Taller pads bend further and grip better, but leave less TPU under them. The page keeps at least one printed line of the face layer under the top row, so with a face layer of 1.6 mm and lines of 0.42 mm the pad height is at most 1.18 mm. The default face layer of 3 mm takes the tallest pads of the page, 1.5 mm. The pad slope insets the top of each pad by its height times the tangent of the slope. The default is 1 mm.",
            diagram: "pad-height",
            caption: "The height of the pads of each row.",
            alt: "A section up the face of the jaw of half A from the side, with the pads of three rows stepping down toward the tabs and the height of each row marked"),
        Entry(
            label: "Jaw code", section: "Jaw",
            text: "Whether a short code of the pad settings of the jaw is engraved into its back face, so jaws of different settings can be told apart and the two jaws of one configuration paired. The code has four fields in this order with nothing between them: the pad style (S Square, R Rounded, C Circular on the square grid, D Circular on the diamond), the grid (the pad columns and rows, or the pad diameter in mm and the rows), H and the pad height of the top row in tenths of a mm, and S and the pad slope in degrees. The default jaw is S6x2H10S0: Square, 6 columns and 2 rows, 1 mm pads and no slope. The code is inset 0.6 mm into the back face, the face that lies on the bed when the jaw prints, so it is in the first layers of the print, and it is made smaller or left out when it does not fit the jaw. Turning it off leaves the back face plain. The setting applies to the Jaw and to the jaws of the Assembly preview. The default is on."),
        Entry(
            label: "Pad height step", section: "Jaw",
            text: "How much lower each row of pads is than the row above it, in mm, from 0 to 0.5 mm in steps of 0.05 mm. The top row, the farthest from the tabs, has the pad height, and each row below it is one step lower, but never lower than 0.4 mm unless the top row is: at the defaults 2 rows are 1 mm and 0.8 mm high and 3 rows 1, 0.8 and 0.6 mm. The clamping pressure is highest at the bottom of the jaws and tips their tops outward; the shorter pads at the bottom counter it. 0 gives every row the pad height. The setting only appears on the development page, and the release page keeps it at its default. The default is 0.2 mm."),
        // Jaw connection
        Entry(
            label: "Tab thickness", section: "Jaw connection",
            text: "The thickness of each tab along Y, the squeeze axis, in mm. The back face of a tab is flush with the back of the jaw, so the tabs lie on the bed when the jaw prints on its back, and each tab slot is this thickness plus the slot clearance long. A thicker tab is stiffer and holds the jaw upright more firmly. A tab is at most as thick as the backbone, the jaw thickness less the face layer, so the page lowers a thicker one: at the defaults that is 3 mm, and the tab is as thick as the backbone. The default is 3 mm.",
            diagram: "tab-thickness",
            caption: "A tab's thickness along the squeeze axis.",
            alt: "A section from above through a tab of the jaw of half A in its slot, with the thickness of the tab marked"),
        Entry(
            label: "Tab width", section: "Jaw connection",
            text: "The width of each tab along X, in mm. Each working arm has one tab slot, the tab width plus the slot clearance wide and centered in the arm, and the page keeps at least 1.2 mm of arm on each side of it: at the defaults a working arm is 8.75 mm wide, so a 6 mm tab in its 6.35 mm slot leaves 1.2 mm on each side, the least the page allows. A wider tab is stronger and steadier but needs wider arms, so the page widens the base, to 55.35 mm for an 8 mm tab, and past the widest base of 160 mm it narrows the tab instead. The default is 6 mm.",
            diagram: "tab-width",
            caption: "The width of a tab along X.",
            alt: "A section from above through a tab of the jaw of half A in its slot, with the width of the tab marked"),
        Entry(
            label: "Tab recess", section: "Jaw connection",
            text: "How far the end of each tab stays above the bottom of the arms, in mm. The tabs reach down from the jaw bar through their slots and stop this far short of the bed, so they never stick out below the base and cannot catch on the table: 0 makes the tab ends flush with the arm bottom, and a tab never ends below it. A larger recess makes the tabs shorter: the bar starts at the base height plus the Z clearance, so at the defaults a tab is 8.4 - 0.4 = 8 mm long. The default is 0.4 mm.",
            diagram: "tab-recess",
            caption: "How far the tab end stays above the bed.",
            alt: "A section along a working arm of half A through the tab in its slot, with the gap between the tab end and the bed marked"),
        Entry(
            label: "Slot clearance", section: "Jaw connection",
            text: "The play between a tab and its slot, in mm: each tab slot is the tab width plus this clearance wide and the tab thickness plus this clearance long, so a seated tab has half the clearance free on each side. The page accepts 0.05 to 0.6 mm. The tabs are plain blocks with nothing on their faces or edges, so the jaw slides in and out by hand. It does not need to fit tightly: the squeeze acts along Y, across the tab, and presses each tab against its slot wall, so even a loose jaw stays seated while the holder is in use. A larger clearance suits a printer that prints holes small; a smaller one makes the jaw rock less when the holder is open. To find the clearance for your printer, print the Test: slot sweep plate, one row of holes of several clearances, and the plain test jaw of the Test: jaw tab, and set this to the value of the hole the jaw slides into by hand and holds without rattling. The default is 0.35 mm.",
            diagram: "slot-clearance",
            caption: "The play between a tab and its slot.",
            alt: "A close-up from above of a corner of a tab in its slot, with the gap on each side marked"),
        Entry(
            label: "Slot wall", section: "Jaw connection",
            text: "The least arm material between a tab slot and the tip of its arm, along Y, in mm. The slots sit where the jaws need them, so the page makes the base deeper when the wall would be thinner: the defaults need a depth of 64.35 mm, which is the default depth, so at the defaults the wall is 3 mm. A thicker wall makes the arm stronger around the slot, where the jaw levers on it when it clamps; a thinner one lets the base be shallower. The default is 3 mm.",
            diagram: "slot-wall",
            caption: "The arm left between the slot and the tip.",
            alt: "A section along a working arm of half A as printed, with the arm between the tab slot and the arm tip marked"),
        // Label connection
        Entry(
            label: "Label slots", section: "Label connection",
            text: "Whether each spine of the base has three label slots, for the sprue labels that tell the runners in the holders apart. A label slot is a dovetail groove cut straight down into the rear curve. The three slots of a spine are 16 mm apart and centered on the width of the base, on every base size, so the labels keep the same spacing and one label fits every slot of either half; half B has the same slots, turned with the half. A groove stands on a 1 mm step of PETG at its bottom and is open at the top: a label drops in from above, slides down until its tail stands on the step and clicks into a shallow dimple in each side of the groove. Around each slot a strip of PETG 9 mm wide reaches out to the rear curve, from the start of the skin up to the point of the curve over the inner face of the spine, so the walls of the groove are PETG; the TPU skin is cut away there, and the skin keys end at the strips. The base keeps its size, and a seated label stands out behind its half by 5.4 mm at its lowest edge. The page leaves the slots out, and the Base description says why, when they do not fit the base: when it is narrower than the 46 mm the three label plates span, when the outer slots would reach into the rounded rear corners, when the spine is thinner than 4 mm, when the rear curve is too low for a tail 6 mm long or the crest too low for a plate that holds an 11 mm character, or when the curve leaves no room for the strip. At every spring section count of the release page they fit. Off gives the base without slots. The setting applies to the Base and to the base in the Assembly preview. The default is on."),
        Entry(
            label: "Label clearance", section: "Label connection",
            text: "The play between the tail of a label and its slot, in mm. A label has a fixed size, so one label fits every base: the groove is the tail grown by half this clearance on every face, its floor and its two flanks, and the dimples in the flanks are the bumps on the tail grown by half of it. A smaller clearance gives a firmer click: at 0.25 mm the bumps press 0.143 mm into each side of the groove while the label slides down, and from about 0.51 mm they do not touch, so the label is held by friction alone. The groove floor keeps at least 1 mm of PETG to the other half's arms and springs at every clearance. It is a setting of its own, apart from the Slot clearance of the jaw tabs, since a dovetail that slides along its length fits differently from a tab dropped into a hole. To find the clearance for your printer, print the Test: label slots piece and set this to the clearance of the slot the test label presses into by hand with a click and holds without rattling. The setting only appears while Label slots is on. The default is 0.25 mm."),
        // Printer
        Entry(
            label: "Nozzle size", section: "Printer",
            text: "The diameter of your printer's nozzle: 0.2, 0.4, 0.6 or 0.8 mm. The page uses it for one thing, the automatic line width, which is 1.05 times the nozzle diameter (0.42 mm for a 0.4 mm nozzle). That line width turns a number of printed lines into a wall thickness for the springs and for the spring grid, so the same number of lines gives a thicker wall with a bigger nozzle. It changes nothing when you set the line width yourself. The default is 0.4 mm."),
        Entry(
            label: "Line width", section: "Printer",
            text: "The width of one printed line of a spring wall, in mm. With 0 it is automatic: 1.05 times the nozzle diameter, which is 0.42 mm for a 0.4 mm nozzle (0.21, 0.63 and 0.84 mm for the other nozzles). Any other value is used as it is, at least 0.2 mm and at most 1.2 mm. Set it to the wall line width of your slicer if that differs, so that a spring wall of n lines prints as n whole lines. A spring wall is the number of lines times this width, in the Springs section and in the spring grid. The default is 0, which is automatic."),
        // Colors
        Entry(
            label: "Core color", section: "Colors",
            text: "The color of the PETG core of the base in the preview and in the downloaded 3MF, where the core is a named part so your slicer can give it its own filament. It also colors the PETG test pieces, the spring grid and the plate of the slot sweep. With Multi-material off it colors the whole base, skin included, as one part, and it then also colors the raised labels of the slot sweep plate. The color does not change the geometry. The default is blue (#3A7CA5)."),
        Entry(
            label: "Skin color", section: "Colors",
            text: "The color of the TPU rear skin in the preview and in the downloaded 3MF, where the skin is a named part so your slicer can give it its own filament. It also colors the skin in the Assembly preview and on the rear skin test piece. With Multi-material off the base is one part in the core color, so the Base and the Assembly preview do not use this color. The color does not change the geometry. The default is dark grey (#2E2E33)."),
        Entry(
            label: "Backbone color", section: "Colors",
            text: "The color of the stiff backbone of a jaw in the preview and in the downloaded 3MF, where the backbone is a named part so your slicer can give it its own filament. It also colors the backbones in the Assembly preview, the test jaw of the slot sweep and, with Multi-material on, the raised labels of the slot sweep plate. On the Labels tab it colors the label plates, and with Multi-material off the whole labels, text included. With Multi-material off it colors the whole jaw, face included, as one part. The color does not change the geometry. The default is light grey (#E8E8E8)."),
        Entry(
            label: "Face color", section: "Colors",
            text: "The color of the soft TPU face of a jaw in the preview and in the downloaded 3MF, where the face is a named part so your slicer can give it its own filament. It also colors the faces in the Assembly preview and, with Multi-material on, the label text on the Labels tab. With Multi-material off the jaw is one part in the backbone color, so this color is unused. The color does not change the geometry. The default is red (#D1495B)."),
        // Output
        Entry(
            label: "Multi-material", section: "Output",
            text: "Whether the Base, the Jaw and the slot sweep plate come in two materials. On, the downloaded 3MF of the Base has two named parts, the PETG core and the TPU rear skin, and the Jaw has two, the PLA backbone and the TPU face, so your slicer can give each part its own filament. Off, each keeps the same shape as one solid part for a single filament: the Base is one part named Base in the core color and the Jaw one part named Jaw in the backbone color, so the skin color and the face color are unused. The Assembly preview follows the switch with the parts Base and Jaws. On the Test: slot sweep tab the plate has two parts with the switch on, Slot plate in the core color and Slot labels, the raised label text, in the backbone color, so the labels can be printed in another filament; off, the labels are fused into one part named Slot plate in the core color. On the Test: label slots tab the switch on gives four parts: Label slot core, the PETG section, in the core color, Label slot text, its raised clearance labels, in the backbone color, Test label in the backbone color and Test label text, the fill of its inset text, in the face color; off, the section and its labels are one part, Label slot section, in the core color, and the Test label is one part in the backbone color with its text cavities open. On the Labels tab the switch on gives two parts: Labels for the Letters and Numbers sets, or Label for one Character or Label plate, the plates in the backbone color, and Label text, the text in the face color; both lie on the bed, so keep them together as one object in the slicer. Off, the labels are one part, Labels or Label, in the backbone color, with the inset text cut open. The Test: jaw tab is one part either way. The default is on."),
        // Test spring grid
        Entry(
            label: "Label font weight", section: "Test spring grid",
            text: "The weight of the Orbitron lettering of the labels on the spring grid: Regular, Medium, SemiBold, Bold, ExtraBold or Black. The labels are raised 0.6 mm and name the sample, w1, w2 and w3 for the spring wall and t4.0 for the base thickness. Heavier weights have thicker letter lines, which print more reliably at this small size. The setting only appears on the spring grid tab. The default is Bold."),
        Entry(
            label: "Spring thickness minimum", section: "Test spring grid",
            text: "The fewest printed lines in a spring wall of the grid, from 1 to 8. The grid has one column for each line count from this minimum to the maximum. A column is labelled w and its line count, so w1 is a wall of one line, w2 of two lines and w3 of three lines. The wall thickness is the line count times the line width of the Printer section, which is 0.42 mm, 0.84 mm and 1.26 mm for w1 to w3 at the defaults. The maximum is raised to at least the minimum, and the counts are lowered when the thickest wall would not fit in its arm with 1 mm to spare. The setting only appears on the spring grid tab. The default is 1 line."),
        Entry(
            label: "Spring thickness maximum", section: "Test spring grid",
            text: "The most printed lines in a spring wall of the grid, from 1 to 8. The grid has one column for each line count from the minimum to this maximum, labelled w and its line count, so a maximum of 3 gives the columns w1, w2 and w3. More columns make a wider grid and a longer print. The page lowers the maximum, and if needed the minimum, when the thickest wall would not fit in its arm with 1 mm to spare. The setting only appears on the spring grid tab. The default is 3 lines."),
        Entry(
            label: "Base thickness start", section: "Test spring grid",
            text: "The base thickness of the first row of the grid, from 4 to 15 mm, the same range as the base height. Each row has one thickness, which is the height of its blocks and its springs, so a thicker row makes stiffer springs. The label t and the thickness with one decimal, such as t4.0, is raised on the upper block of each sample. The end thickness is raised to at least the start. The setting only appears on the spring grid tab. The default is 4 mm."),
        Entry(
            label: "Base thickness end", section: "Test spring grid",
            text: "The base thickness of the last row of the grid, from 4 to 15 mm. The rows step evenly from the start thickness to this one, and each row is labelled t and its thickness with one decimal, such as t8.0. The page raises it to at least the start thickness, and with equal values the grid has a single row. The setting only appears on the spring grid tab. The default is 8 mm."),
        Entry(
            label: "Base thickness variations", section: "Test spring grid",
            text: "How many rows of different base thickness the grid has, from 1 to 6, spaced evenly from the start to the end thickness: 3 rows at the defaults are t4.0, t6.0 and t8.0. Each thickness is rounded to 0.1 mm, as its label shows it, so a small range with many variations gives fewer rows. One variation gives a single row at the start thickness. The setting only appears on the spring grid tab. The default is 3."),
        // Assembly preview
        Entry(
            label: "Assembly opening", section: "Assembly preview",
            text: "How far the Assembly preview is squeezed open, in percent of the opening travel. At 0 the jaws sit in their installed state and at 100 they are open by the full opening travel, so at the default travel of 5 mm, 50 percent shows the jaws open by 2.5 mm. The assembly is a preview and not a part to print, and this setting changes nothing in the printed parts. It only appears on the Assembly tab. The default is 50 percent."),
        // Labels
        Entry(
            label: "Label type", section: "Labels",
            text: "What the Labels tab makes: the sprue labels that slide into the label slots of the base, to tell the runners in the holders apart. Letters is a set of 26 labels, A to Z, on one bed of 6 columns by 5 rows, 99 x 80.7 mm. Numbers is a set of 10 labels, 0 to 9, on 4 columns by 3 rows, 65 x 47.2 mm. Character is one label of the character you type, and Label one plate for a text of up to 16 characters, with one, two or three tails for neighbor slots, as wide as its text needs. A label is 14 mm wide, its face 13.74 mm tall (13.16 mm raised), and its capitals 11 mm tall in Orbitron; on a bed the labels lie 3 mm apart. Every label fits every slot of every base, on either half. A label prints face down with no supports; drop its tail into a slot from above and push it down until it clicks. The default is Letters."),
        Entry(
            label: "Label font", section: "Labels",
            text: "The font of the label text, all in Bold: Orbitron, Noto Sans, Inter or Liberation Mono. Each font has one text size for all its labels, set so that its tallest capital fits the face: capitals 11 mm tall in Orbitron, 10.71 mm in Inter, 8.97 mm in Noto Sans and 8.93 mm in Liberation Mono, inset, where a J or a Q reaches below the baseline; the model description says so. The Letters and Numbers plates and beds do not change with the font. Orbitron has wide, geometric capitals and the Latin letters only. Noto Sans has the most characters: Latin with its accents, Greek and Cyrillic, and a serifed I that reads apart from l and 1. Inter has Latin, Greek and Cyrillic and arrows. Liberation Mono has Latin, Greek and Cyrillic and gives every character the same width, so its labels of the same length are the same width. A character the font does not have is left out of a Label text and gives a blank Character label; the model description names it. The font applies to the labels of this tab only: the jaw code and the test pieces stay in Orbitron. The default is Orbitron."),
        Entry(
            label: "Character", section: "Labels",
            text: "The character of a Character label: any one character of the Label font, set at the text size of the font (capitals 11 mm tall in Orbitron), so lowercase letters, digits and punctuation keep their natural proportions. A character wider than 12 mm at that height is narrowed to 12 mm, so every label keeps its height, and a character still taller than the face allows at that size, such as j, g, $ or an accented capital, is scaled down uniformly so the whole glyph fits the face; the model description says so. Spaces around the character are left out, and only the first character is used. An empty field or a space gives a blank plate with no text, to close an empty slot, and so does a character the font does not have. The model description says when it changes what you typed. The setting only appears for the Character type. The default is A."),
        Entry(
            label: "Label text", section: "Labels",
            text: "The text of a Label plate, 1 to 16 characters of the Label font, or 1 to 32 with Word wrap on, set at the text size of the font (capitals 11 mm tall in Orbitron); the widths below are at that size. A text of one character gets one tail on a plate 14 mm wide and is narrowed like a Character label. A longer text has as many tails as it needs, at the 16 mm pitch of the label slots: a text up to 12 mm wide gets one tail on a plate 14 mm wide, up to 28 mm two tails on 30 mm, for two neighbor slots (the left and the middle one or the middle and the right one), and up to 44 mm three tails on 46 mm, for the three slots of a spine. A text wider than 44 mm keeps its size: its plate grows to the text and 1 mm on each side, centered on its three tails, so a long label reaches past the outer slots and overhangs the base, which only its tails touch. A plate is at most 250 mm wide, so it prints on a 256 mm bed, and a text wider than that holds is narrowed along X only, its capitals keeping their height. A text still taller than the face allows at that size, with a j, g or $, is scaled down to fit it; the model description says so. With Word wrap on, a text wider than 44 mm on one line is set on two lines instead, split at the space nearest its middle, with smaller capitals, and its tails and plate follow its longer line. Spaces at both ends and characters the font does not have are left out, only the first 16 characters are used, or the first 32 with Word wrap on, and an empty text gives one blank plate 14 mm wide. The setting only appears for the Label type. The default is A1."),
        Entry(
            label: "Word wrap", section: "Labels",
            text: "Whether a Label text wider than its three tails hold on one line, 44 mm, goes on two lines, split at the space nearest its middle, with capitals 5.36 mm tall in Orbitron, inset, so both lines fit the face; on, a Label text has up to 32 characters instead of 16. It only appears for the Label type. The default is off."),
        Entry(
            label: "Text style", section: "Labels",
            text: "How the text stands on the face of a label: Inset or Raised. Inset cuts the text into the face; with Multi-material on the text is a second part, Label text, that fills the cut flush with the face, and with it off the cut stays open. Raised stands the text 0.6 mm on a hull 0.4 mm high, the convex outline of the text, inside a border 0.8 mm wide as tall as both, so the border reaches the bed with the text and the plate between them prints as a short bridge. Both print face down, so the face takes the finish of the print plate. Every form ends 0.3 mm under the crest at its top edge: the raised plate is 0.58 mm shorter at its top edge than the inset plate, 13.16 mm instead of 13.74 mm, and its text keeps its size, centered on the face. Where a corner of a character 12 mm wide reaches a rounded inner corner of the border, the border gives way to the text. The default is Inset."),
        Entry(
            label: "Inset depth", section: "Labels",
            text: "How deep the inset text is cut into the face of a label, in mm, from 0.4 to 1 mm in steps of 0.1 mm. With Multi-material on the text fill is this deep, so a label has both filaments only in its first layers; with it off the cut stays open and its ceilings bridge the lines of the letters, about 2 mm wide. The plate is 1.6 mm at its thinnest, so the deepest cut leaves 0.6 mm of plate behind the text there. The setting only appears for the Inset style. The default is 0.8 mm."),
        Entry(
            label: "Raised height", section: "Labels",
            text: "How far the raised text stands on its hull, in mm, from 0.4 to 1.2 mm in steps of 0.1 mm. The text stands on a hull 0.4 mm high inside a border as tall as both, so the face of the text and the border lie on the bed. The relief, the hull and the text together, shortens the plate at its top edge by the relief times the tangent of 30 degrees, so the label still ends 0.3 mm under the crest. Above 0.8 mm the page lowers the character height a little so the text keeps 0.2 mm from the border, to 10.81 mm at 1.2 mm, and the model description says so. The setting only appears for the Raised style. The default is 0.6 mm."),
        Entry(
            label: "Hull height", section: "Labels",
            text: "How high the hull under the raised text is, in mm, from 0.2 to 0.8 mm in steps of 0.1 mm. The hull is the convex outline of the whole text, under the text, so in print it bridges the open spaces inside the letters, 6 to 7 mm in a G, and the plate goes on top of it. The border is as tall as the hull and the text together. Like the raised height, the hull shortens the plate at its top edge by its height times the tangent of 30 degrees. The setting only appears for the Raised style. The default is 0.4 mm."),
        Entry(
            label: "Border width", section: "Labels",
            text: "How wide the border of the raised form is, in mm, from 0.4 to 1.2 mm in steps of 0.1 mm. The border is the rim of the plate, as tall as the hull and the text, so it reaches the bed with the text and the plate between the border and the hull prints as a short bridge instead of a flat overhang. The text keeps 1 mm from the edge of the plate, or the border width and 0.2 mm when that is more, so a border wider than 0.8 mm narrows a wide character and lowers the character height. The setting only appears for the Raised style. The default is 0.8 mm."),
        Entry(
            label: "Character height", section: "Labels",
            text: "The height of the capital letters of the label text, in mm, from 6 to 11 mm in steps of 0.5 mm; lowercase letters, digits and punctuation keep their proportions to it. A font whose J or Q reaches below the baseline draws all its labels smaller by one factor, so that letter fits the face. The page keeps the text 1 mm from the top and the bottom of the face, or for the raised form the border width and 0.2 mm when that is more, so it lowers the height on a low crest, with a tall raised text or with a wide border. The default is 11 mm."),
        // Test slot sweep
        Entry(
            label: "Slot sweep start", section: "Test slot sweep",
            text: "The smallest slot clearance of the slot sweep, in mm, from 0.05 to 0.6 mm. The slot sweep is one plate as high as the base with one row of through holes, each a tab slot of the real size: like the Slot clearance, the clearance of a hole is added to both the tab width and the tab thickness, so the hole is the tab width plus its clearance wide and the tab thickness plus its clearance long. The first hole, at the left, has this clearance, and each hole is labelled with its clearance behind it, such as 0.35, in raised text that is a part of its own with Multi-material on. With the defaults there is one row of 7 holes from 0.20 to 0.50 mm in 0.05 mm steps. The plate prints alone: the Test: jaw tab provides the plain test jaw, a 20 mm wide section of the jaw backbone with one tab of the real size. The setting only appears on the slot sweep tab. The default is 0.2 mm."),
        Entry(
            label: "Slot sweep step", section: "Test slot sweep",
            text: "How much the clearance grows from one hole of the slot sweep to the next, in mm, from 0.02 to 0.2 mm. Hole i, counted from 0 at the left, has the start clearance plus i steps, so with the defaults the holes are labelled 0.20, 0.25, 0.30, 0.35, 0.40, 0.45 and 0.50. The default holes stay within the Slot clearance range of 0.05 to 0.6 mm; a larger start or step takes the last holes past the largest Slot clearance of 0.6 mm, to show where the fit gets loose. The setting only appears on the slot sweep tab. The default is 0.05 mm."),
        Entry(
            label: "Slot sweep holes", section: "Test slot sweep",
            text: "How many holes the slot sweep has, from 1 to 12, in one row from left to right. Push the plain test jaw, tab first, into the holes: the best hole is the one the Test: jaw tab's jaw slides into by hand and holds without rattling; set Slot clearance to that hole's value, the number on its label. The default Slot clearance of 0.35 mm is the fourth hole of the default sweep. The setting only appears on the slot sweep tab. The default is 7 holes."),
        // Test label slots
        Entry(
            label: "Label slot sweep start", section: "Test label slots",
            text: "The smallest clearance of the label slot test piece, in mm, from 0.05 to 0.6 mm. The piece is a section of the rear of a spine in PETG, the rear curve over the crest, with one row of label slots 12 mm apart: each is the dovetail groove of a sprue label, the fixed tail of a label grown by half its clearance on every face, with its detent dimples. The first slot, at the left, has this clearance, and each slot is labelled with its clearance in raised text on the crest, such as 0.35, a part of its own with Multi-material on. With the defaults there are 7 slots from 0.20 to 0.50 mm in 0.05 mm steps. One test label, a G, prints face down beside the section. The setting only appears on the label slot test tab. The default is 0.2 mm."),
        Entry(
            label: "Label slot sweep step", section: "Test label slots",
            text: "How much the clearance grows from one label slot of the test piece to the next, in mm, from 0.02 to 0.2 mm. Slot i, counted from 0 at the left, has the start clearance plus i steps, so with the defaults the slots are labelled 0.20, 0.25, 0.30, 0.35, 0.40, 0.45 and 0.50. A larger start or step takes the last slots past 0.6 mm, to show where the fit gets loose; the slots stay 12 mm apart unless a groove gets so wide that the walls between them would be thinner than 2.5 mm. The setting only appears on the label slot test tab. The default is 0.05 mm."),
        Entry(
            label: "Label slot sweep slots", section: "Test label slots",
            text: "How many label slots the test piece has, from 1 to 12, in one row from left to right. The piece is 12 mm long per slot plus 6 mm at each end, 96 mm with the default 7 slots. Drop the tail of the test label into the open top of each slot and push it down: the best slot is the one the label presses into by hand with a click of the detent and holds without rattling; note the clearance on its label. The setting only appears on the label slot test tab. The default is 7 slots."),
    ]

    /// The help for the parameter with this label, or nil when there is none. The image is the
    /// diagram's resource file name, or nil for a text-only entry; the page finds it in the package
    /// resources by that name.
    public static func help(for label: String) -> ParameterHelp? {
        guard let entry = entries.first(where: { $0.label == label }) else { return nil }
        return ParameterHelp(text: entry.text, image: entry.file, alt: entry.alt)
    }

    /// The file in the package resources of this module, or nil when it is not there.
    static func resourceURL(of file: String) -> URL? {
        let name = (file as NSString).deletingPathExtension
        let ext = (file as NSString).pathExtension
        return SprueHolderResources.url(forResource: name, withExtension: ext)
    }
}
