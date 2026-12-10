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
            text: "The overall size of the base along X, in mm. The arms of both halves and the gaps between them fill this width, so a wider base has wider arms with longer spring runs, which makes the springs softer. The page raises the width when the two central arms would leave no room between the jaw head walls for the narrowest face. The default is 70 mm.",
            diagram: "width",
            caption: "The size of the base along X.",
            alt: "The base seen from above, with its overall width along X marked"),
        Entry(
            label: "Depth", section: "Base frame",
            text: "The overall size of the base along Y, the squeeze axis, from the outer edge of one spine to the other. The arms get longer with the depth while the springs keep their length. The page raises the depth when the pads, the jaw heads or the springs need more room, so the base can be deeper than the value set. The default is 57 mm.",
            diagram: "depth",
            caption: "The size of the base along the squeeze axis.",
            alt: "The base seen from above, with its overall depth along the squeeze axis marked"),
        Entry(
            label: "Height", section: "Base frame",
            text: "The thickness of the base plate along Z, in mm: the spines, the arms and the springs are this tall, and the pads and the jaw heads stand on it. A taller base is sturdier and makes the springs stiffer in proportion, since their force grows with their height. The spring grid test prints several base thicknesses side by side, so you can compare. The default is 8 mm.",
            diagram: "height",
            caption: "The thickness of the base plate along Z.",
            alt: "A section along the central arm of half A, with the thickness of the base marked"),
        Entry(
            label: "Arms per half", section: "Base frame",
            text: "The number of arms on each E-shaped half. The arms of the two halves interleave across the width, each arm carries one spring, and the gaps between them alternate in pairs between guide gaps and relief gaps. More arms give more springs, so the base is stiffer, but each arm is narrower and its spring runs are shorter. The default is 3 arms on each half.",
            diagram: "arms-per-half",
            caption: "How many arms each half has.",
            alt: "The base seen from above, with the arms of each half numbered"),
        Entry(
            label: "Spine thickness", section: "Base frame",
            text: "The thickness along Y of the bar that joins the arms of each half, at the front and the back edge of the base. A thicker spine is stiffer and stronger, but it takes depth from the arms: the page makes the base deeper when the spines, the springs and the jaw heads no longer fit. The default is 6 mm.",
            diagram: "spine-thickness",
            caption: "The thickness of the bar that joins the arms.",
            alt: "The base seen from above, with the thickness of a spine marked"),
        Entry(
            label: "Guide clearance", section: "Base frame",
            text: "The tight gap on the guiding side of the arms, in mm. Two guide gaps hold an arm of one half between two arms of the other, which keeps the halves in line along X as they slide. A smaller gap guides more precisely but can bind or fuse if your printer prints wide; a larger one lets the halves wobble. The guides test piece prints this gap, so you can try it first. The default is 0.25 mm.",
            diagram: "guide-clearance",
            caption: "The tight gap on the guiding side of an arm.",
            alt: "A close-up of three arms from above, with the guide gap between two of them marked"),
        Entry(
            label: "Relief clearance", section: "Base frame",
            text: "The wider gap on the other side of the arms, in mm. The guide gaps keep the halves in line, so a relief gap only has to keep two arms from touching: a wider one is more forgiving of a wide print but takes width from the arms. The page keeps it at least 0.2 mm wider than the guide clearance. The default is 0.8 mm.",
            diagram: "relief-clearance",
            caption: "The free gap that keeps an arm from rubbing.",
            alt: "A close-up of three arms from above, with the relief gap between two of them marked"),
        Entry(
            label: "Thumbrest height", section: "Base frame",
            text: "How far the thumbrest pads rise, in mm, counted from the top of the arms plus the Z clearance, so at the defaults the pad top is 8 + 0.4 + 6 = 14.4 mm above the bed. You press the pads to open the jaws, and the front end of each pad stops against the other half's jaw head at the end of the opening travel. The page raises the height so that the pad top is never below the top of the head's ledge, so the pad cannot slide under the head. The default is 6 mm.",
            diagram: "thumbrest-height",
            caption: "How far the pad rises above the Z clearance.",
            alt: "A section along the central arm of half A, with the height of the pad marked"),
        Entry(
            label: "Z clearance", section: "Base frame",
            text: "The vertical gap, in mm, between the bridges of the guides test piece and the tops of the arms they pass over, so that the halves of the test piece slide without rubbing. A smaller gap holds the halves together more tightly but a sagging bridge may touch the arm; a larger one is looser. On the base itself it only raises the pads: the pad top is the base height plus this gap plus the thumbrest height. The default is 0.4 mm.",
            diagram: "z-clearance",
            caption: "The gap under a guides test piece bridge.",
            alt: "A section across the guides test piece, with the gap under its bridge marked"),
        // Springs
        Entry(
            label: "Beam lines", section: "Springs",
            text: "The wall of the spring runs, in printed lines. The thickness is the number of lines times the line width set in the Printer section, so 2 lines of 0.42 mm is 0.84 mm. A thicker wall makes a much stiffer spring (the force grows with the cube of the thickness) and strains the material more for the same squeeze. The spring grid test prints different line counts side by side, labelled w1, w2 and w3, so you can compare.",
            diagram: "beam-lines",
            caption: "The wall thickness of a run: a whole number of printed lines.",
            alt: "A serpentine spring run with its wall thickness marked in printed lines"),
        Entry(
            label: "Spring length", section: "Springs",
            text: "How long each spring is at rest: the gap between an arm tip and the opposite spine. A longer spring has room for more folds, so it is softer and can travel further, but it makes the base deeper. The page raises the length when the folds would touch before the full opening travel, and the base depth follows so the jaw heads stay on their arms.",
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
            text: "How far the spring runs stop short of the edge of their arm, in mm. The guide gap beside an arm is only a fraction of a millimetre, so a margin keeps the spring clear of the neighbouring arm. A larger margin makes the runs shorter and the spring stiffer; the smallest margin gives the longest, softest runs.",
            diagram: "spring-edge-margin",
            caption: "How far the runs stop short of the edge of their arm.",
            alt: "A spring run stopping short of the edge of its arm, with the margin marked"),
        Entry(
            label: "Opening travel", section: "Springs",
            text: "How far the jaws can open when you squeeze the base, in mm, counted from the installed position where the jaws touch. The pad on each half stops against the other half's jaw head after this travel, which also protects the springs from being squeezed too far. More travel opens the jaws wider for thicker sprues but strains the springs more.",
            diagram: "opening-travel",
            caption: "How far the jaws can open from the installed position.",
            alt: "The clamp gap with the pad and the other half's jaw head, with the opening travel marked"),
        // Jaw head and insert
        Entry(
            label: "Insert thickness", section: "Jaw head and insert",
            text: "The thickness of a jaw insert along the squeeze axis, in mm: the PLA backbone plus the TPU face layer. A thicker insert is stiffer and holds the plug further from the face, but it moves the back walls apart and makes the base deeper. The page makes the insert thicker when the plug would come too close to the face layer or to the front edge of the jaw head. The default is 6 mm.",
            diagram: "insert-thickness",
            caption: "The thickness of the insert, back to face.",
            alt: "A section through the two jaw heads with the inserts installed, with the insert thickness marked"),
        Entry(
            label: "Preload", section: "Jaw head and insert",
            text: "How far the installed inserts squeeze the base, in mm. As printed, the back walls of the two pockets are this much closer together than two inserts need, so pressing the inserts in squeezes the springs a little and the jaws clamp with that force at rest. More preload clamps harder but uses up spring travel: the springs must give the opening travel plus the preload. The default is 1.5 mm.",
            diagram: "preload",
            caption: "How far two inserts overlap at rest.",
            alt: "A section through the two empty jaw heads as printed, with the overlap of two inserts marked as the preload"),
        Entry(
            label: "Face width", section: "Jaw head and insert",
            text: "The width of the clamping face along X, in mm, which is also the width of the insert. A wider face grips more of the sprue. The face must fit between the walls of the jaw head over the two central arms, so the page lowers it to the widest that fits (about 17 mm at the defaults), and makes the grooves fewer when they would not fit. The default is 16 mm.",
            diagram: "face-width",
            caption: "The width of the clamping face along X.",
            alt: "The jaw heads seen from above with the inserts installed, with the face width marked"),
        Entry(
            label: "Jaw height", section: "Jaw head and insert",
            text: "How far the insert rises above the top of its jaw head, in mm: the part of the jaw that reaches the sprue. A taller jaw reaches further between the parts on a sprue but levers more on the insert's plug and neck. The insert is the pocket depth plus the jaw height tall. The default is 15 mm.",
            diagram: "jaw-height",
            caption: "How far the insert stands above its head.",
            alt: "A section through a jaw head and its insert, with the height of the jaw above the head marked"),
        Entry(
            label: "Pocket depth", section: "Jaw head and insert",
            text: "How deep the insert sits in its jaw head, in mm, from the top of the ledge (the pocket floor) to the top of the head. A deeper pocket holds the insert more firmly against tipping, but makes the head and the insert taller. The default is 8 mm.",
            diagram: "pocket-depth",
            caption: "How deep the insert sits in its jaw head.",
            alt: "A section through the empty jaw heads, with the depth of a pocket marked"),
        Entry(
            label: "Head wall thickness", section: "Jaw head and insert",
            text: "The thickness of the walls of each jaw head behind and beside the insert, in mm. The back wall takes the clamping force, and the other half's pad stops against it at the end of the opening travel. A thicker wall is stronger, but it makes the base deeper and leaves less room for the face: the face can be no wider than the two central arms less a wall and the pocket clearance on each side. The default is 3 mm.",
            diagram: "head-wall",
            caption: "The wall of the jaw head behind the insert.",
            alt: "A section through a jaw head and its insert, with the thickness of the back wall marked"),
        Entry(
            label: "Face layer thickness", section: "Jaw head and insert",
            text: "The thickness of the soft TPU layer on the clamping face, in mm. A thicker layer is softer and grips an uneven sprue better, but leaves less PLA in the insert. The page keeps at least 1.5 mm of backbone and makes the insert thicker when the layer would reach the plug, and the grooves always leave at least 0.4 mm of the layer. The default is 1.6 mm.",
            diagram: "face-layer",
            caption: "The thickness of the TPU layer on the face.",
            alt: "A section through the two inserts, with the thickness of the face layer marked"),
        // Jaw face grooves
        Entry(
            label: "Vertical grooves", section: "Jaw face grooves",
            text: "The number of grooves that run up and down the clamping face, spaced evenly across the face width. The grooves give the soft TPU face edges that grip the sprue and room to give around it. More grooves grip at more places but leave narrower strips of face between them, and 0 gives a face without vertical grooves. The page allows at most the face width divided by twice the groove width, which is 8 at the defaults. The default is 5 grooves.",
            diagram: "vertical-grooves",
            caption: "How many grooves run up the face.",
            alt: "The face of a jaw insert seen from the clamp gap, with the vertical grooves numbered"),
        Entry(
            label: "Horizontal grooves", section: "Jaw face grooves",
            text: "The number of grooves that run across the clamping face along X, spaced evenly over the whole height of the insert, from the ledge to the top of the jaw, so the lowest ones are level with the jaw head. More grooves grip at more places but leave narrower strips of face between them, and 0 gives a face without horizontal grooves. The page allows at most the insert height (the pocket depth plus the jaw height) divided by twice the groove width, which is 11 at the defaults. The default is 4 grooves.",
            diagram: "horizontal-grooves",
            caption: "How many grooves run across the face.",
            alt: "The face of a jaw insert seen from the clamp gap, with the horizontal grooves numbered"),
        Entry(
            label: "Groove width", section: "Jaw face grooves",
            text: "The width of each groove in the face, in mm, the same for the vertical and the horizontal grooves. Wider grooves give the face more room to give around the sprue but leave narrower strips of face between them. The page lowers the groove counts when the grooves get too wide for the face: each count is at most the face width, or the insert height, divided by twice the groove width. The default is 1 mm.",
            diagram: "groove-width",
            caption: "The width of one groove.",
            alt: "The face of a jaw insert seen from the clamp gap, with the width of a groove marked"),
        Entry(
            label: "Groove depth", section: "Jaw face grooves",
            text: "How deep each groove cuts into the TPU face layer, in mm. Deeper grooves let the strips of face between them bend further and grip better, but leave less TPU under the grooves. The page keeps at least 0.4 mm of the face layer under a groove, so with the default face layer of 1.6 mm a groove is at most 1.2 mm deep. The default is 0.6 mm.",
            diagram: "groove-depth",
            caption: "How deep a groove cuts into the face layer.",
            alt: "A section across the face of a jaw insert from above, with the depth of a groove marked"),
        // Snap fit
        Entry(
            label: "Neck thickness", section: "Snap fit",
            text: "The thickness along the squeeze axis of the neck: a 1 mm long piece of each prong just above the ledge, against the back face of the insert, where the prong is thinner than the rest of the plug (half the insert thickness, 3 mm at the defaults). The neck is the weak point of the insert on purpose: when a jaw is overloaded the neck breaks instead of the base, and the broken stub can fall out through the exit shaft. A thinner neck breaks more easily; a thicker one takes more force before it breaks. The default is 1.2 mm.",
            diagram: "neck-thickness",
            caption: "The thin part of a prong above the ledge.",
            alt: "A section along a prong of the plug, with the thickness of the neck above the ledge marked"),
        Entry(
            label: "Hook depth", section: "Snap fit",
            text: "How far each hook reaches out along X past the outer face of its prong, in mm. The hooks catch under the ledge beside the plug slot and hold the insert down. A deeper hook holds more firmly but needs more force to snap in, since the prongs must bend further to let it through the slot. The page keeps the hook at least the plug clearance plus 0.2 mm deep, so that it still catches under the ledge, and keeps the prong gap at least twice the hook depth, so that the prongs can close far enough. The default is 0.6 mm.",
            diagram: "hook-depth",
            caption: "How far a hook reaches out past its prong.",
            alt: "A section across the plug in the ledge, with how far a hook reaches past its prong marked"),
        Entry(
            label: "Prong thickness", section: "Snap fit",
            text: "The thickness along X of each of the two prongs of the plug, in mm. A thicker prong is stiffer: the insert snaps in and holds harder, but the prong strains more as it bends. A thinner one snaps in more easily but holds less. The plug slot in the ledge is as wide as the two prongs and the gap between them, plus the plug clearance on each side. The default is 1.2 mm.",
            diagram: "prong-thickness",
            caption: "The thickness of one prong along X.",
            alt: "A section across the plug in the ledge, with the thickness of a prong marked"),
        Entry(
            label: "Prong gap", section: "Snap fit",
            text: "The gap between the two prongs along X, in mm. As the plug is pushed through the slot, the hooks press the prongs together into this gap, and the prongs spring back out under the ledge. A wider gap lets the prongs close further but makes the plug and the slot wider. The page keeps the gap at least twice the hook depth, so that the prongs can close far enough for the hooks to pass. The default is 1.5 mm.",
            diagram: "prong-gap",
            caption: "The gap that lets the prongs close.",
            alt: "A section across the plug in the ledge, with the gap between the prongs marked"),
        Entry(
            label: "Ledge thickness", section: "Snap fit",
            text: "The thickness of the floor of the pocket, in mm: the insert stands on it, the plug passes through the plug slot in it, and the hooks lock under it. A thicker ledge is stronger, but the prongs get longer and the jaw head taller. The page raises the thumbrest height when needed, so that the pad top is never below the top of the ledge. The default is 2 mm.",
            diagram: "ledge-thickness",
            caption: "The thickness of the pocket floor.",
            alt: "A section across the plug in the ledge, with the thickness of the ledge marked"),
        Entry(
            label: "Hook length", section: "Snap fit",
            text: "The length of each hook along Z, in mm, from its flat locking face down to the end of its prong. The ramp of the hook runs over this length, so a longer hook has a gentler ramp and snaps in more easily. The hooks need room under the jaw head: the head stands the hook length plus the hook clearance plus 1 mm above the arms, so a longer hook makes the head taller, and the page raises the thumbrest height when the pad top would be below the top of the ledge. The default is 2 mm.",
            diagram: "hook-length",
            caption: "From the locking face of a hook to its tip.",
            alt: "A section across the plug in the ledge, with the length of a hook marked"),
        Entry(
            label: "Hook clearance", section: "Snap fit",
            text: "The vertical gap, in mm, between the flat locking face of each hook and the underside of the ledge. The underside is printed over the room for the hooks and may sag a little, and the gap keeps the hooks from binding on it. A larger gap lets the insert move up and down by that much, and 0 makes the hooks lock tight against the ledge. The gap also adds to the room under the jaw head. The default is 0.15 mm.",
            diagram: "hook-clearance",
            caption: "The gap between a hook and the ledge above it.",
            alt: "A section across the plug in the ledge, with the gap between a hook and the underside of the ledge marked"),
        Entry(
            label: "Prong relief depth", section: "Snap fit",
            text: "How far the relief slots beside and between the prongs reach up into the insert from its bottom, in mm. The slots are 0.8 mm wide beside each prong and reach 0.5 mm in front of the prongs, so above the ledge the prongs stand free and bend over this height. A deeper relief lets the prongs bend further without cracking, but takes more of the backbone away above the plug. At 0 there are no relief slots. The default is 4 mm.",
            diagram: "relief-depth",
            caption: "How high the relief slots reach.",
            alt: "A section across the plug in the ledge, with the height of the relief slots marked"),
        Entry(
            label: "Plug clearance", section: "Snap fit",
            text: "The gap, in mm, between the plug and the walls of the plug slot in the ledge, on each side. A smaller gap holds the insert more precisely but may not let the plug in if your printer prints wide; a larger one is looser. The page keeps the hook depth at least the plug clearance plus 0.2 mm, so that the hooks still catch under the ledge, and makes the insert thicker when the plug would come too close to the front edge of the jaw head. The default is 0.2 mm.",
            diagram: "plug-clearance",
            caption: "The gap between a prong and the plug slot.",
            alt: "A section across the plug in the ledge, with the gap between a prong and the plug slot marked"),
        Entry(
            label: "Pocket clearance", section: "Snap fit",
            text: "The gap, in mm, between each side of the insert and the side wall of its pocket, along X. A smaller gap holds the insert straighter but may not let it in if your printer prints wide; a larger one lets it wobble. There is no gap at the back, since the preload presses the insert against the back wall. A larger clearance also leaves less room for the face: the face can be no wider than the two central arms less a head wall and the pocket clearance on each side. The default is 0.15 mm.",
            diagram: "pocket-clearance",
            caption: "The gap beside the insert in its pocket.",
            alt: "A section across the jaw head at the side of the pocket, with the gap between the insert and the pocket wall marked"),
        // Printer
        Entry(
            label: "Nozzle size", section: "Printer",
            text: "The diameter of your printer's nozzle: 0.2, 0.4, 0.6 or 0.8 mm. The page uses it for one thing, the automatic line width, which is 1.05 times the nozzle diameter (0.42 mm for a 0.4 mm nozzle). That line width turns a number of printed lines into a wall thickness for the springs and for the spring grid, so the same number of lines gives a thicker wall with a bigger nozzle. It changes nothing when you set the line width yourself. The default is 0.4 mm."),
        Entry(
            label: "Line width", section: "Printer",
            text: "The width of one printed line of a spring wall, in mm. With 0 it is automatic: 1.05 times the nozzle diameter, which is 0.42 mm for a 0.4 mm nozzle (0.21, 0.63 and 0.84 mm for the other nozzles). Any other value is used as it is, at least 0.2 mm and at most 1.2 mm. Set it to the wall line width of your slicer if that differs, so that a spring wall of n lines prints as n whole lines. A spring wall is the number of lines times this width, in the Springs section and in the spring grid. The default is 0, which is automatic."),
        // Colors
        Entry(
            label: "Base color", section: "Colors",
            text: "The color of the base in the preview and in the downloaded 3MF, where the base is a named part so your slicer can give it its own filament. It also colors the PETG test pieces and the spring grid. The color does not change the geometry. The default is blue (#3A7CA5)."),
        Entry(
            label: "Backbone color", section: "Colors",
            text: "The color of the PLA backbone of a jaw insert in the preview and in the downloaded 3MF, where the backbone is a named part so your slicer can give it its own filament. It also colors the backbones in the Assembly preview and on the test plate. The color does not change the geometry. The default is light grey (#E8E8E8)."),
        Entry(
            label: "Face color", section: "Colors",
            text: "The color of the soft TPU face of a jaw insert in the preview and in the downloaded 3MF, where the face is a named part so your slicer can give it its own filament. It also colors the faces in the Assembly preview and on the test plate. The color does not change the geometry. The default is red (#D1495B)."),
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
            text: "How far the Assembly preview is squeezed open, in percent of the opening travel. At 0 the jaws sit in their installed state and at 100 they are open by the full opening travel, so at the default travel of 6 mm, 50 percent shows the jaws open by 3 mm. The assembly is a preview and not a part to print, and this setting changes nothing in the printed parts. It only appears on the Assembly tab. The default is 50 percent."),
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
