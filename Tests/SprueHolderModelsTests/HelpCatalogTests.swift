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
        "Width": "The size of the base along X: a wider base has wider arms and softer springs, and the page widens it when the tab slots need room. The default is 47.35 mm.",
        "Spring sections": "How many spring sections sit across the base, from 2 to 4: each adds a spring to each half, so the base gets wider and clamps harder. The default is 2 sections.",
        "Depth": "The size of the base along the squeeze axis; the page makes it deeper when the springs and tab slots need room. The default is 64.35 mm.",
        "Height": "The thickness of the base plate: a taller base is sturdier, with longer tabs and stiffer springs. The default is 8 mm.",
        "Arms per half": "The working arms on each half, each with one spring and one tab slot: more arms make a stiffer, wider base. The default is 2 arms on each half.",
        "Spine thickness": "The thickness of the bar that joins the arms of each half: a thicker spine is stronger but can make the base deeper. The default is 4 mm.",
        "Guide clearance": "The tight gap that keeps the halves in line as they slide: too small can bind, too large wobbles. The default is 0.25 mm.",
        "Relief clearance": "The wider gap that keeps neighbouring arms from rubbing, at least 0.2 mm wider than the guide clearance. The default is 0.8 mm.",
        "Thumbrest height": "How high each thumb pad, where you press to open the jaws, rises above the arms. The default is 4 mm.",
        "Z clearance": "The vertical gap under the jaw bars and pads where they pass over the other half: smaller holds tighter, larger is looser. The default is 0.4 mm.",
        "End arm width": "The width of the solid arm at each side of the base, which hides the outer springs. The default is 5 mm.",
        "Rear radius": "The rounding of the rear corners of the base and the end arm tips; 0 gives square corners. The default is 4 mm.",
        "Pocket corner radius": "The rounding of the inside corner where each arm meets its spine; 0 gives square corners. The default is 0.65 mm.",
        "Arm tip radius": "The rounding of the corners at each working arm tip, at most the spring edge margin; 0 gives square corners. The default is 0.5 mm.",
        "Beam lines": "The wall thickness of each spring run, in printed lines of the Printer line width. More lines make a much stiffer spring: compare them with the spring grid test.",
        "Spring length": "How long each spring is at rest, from an arm tip to the opposite spine. A longer spring is softer and travels further but makes the base deeper.",
        "Folds": "The number of straight runs in each spring. More folds make a softer spring that strains less; fewer make it stiffer.",
        "Spring edge margin": "How far the spring runs stop short of the edge of their arm, in mm. A larger margin keeps the spring clear of the next arm but makes it stiffer.",
        "Opening travel": "How far the jaws open when you squeeze the base: more travel fits thicker sprues but strains the springs more. The default is 5 mm.",
        "Spring root fillet": "The radius of the fillets where each spring meets the base, which spread the strain at its ends; 0 leaves square corners. The default is 0.5 mm.",
        "Skin thickness": "The thickness of the soft TPU skin over each pad: thicker feels softer, and the page thins it where the pad curve is too tight. The default is 1.7 mm.",
        "Skin keys": "How many dovetail keys lock the TPU skin to the core; the page fits fewer when they do not fit along the curve. The default is 2 keys.",
        "Key depth": "How far each skin key reaches into the core: deeper keys hold better, and the page makes them shallower to fit. The default is 0.6 mm.",
        "Insert thickness": "The thickness of a jaw, backbone plus TPU face: a thicker jaw is stiffer but can make the base deeper. The default is 6 mm.",
        "Preload": "How far the jaws overlap at rest, so they press together when installed: more clamps harder but uses spring travel. The default is 2 mm.",
        "Jaw corner radius": "The rounding of the top corners of the jaw bar: rounder is gentler on parts near the sprue but leaves less face. The default is 3 mm.",
        "Face layer thickness": "The thickness of the soft TPU on the clamping face: thicker grips uneven sprues better but leaves less backbone. The default is 3 mm.",
        "Pad style": "The shape of the grip pads: Square grips with the most area, Rounded flexes more where grooves cross, Circular grips at many small points. The default is Square.",
        "Pad slope": "How far the pad walls lean in, from 0 to 45 degrees: sloped pads are stiffer and press a smaller top into the sprue. The default is 0°.",
        "Pad rows": "How many rows of pads the face has, from 1 to 6: more rows make a taller jaw that reaches further between parts. The default is 2 rows.",
        "Pad columns": "How many columns of Square or Rounded pads fill the face, from 1 to 24: more columns make narrower pads. The default is 6 columns.",
        "Pad length": "The length of each Square or Rounded pad up the face; with the pad rows it sets the jaw height. The default is 4.55 mm.",
        "Pad diameter": "The size of each Circular pad: smaller pads grip at more points, larger ones are stiffer and make a taller jaw. The default is 5 mm.",
        "Pad arrangement": "How Circular pads are laid out: on a Square grid, or on a Diamond grid that packs the rows closer for a lower jaw. The default is Square.",
        "Groove width": "The space between neighbouring pads: wider grooves let the face give more around the sprue but leave smaller pads. The default is 2.5 mm.",
        "Pad height": "How high the top row of pads stands; each lower row is 0.2 mm shorter, so the jaws grip along their whole height. The default is 1 mm.",
        "Jaw code": "Engraves a short code of the pad settings, such as S6x2H10S0, on the back of each jaw so you can pair matching jaws. The default is on.",
        "Pad height step": "How much shorter each lower row of pads is than the row above it; 0 gives every row the pad height. The default is 0.2 mm.",
        "Tab thickness": "The thickness of each jaw tab, at most the backbone thickness: a thicker tab holds the jaw upright more firmly. The default is 3 mm.",
        "Tab width": "The width of each jaw tab: a wider tab is steadier, and the page widens the base to make room for it. The default is 6 mm.",
        "Tab recess": "How far the tab ends stay above the bed, so they never stick out below the base. The default is 0.4 mm.",
        "Slot clearance": "The play between a jaw tab and its slot: print Test: slot sweep and Test: jaw, then use the hole the jaw slides into without rattling. The default is 0.35 mm.",
        "Slot wall": "The least material between a tab slot and the tip of its arm: thicker is stronger, thinner allows a shallower base. The default is 3 mm.",
        "Label slots": "Cuts three dovetail slots into each spine for the sprue labels; when they do not fit, the Base description says why. The default is on.",
        "Label clearance": "The play between a label tail and its slot: print Test: label slots and use the slot the test label clicks into without rattling. The default is 0.25 mm.",
        "Nozzle size": "The diameter of your printer's nozzle, which sets the automatic line width: 1.05 times the nozzle. The default is 0.4 mm.",
        "Line width": "The width of one printed spring line: 0 uses 1.05 times the nozzle, or enter your slicer's wall line width. The default is 0, which is automatic.",
        "Core color": "The color of the PETG base core in the preview and the downloaded 3MF; it does not change the geometry. The default is blue (#3A7CA5).",
        "Skin color": "The color of the TPU rear skin in the preview and the downloaded 3MF; it does not change the geometry. The default is dark grey (#2E2E33).",
        "Backbone color": "The color of the jaw backbone and the label plates in the preview and the downloaded 3MF; it does not change the geometry. The default is light grey (#E8E8E8).",
        "Face color": "The color of the TPU jaw face and the label text in the preview and the downloaded 3MF; it does not change the geometry. The default is red (#D1495B).",
        "Multi-material": "On, each model has a named part per filament, such as a PETG core and a TPU skin; off, each model is one part for a single filament. The default is on.",
        "Label font weight": "The weight of the small raised labels on the spring grid: heavier weights print more reliably. The default is Bold.",
        "Spring thickness minimum": "The thinnest spring wall of the grid, in lines, from 1 to 8; the columns are labelled w1, w2 and so on. The default is 1 line.",
        "Spring thickness maximum": "The thickest spring wall of the grid, in lines, from 1 to 8: more columns make a wider grid. The default is 3 lines.",
        "Base thickness start": "The base thickness of the first grid row, from 4 to 15 mm; each row is labelled with its thickness, such as t4.0. The default is 4 mm.",
        "Base thickness end": "The base thickness of the last grid row, from 4 to 15 mm; the same value as the start gives one row. The default is 8 mm.",
        "Base thickness variations": "How many rows the grid has, from 1 to 6, spaced evenly from the start to the end thickness. The default is 3.",
        "Assembly opening": "How far the preview is squeezed open, in percent of the opening travel; it does not change the printed parts. The default is 50 percent.",
        "Label type": "What to print: Letters (A to Z), Numbers (0 to 9), one Character, a Label plate, or the Standard set (half of what any kit needs; print twice). The default is Letters.",
        "Label font": "The font of the label text: Orbitron, Inter, Noto Sans (the most characters) or Liberation Mono (equal widths). The default is Orbitron.",
        "Character": "The one character on a Character label; leave it empty for a blank plate that closes a slot. The default is A.",
        "Label text": "The text of a Label plate, up to 16 characters or 32 with Word wrap on; the plate takes one to three tails and grows to fit. The default is A1.",
        "Word wrap": "Sets a Label text too wide for one line on two lines, split at the space nearest its middle, and allows 32 characters instead of 16. The default is off.",
        "Text style": "Inset cuts the text into the label face; Raised stands it out from the face. The default is Inset.",
        "Inset depth": "How deep the inset text is cut into the face, from 0.4 to 1 mm: deeper reads better but leaves a thinner plate. The default is 0.8 mm.",
        "Raised height": "How far raised text stands out, from 0.4 to 1.2 mm; above 0.8 mm the letters shrink a little to fit. The default is 0.6 mm.",
        "Hull height": "The height of the solid layer under raised text, which bridges the gaps inside the letters. The default is 0.4 mm.",
        "Border width": "The width of the rim around raised text; a rim wider than 0.8 mm makes the text smaller. The default is 0.8 mm.",
        "Character height": "The height of the capital letters, from 6 to 11 mm; the page lowers it when the text would not fit the face. The default is 11 mm.",
        "Slot sweep start": "The clearance of the first hole of the slot sweep, from 0.05 to 0.6 mm. The default is 0.2 mm.",
        "Slot sweep step": "How much the clearance grows from one hole to the next. The default is 0.05 mm.",
        "Slot sweep holes": "How many holes the slot sweep has, from 1 to 12, left to right. The default is 7 holes.",
        "Label slot sweep start": "The clearance of the first slot of the label slot test, from 0.05 to 0.6 mm. The default is 0.2 mm.",
        "Label slot sweep step": "How much the clearance grows from one label slot to the next. The default is 0.05 mm.",
        "Label slot sweep slots": "How many label slots the test has, from 1 to 12, left to right. The default is 7 slots.",
    ]

    @Test func `the Jaw code text names the format, the unit, the depth and the plain back, and its numbers are the design's`() throws {
        let text = try #require(HelpCatalog.entries.first { $0.label == "Jaw code" }).text
        let d = SprueHolderInput.defaults
        #expect(text.contains("S6x2H10S0") && JawCode.text(for: d) == "S6x2H10S0")
        #expect(JawCode.depth == 0.6)
        // The fields in order: style, grid, height, slope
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
        var low = SprueHolderInput.defaults
        low.thumbrestHeight = 0
        let lowLayout = SprueHolderLayout(low.validated())
        #expect(abs(lowLayout.crestZ - low.height - (low.zClearance + 3)) < 1e-9)
        // The working arm and the run span, as the texts quote them
        #expect(SVG.num(layout.armWidth) == "8.75" && SVG.num(layout.armWidth - 2 * v.springMargin) == "7.75")
        // The widths the page raises the base to for 3, 4 and 5 arms per half, and the default
        // width is the narrowest for the default arms
        var widths: [String] = []
        for arms in [3, 4, 5] {
            var input = SprueHolderInput.defaults
            input.armsPerHalf = arms
            widths.append(SVG.num(input.validated().width))
        }
        #expect(widths.allSatisfy { Double($0)! > SprueHolderInput.defaults.width })
        #expect(try text("Width").contains("the page widens it when the tab slots need room"))
        var narrow = SprueHolderInput.defaults
        narrow.width = SprueHolderLimits.width.lowerBound
        #expect(narrow.validated().width == SprueHolderInput.defaults.width)
        // The default depth is the shallowest that keeps the slot walls
        #expect(layout.minimumDepth == v.depth)

        // The default depth already holds the slot walls and the arm and pad floors
        #expect(layout.minimumDepth <= v.depth && layout.armLength >= 4 && layout.padFront(of: .a) >= v.spineThickness + 1)
        // The opening travel is the gap between a pad front and the back of the other jaw bar, installed
        let installedGap = (layout.backY(of: .b) - v.preload / 2) - (layout.padFront(of: .a) + v.preload / 2)
        #expect(abs(installedGap - v.openingTravel) < 1e-9)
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
        #expect(text.contains("from \(SprueHolderLimits.springSections.lowerBound) to \(SprueHolderLimits.springSections.upperBound)"))
        // Every working arm keeps the default arm width
        let arm = SprueHolderLayout(.defaults).armWidth
        for n in SprueHolderLimits.springSections {
            var input = SprueHolderInput.defaults
            input.armsPerHalf = n
            input.width = SprueHolderInput.width(forSections: n)
            let v = input.validated()
            #expect(abs(SprueHolderLayout(v).armWidth - arm) < 1e-9 && v.width == input.width, "\(n)")
            // One tab per section
            #expect(JawDesign(v).tabCenters.count == n, "\(n)")
        }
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
        // Wider grooves make a taller jaw, narrower Square and Rounded pads and fewer round pads
        var wide = d
        wide.grooveWidth = 3
        #expect(wide.validated().jawHeight > d.jawHeight && wide.validated().padWidth < d.padWidth)
        var wider = d
        wider.grooveWidth = 1.5
        #expect(SVG.num(d.padWidth) == "5.81" && SVG.num(wider.validated().padWidth) == "6.64" && wider.validated().padColumns == 6)
        #expect(PadLayout.fittingCount(length: d.width, size: 5, spacing: 3) < PadLayout.fittingCount(length: d.width, size: 5, spacing: 1))
        // The tallest top row at a face layer of 1.6 mm: one printed line stays under it
        var deep = SprueHolderInput.defaults
        deep.faceLayer = 1.6
        deep.padHeight = 1.5
        #expect(abs(deep.validated().padHeight - 1.18) < 1e-9)
        #expect(abs(JawDesign(deep).padHeight - 1.18) < 1e-9 && deep.effectiveLineWidth == 0.42)
        // At the default face layer the tallest pads are the limit of the page
        var deepest = SprueHolderInput.defaults
        deepest.padHeight = SprueHolderLimits.padHeight.upperBound
        #expect(deepest.validated().padHeight == 1.5 && SprueHolderInput.defaults.maximumPadHeight > 1.5)
        // The groove defaults are not changed by validation
        let w = d.validated()
        #expect(w.grooveWidth == d.grooveWidth && w.padHeight == d.padHeight)
    }

    @Test func `the numbers the pad height and pad height step texts quote agree with the rows of the jaw`() throws {
        let d0 = SprueHolderInput.defaults
        func text(_ label: String) throws -> String { try #require(HelpCatalog.entries.first { $0.label == label }).text }
        let height = try text("Pad height"), step = try text("Pad height step")
        #expect(height.contains("each lower row is \(SVG.num(d0.padHeightStep)) mm shorter") && step.contains("0 gives every row the pad height"))
        let d = SprueHolderInput.defaults
        func heights(_ edit: (inout SprueHolderInput) -> Void) -> [String] {
            var input = d
            edit(&input)
            return JawDesign(input).rowHeights.map { SVG.num($0) }
        }
        // The step of the release page, and the heights of 2 and 3 rows at the defaults
        #expect(SVG.num(d.padHeightStep) == "0.2")
        #expect(heights { _ in } == ["1", "0.8"] && heights { $0.padRows = 3 } == ["1", "0.8", "0.6"])
        // The floor: with 6 rows the fourth to sixth rows are 0.4 mm
        #expect(SprueHolderLimits.minimumRowHeight == 0.4)
        #expect(heights { $0.padRows = 6; $0.padLength = 2; $0.padColumns = 24; $0.grooveWidth = 0.4 } == ["1", "0.8", "0.6", "0.4", "0.4", "0.4"])
        // The reason
        // The step's range and its place on the pages
        #expect(SprueHolderLimits.padHeightStep == 0...0.5)
        #expect(step.contains("0 gives every row the pad height") && heights { $0.padHeightStep = 0; $0.padRows = 3 } == ["1", "1", "1"])
        let page = try Self.source("Sources/sprue-holder/main.swift")
        #expect(page.contains("#if TEST_MODELS\n    @Parameter(\"Pad height step\", in: SprueHolderLimits.padHeightStep, step: 0.05, unit: \"mm\""))
    }

    @Test func `the numbers the pad rows and pad size texts quote agree with the code`() throws {
        func text(_ label: String) throws -> String { try #require(HelpCatalog.entries.first { $0.label == label }).text }
        let rows = try text("Pad rows"), columns = try text("Pad columns"), height = try text("Pad length")
        #expect(rows.contains("from \(SprueHolderLimits.padRows.lowerBound) to \(SprueHolderLimits.padRows.upperBound)"))
        #expect(height.contains("with the pad rows it sets the jaw height"))
        let d = SprueHolderInput.defaults
        func edited(_ edit: (inout SprueHolderInput) -> Void) -> SprueHolderInput {
            var input = SprueHolderInput.defaults
            edit(&input)
            return input.validated()
        }
        // The ranges
        #expect(SprueHolderLimits.padRows == 1...6)
        #expect(SprueHolderLimits.padColumns == 1...24 && columns.contains("from 1 to 24"))
        #expect(SprueHolderLimits.padLength == 2...20)
        // The default jaw from its rows, and 1 and 3 rows
        #expect(d.validated().jawHeight == 12)
        #expect(edited { $0.padRows = 1 }.jawHeight == 8 && SVG.num(edited { $0.padRows = 3 }.jawHeight) == "19.05")
        // The circular jaws of two rows
        let square = edited { $0.padStyle = .circular }, diamond = edited { $0.padStyle = .circular; $0.padArrangement = .diamond }
        #expect(SVG.num(square.jawHeight) == "15.4" && SVG.num(diamond.jawHeight) == "13.21")
        // The limits: 8 mm at least with centered rows, and 6 rows lowered to 4 at 26.1 mm
        #expect(SprueHolderLimits.jawHeight == 8...32)
        let six = edited { $0.padRows = 6 }
        #expect(six.padRows == 4 && SVG.num(six.jawHeight) == "26.1")
        // The cap of 120 pads: 20 columns keep 6 rows and 24 keep 5; round 2 mm pads at 85 mm make 35 columns and keep 3 rows
        func small(_ sections: Int, _ style: PadStyle = .square, columns: Int = 24) -> SprueHolderInput {
            edited { $0.armsPerHalf = sections; $0.width = SprueHolderInput.width(forSections: sections); $0.padStyle = style
                $0.padRows = 6; $0.padColumns = columns; $0.padLength = 2; $0.padDiameter = 2; $0.grooveWidth = 0.4 }
        }
        #expect(SprueHolderLimits.maximumPads == 120)
        #expect(small(4, columns: 20).padRows == 6 && small(4, columns: 24).padRows == 5 && small(4).padColumns == 24)
        #expect(JawDesign(small(4, .circular)).padLayout.columns == 35 && small(4, .circular).padRows == 3 && small(4).width == 85)
        // The columns of the defaults fill the face: 6 columns of 5.81 mm pads
        let cells = JawDesign(d).padCells
        #expect(Set(cells.map(\.x.lower)).count == 6 && cells[0].x.lower == 0 && cells.map(\.x.upper).max()! == d.width)
        #expect(SVG.num(d.padWidth) == "5.81" && d.padColumns == 6)
        // The most columns: 11 on the default jaw with 2.5 mm grooves, 19 on 85 mm
        #expect(SprueHolderLimits.minimumPadWidth == 2)
        #expect(SprueHolderInput.maximumPadColumns(faceWidth: 47.35, spacing: 2.5) == 11 && edited { $0.padColumns = 24 }.padColumns == 11)
        #expect(SprueHolderInput.maximumPadColumns(faceWidth: 85, spacing: 2.5) == 19 && small(4, columns: 24).padColumns == 24)
        #expect(edited { $0.armsPerHalf = 4; $0.width = 85; $0.padColumns = 24 }.padColumns == 19)
        // A wider jaw with the same columns has wider pads
        #expect(edited { $0.armsPerHalf = 4; $0.width = 85 }.padWidth > d.padWidth)
        // The bar of the default pads, and 6 mm pads
        #expect(SVG.num(edited { $0.padLength = 6 }.jawHeight) == "14.9")
    }

    @Test func `the numbers the pad texts quote agree with the code`() throws {
        func text(_ label: String) throws -> String { try #require(HelpCatalog.entries.first { $0.label == label }).text }
        let slope = try text("Pad slope"), style = try text("Pad style")
        #expect(style.contains("Square") && style.contains("Rounded") && style.contains("Circular"))
        #expect(slope.contains("from 0 to 45 degrees") && PadSlope.allCases.map(\.degrees).max() == 45)
        // The choices, with their names on the page
        #expect(PadStyle.allCases.map(\.displayName) == ["Square", "Rounded", "Circular"])
        #expect(PadSlope.allCases.map(\.degrees) == [0, 15, 30, 45])
        // The insets at the default pad height
        let d = SprueHolderInput.defaults
        #expect(d.padHeight == 1 && JawDesign(d).padHeight == 1)
        let insets = [PadSlope.degrees15, .degrees30, .degrees45].map { SVG.num($0.inset(depth: d.padHeight)) }
        #expect(insets == ["0.27", "0.58", "1"])
        // The least top and the examples where the page lowers the slope, for both rectangular styles
        #expect(SprueHolderLimits.minimumPadTop == 0.4)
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
        // The lower rows are inset by their own height: the second row of the defaults at 30 degrees
        let second = JawDesign(d).rowHeight(1)
        #expect(second == 0.8 && SVG.num(PadSlope.degrees30.inset(depth: second)) == "0.46")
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
        // The corner pads whose top would not hold 0.4 mm are left out
        var corner = d
        corner.padStyle = .rounded
        corner.padRows = 3; corner.padColumns = 24; corner.padLength = 2; corner.padSlope = .degrees30
        #expect(JawDesign(corner).droppedPadCount == 2 && JawDesign(d).droppedPadCount == 0)
        // Control: the default slope is kept
        #expect(d.validated().padSlope == d.padSlope)
    }

    @Test func `the numbers the circular pad texts quote agree with the code`() throws {
        func text(_ label: String) throws -> String { try #require(HelpCatalog.entries.first { $0.label == label }).text }
        let diameter = try text("Pad diameter"), arrangement = try text("Pad arrangement")
        #expect(diameter.contains("larger ones are stiffer and make a taller jaw") && arrangement.contains("Square grid") && arrangement.contains("Diamond grid"))
        let d = SprueHolderInput.defaults
        // The range and the jaws at the defaults
        #expect(SprueHolderLimits.padDiameter == 2...12)
        var circular = d
        circular.padStyle = .circular
        func rows(_ input: SprueHolderInput) -> [Int] {
            Dictionary(grouping: JawDesign(input).padCircleCenters) { ($0.y * 1e6).rounded() }.values.map(\.count).sorted()
        }
        let square = circular.validated()
        #expect(SVG.num(JawDesign(square).barZ.length) == "15" && SVG.num(square.jawHeight) == "15.4" && rows(circular) == [6, 6])
        circular.padArrangement = .diamond
        let diamond = circular.validated()
        #expect(SVG.num(diamond.jawHeight) == "13.21" && SVG.num(JawDesign(diamond).barZ.length) == "12.81" && rows(circular) == [4, 4])
        // A larger diameter makes a taller jaw
        var larger = circular
        larger.padDiameter = 6
        #expect(larger.validated().jawHeight > diamond.jawHeight)
        // 3 mm pads in two diamond rows
        circular.padDiameter = 3
        #expect(rows(circular) == [5, 6])
        // The largest pad fits across the narrowest base
        var largest = d
        largest.padStyle = .circular
        largest.padDiameter = 12
        largest.grooveWidth = 3
        #expect(largest.validated().padDiameter == 12)
        #expect(PadArrangement.allCases.map(\.displayName) == ["Square", "Diamond"])
        // The style text says which settings each style shows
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
        // Rear radius: a tip takes at most half the end arm width
        #expect(SVG.num(min(v.rearRadius, v.endArmWidth / 2)) == "2.5" && v.endArmWidth / 2 < v.rearRadius)
        #expect(try Self.source("Sources/SprueHolderModels/SprueHolderLayout.swift").contains("min(input.rearRadius, input.endArmWidth / 2)"))
        #expect(try Self.source("Sources/SprueHolderModels/BaseDesign.swift").contains("layout.endArmTipRadius"))
        // Height: the skin starts at half of it
        #expect(layout.skinStartZ == v.height / 2)
        // Skin thickness: a key is shallower than twice the skin; the default is the thickest skin
        // on the default pad that keeps 2 keys at the shallowest key depth of the page
        let thin = edited { $0.skinThickness = 0.8; $0.keyDepth = 3 }
        #expect(thin.keyDepth <= 1.5 + 1e-9)
        #expect(try Self.source("Sources/SprueHolderModels/SprueHolderInput.swift").contains("v.keyDepth = min(v.keyDepth, v.skinThickness * 2 - 0.1)"))
        // The thickest skin the default pad takes, and the steps of the rule
        let most = RearProfile.maximumSkinThickness(for: d)
        #expect(most == 2.2 && edited { $0.skinThickness = 3 }.skinThickness == most)
        let thicker = edited { $0.skinThickness = d.skinThickness + 0.1 }
        #expect(d.keyDepth == SprueHolderLimits.keyDepth.lowerBound && d.skinKeys == SprueHolderLimits.skinKeys.lowerBound)
        #expect(thicker.keyDepth < SprueHolderLimits.keyDepth.lowerBound || thicker.skinKeys < SprueHolderLimits.skinKeys.lowerBound)
        // Skin keys: about 3 mm of the 11 mm of curve the skin covers takes keys, at most 2 keys,
        // 2 mm short of each side and 1 mm past the rear corners
        let profile = RearProfile(layout)
        #expect(SVG.num(profile.skinArcLength.rounded()) == "11" && RearProfile.keyEndWall == 2 && SprueHolderInput.keyWall == 1)
        #expect(SVG.num(profile.usableLength(keyDepth: v.keyDepth).rounded()) == "3")
        #expect(edited { $0.skinKeys = 12 }.skinKeys == 2 && profile.teeth.count == d.skinKeys)
        #expect(layout.keyX.lower == 5 && v.rearRadius + SprueHolderInput.keyWall == 5)
        // Key depth: the neck and the inner end, the two rules, a 3 mm key
        #expect(RearProfile.neckFactor == 1 && RearProfile.innerFactor == 1.4)
        let deep = edited { $0.keyDepth = 3 }
        #expect(abs(deep.keyDepth - 0.6) < 1e-9 && deep.skinKeys == 2)
        #expect(edited { $0.thumbrestHeight = 3; $0.height = 4; $0.skinThickness = 3; $0.keyDepth = 3 }.keyDepth
                <= (4 + d.zClearance + 3) * 0.4 + 1e-9)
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
        let wideTab = edited { $0.tabWidth = 8 }.width
        #expect(wideTab > d.width)
        let narrowed = edited { $0.armsPerHalf = 5; $0.tabWidth = 20 }
        #expect(narrowed.width == SprueHolderLimits.width.upperBound && narrowed.tabWidth < 20)
        // Tab recess: the tab length, flush at 0
        #expect(abs(JawDesign(d).tabLength - 8) < 1e-9 && layout.jawBottomZ == 8.4 && layout.tabBottomZ == 0.4)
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
        // Arm tip radius: at most the spring edge margin
        let tip = asked { $0.armTipRadius = SprueHolderLimits.armTipRadius.upperBound }
        #expect(tip.armTipRadius == tip.springMargin && v.springMargin == 0.5)
        // Spring root fillet: under a turn a quarter of the outer turn radius, and at most the
        // beam thickness and the margin plus the guide clearance less the clearance
        #expect(layout.springLiftFillet == min(v.springRootFillet, layout.springTurnOuterRadius / 4))
        #expect(layout.springTurnOuterRadius / 4 > v.springRootFillet && layout.springLiftFillet == v.springRootFillet)
        let root = asked { $0.springRootFillet = SprueHolderLimits.springRootFillet.upperBound }.springRootFillet
        #expect(abs(root - min(side, v.beamThickness)) < 1e-12)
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

    /// The longest help text, in characters.
    static let maximumTextLength = 170

    /// The sentences of `text`: each ends with a period, a question mark or an exclamation mark
    /// followed by a space or the end, so a decimal point such as 0.42 does not end one.
    static func sentenceCount(_ text: String) -> Int {
        text.matches(of: /[.!?](?=\s|$)/).count
    }

    /// The words that tell the history of a setting instead of what it does.
    static let historyWords = ["used to", "earlier", "now", "no longer", "previously", "changed"]

    /// Whether `text` has one of the history words as a whole word.
    static func hasHistoryWord(_ text: String) -> Bool {
        let lower = text.lowercased()
        return historyWords.contains { word in
            lower.ranges(of: word).contains { range in
                let before = range.lowerBound == lower.startIndex ? nil : lower[lower.index(before: range.lowerBound)]
                let after = range.upperBound == lower.endIndex ? nil : lower[range.upperBound]
                return !(before?.isLetter ?? false) && !(after?.isLetter ?? false)
            }
        }
    }

    @Test func `each help text is one or two short sentences with no history words`() {
        for entry in HelpCatalog.entries {
            let count = Self.sentenceCount(entry.text)
            #expect((1...2).contains(count), "\(entry.label): \(count) sentences")
            #expect(entry.text.count <= Self.maximumTextLength, "\(entry.label): \(entry.text.count) characters")
            #expect(!Self.hasHistoryWord(entry.text), "\(entry.label)")
        }
        // Control: the rules see a third sentence, a long text and a history word, but not a
        // decimal point or a word that only contains one
        #expect(Self.sentenceCount("A 0.42 mm line. B. C.") == 3)
        #expect(Self.sentenceCount("A 0.42 mm line, 1.05 times the nozzle. The default is 0.4 mm.") == 2)
        #expect(Self.hasHistoryWord("It is now wider.") && Self.hasHistoryWord("It used to be wider."))
        #expect(!Self.hasHistoryWord("A known width, nowhere changing."))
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
        #expect(nozzle.contains("1.05 times the nozzle") && line.contains("0 uses 1.05 times the nozzle"))
        // A set line width wins over the nozzle, is at least 0.2 mm and at most 1.2 mm
        var set = SprueHolderInput.defaults
        set.lineWidth = 0.5
        set.nozzle = .mm08
        #expect(set.effectiveLineWidth == 0.5)
        set.lineWidth = 0.05
        #expect(set.validated().lineWidth == 0.2 && SprueHolderLimits.minimumLineWidth == 0.2)
        set.lineWidth = 3
        #expect(set.validated().lineWidth == 1.2 && SprueHolderLimits.lineWidth == 0...1.2)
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
        // The colors the switch leaves unused say so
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
        #expect(try Self.text("Base thickness start").contains("such as t4.0"))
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
        // The labels: raised 0.6 mm, six weights, bold by default
        #expect(TestPieceDesign.labelHeight == 0.6)
        #expect(FontWeight.allCases.map(\.displayName) == ["Regular", "Medium", "SemiBold", "Bold", "ExtraBold", "Black"])
        #expect(d.labelWeight == .bold)
        #expect(FontWeight.family == "Orbitron")
        // The grid parameters appear on the spring grid tab only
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
        #expect(sweep.clearances.indices.map { sweep.labelText($0) } == ["0.20", "0.25", "0.30", "0.35", "0.40", "0.45", "0.50"])
        #expect(sweep.labelText(3) == "0.35")
        // Each hole is the real slot of its clearance in both directions
        for (i, c) in sweep.clearances.enumerated() {
            #expect(abs(sweep.holeX(i).length - d.tabWidth - c) < 1e-9 && abs(sweep.holeY(i).length - d.tabThickness - c) < 1e-9)
        }
        #expect(sweep.plateHeight == d.height)
        #expect(sweep.holeX(1).center > sweep.holeX(0).center)
        #expect(SlotSweepDesign.jawWidth == 20)
        #expect(HelpCatalog.help(for: "Slot sweep jaws") == nil)
        #expect(HelpCatalog.help(for: "Slot sweep rows") == nil && HelpCatalog.help(for: "Slot sweep columns") == nil)
        // The default sweep stays within the Slot clearance range, and a larger start or step passes it
        #expect(SprueHolderLimits.slotClearance == 0.05...0.6 && sweep.clearances.last! <= SprueHolderLimits.slotClearance.upperBound)
        // How to read the result
        #expect(d.slotClearance == 0.35 && sweep.clearances[3] == d.slotClearance)
        // The ranges
        #expect(SprueHolderLimits.slotSweepStart == 0.05...0.6 && start.contains("from 0.05 to 0.6 mm"))
        #expect(SprueHolderLimits.slotSweepStep == 0.02...0.2)
        #expect(SprueHolderLimits.slotSweepHoles == 1...12 && holes.contains("from 1 to 12"))
        for text in [start, step, holes] {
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
        #expect(piece.clearances.indices.map(piece.labelText) == ["0.20", "0.25", "0.30", "0.35", "0.40", "0.45", "0.50"])
        #expect(piece.pitch == LabelSlotTestDesign.minimumPitch && piece.pitch == 12)
        #expect(LabelSlotTestDesign.wall == 2.5)
        #expect(piece.length == 96 && LabelSlotTestDesign.endMargin == 6)
        #expect(piece.labelText(3) == "0.35")
        #expect(LabelSlotTestDesign.testCharacter == "G")
        // The ranges
        #expect(SprueHolderLimits.labelSlotSweepStart == 0.05...0.6 && start.contains("from 0.05 to 0.6 mm"))
        #expect(SprueHolderLimits.labelSlotSweepStep == 0.02...0.2)
        #expect(SprueHolderLimits.labelSlotSweepSlots == 1...12 && slots.contains("from 1 to 12"))
        for text in [start, step, slots] {
            #expect(!text.contains("Label clearance") && !text.contains("\u{2014}"))
        }
    }

    @Test func `the Assembly opening text agrees with the preview and its tab`() throws {
        let d = SprueHolderInput.defaults
        let text = try Self.text("Assembly opening")
        #expect(SprueHolderDesign.defaultPreviewOpening == 0.5 && d.openingTravel == 5)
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
