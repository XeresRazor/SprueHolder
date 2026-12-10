import Foundation
import Testing
import Cadova
@testable import SprueHolderModels

/// The per-parameter help of the Springs section: the catalog (texts, diagram ids, alt texts), the
/// link between the catalog and the parameters on the page, the five diagrams and the files.
struct HelpCatalogTests {
    static let springLabels = ["Beam lines", "Spring length", "Folds", "Spring edge margin", "Opening travel"]

    static let expectedTexts: [String: String] = [
        "Beam lines": "The wall of the spring runs, in printed lines. The thickness is the number of lines times the line width set in the Printer section, so 2 lines of 0.42 mm is 0.84 mm. A thicker wall makes a much stiffer spring (the force grows with the cube of the thickness) and strains the material more for the same squeeze. The spring grid test prints different line counts side by side, labelled w1, w2 and w3, so you can compare.",
        "Spring length": "How long each spring is at rest: the gap between an arm tip and the opposite spine. A longer spring has room for more folds, so it is softer and can travel further, but it makes the base deeper. The page raises the length when the folds would touch before the full opening travel, and the base depth follows so the jaw heads stay on their arms.",
        "Folds": "The number of straight runs in each serpentine spring. More folds share the squeeze between more bends, so each bend flexes less: the spring is softer and strains less. Fewer folds make a stiffer spring. The page lowers the count when the fold gaps could not close without touching, or when the turns would not fit inside the arm.",
        "Spring edge margin": "How far the spring runs stop short of the edge of their arm, in mm. The guide gap beside an arm is only a fraction of a millimetre, so a margin keeps the spring clear of the neighbouring arm. A larger margin makes the runs shorter and the spring stiffer; the smallest margin gives the longest, softest runs.",
        "Opening travel": "How far the jaws can open when you squeeze the base, in mm, counted from the installed position where the jaws touch. The pad on each half stops against the other half's jaw head after this travel, which also protects the springs from being squeezed too far. More travel opens the jaws wider for thicker sprues but strains the springs more.",
    ]

    static let expectedAlts: [String: String] = [
        "Beam lines": "A serpentine spring run with its wall thickness marked in printed lines",
        "Spring length": "The gap between an arm tip and the opposite spine, marked as the spring length",
        "Folds": "A serpentine spring with its runs numbered and one fold gap marked",
        "Spring edge margin": "A spring run stopping short of the edge of its arm, with the margin marked",
        "Opening travel": "The clamp gap with the pad and the other half's jaw head, with the opening travel marked",
    ]

    static var repositoryRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    static func source(_ path: String) throws -> String {
        try String(contentsOf: repositoryRoot.appendingPathComponent(path), encoding: .utf8)
    }

    // MARK: Catalog

    @Test func `the catalog has exactly the five Springs parameters`() {
        #expect(HelpCatalog.entries.map(\.label) == Self.springLabels)
        #expect(HelpCatalog.entries.allSatisfy { $0.section == "Springs" })
        #expect(Set(HelpCatalog.entries.map(\.diagram)).count == 5)
    }

    @Test func `each help text and alt text is exactly the agreed words`() throws {
        for entry in HelpCatalog.entries {
            #expect(entry.text == Self.expectedTexts[entry.label], "text of \(entry.label)")
            #expect(entry.alt == Self.expectedAlts[entry.label], "alt of \(entry.label)")
            let help = try #require(HelpCatalog.help(for: entry.label))
            #expect(help.text == entry.text)
            #expect(help.imageAlt == entry.alt)
            #expect(help.image == entry.file)
            #expect(entry.file == "help-\(entry.diagram).svg")
        }
        // Control: a text that differs by one word does not equal the expected one
        #expect(Self.expectedTexts["Folds"] != Self.expectedTexts["Folds"]?.replacingOccurrences(of: "straight", with: "curved"))
    }

    @Test func `no help text has an em dash or a trailing space`() {
        for entry in HelpCatalog.entries {
            #expect(!entry.text.contains("\u{2014}"), "\(entry.label)")
            #expect(!entry.alt.contains("\u{2014}"), "\(entry.label)")
            #expect(entry.text == entry.text.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        // Control: the check does see an em dash
        #expect("a \u{2014} b".contains("\u{2014}"))
    }

    @Test func `an unknown label has no help`() {
        #expect(HelpCatalog.help(for: "Width") == nil)
        #expect(HelpCatalog.help(for: "") == nil)
        #expect(HelpCatalog.help(for: "beam lines") == nil)
        // Control: a known label has help
        #expect(HelpCatalog.help(for: "Beam lines") != nil)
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

    @Test func `each catalog label is a Springs parameter on the page and passes its help`() throws {
        let page = try Self.source("Sources/sprue-holder/main.swift")
        let declarations = Self.declarations(in: page)
        for entry in HelpCatalog.entries {
            let matching = declarations.filter { $0.label == entry.label }
            #expect(matching.count == 1, "\(entry.label) is declared once")
            guard let declaration = matching.first else { continue }
            #expect(declaration.text.contains("section: \"Springs\""), "\(entry.label) is in Springs")
            #expect(declaration.text.contains("help: HelpCatalog.help(for: \"\(entry.label)\")"),
                    "\(entry.label) passes its help")
        }
        // Control: a parameter of another section does not pass help, so the check can fail
        let width = try #require(declarations.first { $0.label == "Width" })
        #expect(!width.text.contains("help: HelpCatalog.help(for: \"Width\")"))
        #expect(!width.text.contains("section: \"Springs\""))
    }

    @Test func `every parameter that passes help names a catalog label`() throws {
        let page = try Self.source("Sources/sprue-holder/main.swift")
        let regex = try NSRegularExpression(pattern: #"help: HelpCatalog\.help\(for: "([^"]*)"\)"#)
        let whole = NSRange(page.startIndex..., in: page)
        let used = regex.matches(in: page, range: whole).map { String(page[Range($0.range(at: 1), in: page)!]) }
        #expect(used.sorted() == Self.springLabels.sorted())
    }

    // MARK: Files

    @Test func `every diagram file exists and is a package resource`() throws {
        let package = try Self.source("Package.swift")
        for entry in HelpCatalog.entries {
            let url = Self.repositoryRoot.appendingPathComponent("Sources/SprueHolderModels/\(entry.file)")
            #expect(FileManager.default.fileExists(atPath: url.path), "\(entry.file) exists")
            #expect(package.contains(".copy(\"\(entry.file)\")"), "\(entry.file) is declared in Package.swift")
            #expect(!entry.file.contains("/"), "\(entry.file) is flat in the target root")
        }
        // Control: a file that is not a resource is not found
        #expect(!package.contains(".copy(\"help-nothing.svg\")"))
        #expect(!FileManager.default.fileExists(
            atPath: Self.repositoryRoot.appendingPathComponent("Sources/SprueHolderModels/help-nothing.svg").path))
    }

