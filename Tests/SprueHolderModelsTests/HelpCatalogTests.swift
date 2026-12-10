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
        ("Base frame", ["Width", "Depth", "Height", "Arms per half", "Spine thickness", "Guide clearance",
                        "Relief clearance", "Thumbrest height", "Z clearance"]),
        ("Springs", ["Beam lines", "Spring length", "Folds", "Spring edge margin", "Opening travel"]),
        ("Jaw head and insert", ["Insert thickness", "Preload", "Face width", "Jaw height", "Pocket depth",
                                 "Head wall thickness", "Face layer thickness"]),
        ("Jaw face grooves", ["Vertical grooves", "Horizontal grooves", "Groove width", "Groove depth"]),
        ("Snap fit", ["Neck thickness", "Hook depth", "Prong thickness", "Prong gap", "Ledge thickness", "Hook length",
                      "Hook clearance", "Prong relief depth", "Plug clearance", "Pocket clearance"]),
        // The sections below have text only: no diagram, caption or alt text
        ("Printer", ["Nozzle size", "Line width"]),
        ("Colors", ["Base color", "Backbone color", "Face color"]),
        ("Test spring grid", ["Label font weight", "Spring thickness minimum", "Spring thickness maximum",
                              "Base thickness start", "Base thickness end", "Base thickness variations"]),
        ("Assembly preview", ["Assembly opening"]),
    ]

    /// The sections whose help is text only.
    static let textOnlySections = ["Printer", "Colors", "Test spring grid", "Assembly preview"]

    /// The entries with a diagram, which have a drawing, a resource file and a `Package.swift` line.
    static var drawn: [HelpCatalog.Entry] { HelpCatalog.entries.filter { $0.diagram != nil } }

    static var labels: [String] { coveredSections.flatMap(\.labels) }

    static let expectedTexts: [String: String] = [
        "Beam lines": "The wall of the spring runs, in printed lines. The thickness is the number of lines times the line width set in the Printer section, so 2 lines of 0.42 mm is 0.84 mm. A thicker wall makes a much stiffer spring (the force grows with the cube of the thickness) and strains the material more for the same squeeze. The spring grid test prints different line counts side by side, labelled w1, w2 and w3, so you can compare.",
        "Spring length": "How long each spring is at rest: the gap between an arm tip and the opposite spine. A longer spring has room for more folds, so it is softer and can travel further, but it makes the base deeper. The page raises the length when the folds would touch before the full opening travel, and the base depth follows so the jaw heads stay on their arms.",
        "Folds": "The number of straight runs in each serpentine spring. More folds share the squeeze between more bends, so each bend flexes less: the spring is softer and strains less. Fewer folds make a stiffer spring. The page lowers the count when the fold gaps could not close without touching, or when the turns would not fit inside the arm.",
        "Spring edge margin": "How far the spring runs stop short of the edge of their arm, in mm. The guide gap beside an arm is only a fraction of a millimetre, so a margin keeps the spring clear of the neighbouring arm. A larger margin makes the runs shorter and the spring stiffer; the smallest margin gives the longest, softest runs.",
        "Opening travel": "How far the jaws can open when you squeeze the base, in mm, counted from the installed position where the jaws touch. The pad on each half stops against the other half's jaw head after this travel, which also protects the springs from being squeezed too far. More travel opens the jaws wider for thicker sprues but strains the springs more.",
        "Width": "The overall size of the base along X, in mm. The arms of both halves and the gaps between them fill this width, so a wider base has wider arms with longer spring runs, which makes the springs softer. The page raises the width when the two central arms would leave no room between the jaw head walls for the narrowest face. The default is 70 mm.",
        "Depth": "The overall size of the base along Y, the squeeze axis, from the outer edge of one spine to the other. The arms get longer with the depth while the springs keep their length. The page raises the depth when the pads, the jaw heads or the springs need more room, so the base can be deeper than the value set. The default is 57 mm.",
        "Height": "The thickness of the base plate along Z, in mm: the spines, the arms and the springs are this tall, and the pads and the jaw heads stand on it. A taller base is sturdier and makes the springs stiffer in proportion, since their force grows with their height. The spring grid test prints several base thicknesses side by side, so you can compare. The default is 8 mm.",
        "Arms per half": "The number of arms on each E-shaped half. The arms of the two halves interleave across the width, each arm carries one spring, and the gaps between them alternate in pairs between guide gaps and relief gaps. More arms give more springs, so the base is stiffer, but each arm is narrower and its spring runs are shorter. The default is 3 arms on each half.",
        "Spine thickness": "The thickness along Y of the bar that joins the arms of each half, at the front and the back edge of the base. A thicker spine is stiffer and stronger, but it takes depth from the arms: the page makes the base deeper when the spines, the springs and the jaw heads no longer fit. The default is 6 mm.",
        "Guide clearance": "The tight gap on the guiding side of the arms, in mm. Two guide gaps hold an arm of one half between two arms of the other, which keeps the halves in line along X as they slide. A smaller gap guides more precisely but can bind or fuse if your printer prints wide; a larger one lets the halves wobble. The guides test piece prints this gap, so you can try it first. The default is 0.25 mm.",
        "Relief clearance": "The wider gap on the other side of the arms, in mm. The guide gaps keep the halves in line, so a relief gap only has to keep two arms from touching: a wider one is more forgiving of a wide print but takes width from the arms. The page keeps it at least 0.2 mm wider than the guide clearance. The default is 0.8 mm.",
        "Thumbrest height": "How far the thumbrest pads rise, in mm, counted from the top of the arms plus the Z clearance, so at the defaults the pad top is 8 + 0.4 + 6 = 14.4 mm above the bed. You press the pads to open the jaws, and the front end of each pad stops against the other half's jaw head at the end of the opening travel. The page raises the height so that the pad top is never below the top of the head's ledge, so the pad cannot slide under the head. The default is 6 mm.",
        "Z clearance": "The vertical gap, in mm, between the bridges of the guides test piece and the tops of the arms they pass over, so that the halves of the test piece slide without rubbing. A smaller gap holds the halves together more tightly but a sagging bridge may touch the arm; a larger one is looser. On the base itself it only raises the pads: the pad top is the base height plus this gap plus the thumbrest height. The default is 0.4 mm.",
        "Insert thickness": "The thickness of a jaw insert along the squeeze axis, in mm: the PLA backbone plus the TPU face layer. A thicker insert is stiffer and holds the plug further from the face, but it moves the back walls apart and makes the base deeper. The page makes the insert thicker when the plug would come too close to the face layer or to the front edge of the jaw head. The default is 6 mm.",
        "Preload": "How far the installed inserts squeeze the base, in mm. As printed, the back walls of the two pockets are this much closer together than two inserts need, so pressing the inserts in squeezes the springs a little and the jaws clamp with that force at rest. More preload clamps harder but uses up spring travel: the springs must give the opening travel plus the preload. The default is 1.5 mm.",
        "Face width": "The width of the clamping face along X, in mm, which is also the width of the insert. A wider face grips more of the sprue. The face must fit between the walls of the jaw head over the two central arms, so the page lowers it to the widest that fits (about 17 mm at the defaults), and makes the grooves fewer when they would not fit. The default is 16 mm.",
        "Jaw height": "How far the insert rises above the top of its jaw head, in mm: the part of the jaw that reaches the sprue. A taller jaw reaches further between the parts on a sprue but levers more on the insert's plug and neck. The insert is the pocket depth plus the jaw height tall. The default is 15 mm.",
        "Pocket depth": "How deep the insert sits in its jaw head, in mm, from the top of the ledge (the pocket floor) to the top of the head. A deeper pocket holds the insert more firmly against tipping, but makes the head and the insert taller. The default is 8 mm.",
        "Head wall thickness": "The thickness of the walls of each jaw head behind and beside the insert, in mm. The back wall takes the clamping force, and the other half's pad stops against it at the end of the opening travel. A thicker wall is stronger, but it makes the base deeper and leaves less room for the face: the face can be no wider than the two central arms less a wall and the pocket clearance on each side. The default is 3 mm.",
        "Face layer thickness": "The thickness of the soft TPU layer on the clamping face, in mm. A thicker layer is softer and grips an uneven sprue better, but leaves less PLA in the insert. The page keeps at least 1.5 mm of backbone and makes the insert thicker when the layer would reach the plug, and the grooves always leave at least 0.4 mm of the layer. The default is 1.6 mm.",
        "Vertical grooves": "The number of grooves that run up and down the clamping face, spaced evenly across the face width. The grooves give the soft TPU face edges that grip the sprue and room to give around it. More grooves grip at more places but leave narrower strips of face between them, and 0 gives a face without vertical grooves. The page allows at most the face width divided by twice the groove width, which is 8 at the defaults. The default is 5 grooves.",
        "Horizontal grooves": "The number of grooves that run across the clamping face along X, spaced evenly over the whole height of the insert, from the ledge to the top of the jaw, so the lowest ones are level with the jaw head. More grooves grip at more places but leave narrower strips of face between them, and 0 gives a face without horizontal grooves. The page allows at most the insert height (the pocket depth plus the jaw height) divided by twice the groove width, which is 11 at the defaults. The default is 4 grooves.",
        "Groove width": "The width of each groove in the face, in mm, the same for the vertical and the horizontal grooves. Wider grooves give the face more room to give around the sprue but leave narrower strips of face between them. The page lowers the groove counts when the grooves get too wide for the face: each count is at most the face width, or the insert height, divided by twice the groove width. The default is 1 mm.",
        "Groove depth": "How deep each groove cuts into the TPU face layer, in mm. Deeper grooves let the strips of face between them bend further and grip better, but leave less TPU under the grooves. The page keeps at least 0.4 mm of the face layer under a groove, so with the default face layer of 1.6 mm a groove is at most 1.2 mm deep. The default is 0.6 mm.",
        "Neck thickness": "The thickness along the squeeze axis of the neck: a 1 mm long piece of each prong just above the ledge, against the back face of the insert, where the prong is thinner than the rest of the plug (half the insert thickness, 3 mm at the defaults). The neck is the weak point of the insert on purpose: when a jaw is overloaded the neck breaks instead of the base, and the broken stub can fall out through the exit shaft. A thinner neck breaks more easily; a thicker one takes more force before it breaks. The default is 1.2 mm.",
        "Hook depth": "How far each hook reaches out along X past the outer face of its prong, in mm. The hooks catch under the ledge beside the plug slot and hold the insert down. A deeper hook holds more firmly but needs more force to snap in, since the prongs must bend further to let it through the slot. The page keeps the hook at least the plug clearance plus 0.2 mm deep, so that it still catches under the ledge, and keeps the prong gap at least twice the hook depth, so that the prongs can close far enough. The default is 0.6 mm.",
        "Prong thickness": "The thickness along X of each of the two prongs of the plug, in mm. A thicker prong is stiffer: the insert snaps in and holds harder, but the prong strains more as it bends. A thinner one snaps in more easily but holds less. The plug slot in the ledge is as wide as the two prongs and the gap between them, plus the plug clearance on each side. The default is 1.2 mm.",
        "Prong gap": "The gap between the two prongs along X, in mm. As the plug is pushed through the slot, the hooks press the prongs together into this gap, and the prongs spring back out under the ledge. A wider gap lets the prongs close further but makes the plug and the slot wider. The page keeps the gap at least twice the hook depth, so that the prongs can close far enough for the hooks to pass. The default is 1.5 mm.",
        "Ledge thickness": "The thickness of the floor of the pocket, in mm: the insert stands on it, the plug passes through the plug slot in it, and the hooks lock under it. A thicker ledge is stronger, but the prongs get longer and the jaw head taller. The page raises the thumbrest height when needed, so that the pad top is never below the top of the ledge. The default is 2 mm.",
        "Hook length": "The length of each hook along Z, in mm, from its flat locking face down to the end of its prong. The ramp of the hook runs over this length, so a longer hook has a gentler ramp and snaps in more easily. The hooks need room under the jaw head: the head stands the hook length plus the hook clearance plus 1 mm above the arms, so a longer hook makes the head taller, and the page raises the thumbrest height when the pad top would be below the top of the ledge. The default is 2 mm.",
        "Hook clearance": "The vertical gap, in mm, between the flat locking face of each hook and the underside of the ledge. The underside is printed over the room for the hooks and may sag a little, and the gap keeps the hooks from binding on it. A larger gap lets the insert move up and down by that much, and 0 makes the hooks lock tight against the ledge. The gap also adds to the room under the jaw head. The default is 0.15 mm.",
        "Prong relief depth": "How far the relief slots beside and between the prongs reach up into the insert from its bottom, in mm. The slots are 0.8 mm wide beside each prong and reach 0.5 mm in front of the prongs, so above the ledge the prongs stand free and bend over this height. A deeper relief lets the prongs bend further without cracking, but takes more of the backbone away above the plug. At 0 there are no relief slots. The default is 4 mm.",
        "Plug clearance": "The gap, in mm, between the plug and the walls of the plug slot in the ledge, on each side. A smaller gap holds the insert more precisely but may not let the plug in if your printer prints wide; a larger one is looser. The page keeps the hook depth at least the plug clearance plus 0.2 mm, so that the hooks still catch under the ledge, and makes the insert thicker when the plug would come too close to the front edge of the jaw head. The default is 0.2 mm.",
        "Pocket clearance": "The gap, in mm, between each side of the insert and the side wall of its pocket, along X. A smaller gap holds the insert straighter but may not let it in if your printer prints wide; a larger one lets it wobble. There is no gap at the back, since the preload presses the insert against the back wall. A larger clearance also leaves less room for the face: the face can be no wider than the two central arms less a head wall and the pocket clearance on each side. The default is 0.15 mm.",
        "Nozzle size": "The diameter of your printer's nozzle: 0.2, 0.4, 0.6 or 0.8 mm. The page uses it for one thing, the automatic line width, which is 1.05 times the nozzle diameter (0.42 mm for a 0.4 mm nozzle). That line width turns a number of printed lines into a wall thickness for the springs and for the spring grid, so the same number of lines gives a thicker wall with a bigger nozzle. It changes nothing when you set the line width yourself. The default is 0.4 mm.",
        "Line width": "The width of one printed line of a spring wall, in mm. With 0 it is automatic: 1.05 times the nozzle diameter, which is 0.42 mm for a 0.4 mm nozzle (0.21, 0.63 and 0.84 mm for the other nozzles). Any other value is used as it is, at least 0.2 mm and at most 1.2 mm. Set it to the wall line width of your slicer if that differs, so that a spring wall of n lines prints as n whole lines. A spring wall is the number of lines times this width, in the Springs section and in the spring grid. The default is 0, which is automatic.",
        "Base color": "The color of the base in the preview and in the downloaded 3MF, where the base is a named part so your slicer can give it its own filament. It also colors the PETG test pieces and the spring grid. The color does not change the geometry. The default is blue (#3A7CA5).",
        "Backbone color": "The color of the PLA backbone of a jaw insert in the preview and in the downloaded 3MF, where the backbone is a named part so your slicer can give it its own filament. It also colors the backbones in the Assembly preview and on the test plate. The color does not change the geometry. The default is light grey (#E8E8E8).",
        "Face color": "The color of the soft TPU face of a jaw insert in the preview and in the downloaded 3MF, where the face is a named part so your slicer can give it its own filament. It also colors the faces in the Assembly preview and on the test plate. The color does not change the geometry. The default is red (#D1495B).",
        "Label font weight": "The weight of the Orbitron lettering of the labels on the spring grid: Regular, Medium, SemiBold, Bold, ExtraBold or Black. The labels are raised 0.6 mm and name the sample, w1, w2 and w3 for the spring wall and t4.0 for the base thickness. Heavier weights have thicker letter lines, which print more reliably at this small size. The setting only appears on the spring grid tab. The default is Bold.",
        "Spring thickness minimum": "The fewest printed lines in a spring wall of the grid, from 1 to 8. The grid has one column for each line count from this minimum to the maximum. A column is labelled w and its line count, so w1 is a wall of one line, w2 of two lines and w3 of three lines. The wall thickness is the line count times the line width of the Printer section, which is 0.42 mm, 0.84 mm and 1.26 mm for w1 to w3 at the defaults. The maximum is raised to at least the minimum, and the counts are lowered when the thickest wall would not fit in its arm with 1 mm to spare. The setting only appears on the spring grid tab. The default is 1 line.",
        "Spring thickness maximum": "The most printed lines in a spring wall of the grid, from 1 to 8. The grid has one column for each line count from the minimum to this maximum, labelled w and its line count, so a maximum of 3 gives the columns w1, w2 and w3. More columns make a wider grid and a longer print. The page lowers the maximum, and if needed the minimum, when the thickest wall would not fit in its arm with 1 mm to spare. The setting only appears on the spring grid tab. The default is 3 lines.",
        "Base thickness start": "The base thickness of the first row of the grid, from 4 to 15 mm, the same range as the base height. Each row has one thickness, which is the height of its blocks and its springs, so a thicker row makes stiffer springs. The label t and the thickness with one decimal, such as t4.0, is raised on the upper block of each sample. The end thickness is raised to at least the start. The setting only appears on the spring grid tab. The default is 4 mm.",
        "Base thickness end": "The base thickness of the last row of the grid, from 4 to 15 mm. The rows step evenly from the start thickness to this one, and each row is labelled t and its thickness with one decimal, such as t8.0. The page raises it to at least the start thickness, and with equal values the grid has a single row. The setting only appears on the spring grid tab. The default is 8 mm.",
        "Base thickness variations": "How many rows of different base thickness the grid has, from 1 to 6, spaced evenly from the start to the end thickness: 3 rows at the defaults are t4.0, t6.0 and t8.0. Each thickness is rounded to 0.1 mm, as its label shows it, so a small range with many variations gives fewer rows. One variation gives a single row at the start thickness. The setting only appears on the spring grid tab. The default is 3.",
        "Assembly opening": "How far the Assembly preview is squeezed open, in percent of the opening travel. At 0 the jaws sit in their installed state and at 100 they are open by the full opening travel, so at the default travel of 6 mm, 50 percent shows the jaws open by 3 mm. The assembly is a preview and not a part to print, and this setting changes nothing in the printed parts. It only appears on the Assembly tab. The default is 50 percent.",
    ]

    static let expectedAlts: [String: String] = [
        "Beam lines": "A serpentine spring run with its wall thickness marked in printed lines",
        "Spring length": "The gap between an arm tip and the opposite spine, marked as the spring length",
        "Folds": "A serpentine spring with its runs numbered and one fold gap marked",
        "Spring edge margin": "A spring run stopping short of the edge of its arm, with the margin marked",
        "Opening travel": "The clamp gap with the pad and the other half's jaw head, with the opening travel marked",
        "Width": "The base seen from above, with its overall width along X marked",
        "Depth": "The base seen from above, with its overall depth along the squeeze axis marked",
        "Height": "A section along the central arm of half A, with the thickness of the base marked",
        "Arms per half": "The base seen from above, with the arms of each half numbered",
        "Spine thickness": "The base seen from above, with the thickness of a spine marked",
        "Guide clearance": "A close-up of three arms from above, with the guide gap between two of them marked",
        "Relief clearance": "A close-up of three arms from above, with the relief gap between two of them marked",
        "Thumbrest height": "A section along the central arm of half A, with the height of the pad marked",
        "Z clearance": "A section across the guides test piece, with the gap under its bridge marked",
        "Insert thickness": "A section through the two jaw heads with the inserts installed, with the insert thickness marked",
        "Preload": "A section through the two empty jaw heads as printed, with the overlap of two inserts marked as the preload",
        "Face width": "The jaw heads seen from above with the inserts installed, with the face width marked",
        "Jaw height": "A section through a jaw head and its insert, with the height of the jaw above the head marked",
        "Pocket depth": "A section through the empty jaw heads, with the depth of a pocket marked",
        "Head wall thickness": "A section through a jaw head and its insert, with the thickness of the back wall marked",
        "Face layer thickness": "A section through the two inserts, with the thickness of the face layer marked",
        "Vertical grooves": "The face of a jaw insert seen from the clamp gap, with the vertical grooves numbered",
        "Horizontal grooves": "The face of a jaw insert seen from the clamp gap, with the horizontal grooves numbered",
        "Groove width": "The face of a jaw insert seen from the clamp gap, with the width of a groove marked",
        "Groove depth": "A section across the face of a jaw insert from above, with the depth of a groove marked",
        "Neck thickness": "A section along a prong of the plug, with the thickness of the neck above the ledge marked",
        "Hook depth": "A section across the plug in the ledge, with how far a hook reaches past its prong marked",
        "Prong thickness": "A section across the plug in the ledge, with the thickness of a prong marked",
        "Prong gap": "A section across the plug in the ledge, with the gap between the prongs marked",
        "Ledge thickness": "A section across the plug in the ledge, with the thickness of the ledge marked",
        "Hook length": "A section across the plug in the ledge, with the length of a hook marked",
        "Hook clearance": "A section across the plug in the ledge, with the gap between a hook and the underside of the ledge marked",
        "Prong relief depth": "A section across the plug in the ledge, with the height of the relief slots marked",
        "Plug clearance": "A section across the plug in the ledge, with the gap between a prong and the plug slot marked",
        "Pocket clearance": "A section across the jaw head at the side of the pocket, with the gap between the insert and the pocket wall marked",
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
            let head = declaration.components(separatedBy: "\n    var ")[0]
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
        #expect(HelpCatalog.entries.filter { $0.diagram == nil }.map(\.section).allSatisfy(Self.textOnlySections.contains))
        #expect(HelpCatalog.entries.filter { $0.diagram == nil }.count == 12)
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
            "Spine thickness": mm(d.spineThickness), "Guide clearance": mm(d.guideClearance),
            "Relief clearance": mm(d.reliefClearance), "Thumbrest height": mm(d.thumbrestHeight),
            "Z clearance": mm(d.zClearance), "Insert thickness": mm(d.insertThickness), "Preload": mm(d.preload),
            "Face width": mm(d.faceWidth), "Jaw height": mm(d.jawHeight), "Pocket depth": mm(d.pocketDepth),
            "Head wall thickness": mm(d.headWall), "Face layer thickness": mm(d.faceLayer),
            "Vertical grooves": "The default is \(d.verticalGrooves) grooves.",
            "Horizontal grooves": "The default is \(d.horizontalGrooves) grooves.",
            "Groove width": mm(d.grooveWidth), "Groove depth": mm(d.grooveDepth),
            "Neck thickness": mm(d.neckThickness), "Hook depth": mm(d.hookDepth), "Prong thickness": mm(d.prongThickness),
            "Prong gap": mm(d.prongGap), "Ledge thickness": mm(d.ledgeThickness), "Hook length": mm(d.hookLength),
            "Hook clearance": mm(d.hookClearance), "Prong relief depth": mm(d.reliefDepth),
            "Plug clearance": mm(d.plugClearance), "Pocket clearance": mm(d.pocketClearance),
            "Nozzle size": "The default is \(d.nozzle.displayName).",
            "Line width": "The default is \(SVG.num(d.lineWidth)), which is automatic.",
            "Base color": "The default is blue (#3A7CA5).",
            "Backbone color": "The default is light grey (#E8E8E8).",
            "Face color": "The default is red (#D1495B).",
            "Label font weight": "The default is \(d.labelWeight.displayName).",
            "Spring thickness minimum": "The default is \(d.springGridMinLines) line.",
            "Spring thickness maximum": "The default is \(d.springGridMaxLines) lines.",
            "Base thickness start": mm(d.springGridHeightStart),
            "Base thickness end": mm(d.springGridHeightEnd),
            "Base thickness variations": "The default is \(d.springGridHeightCount).",
            "Assembly opening": "The default is \(SVG.num(SprueHolderDesign.defaultPreviewOpening * 100)) percent.",
        ]
    }

    @Test func `each text outside the Springs section ends with the default of its parameter, text-only ones too`() {
        let sentences = Self.defaultSentences
        for entry in HelpCatalog.entries where entry.section != "Springs" {
            let sentence = sentences[entry.label]
            #expect(sentence != nil, "\(entry.label) has a default")
            #expect(entry.text.hasSuffix(sentence ?? "?"), "\(entry.label): \(sentence ?? "")")
        }
        #expect(sentences.count == Self.labels.count - 5)
        // Control: another value is not the default
        #expect(!HelpCatalog.entries[0].text.hasSuffix("The default is 71 mm."))
    }

    @Test func `the numbers the texts quote agree with the layout at the defaults`() throws {
        let v = SprueHolderInput.defaults.validated()
        let layout = SprueHolderLayout(v)
        // The pad top, from the thumbrest text
        #expect(SVG.num(layout.raisedTopZ) == "14.4")
        let thumbrest = try #require(HelpCatalog.entries.first { $0.label == "Thumbrest height" })
        #expect(thumbrest.text.contains("\(SVG.num(v.height)) + \(SVG.num(v.zClearance)) + \(SVG.num(v.thumbrestHeight)) = \(SVG.num(layout.raisedTopZ)) mm"))
        // The widest face, from the face width text
        #expect(layout.maxFaceWidth.rounded() == 17 && layout.maxFaceWidth >= v.faceWidth)
        #expect(HelpCatalog.entries.first { $0.label == "Face width" }!.text.contains("about 17 mm at the defaults"))
        // The defaults are not changed by validation, so the texts describe what the page builds
        let d = SprueHolderInput.defaults
        #expect(v.width == d.width && v.depth == d.depth && v.thumbrestHeight == d.thumbrestHeight)
        #expect(v.insertThickness == d.insertThickness && v.faceLayer == d.faceLayer && v.faceWidth == d.faceWidth)
        #expect(v.reliefClearance == d.reliefClearance)
        // Control: the pad top is not the thumbrest height alone
        #expect(layout.raisedTopZ != v.thumbrestHeight)
    }

    @Test func `the numbers the groove and snap fit texts quote agree with the code`() throws {
        func text(_ label: String) throws -> String { try #require(HelpCatalog.entries.first { $0.label == label }).text }
        // The groove counts allowed at the defaults
        var many = SprueHolderInput.defaults
        many.verticalGrooves = 20
        many.horizontalGrooves = 20
        let v = many.validated()
        #expect(v.verticalGrooves == 8 && v.horizontalGrooves == 11)
        #expect(try text("Vertical grooves").contains("which is 8 at the defaults"))
        #expect(try text("Horizontal grooves").contains("which is 11 at the defaults"))
        // The deepest groove at the default face layer
        var deep = SprueHolderInput.defaults
        deep.grooveDepth = 1.5
        #expect(abs(deep.validated().grooveDepth - 1.2) < 1e-9)
        #expect(try text("Groove depth").contains("at most 1.2 mm deep"))
        // The neck: 1 mm long, and the plug half the insert thickness, 3 mm at the defaults
        #expect(JawInsertDesign.neckLength == 1)
        #expect(SprueHolderLayout(.defaults).plugLength == 3)
        #expect(try text("Neck thickness").contains("a 1 mm long piece") && text("Neck thickness").contains("3 mm at the defaults"))
        // The relief slots: 0.8 mm beside each prong, 0.5 mm in front of the prongs
        #expect(JawInsertDesign.reliefWidth == 0.8 && JawInsertDesign.reliefLead == 0.5)
        #expect(try text("Prong relief depth").contains("0.8 mm wide beside each prong and reach 0.5 mm in front"))
        // The hook floor and the prong gap floor
        var shallow = SprueHolderInput.defaults
        shallow.hookDepth = 0.3
        shallow.plugClearance = 0.4
        shallow.prongGap = 0.8
        let s = shallow.validated()
        #expect(abs(s.hookDepth - 0.6) < 1e-9 && abs(s.prongGap - 1.2) < 1e-9)
        // The head stands the hook length plus the hook clearance plus 1 mm above the arms
        let layout = SprueHolderLayout(.defaults)
        #expect(abs(layout.headBottomZ - (8 + 2 + 0.15 + 1)) < 1e-9)
        // The groove and snap fit defaults are not changed by validation
        let d = SprueHolderInput.defaults, w = d.validated()
        #expect(w.verticalGrooves == d.verticalGrooves && w.horizontalGrooves == d.horizontalGrooves)
        #expect(w.grooveDepth == d.grooveDepth && w.hookDepth == d.hookDepth && w.prongGap == d.prongGap)
        // Control: the vertical count is not the horizontal one
        #expect(v.verticalGrooves != v.horizontalGrooves)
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
        for (label, hex) in [("Base color", "#3A7CA5"), ("Backbone color", "#E8E8E8"), ("Face color", "#D1495B")] {
            #expect(source.contains("Color(hex: \"\(hex)\")"), "\(label)")
            let text = try Self.text(label)
            #expect(text.contains("(\(hex))") && text.contains("does not change the geometry"), "\(label)")
            #expect(text.contains("downloaded 3MF"), "\(label)")
        }
        let design = try Self.source("Sources/SprueHolderModels/TestPieceDesign.swift")
        #expect(design.contains("color: input.baseColor") && design.contains("color: input.backboneColor") && design.contains("color: input.faceColor"))
        #expect(try Self.text("Base color").contains("PETG test pieces and the spring grid"))
        // Control: a color text is not about line width
        #expect(try !Self.text("Base color").contains("line width"))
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

    @Test func `the Assembly opening text agrees with the preview and its tab`() throws {
        let d = SprueHolderInput.defaults
        let text = try Self.text("Assembly opening")
        #expect(SprueHolderDesign.defaultPreviewOpening == 0.5 && d.openingTravel == 6)
        #expect(text.contains("at the default travel of 6 mm, 50 percent shows the jaws open by 3 mm"))
        let design = SprueHolderDesign(d)
        // The squeeze at 0 percent is the preload alone, and each percent adds travel
        #expect(design.assemblySqueeze(opening: 0) == d.preload)
        #expect(abs(design.assemblySqueeze(opening: 0.5) - (d.preload + 3)) < 1e-9)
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
        // Printer and Colors are project parameters, declared before the first model
        for label in ["Nozzle size", "Line width", "Base color", "Backbone color", "Face color"] {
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
            "width": "The size of the base along X.",
            "depth": "The size of the base along the squeeze axis.",
            "height": "The thickness of the base plate along Z.",
            "arms-per-half": "How many arms each half has.",
            "spine-thickness": "The thickness of the bar that joins the arms.",
            "guide-clearance": "The tight gap on the guiding side of an arm.",
            "relief-clearance": "The free gap that keeps an arm from rubbing.",
            "thumbrest-height": "How far the pad rises above the Z clearance.",
            "z-clearance": "The gap under a guides test piece bridge.",
            "insert-thickness": "The thickness of the insert, back to face.",
            "preload": "How far two inserts overlap at rest.",
            "face-width": "The width of the clamping face along X.",
            "jaw-height": "How far the insert stands above its head.",
            "pocket-depth": "How deep the insert sits in its jaw head.",
            "head-wall": "The wall of the jaw head behind the insert.",
            "face-layer": "The thickness of the TPU layer on the face.",
            "vertical-grooves": "How many grooves run up the face.",
            "horizontal-grooves": "How many grooves run across the face.",
            "groove-width": "The width of one groove.",
            "groove-depth": "How deep a groove cuts into the face layer.",
            "neck-thickness": "The thin part of a prong above the ledge.",
            "hook-depth": "How far a hook reaches out past its prong.",
            "prong-thickness": "The thickness of one prong along X.",
            "prong-gap": "The gap that lets the prongs close.",
            "ledge-thickness": "The thickness of the pocket floor.",
            "hook-length": "From the locking face of a hook to its tip.",
            "hook-clearance": "The gap between a hook and the ledge above it.",
            "relief-depth": "How high the relief slots reach.",
            "plug-clearance": "The gap between a prong and the plug slot.",
            "pocket-clearance": "The gap beside the insert in its pocket.",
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

    @Test func `opening travel: the gap between the pad and the back wall is travel times scale`() throws {
        for input in [SprueHolderInput.defaults, changed { $0.openingTravel = 8 }] {
            let v = input.validated()
            let root = Self.root("opening-travel", input)
            let scale = ParameterDiagrams.travelScale
            let pad = try #require(root.all("rect").first { $0.attributes["data-role"] == "pad" })
            let wall = try #require(root.all("rect").first { $0.attributes["data-role"] == "head-b" })
            let gap = pad.number("y")! - (wall.number("y")! + wall.number("height")!)
            #expect(abs(gap - v.openingTravel * scale) < 0.01)
            let line = try #require(Self.dimension(root, "travel"))
            #expect(abs(Self.length(line) - v.openingTravel * scale) < 0.01)
            #expect(Self.dimensionText(root, "travel") == "Opening travel = \(SVG.num(v.openingTravel)) mm")
            #expect(Self.isComplete(root, "travel"))
            // The jaws touch in the installed state: the two faces end on the same line
            let faceA = try #require(root.all("rect").first { $0.attributes["data-role"] == "face-a" })
            let faceB = try #require(root.all("rect").first { $0.attributes["data-role"] == "face-b" })
            #expect(abs((faceA.number("y")! + faceA.number("height")!) - faceB.number("y")!) < 0.01)
            #expect(abs(faceA.number("width")! - v.faceWidth * scale) < 0.01)
            #expect(root.all("text").contains { $0.allText == "Clamp gap (\(HolderPart.clampGap.number))" })
            #expect(root.all("text").contains { $0.allText == "Pad (\(HolderPart.pad.number))" })
            #expect(root.all("text").contains { $0.allText == "Back wall (\(HolderPart.backWall.number))" })
        }
        // Control: the travel changes the gap and the number
        let a = Self.root("opening-travel"), b = Self.root("opening-travel", changed { $0.openingTravel = 8 })
        #expect(Self.dimensionText(a, "travel") != Self.dimensionText(b, "travel"))
        #expect(Self.length(Self.dimension(a, "travel")!) != Self.length(Self.dimension(b, "travel")!))
    }

    @Test func `the diagrams use the defaults the owner sees`() {
        #expect(Self.dimensionText(Self.root("beam-lines"), "wall") == "t = 0.84 mm")
        #expect(Self.dimensionText(Self.root("spring-length"), "length") == "L = 14 mm")
        #expect(Self.dimensionText(Self.root("spring-edge-margin"), "margin-left") == "0.5 mm")
        #expect(Self.dimensionText(Self.root("opening-travel"), "travel") == "Opening travel = 6 mm")
        #expect(Self.dimensionText(Self.root("folds"), "fold-gap") == "g = 1.79 mm")
        #expect(ParameterDiagrams.svg(for: "nothing", input: .defaults) == nil)
    }
}

enum ResourceCheck {
    /// Whether the package resource bundle of the models target has the file.
    static func inModuleBundle(_ name: String) -> Bool {
        HelpCatalog.resourceURL(of: name) != nil
    }
}
