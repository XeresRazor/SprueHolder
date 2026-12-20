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
            text: "The size of the base along X: a wider base has wider arms and softer springs, and the page widens it when the tab slots need room. The default is 47.35 mm.",
            diagram: "width",
            caption: "The size of the base along X.",
            alt: "The base seen from above, with its end arms, its slotted arms and its pads, and its overall width along X marked"),
        Entry(
            label: "Spring sections", section: "Base frame",
            text: "How many spring sections sit across the base, from 2 to 4: each adds a spring to each half, so the base gets wider and clamps harder. The default is 2 sections.",
            diagram: "spring-sections",
            caption: "How many pairs of arms sit across the base.",
            alt: "The base seen from above at 2, 3 and 4 spring sections side by side, with the sections numbered over each base and its width marked below it"),
        Entry(
            label: "Depth", section: "Base frame",
            text: "The size of the base along the squeeze axis; the page makes it deeper when the springs and tab slots need room. The default is 64.35 mm.",
            diagram: "depth",
            caption: "The size of the base along the squeeze axis.",
            alt: "The base seen from above, with its overall depth along the squeeze axis marked"),
        Entry(
            label: "Height", section: "Base frame",
            text: "The thickness of the base plate: a taller base is sturdier, with longer tabs and stiffer springs. The default is 8 mm.",
            diagram: "height",
            caption: "The thickness of the base plate along Z.",
            alt: "A section across the arms at the middle of the base, with the thickness of the base marked"),
        Entry(
            label: "Arms per half", section: "Base frame",
            text: "The working arms on each half, each with one spring and one tab slot: more arms make a stiffer, wider base. The default is 2 arms on each half.",
            diagram: "arms-per-half",
            caption: "How many arms each half has.",
            alt: "The base seen from above, with the working arms of each half numbered and an end arm at each side"),
        Entry(
            label: "Spine thickness", section: "Base frame",
            text: "The thickness of the bar that joins the arms of each half: a thicker spine is stronger but can make the base deeper. The default is 4 mm.",
            diagram: "spine-thickness",
            caption: "The thickness of the bar that joins the arms.",
            alt: "The base seen from above, with the thickness of a spine marked"),
        Entry(
            label: "Guide clearance", section: "Base frame",
            text: "The tight gap that keeps the halves in line as they slide: too small can bind, too large wobbles. The default is 0.25 mm.",
            diagram: "guide-clearance",
            caption: "The tight gap on the guiding side of an arm.",
            alt: "A close-up of three arms from above, with the guide gap between two of them marked"),
        Entry(
            label: "Relief clearance", section: "Base frame",
            text: "The wider gap that keeps neighbouring arms from rubbing, at least 0.2 mm wider than the guide clearance. The default is 0.8 mm.",
            diagram: "relief-clearance",
            caption: "The free gap that keeps an arm from rubbing.",
            alt: "A close-up of three arms from above, with the relief gap between two of them marked"),
        Entry(
            label: "Thumbrest height", section: "Base frame",
            text: "How high each thumb pad, where you press to open the jaws, rises above the arms. The default is 4 mm.",
            diagram: "thumbrest-height",
            caption: "The crest height above the Z clearance.",
            alt: "A section along a working arm of half A through its pad, with the height of the crest marked"),
        Entry(
            label: "Z clearance", section: "Base frame",
            text: "The vertical gap under the jaw bars and pads where they pass over the other half: smaller holds tighter, larger is looser. The default is 0.4 mm.",
            diagram: "z-clearance",
            caption: "The gap between the arms and the jaw bar.",
            alt: "A section across the arms through the tabs of the jaw of half A, with the gap under the jaw bar marked"),
        Entry(
            label: "End arm width", section: "Base frame",
            text: "The width of the solid arm at each side of the base, which hides the outer springs. The default is 5 mm.",
            diagram: "end-arm-width",
            caption: "The width of the solid arm at each side.",
            alt: "Half A's end arm at the right edge of the base seen from above, with its width marked"),
        Entry(
            label: "Rear radius", section: "Base frame",
            text: "The rounding of the rear corners of the base and the end arm tips; 0 gives square corners. The default is 4 mm.",
            diagram: "rear-radius",
            caption: "The plan radius of the rear corners and tips.",
            alt: "Two close-ups from above, a rear corner of the base and the tip of an end arm, with their radii marked"),
        Entry(
            label: "Pocket corner radius", section: "Base frame",
            text: "The rounding of the inside corner where each arm meets its spine; 0 gives square corners. The default is 0.65 mm.",
            diagram: "arm-root-radius",
            caption: "The inside corner radius at each arm root.",
            alt: "A close-up from above of the root of a working arm of half A at its spine, with the rounded inside corner and its radius marked, and the turn of a spring of half B beside it, 0.1 mm clear"),
        Entry(
            label: "Arm tip radius", section: "Base frame",
            text: "The rounding of the corners at each working arm tip, at most the spring edge margin; 0 gives square corners. The default is 0.5 mm.",
            diagram: "arm-tip-radius",
            caption: "The corner radius at each working arm tip.",
            alt: "A close-up from above of a corner of the tip of a working arm of half A, with the first run of its spring on the tip, the radius of the rounded corner marked and the spring edge margin beside it"),
        // Springs
        Entry(
            label: "Beam lines", section: "Springs",
            text: "The wall thickness of each spring run, in printed lines of the Printer line width. More lines make a much stiffer spring: compare them with the spring grid test.",
            diagram: "beam-lines",
            caption: "The wall thickness of a run: a whole number of printed lines.",
            alt: "A serpentine spring run with its wall thickness marked in printed lines"),
        Entry(
            label: "Spring length", section: "Springs",
            text: "How long each spring is at rest, from an arm tip to the opposite spine. A longer spring is softer and travels further but makes the base deeper.",
            diagram: "spring-length",
            caption: "The length of a spring at rest, from arm tip to opposite spine.",
            alt: "The gap between an arm tip and the opposite spine, marked as the spring length"),
        Entry(
            label: "Folds", section: "Springs",
            text: "The number of straight runs in each spring. More folds make a softer spring that strains less; fewer make it stiffer.",
            diagram: "folds",
            caption: "How many runs the spring has; the gaps between them close as the base is squeezed.",
            alt: "A serpentine spring with its runs numbered and one fold gap marked"),
        Entry(
            label: "Spring edge margin", section: "Springs",
            text: "How far the spring runs stop short of the edge of their arm, in mm. A larger margin keeps the spring clear of the next arm but makes it stiffer.",
            diagram: "spring-edge-margin",
            caption: "How far the runs stop short of the edge of their arm.",
            alt: "A spring run stopping short of the edge of its arm, with the margin marked"),
        Entry(
            label: "Opening travel", section: "Springs",
            text: "How far the jaws open when you squeeze the base: more travel fits thicker sprues but strains the springs more. The default is 5 mm.",
            diagram: "opening-travel",
            caption: "How far the jaws can open from the installed position.",
            alt: "A section along a working arm of half A with both jaws installed, with the gap between the front face of the pad and the other half's jaw bar marked"),
        Entry(
            label: "Spring root fillet", section: "Springs",
            text: "The radius of the fillets where each spring meets the base, which spread the strain at its ends; 0 leaves square corners. The default is 0.5 mm.",
            diagram: "spring-root-fillet",
            caption: "Where a spring's end runs meet the base.",
            alt: "Two close-ups from above: the free end of a spring run on the spine of half A, and the turn of a spring of half A leaving its arm tip, each with the radius of its fillet marked"),
        // Rear skin
        Entry(
            label: "Skin thickness", section: "Rear skin",
            text: "The thickness of the soft TPU skin over each pad: thicker feels softer, and the page thins it where the pad curve is too tight. The default is 1.7 mm.",
            diagram: "skin-thickness",
            caption: "The skin thickness, square to the rear curve.",
            alt: "A close-up of a section through the pad of half A, with the thickness of the rear skin marked square to the rear curve"),
        Entry(
            label: "Skin keys", section: "Rear skin",
            text: "How many dovetail keys lock the TPU skin to the core; the page fits fewer when they do not fit along the curve. The default is 2 keys.",
            diagram: "skin-keys",
            caption: "How many keys lock the skin to the core.",
            alt: "A section through the pad of half A with its rear skin, with the skin keys numbered along the rear curve"),
        Entry(
            label: "Key depth", section: "Rear skin",
            text: "How far each skin key reaches into the core: deeper keys hold better, and the page makes them shallower to fit. The default is 0.6 mm.",
            diagram: "key-depth",
            caption: "How far a key reaches into the core.",
            alt: "A close-up of a section through the pad of half A at one skin key, with the depth of the key marked"),
        // Jaw
        Entry(
            label: "Insert thickness", section: "Jaw",
            text: "The thickness of a jaw, backbone plus TPU face: a thicker jaw is stiffer but can make the base deeper. The default is 6 mm.",
            diagram: "insert-thickness",
            caption: "The thickness of the jaw, back to face.",
            alt: "A section along a working arm of half A through the two installed jaws, with the thickness of a jaw marked"),
        Entry(
            label: "Preload", section: "Jaw",
            text: "How far the jaws overlap at rest, so they press together when installed: more clamps harder but uses spring travel. The default is 2 mm.",
            diagram: "preload",
            caption: "How far two jaws overlap at rest.",
            alt: "A section along a working arm of half A as printed, with both jaws drawn where they would sit, overlapping by the preload"),
        Entry(
            label: "Jaw corner radius", section: "Jaw",
            text: "The rounding of the top corners of the jaw bar: rounder is gentler on parts near the sprue but leaves less face. The default is 3 mm.",
            diagram: "jaw-corner-radius",
            caption: "The radius of the top corners of the jaw bar.",
            alt: "The top right corner of the jaw of half A seen from the clamp gap, with the radius of the corner marked"),
        Entry(
            label: "Face layer thickness", section: "Jaw",
            text: "The thickness of the soft TPU on the clamping face: thicker grips uneven sprues better but leaves less backbone. The default is 3 mm.",
            diagram: "face-layer",
            caption: "The thickness of the TPU layer on the face.",
            alt: "A section through the two installed jaws, with the thickness of the face layer marked"),
        Entry(
            label: "Pad style", section: "Jaw",
            text: "The shape of the grip pads: Square grips with the most area, Rounded flexes more where grooves cross, Circular grips at many small points. The default is Square.",
            diagram: "pad-style",
            caption: "The outline of the raised pads of the face.",
            alt: "A few pads of the face seen from the clamp gap, square in one panel, rounded in the next and circular in the third, with the radius of the round end of a rounded pad marked"),
        Entry(
            label: "Pad slope", section: "Jaw",
            text: "How far the pad walls lean in, from 0 to 45 degrees: sloped pads are stiffer and press a smaller top into the sprue. The default is 0°.",
            diagram: "pad-slope",
            caption: "How far the pad walls lean in from vertical.",
            alt: "A section through the edge of a pad and the groove beside it, printed face up, with the wall of each slope choice drawn from the base corner of the pad and labelled with its angle"),
        Entry(
            label: "Pad rows", section: "Jaw",
            text: "How many rows of pads the face has, from 1 to 6: more rows make a taller jaw that reaches further between parts. The default is 2 rows.",
            diagram: "pad-rows",
            caption: "How many rows of pads the face has.",
            alt: "The jaw of half A seen from the clamp gap with its pads, with the rows numbered, the number of rows and the jaw height they give"),
        Entry(
            label: "Pad columns", section: "Jaw",
            text: "How many columns of Square or Rounded pads fill the face, from 1 to 24: more columns make narrower pads. The default is 6 columns.",
            diagram: "pad-columns",
            caption: "How many columns of pads fill the face.",
            alt: "The jaw of half A seen from the clamp gap with its pads, with the columns numbered above the jaw, the number of columns and the width of a pad marked below the jaw"),
        Entry(
            label: "Pad length", section: "Jaw",
            text: "The length of each Square or Rounded pad up the face; with the pad rows it sets the jaw height. The default is 4.55 mm.",
            diagram: "pad-length",
            caption: "The length of one pad up the face.",
            alt: "The right end of the jaw of half A seen from the clamp gap, with the length of a pad up the face marked at the right of the jaw"),
        Entry(
            label: "Pad diameter", section: "Jaw",
            text: "The size of each Circular pad: smaller pads grip at more points, larger ones are stiffer and make a taller jaw. The default is 5 mm.",
            diagram: "pad-diameter",
            caption: "The diameter of each round pad.",
            alt: "The jaw of half A seen from the clamp gap with round pads on its face, with the diameter of a pad marked below the jaw and the number of pads"),
        Entry(
            label: "Pad arrangement", section: "Jaw",
            text: "How Circular pads are laid out: on a Square grid, or on a Diamond grid that packs the rows closer for a lower jaw. The default is Square.",
            diagram: "pad-arrangement",
            caption: "How the round pads are placed on the face.",
            alt: "Round pads of the face seen from the clamp gap, on a square grid in one panel and on the same grid turned 45 degrees in the other, with dashed lines between neighbour pads"),
        Entry(
            label: "Groove width", section: "Jaw",
            text: "The space between neighbouring pads: wider grooves let the face give more around the sprue but leave smaller pads. The default is 2.5 mm.",
            diagram: "groove-width",
            caption: "The space between two pads.",
            alt: "The top right corner of the face of the jaw of half A seen from the clamp gap, with the width of a groove marked"),
        Entry(
            label: "Pad height", section: "Jaw",
            text: "How high the top row of pads stands; each lower row is 0.2 mm shorter, so the jaws grip along their whole height. The default is 1 mm.",
            diagram: "pad-height",
            caption: "The height of the pads of each row.",
            alt: "A section up the face of the jaw of half A from the side, with the pads of three rows stepping down toward the tabs and the height of each row marked"),
        Entry(
            label: "Jaw code", section: "Jaw",
            text: "Engraves a short code of the pad settings, such as S6x2H10S0, on the back of each jaw so you can pair matching jaws. The default is on."),
        Entry(
            label: "Pad height step", section: "Jaw",
            text: "How much shorter each lower row of pads is than the row above it; 0 gives every row the pad height. The default is 0.2 mm."),
        // Jaw connection
        Entry(
            label: "Tab thickness", section: "Jaw connection",
            text: "The thickness of each jaw tab, at most the backbone thickness: a thicker tab holds the jaw upright more firmly. The default is 3 mm.",
            diagram: "tab-thickness",
            caption: "A tab's thickness along the squeeze axis.",
            alt: "A section from above through a tab of the jaw of half A in its slot, with the thickness of the tab marked"),
        Entry(
            label: "Tab width", section: "Jaw connection",
            text: "The width of each jaw tab: a wider tab is steadier, and the page widens the base to make room for it. The default is 6 mm.",
            diagram: "tab-width",
            caption: "The width of a tab along X.",
            alt: "A section from above through a tab of the jaw of half A in its slot, with the width of the tab marked"),
        Entry(
            label: "Tab recess", section: "Jaw connection",
            text: "How far the tab ends stay above the bed, so they never stick out below the base. The default is 0.4 mm.",
            diagram: "tab-recess",
            caption: "How far the tab end stays above the bed.",
            alt: "A section along a working arm of half A through the tab in its slot, with the gap between the tab end and the bed marked"),
        Entry(
            label: "Slot clearance", section: "Jaw connection",
            text: "The play between a jaw tab and its slot: print Test: slot sweep and Test: jaw, then use the hole the jaw slides into without rattling. The default is 0.35 mm.",
            diagram: "slot-clearance",
            caption: "The play between a tab and its slot.",
            alt: "A close-up from above of a corner of a tab in its slot, with the gap on each side marked"),
        Entry(
            label: "Slot wall", section: "Jaw connection",
            text: "The least material between a tab slot and the tip of its arm: thicker is stronger, thinner allows a shallower base. The default is 3 mm.",
            diagram: "slot-wall",
            caption: "The arm left between the slot and the tip.",
            alt: "A section along a working arm of half A as printed, with the arm between the tab slot and the arm tip marked"),
        // Label connection
        Entry(
            label: "Label slots", section: "Label connection",
            text: "Cuts three dovetail slots into each spine for the sprue labels; when they do not fit, the Base description says why. The default is on."),
        Entry(
            label: "Label clearance", section: "Label connection",
            text: "The play between a label tail and its slot: print Test: label slots and use the slot the test label clicks into without rattling. The default is 0.25 mm."),
        // Printer
        Entry(
            label: "Nozzle size", section: "Printer",
            text: "The diameter of your printer's nozzle, which sets the automatic line width: 1.05 times the nozzle. The default is 0.4 mm."),
        Entry(
            label: "Line width", section: "Printer",
            text: "The width of one printed spring line: 0 uses 1.05 times the nozzle, or enter your slicer's wall line width. The default is 0, which is automatic."),
        // Colors
        Entry(
            label: "Core color", section: "Colors",
            text: "The color of the PETG base core in the preview and the downloaded 3MF; it does not change the geometry. The default is blue (#3A7CA5)."),
        Entry(
            label: "Skin color", section: "Colors",
            text: "The color of the TPU rear skin in the preview and the downloaded 3MF; it does not change the geometry. The default is dark grey (#2E2E33)."),
        Entry(
            label: "Backbone color", section: "Colors",
            text: "The color of the jaw backbone and the label plates in the preview and the downloaded 3MF; it does not change the geometry. The default is light grey (#E8E8E8)."),
        Entry(
            label: "Face color", section: "Colors",
            text: "The color of the TPU jaw face and the label text in the preview and the downloaded 3MF; it does not change the geometry. The default is red (#D1495B)."),
        // Output
        Entry(
            label: "Multi-material", section: "Output",
            text: "On, each model has a named part per filament, such as a PETG core and a TPU skin; off, each model is one part for a single filament. The default is on."),
        // Test spring grid
        Entry(
            label: "Label font weight", section: "Test spring grid",
            text: "The weight of the small raised labels on the spring grid: heavier weights print more reliably. The default is Bold."),
        Entry(
            label: "Spring thickness minimum", section: "Test spring grid",
            text: "The thinnest spring wall of the grid, in lines, from 1 to 8; the columns are labelled w1, w2 and so on. The default is 1 line."),
        Entry(
            label: "Spring thickness maximum", section: "Test spring grid",
            text: "The thickest spring wall of the grid, in lines, from 1 to 8: more columns make a wider grid. The default is 3 lines."),
        Entry(
            label: "Base thickness start", section: "Test spring grid",
            text: "The base thickness of the first grid row, from 4 to 15 mm; each row is labelled with its thickness, such as t4.0. The default is 4 mm."),
        Entry(
            label: "Base thickness end", section: "Test spring grid",
            text: "The base thickness of the last grid row, from 4 to 15 mm; the same value as the start gives one row. The default is 8 mm."),
        Entry(
            label: "Base thickness variations", section: "Test spring grid",
            text: "How many rows the grid has, from 1 to 6, spaced evenly from the start to the end thickness. The default is 3."),
        // Assembly preview
        Entry(
            label: "Assembly opening", section: "Assembly preview",
            text: "How far the preview is squeezed open, in percent of the opening travel; it does not change the printed parts. The default is 50 percent."),
        // Labels
        Entry(
            label: "Label type", section: "Labels",
            text: "What to print: Letters (A to Z), Numbers (0 to 9), one Character, a Label plate, or the Standard set (half of what any kit needs; print twice). The default is Letters."),
        Entry(
            label: "Label font", section: "Labels",
            text: "The font of the label text: Orbitron, Inter, Noto Sans (the most characters) or Liberation Mono (equal widths). The default is Orbitron."),
        Entry(
            label: "Character", section: "Labels",
            text: "The one character on a Character label; leave it empty for a blank plate that closes a slot. The default is A."),
        Entry(
            label: "Label text", section: "Labels",
            text: "The text of a Label plate, up to 16 characters or 32 with Word wrap on; the plate takes one to three tails and grows to fit. The default is A1."),
        Entry(
            label: "Word wrap", section: "Labels",
            text: "Sets a Label text too wide for one line on two lines, split at the space nearest its middle, and allows 32 characters instead of 16. The default is off."),
        Entry(
            label: "Text style", section: "Labels",
            text: "Inset cuts the text into the label face; Raised stands it out from the face. The default is Inset."),
        Entry(
            label: "Inset depth", section: "Labels",
            text: "How deep the inset text is cut into the face, from 0.4 to 1 mm: deeper reads better but leaves a thinner plate. The default is 0.8 mm."),
        Entry(
            label: "Raised height", section: "Labels",
            text: "How far raised text stands out, from 0.4 to 1.2 mm; above 0.8 mm the letters shrink a little to fit. The default is 0.6 mm."),
        Entry(
            label: "Hull height", section: "Labels",
            text: "The height of the solid layer under raised text, which bridges the gaps inside the letters. The default is 0.4 mm."),
        Entry(
            label: "Border width", section: "Labels",
            text: "The width of the rim around raised text; a rim wider than 0.8 mm makes the text smaller. The default is 0.8 mm."),
        Entry(
            label: "Character height", section: "Labels",
            text: "The height of the capital letters, from 6 to 11 mm; the page lowers it when the text would not fit the face. The default is 11 mm."),
        // Test slot sweep
        Entry(
            label: "Slot sweep start", section: "Test slot sweep",
            text: "The clearance of the first hole of the slot sweep, from 0.05 to 0.6 mm. The default is 0.2 mm."),
        Entry(
            label: "Slot sweep step", section: "Test slot sweep",
            text: "How much the clearance grows from one hole to the next. The default is 0.05 mm."),
        Entry(
            label: "Slot sweep holes", section: "Test slot sweep",
            text: "How many holes the slot sweep has, from 1 to 12, left to right. The default is 7 holes."),
        // Test label slots
        Entry(
            label: "Label slot sweep start", section: "Test label slots",
            text: "The clearance of the first slot of the label slot test, from 0.05 to 0.6 mm. The default is 0.2 mm."),
        Entry(
            label: "Label slot sweep step", section: "Test label slots",
            text: "How much the clearance grows from one label slot to the next. The default is 0.05 mm."),
        Entry(
            label: "Label slot sweep slots", section: "Test label slots",
            text: "How many label slots the test has, from 1 to 12, left to right. The default is 7 slots."),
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