    @Test func `every diagram file is in the built resource bundle`() {
        for entry in HelpCatalog.entries {
            #expect(ResourceCheck.inModuleBundle(entry.file), "\(entry.file)")
        }
        // Control: a missing file is not found
        #expect(!ResourceCheck.inModuleBundle("help-nothing.svg"))
    }

    @Test func `the committed help diagrams equal what the code generates`() throws {
        let command = "run `swift run sprue-holder-diagrams` and commit Sources/SprueHolderModels/help-*.svg"
        for entry in HelpCatalog.entries {
            let expected = try #require(ParameterDiagrams.svg(for: entry.diagram, input: .defaults))
            let url = Self.repositoryRoot.appendingPathComponent("Sources/SprueHolderModels/\(entry.file)")
            guard let committed = try? String(contentsOf: url, encoding: .utf8) else {
                Issue.record("\(entry.file) is missing: \(command)")
                continue
            }
            #expect(committed == expected, "\(entry.file) is out of date: \(command)")
        }
        // Control: another input gives another file
        var changed = SprueHolderInput.defaults
        changed.openingTravel = 8
        #expect(ParameterDiagrams.svg(for: "opening-travel", input: changed) != ParameterDiagrams.svg(for: "opening-travel", input: .defaults))
    }

    @Test func `the writer produces the five files`() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("sprue-help-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let written = try DiagramFiles.writeHelp(to: directory)
        #expect(written.map(\.lastPathComponent) == HelpCatalog.entries.map(\.file))
        for entry in HelpCatalog.entries {
            let text = try String(contentsOf: directory.appendingPathComponent(entry.file), encoding: .utf8)
            #expect(text == ParameterDiagrams.svg(for: entry.diagram, input: .defaults))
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
        for entry in HelpCatalog.entries {
            let text = try? String(contentsOf: resources.appendingPathComponent(entry.file), encoding: .utf8)
            #expect(text == ParameterDiagrams.svg(for: entry.diagram, input: .defaults), "\(entry.file)")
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
        for entry in HelpCatalog.entries {
            let svg = try #require(ParameterDiagrams.svg(for: entry.diagram, input: .defaults))
            let parsed = SVGReader.parse(svg)
            #expect(parsed.error == nil, "\(entry.diagram) parses")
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
        for entry in HelpCatalog.entries {
            let sizes = Self.root(entry.diagram).all("text").map { $0.number("font-size") ?? 0 }
            #expect(!sizes.isEmpty)
            #expect(sizes.min()! >= 12, "\(entry.diagram)")
            // 360 / 560 of 19 px is 12.2 px
            #expect(sizes.min()! * 360 / 560 >= 12, "\(entry.diagram) smallest \(sizes.min()!)")
        }
        // Control: an 18 px text would not pass
        #expect(!(18.0 * 360 / 560 >= 12))
    }

    @Test func `texts of a diagram do not overlap and stay inside the sheet`() {
        for entry in HelpCatalog.entries {
            let texts = Self.root(entry.diagram).all("text")
            let boxes = texts.map { ($0.allText, textBox($0)) }
            #expect(firstPairOverlap(boxes) == nil, "\(entry.diagram): \(String(describing: firstPairOverlap(boxes)))")
            for (text, box) in boxes {
                #expect(box.x0 >= 0 && box.x1 <= 560 && box.y0 >= 0 && box.y1 <= 360, "\(entry.diagram): \(text) \(box)")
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
        ]
        #expect(Set(captions.keys) == Set(HelpCatalog.entries.map(\.diagram)))
        for entry in HelpCatalog.entries {
            #expect(entry.caption == captions[entry.diagram], "\(entry.diagram)")
            let lines = Self.root(entry.diagram).all("text").filter { $0.attributes["class"] == "caption" }.map(\.allText)
            #expect(lines.joined(separator: " ") == captions[entry.diagram], "\(entry.diagram)")
            #expect(lines.count <= 2 && !entry.caption.contains("\u{2014}"), "\(entry.diagram)")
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
