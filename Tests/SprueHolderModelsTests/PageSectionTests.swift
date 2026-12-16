import Foundation
import Testing
@testable import SprueHolderModels

/// Every parameter on the customizer page belongs to a section, the sections are the ones below in
/// this order, and each section lists exactly its own parameters. The page follows the declaration
/// order in `Sources/sprue-holder/main.swift`, so each section is also one contiguous run there.
/// The project-level sections come first. A section whose parameters only one model reads is
/// declared inside that model's closure, so it appears only on that model's tab; those sections
/// follow in the order of their models in the file. A new parameter fails these tests until it is
/// placed in a section here.
///
/// The page has two builds (see `build(_:testModels:)`): a development build, with `TEST_MODELS`,
/// and the release build of the deployed page. The checks run on the source as each build compiles it.
struct PageSectionTests {
    typealias Section = (name: String, model: String?, labels: [String])

    /// The sections of the development build.
    static let expectedSections: [Section] = [
        ("Base frame", nil, ["Width", "Depth", "Height", "Arms per half", "Spine thickness", "Guide clearance",
                             "Relief clearance", "Thumbrest height", "Z clearance", "End arm width", "Rear radius",
                             "Pocket corner radius", "Arm tip radius"]),
        ("Springs", nil, ["Beam lines", "Spring length", "Folds", "Spring edge margin", "Opening travel",
                          "Spring root fillet"]),
        ("Rear skin", nil, ["Skin thickness", "Skin keys", "Key depth"]),
        ("Jaw", nil, ["Insert thickness", "Preload", "Jaw corner radius", "Face layer thickness",
                      "Pad style", "Pad slope", "Pad rows", "Pad columns", "Pad length",
                      "Pad diameter", "Pad arrangement", "Groove width", "Pad height", "Jaw code", "Pad height step"]),
        ("Jaw connection", nil, ["Tab thickness", "Tab width", "Tab recess",
                                 "Slot clearance", "Slot wall"]),
        ("Label connection", nil, ["Label slots", "Label clearance"]),
        ("Printer", nil, ["Nozzle size", "Line width"]),
        ("Colors", nil, ["Core color", "Skin color", "Backbone color", "Face color"]),
        ("Output", nil, ["Multi-material"]),
        ("Assembly preview", "Assembly", ["Assembly opening"]),
        ("Labels", "Labels", ["Label type", "Label font", "Character", "Label text", "Word wrap", "Text style", "Inset depth", "Raised height",
                              "Hull height", "Border width", "Character height"]),
        ("Test spring grid", "Test: spring grid",
         ["Label font weight", "Spring thickness minimum", "Spring thickness maximum",
          "Base thickness start", "Base thickness end", "Base thickness variations"]),
        ("Test slot sweep", "Test: slot sweep",
         ["Slot sweep start", "Slot sweep step", "Slot sweep holes"]),
        ("Test label slots", "Test: label slots",
         ["Label slot sweep start", "Label slot sweep step", "Label slot sweep slots"]),
    ]

    /// The sections of the release build: the settings a user changes. Spring sections stands in
    /// for Width and Arms per half; Springs and Rear skin have no setting there, so the release
    /// page has no such sections; the spring grid is a development model.
    static let releaseSections: [Section] = [
        ("Base frame", nil, ["Spring sections"]),
        ("Jaw", nil, ["Pad style", "Pad slope", "Pad rows", "Pad columns", "Pad length",
                      "Pad diameter", "Pad arrangement", "Groove width", "Pad height", "Jaw code"]),
        ("Jaw connection", nil, ["Slot clearance"]),
        ("Label connection", nil, ["Label slots", "Label clearance"]),
        ("Printer", nil, ["Nozzle size", "Line width"]),
        ("Colors", nil, ["Core color", "Skin color", "Backbone color", "Face color"]),
        ("Output", nil, ["Multi-material"]),
        ("Assembly preview", "Assembly", ["Assembly opening"]),
        ("Labels", "Labels", ["Label type", "Label font", "Character", "Label text", "Word wrap", "Text style", "Inset depth", "Raised height"]),
        ("Test slot sweep", "Test: slot sweep",
         ["Slot sweep start", "Slot sweep step", "Slot sweep holes"]),
        ("Test label slots", "Test: label slots",
         ["Label slot sweep start", "Label slot sweep step", "Label slot sweep slots"]),
    ]

    /// The project parameters fixed at their defaults in a release build, by section: they appear
    /// only on the development page.
    static let hidden: [(section: String, labels: [String])] = [
        ("Base frame", ["Width", "Depth", "Height", "Arms per half", "Spine thickness", "Guide clearance",
                        "Relief clearance", "Thumbrest height", "Z clearance", "End arm width", "Rear radius",
                        "Pocket corner radius", "Arm tip radius"]),
        ("Springs", ["Beam lines", "Spring length", "Folds", "Spring edge margin", "Opening travel",
                     "Spring root fillet"]),
        ("Rear skin", ["Skin thickness", "Skin keys", "Key depth"]),
        ("Jaw", ["Insert thickness", "Preload", "Jaw corner radius", "Face layer thickness", "Pad height step"]),
        ("Jaw connection", ["Tab thickness", "Tab width", "Tab recess", "Slot wall"]),
    ]

    /// The settings of a tab that only a development build declares, by section: they are
    /// constants at their defaults in a release build, which leaves the model's input at its
    /// defaults for them.
    static let hiddenOnTabs: [(section: String, labels: [String])] = [
        ("Labels", ["Hull height", "Border width", "Character height"]),
    ]

    /// The labels each build declares only for itself.
    static let developmentOnly = hidden.flatMap(\.labels)
    static let releaseOnly = ["Spring sections"]

    /// `source` as one build compiles it: of each `#if TEST_MODELS` block, the lines up to its `#else`
    /// (or its `#endif`) in a development build and the lines after its `#else` in a release build.
    /// The blocks do not nest, and the file has no other compile conditions.
    static func build(_ source: String, testModels: Bool) -> String {
        var kept: [Substring] = []
        var branch: Bool?
        for line in source.split(separator: "\n", omittingEmptySubsequences: false) {
            switch line.trimmingCharacters(in: .whitespaces) {
            case "#if TEST_MODELS":
                precondition(branch == nil, "nested #if TEST_MODELS")
                branch = true
            case "#else":
                precondition(branch == true, "#else outside #if TEST_MODELS")
                branch = false
            case "#endif":
                precondition(branch != nil, "#endif outside #if TEST_MODELS")
                branch = nil
            default:
                if branch == nil || branch == testModels { kept.append(line) }
            }
        }
        precondition(branch == nil, "unterminated #if TEST_MODELS")
        return kept.joined(separator: "\n")
    }

    static func development() throws -> String { build(try mainSource(), testModels: true) }
    static func release() throws -> String { build(try mainSource(), testModels: false) }

    struct Declaration: Equatable {
        let label: String
        let section: String?
        /// The name of the `Model("...")` closure that declares it, nil in the project body
        let model: String?
    }

    /// The character ranges of the `Model("name") { ... }` closures of `source`, found by matching braces.
    static func modelRanges(in source: String) -> [(name: String, range: Range<Int>)] {
        let regex = try! NSRegularExpression(pattern: #"Model\(\s*"([^"]*)"\s*\)\s*\{"#)
        let chars = Array(source.utf16)
        let whole = NSRange(source.startIndex..., in: source)
        return regex.matches(in: source, range: whole).map { match in
            let name = String(source[Range(match.range(at: 1), in: source)!])
            var depth = 0
            var end = chars.count
            var index = match.range.location + match.range.length - 1
            while index < chars.count {
                if chars[index] == 123 { depth += 1 }
                if chars[index] == 125 {
                    depth -= 1
                    if depth == 0 { end = index; break }
                }
                index += 1
            }
            return (name, match.range.location..<end)
        }
    }

    /// The `@Parameter("label", ...)` declarations of `source`, in order, with the `section:`
    /// argument of each (nil if it has none) and the model closure it sits in. A declaration runs
    /// from `@Parameter(` to the `var` that it wraps.
    static func declarations(in source: String) -> [Declaration] {
        let pattern = #"@Parameter\(\s*"([^"]*)"(.*?)\n\s*var "#
        let regex = try! NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators])
        let whole = NSRange(source.startIndex..., in: source)
        let models = modelRanges(in: source)
        return regex.matches(in: source, range: whole).map { match in
            let label = String(source[Range(match.range(at: 1), in: source)!])
            let rest = String(source[Range(match.range(at: 2), in: source)!])
            let sectionMatch = rest.range(of: #"section:\s*"([^"]*)""#, options: .regularExpression)
            let section = sectionMatch.map { range -> String in
                let text = rest[range]
                let first = text.firstIndex(of: "\"")!
                let last = text.lastIndex(of: "\"")!
                return String(text[text.index(after: first)..<last])
            }
            let model = models.first { $0.range.contains(match.range.location) }?.name
            return Declaration(label: label, section: section, model: model)
        }
    }

    /// Everything wrong with the section assignment in `source`, as readable lines. Empty when the
    /// source matches `expected`: every declaration has a section, the sections appear in the
    /// expected order, none appears in two separate runs, each lists exactly its labels, and each
    /// is declared in the expected place (the project body, or the named model's closure).
    static func problems(in source: String, expected: [Section]) -> [String] {
        let found = declarations(in: source)
        var problems: [String] = []

        for declaration in found where declaration.section == nil {
            problems.append("\"\(declaration.label)\" has no section")
        }

        // The sections in order of first appearance, and the runs they occur in
        var runs: [(name: String, labels: [String])] = []
        for declaration in found {
            guard let section = declaration.section else { continue }
            if runs.last?.name == section {
                runs[runs.count - 1].labels.append(declaration.label)
            } else {
                runs.append((section, [declaration.label]))
            }
        }
        let names = runs.map(\.name)
        for name in Set(names) where names.filter({ $0 == name }).count > 1 {
            problems.append("section \"\(name)\" is not contiguous")
        }
        if Array(NSOrderedSet(array: names)) as? [String] != expected.map(\.name) {
            problems.append("sections are \(Array(NSOrderedSet(array: names))), expected \(expected.map(\.name))")
        }
        for (name, model, labels) in expected {
            let actual = runs.filter { $0.name == name }.flatMap(\.labels)
            if actual != labels {
                problems.append("section \"\(name)\" has \(actual), expected \(labels)")
            }
            for declaration in found where declaration.section == name && declaration.model != model {
                problems.append("\"\(declaration.label)\" is declared in \(declaration.model ?? "the project body"), expected \(model ?? "the project body")")
            }
        }
        return problems
    }

    static func mainSource() throws -> String {
        // This file is Tests/SprueHolderModelsTests/PageSectionTests.swift, three levels below the root
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent("Sources/sprue-holder/main.swift"), encoding: .utf8)
    }

    @Test func `the page parameters are in the fourteen sections, in order, with the agreed members`() throws {
        let source = try Self.development()
        #expect(Self.expectedSections.count == 14)
        #expect(Self.declarations(in: source).count == 75)
        #expect(Self.problems(in: source, expected: Self.expectedSections) == [])
    }

    @Test func `the release page has only the settings a user changes, in the development order`() throws {
        let source = try Self.release()
        #expect(Self.declarations(in: source).count == 36)
        #expect(Self.problems(in: source, expected: Self.releaseSections) == [])
        // The sections that would hold no setting are not on the release page
        let sections = Set(Self.declarations(in: source).compactMap(\.section))
        #expect(!sections.contains("Springs") && !sections.contains("Rear skin"))
        #expect(sections.contains("Jaw") && sections.contains("Jaw connection"))
        // The release sections keep the development order, and their labels the development order
        let order = Self.expectedSections.map(\.name)
        let releaseOrder = Self.releaseSections.map(\.name)
        #expect(order.filter(releaseOrder.contains) == releaseOrder)
        for (name, _, labels) in Self.releaseSections where name != "Base frame" {
            let development = try #require(Self.expectedSections.first { $0.name == name }).labels
            #expect(development.filter(labels.contains) == labels, "\(name)")
        }
        // Every development parameter is either on the release page or hidden, never both
        for (name, _, labels) in Self.expectedSections where Self.releaseSections.contains(where: { $0.name == name }) || Self.hidden.contains(where: { $0.section == name }) {
            let visible = Self.releaseSections.first { $0.name == name }?.labels ?? []
            let fixed = (Self.hidden + Self.hiddenOnTabs).first { $0.section == name }?.labels ?? []
            #expect(Set(visible).isDisjoint(with: fixed), "\(name)")
            #expect(labels.filter { !visible.contains($0) } == fixed, "\(name)")
        }
        let development = Self.declarations(in: try Self.development()).map(\.label)
        let release = Self.declarations(in: source).map(\.label)
        for label in Self.developmentOnly {
            #expect(development.contains(label) && !release.contains(label), "\(label)")
        }
        for label in Self.releaseOnly {
            #expect(release.contains(label) && !development.contains(label), "\(label)")
        }
        for label in Self.hiddenOnTabs.flatMap(\.labels) {
            #expect(development.contains(label) && !release.contains(label), "\(label)")
        }
        // Each label once per build
        #expect(Set(release).count == release.count && Set(development).count == development.count)
        // Both builds set the same input: the release build derives the arms per half and the width
        #expect(source.contains("let armsPerHalf = springSections"))
        #expect(source.contains("let width = SprueHolderInput.width(forSections: springSections)"))
        #expect(source.contains("input.width = width") && source.contains("input.armsPerHalf = armsPerHalf"))
        #expect(source.contains("in: SprueHolderLimits.springSections, unit: \"sections\""))
        // Control: the raw file has both, which no build compiles
        let raw = Self.declarations(in: try Self.mainSource()).map(\.label)
        #expect(raw.contains("Width") && raw.contains("Spring sections") && raw.contains("Folds"))
    }

    /// The variable and the initial value of the `@Parameter("label", ...)` declaration in `source`.
    static func variable(of label: String, in source: String) -> (name: String, value: String)? {
        let escaped = NSRegularExpression.escapedPattern(for: label)
        let regex = try! NSRegularExpression(pattern: #"@Parameter\(\s*""# + escaped + #""[^@]*?\n\s*var (\w+) = ([^\n]+)\n"#)
        let whole = NSRange(source.startIndex..., in: source)
        guard let match = regex.firstMatch(in: source, range: whole) else { return nil }
        return (String(source[Range(match.range(at: 1), in: source)!]), String(source[Range(match.range(at: 2), in: source)!]))
    }

    /// The lines that build `input` from the page values, from `var input = defaults` to the
    /// beam thickness.
    static func inputAssembly(in source: String) -> String? {
        guard let start = source.range(of: "    var input = defaults\n"),
              let end = source.range(of: "input.beamThickness = input.beamThickness(forLines: beamLines)\n", range: start.upperBound..<source.endIndex)
        else { return nil }
        return String(source[start.lowerBound..<end.upperBound])
    }

    @Test func `every hidden parameter is a constant at its default in the release build`() throws {
        let development = try Self.development(), release = try Self.release()
        let derived = ["Width", "Arms per half"]
        // The assembly of the input is the same text in both builds
        let built = try #require(Self.inputAssembly(in: release))
        #expect(built == Self.inputAssembly(in: development))
        #expect(built.contains("input.springLength = springLength") && built.contains("input.slotWall = slotWall"))
        for label in Self.developmentOnly {
            // The development parameter starts at the default of its own input field
            let parameter = try #require(Self.variable(of: label, in: development), "\(label)")
            #expect(parameter.value == "defaults.\(parameter.name)", "\(label)")
            #expect(built.contains(" = \(parameter.name)\n"), "\(label) is assigned")
            if derived.contains(label) { continue }
            // The release build has the same name as a constant with the same value, once
            let constant = "    let \(parameter.name) = defaults.\(parameter.name)\n"
            #expect(release.components(separatedBy: constant).count == 2, "\(label)")
            #expect(!development.contains(constant), "\(label)")
            #expect(!release.contains("var \(parameter.name) ="), "\(label)")
        }
        #expect(release.components(separatedBy: "= defaults.").count - 1 >= Self.developmentOnly.count - derived.count)
        // The derived values equal the defaults at the default section count, and the beam
        // thickness of the default lines is the default thickness, so the release defaults are
        // exactly `SprueHolderInput.defaults`
        let d = SprueHolderInput.defaults
        #expect(SprueHolderInput.width(forSections: d.armsPerHalf) == d.width)
        #expect(d.beamThickness(forLines: d.beamLines) == d.beamThickness)
        // Every field, compared through its reflection (the input is not Equatable)
        #expect(String(reflecting: d.validated()) == String(reflecting: d))
        // Control: a constant at another value is found
        let drifted = release.replacingOccurrences(of: "let folds = defaults.folds", with: "let folds = 4")
        #expect(drifted.components(separatedBy: "    let folds = defaults.folds\n").count == 1)
    }

    @Test func `both builds have the Multi-material switch in the Output section after Colors`() throws {
        let raw = try Self.mainSource()
        for source in [try Self.development(), try Self.release()] {
            let declarations = Self.declarations(in: source)
            let names = Array(NSOrderedSet(array: declarations.compactMap(\.section))) as! [String]
            let colors = try #require(names.firstIndex(of: "Colors")), output = try #require(names.firstIndex(of: "Output"))
            #expect(output == colors + 1)
            #expect(declarations.filter { $0.label == "Multi-material" } == [Declaration(label: "Multi-material", section: "Output", model: nil)])
            let parameter = try #require(Self.variable(of: "Multi-material", in: source))
            #expect(parameter.name == "multiMaterial" && parameter.value == "defaults.multiMaterial")
            #expect(Self.inputAssembly(in: source)?.contains("    input.multiMaterial = multiMaterial\n") == true)
            // The page models build their parts through the design, which reads the switch
            #expect(source.contains("design.coloredBase()") && source.contains("design.coloredJaw()")
                && source.contains("design.coloredAssembly(opening: assemblyOpening / 100)"))
        }
        // Declared once, outside every TEST_MODELS block
        #expect(raw.components(separatedBy: "@Parameter(\"Multi-material\"").count == 2)
        let declaration = try #require(raw.range(of: "@Parameter(\"Multi-material\""))
        let before = raw[..<declaration.lowerBound]
        #expect(before.components(separatedBy: "#if TEST_MODELS").count == before.components(separatedBy: "#endif").count)
        #expect(SprueHolderInput.defaults.multiMaterial)
    }

    @Test func `both builds have Pad style, Pad slope and Pad rows first in the release Jaw settings and Groove width, Pad height and Jaw code last`() throws {
        let raw = try Self.mainSource()
        let release = ["Pad style", "Pad slope", "Pad rows", "Pad columns", "Pad length",
                       "Pad diameter", "Pad arrangement", "Groove width", "Pad height", "Jaw code"]
        for (source, development) in [(try Self.development(), true), (try Self.release(), false)] {
            let labels = Self.declarations(in: source).filter { $0.section == "Jaw" }.map(\.label)
            // The development build has the pad height step right after the jaw code
            #expect(Array(labels.suffix(development ? 11 : 10)) == release + (development ? ["Pad height step"] : []))
            for (label, name) in [("Pad style", "padStyle"), ("Pad slope", "padSlope"), ("Pad rows", "padRows"),
                                  ("Groove width", "grooveWidth"), ("Pad height", "padHeight"),
                                  ("Jaw code", "jawCode")] {
                let parameter = try #require(Self.variable(of: label, in: source))
                #expect(parameter.name == name && parameter.value == "defaults.\(name)")
                #expect(Self.inputAssembly(in: source)?.contains("    input.\(name) = \(name)\n") == true)
            }
        }
        // The page reads them in this order, so it lists them so: the style first, the grooves after the block
        let assembly = try #require(Self.inputAssembly(in: try Self.release()))
        let reads = ["    input.padStyle = padStyle\n", "    input.padSlope = padSlope\n", "    input.padRows = padRows\n",
                     Self.styleBlock, "    input.grooveWidth = grooveWidth\n", "    input.padHeight = padHeight\n"]
        let positions = try reads.map { try #require(assembly.range(of: $0)).lowerBound }
        #expect(positions == positions.sorted())
        // The jaw height is not a setting: validated() derives it
        #expect(!raw.contains("@Parameter(\"Jaw height\"") && !raw.contains("input.jawHeight"))
        #expect(!raw.contains("Vertical grooves") && !raw.contains("Horizontal grooves"))
        // Each declared once, outside every TEST_MODELS block
        for label in ["Pad style", "Pad slope", "Pad rows", "Groove width", "Pad height", "Jaw code"] {
            #expect(raw.components(separatedBy: "@Parameter(\"\(label)\"").count == 2)
            let declaration = try #require(raw.range(of: "@Parameter(\"\(label)\""))
            let before = raw[..<declaration.lowerBound]
            #expect(before.components(separatedBy: "#if TEST_MODELS").count == before.components(separatedBy: "#endif").count)
        }
        // The release defaults are the default holder's pads
        #expect(SprueHolderInput.defaults.padStyle == .square && SprueHolderInput.defaults.padSlope == .degrees0)
        // The renamed settings: the old labels are gone, and Pad height is the height of the top
        // row of pads, no longer the size of a pad up the face
        #expect(!raw.contains("Groove depth") && !raw.contains("grooveDepth"))
        let padHeight = try #require(raw.range(of: "@Parameter(\"Pad height\""))
        #expect(raw[padHeight.lowerBound...].hasPrefix("@Parameter(\"Pad height\", in: SprueHolderLimits.padHeight, step: 0.1, unit: \"mm\""))
        #expect(raw.contains("@Parameter(\"Pad length\", in: SprueHolderLimits.padLength, step: 0.05, unit: \"mm\""))
        #expect(!raw.contains("in: SprueHolderLimits.padHeight, step: 0.05"))
    }

    @Test func `the pad height step is a development setting after the pad height and a constant at its default in a release build`() throws {
        let raw = try Self.mainSource(), development = try Self.development(), release = try Self.release()
        #expect(raw.contains("""
            #if TEST_MODELS
            @Parameter("Pad height step", in: SprueHolderLimits.padHeightStep, step: 0.05, unit: "mm",
                       section: "Jaw",
                       help: HelpCatalog.help(for: "Pad height step"))
            var padHeightStep = defaults.padHeightStep
            #else
            let padHeightStep = defaults.padHeightStep
            #endif
        """))
        let dev = Self.declarations(in: development).map(\.label)
        let index = try #require(dev.firstIndex(of: "Pad height step"))
        #expect(dev[index - 1] == "Jaw code" && dev[index - 2] == "Pad height")
        #expect(!Self.declarations(in: release).map(\.label).contains("Pad height step"))
        #expect(release.contains("    let padHeightStep = defaults.padHeightStep\n"))
        for source in [development, release] {
            #expect(Self.inputAssembly(in: source)?.contains("    input.padHeight = padHeight\n    input.jawCode = jawCode\n    input.padHeightStep = padHeightStep\n") == true)
        }
        #expect(SprueHolderLimits.padHeightStep == 0...0.5 && SprueHolderInput.defaults.padHeightStep == 0.2)
    }

    @Test func `the jaw code is a Jaw setting after the pad height, on by default, in both builds`() throws {
        let raw = try Self.mainSource()
        #expect(raw.contains("""
            @Parameter("Jaw code",
                       section: "Jaw",
                       help: HelpCatalog.help(for: "Jaw code"))
            var jawCode = defaults.jawCode
        """))
        #expect(!raw.contains("@Parameter(\"Jaw code\", unit"))
        for source in [try Self.development(), try Self.release()] {
            let parameter = try #require(Self.variable(of: "Jaw code", in: source))
            #expect(parameter.name == "jawCode" && parameter.value == "defaults.jawCode")
            #expect(Self.inputAssembly(in: source)?.contains("    input.jawCode = jawCode\n") == true)
            let jaw = Self.declarations(in: source).filter { $0.section == "Jaw" }.map(\.label)
            let index = try #require(jaw.firstIndex(of: "Jaw code"))
            #expect(jaw[index - 1] == "Pad height")
        }
        #expect(SprueHolderInput.defaults.jawCode)
    }

    @Test func `both builds have Label slots and Label clearance in the Label connection section after Jaw connection`() throws {
        let raw = try Self.mainSource()
        for source in [try Self.development(), try Self.release()] {
            let declarations = Self.declarations(in: source)
            let names = Array(NSOrderedSet(array: declarations.compactMap(\.section))) as! [String]
            let jaw = try #require(names.firstIndex(of: "Jaw connection")), label = try #require(names.firstIndex(of: "Label connection"))
            #expect(label == jaw + 1)
            #expect(declarations.filter { $0.section == "Label connection" } == [
                Declaration(label: "Label slots", section: "Label connection", model: nil),
                Declaration(label: "Label clearance", section: "Label connection", model: nil),
            ])
            for (label, name) in [("Label slots", "labelSlots"), ("Label clearance", "labelClearance")] {
                let parameter = try #require(Self.variable(of: label, in: source))
                #expect(parameter.name == name && parameter.value == "defaults.\(name)")
            }
            // The clearance is read only with the slots on, so the page lists it only then
            #expect(Self.inputAssembly(in: source)?.contains("""
                    input.labelSlots = labelSlots
                    if labelSlots {
                        input.labelClearance = labelClearance
                    }

                """) == true)
            #expect(source.contains("Metadata(description: design.baseDescription(labelSlotsRequested: labelSlots))"))
        }
        #expect(raw.contains("@Parameter(\"Label clearance\", in: SprueHolderLimits.labelClearance, step: 0.05, unit: \"mm\""))
        // Each declared once, outside every TEST_MODELS block
        for label in ["Label slots", "Label clearance"] {
            #expect(raw.components(separatedBy: "@Parameter(\"\(label)\"").count == 2)
            let declaration = try #require(raw.range(of: "@Parameter(\"\(label)\""))
            let before = raw[..<declaration.lowerBound]
            #expect(before.components(separatedBy: "#if TEST_MODELS").count == before.components(separatedBy: "#endif").count)
        }
        #expect(SprueHolderInput.defaults.labelSlots && SprueHolderInput.defaults.labelClearance == 0.25)
        #expect(SprueHolderLimits.labelClearance == 0.05...0.6)
    }

    @Test func `the built page lists the Label clearance only while Label slots is on`() throws {
        let executable = Bundle(for: SVGReader.self).bundleURL.deletingLastPathComponent().appendingPathComponent("sprue-holder")
        guard FileManager.default.isExecutableFile(atPath: executable.path) else {
            Issue.record("the sprue-holder executable is not built next to the tests")
            return
        }
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("sprue-page-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        func run(_ request: [String: Any]) throws {
            let file = directory.appendingPathComponent("request.json")
            try JSONSerialization.data(withJSONObject: request).write(to: file)
            let process = Process()
            process.executableURL = executable
            process.environment = ProcessInfo.processInfo.environment.merging(["CADOVA_CUSTOMIZER_REQUEST": file.path]) { $1 }
            process.standardOutput = Pipe()
            process.standardError = Pipe()
            try process.run()
            process.waitUntilExit()
            #expect(process.terminationStatus == 0)
        }
        func section(_ parameters: [[String: Any]]) -> [String] {
            parameters.filter { $0["section"] as? String == "Label connection" }.compactMap { $0["label"] as? String }
        }
        let listing = directory.appendingPathComponent("parameters.json")
        try run(["listParameters": listing.path])
        let catalog = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: listing)) as? [String: Any])
        let models = try #require(catalog["models"] as? [[String: Any]])
        let base = try #require(models.first { $0["name"] as? String == "Base" }?["parameters"] as? [[String: Any]])
        #expect(section(base) == ["Label slots", "Label clearance"])
        let key = try #require(base.first { $0["label"] as? String == "Label slots" }?["key"] as? String)
        // One build of the Base with the slots off, which reports the parameters it used
        try run(["model": "Base", "values": [key: "false"], "output": directory.path, "preview": true])
        let info = try JSONSerialization.jsonObject(with: Data(contentsOf: directory.appendingPathComponent("Base.parameters.json")))
        #expect(section(try #require((info as? [String: Any])?["parameters"] as? [[String: Any]])) == ["Label slots"])
    }

    @Test func `the Labels tab declares the settings of one Label type or Text style inside an if on it`() throws {
        let source = try Self.mainSource()
        let range = try #require(Self.modelRanges(in: source).first { $0.name == "Labels" }?.range)
        let utf16 = source.utf16
        let model = String(utf16[utf16.index(utf16.startIndex, offsetBy: range.lowerBound)..<utf16.index(utf16.startIndex, offsetBy: range.upperBound)])!
        // Each setting of one type or style is declared, and so listed, only inside the `if` on it
        for (condition, label) in [("if labelType == .character {", "Character"), ("if labelType == .label {", "Label text"),
                                   ("if textStyle == .inset {", "Inset depth"), ("} else {", "Raised height")] {
            let block = condition + "\n            @Parameter(\"\(label)\""
            #expect(model.components(separatedBy: block).count == 2, "\(label)")
        }
        #expect(model.contains("} else {\n            @Parameter(\"Raised height\"") && model.contains("            #if TEST_MODELS\n            @Parameter(\"Hull height\""))
        // Word wrap is a setting of the Label type, after the Label text, inside the same `if`
        #expect(model.contains("""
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
        """))
        #expect(source.components(separatedBy: "@Parameter(\"Word wrap\"").count == 2)
        // Every setting starts at the default of its own input field and is read into the model's input
        for (label, name) in [("Label type", "labelType"), ("Label font", "labelFont"), ("Character", "labelCharacter"), ("Label text", "labelText"),
                              ("Word wrap", "labelWordWrap"), ("Text style", "textStyle"), ("Inset depth", "insetDepth"), ("Raised height", "raisedHeight"),
                              ("Hull height", "hullHeight"), ("Border width", "borderWidth"), ("Character height", "characterHeight")] {
            let parameter = try #require(Self.variable(of: label, in: model), "\(label)")
            #expect(parameter.name == name && parameter.value == "defaults.\(name)", "\(label)")
            #expect(model.contains("labelsInput.\(name) = \(name)\n"), "\(label)")
        }
        #expect(model.contains("var labelsInput = projectInput") && model.contains("let sheet = LabelPlateLayout(labelsInput)"))
        #expect(model.contains("Metadata(description: sheet.description(requested: labelsInput))") && model.contains("sheet.colored()"))
        // In the release build the development settings are not declared
        let release = try Self.release()
        for label in ["Hull height", "Border width", "Character height"] {
            #expect(!release.contains("@Parameter(\"\(label)\""), "\(label)")
        }
        // The tab is between the Assembly and the test models, in both builds
        for build in [try Self.development(), release] {
            let names = Self.modelRanges(in: build).map(\.name)
            #expect(names.firstIndex(of: "Labels") == names.firstIndex(of: "Assembly")! + 1)
        }
    }

    // MARK: The pad settings of one style

    /// The pad columns and length, for Square and Rounded, and the pad diameter and arrangement, for
    /// Circular, with their variables.
    static let styleSettings: [(label: String, name: String, circular: Bool)] = [
        ("Pad columns", "padColumns", false), ("Pad length", "padLength", false),
        ("Pad diameter", "padDiameter", true), ("Pad arrangement", "padArrangement", true),
    ]

    /// The block of the input assembly that reads the pad settings of one style.
    static let styleBlock = """
            if padStyle == .circular {
                input.padDiameter = padDiameter
                input.padArrangement = padArrangement
            } else {
                input.padColumns = padColumns
                input.padLength = padLength
            }

        """

    /// Everything wrong with how `source` reads the pad settings of one style: a project-level
    /// parameter is on the page only while the project reads it, so each must be read inside the
    /// `if` on the pad style and nowhere else.
    static func styleReadProblems(in source: String) -> [String] {
        var problems: [String] = []
        guard let assembly = inputAssembly(in: source) else { return ["no input assembly"] }
        if assembly.components(separatedBy: styleBlock).count != 2 { problems.append("the assembly has no single style block") }
        // The style is set before the block reads the settings of one style
        if let style = assembly.range(of: "    input.padStyle = padStyle\n"), let block = assembly.range(of: styleBlock),
           style.lowerBound > block.lowerBound {
            problems.append("the style is set after the style block")
        }
        for setting in styleSettings {
            // The variable, not a member such as `input.padDiameter` or `defaults.padDiameter`
            let regex = try! NSRegularExpression(pattern: #"(?<![.\w])"# + setting.name + #"\b"#)
            let uses = regex.numberOfMatches(in: source, range: NSRange(source.startIndex..., in: source))
            // Its declaration and its read in the block
            if uses != 2 { problems.append("\(setting.name) is used \(uses) times") }
        }
        return problems
    }

    @Test func `each build reads the pad settings of one style only inside an if on the pad style`() throws {
        let raw = try Self.mainSource()
        for source in [try Self.development(), try Self.release()] {
            #expect(Self.styleReadProblems(in: source) == [])
            // Declared in the project body in the Jaw section after Pad rows, each from its default
            let jaw = Self.declarations(in: source).filter { $0.section == "Jaw" }
            let labels = jaw.map(\.label).filter { $0 != "Pad height step" }
            #expect(Array(labels.suffix(8).prefix(5)) == ["Pad rows"] + Self.styleSettings.map(\.label))
            for setting in Self.styleSettings {
                #expect(jaw.contains(Declaration(label: setting.label, section: "Jaw", model: nil)), "\(setting.label)")
                let parameter = try #require(Self.variable(of: setting.label, in: source))
                #expect(parameter.name == setting.name && parameter.value == "defaults.\(setting.name)")
            }
        }
        // Each declared once, outside every TEST_MODELS block, so both builds have all four
        for setting in Self.styleSettings {
            #expect(raw.components(separatedBy: "@Parameter(\"\(setting.label)\"").count == 2)
            let declaration = try #require(raw.range(of: "@Parameter(\"\(setting.label)\""))
            let before = raw[..<declaration.lowerBound]
            #expect(before.components(separatedBy: "#if TEST_MODELS").count == before.components(separatedBy: "#endif").count)
        }
        #expect(raw.contains("in: SprueHolderLimits.padDiameter, step: 0.5, unit: \"mm\""))
        #expect(raw.contains("@Parameter(\"Pad columns\", in: SprueHolderLimits.padColumns, unit: \"columns\""))
        // The pad width is derived from the columns, not a setting
        #expect(!raw.contains("Pad width") && !raw.contains("padWidth") && !raw.contains("SprueHolderLimits.padWidth"))
        #expect(raw.contains("in: SprueHolderLimits.padLength, step: 0.05, unit: \"mm\""))
        #expect(raw.contains("@Parameter(\"Pad rows\", in: SprueHolderLimits.padRows, unit: \"rows\""))
        // The default length sits on the 0.05 mm steps of its slider, and the default columns in their range
        #expect(SprueHolderLimits.padColumns == 1...24 && SprueHolderInput.defaults.padColumns == 6)
        for value in [SprueHolderInput.defaults.padLength] {
            #expect(abs((value - 2) / 0.05 - ((value - 2) / 0.05).rounded()) < 1e-9)
        }
        // Controls: a size read outside the block, or a block in the wrong order, is reported
        let release = try Self.release()
        let outside = release.replacingOccurrences(of: "    input.grooveWidth = grooveWidth\n",
                                                   with: "    input.grooveWidth = grooveWidth\n    input.padColumns = padColumns\n")
        #expect(Self.styleReadProblems(in: outside).contains("padColumns is used 3 times"))
        let swapped = release.replacingOccurrences(of: "if padStyle == .circular {", with: "if padStyle != .circular {")
        #expect(Self.styleReadProblems(in: swapped).contains("the assembly has no single style block"))
    }

    /// The labels of the Jaw section a build of the page lists for `model` when the pad style is
    /// `style`, from the debug executable run as the customizer runs it, or nil when the
    /// executable is not built next to the tests.
    static func listedJawSettings(model: String, style: PadStyle?) throws -> [String]? {
        let executable = Bundle(for: SVGReader.self).bundleURL.deletingLastPathComponent().appendingPathComponent("sprue-holder")
        guard FileManager.default.isExecutableFile(atPath: executable.path) else { return nil }
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("sprue-page-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        func run(_ request: [String: Any]) throws {
            let file = directory.appendingPathComponent("request.json")
            try JSONSerialization.data(withJSONObject: request).write(to: file)
            let process = Process()
            process.executableURL = executable
            process.environment = ProcessInfo.processInfo.environment.merging(["CADOVA_CUSTOMIZER_REQUEST": file.path]) { $1 }
            process.standardOutput = Pipe()
            process.standardError = Pipe()
            try process.run()
            process.waitUntilExit()
            #expect(process.terminationStatus == 0)
        }
        func jaw(_ parameters: [[String: Any]]) -> [String] {
            parameters.filter { $0["section"] as? String == "Jaw" }.compactMap { $0["label"] as? String }
        }
        // Every model's parameters at the defaults, with the key of the pad style
        let listing = directory.appendingPathComponent("parameters.json")
        try run(["listParameters": listing.path])
        let catalog = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: listing)) as? [String: Any])
        let models = try #require(catalog["models"] as? [[String: Any]])
        let parameters = try #require(models.first { $0["name"] as? String == model }?["parameters"] as? [[String: Any]])
        guard let style else { return jaw(parameters) }
        let key = try #require(parameters.first { $0["label"] as? String == "Pad style" }?["key"] as? String)
        // One build of the model with the style, which reports the parameters it used
        try run(["model": model, "values": [key: style.parameterString], "output": directory.path, "preview": true])
        let info = try JSONSerialization.jsonObject(with: Data(contentsOf: directory.appendingPathComponent("\(model).parameters.json")))
        return jaw(try #require((info as? [String: Any])?["parameters"] as? [[String: Any]]))
    }

    @Test func `the built page lists the pad columns and length for Square and Rounded and the pad diameter and arrangement for Circular`() throws {
        // The development build of the tests; the release page is the same without the hidden
        // settings and the pad height step
        let hidden = ["Insert thickness", "Preload", "Jaw corner radius", "Face layer thickness"]
        let first = ["Pad style", "Pad slope", "Pad rows"], last = ["Groove width", "Pad height", "Jaw code", "Pad height step"]
        guard let defaults = try Self.listedJawSettings(model: "Test: jaw", style: nil) else {
            Issue.record("the sprue-holder executable is not built next to the tests")
            return
        }
        #expect(defaults == hidden + first + ["Pad columns", "Pad length"] + last)
        for style in PadStyle.allCases {
            let listed = try #require(try Self.listedJawSettings(model: "Test: jaw", style: style))
            let expected = style == .circular ? ["Pad diameter", "Pad arrangement"] : ["Pad columns", "Pad length"]
            #expect(listed == hidden + first + expected + last, "\(style)")
            #expect(!listed.contains("Jaw height") && !listed.contains("Vertical grooves") && !listed.contains("Horizontal grooves"))
            #expect(!listed.contains("Pad width"))
        }
        // The section lists of the source agree with the listing of each style
        let development = try #require(Self.expectedSections.first { $0.name == "Jaw" }).labels
        #expect(development == hidden + first + Self.styleSettings.map(\.label) + last)
    }

    /// The labels and sections of the parameters each model of the built page lists, from the
    /// executable next to the tests run as the customizer runs it, or nil when it is not built.
    static func listedParameters() throws -> [String: [(label: String, section: String)]]? {
        let executable = Bundle(for: SVGReader.self).bundleURL.deletingLastPathComponent().appendingPathComponent("sprue-holder")
        guard FileManager.default.isExecutableFile(atPath: executable.path) else { return nil }
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("sprue-page-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let request = directory.appendingPathComponent("request.json"), listing = directory.appendingPathComponent("parameters.json")
        try JSONSerialization.data(withJSONObject: ["listParameters": listing.path]).write(to: request)
        let process = Process()
        process.executableURL = executable
        process.environment = ProcessInfo.processInfo.environment.merging(["CADOVA_CUSTOMIZER_REQUEST": request.path]) { $1 }
        process.standardOutput = Pipe()
        process.standardError = Pipe()
        try process.run()
        process.waitUntilExit()
        let catalog = try JSONSerialization.jsonObject(with: Data(contentsOf: listing)) as? [String: Any]
        var result: [String: [(label: String, section: String)]] = [:]
        for model in catalog?["models"] as? [[String: Any]] ?? [] {
            let parameters = model["parameters"] as? [[String: Any]] ?? []
            result[model["name"] as? String ?? ""] = parameters.map { ($0["label"] as? String ?? "", $0["section"] as? String ?? "") }
        }
        return result
    }

    @Test func `the built page lists the label slot sweep settings on the Test: label slots tab only`() throws {
        guard let models = try Self.listedParameters() else {
            Issue.record("the sprue-holder executable is not built next to the tests")
            return
        }
        let sweep = ["Label slot sweep start", "Label slot sweep step", "Label slot sweep slots"]
        let tab = try #require(models["Test: label slots"])
        #expect(tab.filter { $0.section == "Test label slots" }.map(\.label) == sweep)
        for (name, parameters) in models where name != "Test: label slots" {
            #expect(!parameters.contains { sweep.contains($0.label) || $0.section == "Test label slots" }, "\(name)")
        }
        // The tab also lists the project parameters, such as the colors and the switch
        #expect(tab.contains { $0.label == "Multi-material" } && tab.contains { $0.label == "Backbone color" })
        // Control: the slot sweep settings stay on their own tab
        #expect(!tab.contains { $0.label == "Slot sweep start" })
    }

    @Test func `only the Labels, spring grid, slot sweep and label slot sweep settings and the assembly slider are declared inside a model`() throws {
        let declarations = Self.declarations(in: try Self.development())
        let local = declarations.filter { $0.model != nil }
        #expect(local.map(\.label) == [
            "Assembly opening",
            "Label type", "Label font", "Character", "Label text", "Word wrap", "Text style", "Inset depth", "Raised height",
            "Hull height", "Border width", "Character height",
            "Label font weight", "Spring thickness minimum", "Spring thickness maximum",
            "Base thickness start", "Base thickness end", "Base thickness variations",
            "Slot sweep start", "Slot sweep step", "Slot sweep holes",
            "Label slot sweep start", "Label slot sweep step", "Label slot sweep slots",
        ])
        #expect(local.filter { $0.section == "Test spring grid" }.allSatisfy { $0.model == "Test: spring grid" })
        #expect(local.filter { $0.section == "Test label slots" }.allSatisfy { $0.model == "Test: label slots" })
        #expect(local.filter { $0.section == "Test slot sweep" }.allSatisfy { $0.model == "Test: slot sweep" })
        // Exactly three sweep settings, all inside the sweep model, and no rows or columns
        let sweep = declarations.filter { $0.label.hasPrefix("Slot sweep") }
        #expect(sweep.map(\.label) == ["Slot sweep start", "Slot sweep step", "Slot sweep holes"])
        #expect(sweep.allSatisfy { $0.model == "Test: slot sweep" && $0.section == "Test slot sweep" })
        let page = try Self.mainSource()
        for gone in ["Slot sweep rows", "Slot sweep columns", "slotSweepRows", "slotSweepColumns"] {
            #expect(!page.contains(gone), "\(gone)")
        }
        #expect(local.filter { $0.section == "Assembly preview" }.allSatisfy { $0.model == "Assembly" })
        #expect(local.filter { $0.section == "Labels" }.allSatisfy { $0.model == "Labels" })
        #expect(declarations.filter { $0.model == nil }.count == 51)
        // The release build has only the project parameters a user changes, and no spring grid
        let release = Self.declarations(in: try Self.release())
        #expect(release.filter { $0.model != nil }.map(\.label) == [
            "Assembly opening",
            "Label type", "Label font", "Character", "Label text", "Word wrap", "Text style", "Inset depth", "Raised height",
            "Slot sweep start", "Slot sweep step", "Slot sweep holes",
            "Label slot sweep start", "Label slot sweep step", "Label slot sweep slots",
        ])
        #expect(release.filter { $0.model == nil }.count == 21)
    }

    /// The project description of `source`: the text of the first `Metadata(` up to the end of its
    /// description literal, with the continued lines joined.
    static func projectDescription(in source: String) -> String? {
        guard let start = source.range(of: "    Metadata(\n        title:"),
              let literal = source.range(of: "description: \"\"\"\n", range: start.upperBound..<source.endIndex),
              let end = source.range(of: "\"\"\",", range: literal.upperBound..<source.endIndex)
        else { return nil }
        // The text as the string literal reads it: a backslash at the end of a line joins the next line
        return String(source[literal.upperBound..<end.lowerBound])
            .replacingOccurrences(of: #"\\\n\s*"#, with: "", options: .regularExpression)
    }

    @Test func `the project description says what the clamp is and to print the test items first, and names no hidden setting`() throws {
        let text = try #require(Self.projectDescription(in: try Self.release()))
        #expect(text == Self.projectDescription(in: try Self.development()))
        #expect(text.count <= 300, "\(text.count) characters")
        #expect((1...2).contains(HelpCatalogTests.sentenceCount(text)), "\(text)")
        // What it is and how it works, and the test items first
        for phrase in ["model kit runners", "squeeze the base to open the jaws", "Test: tabs", "first", "clearances"] {
            #expect(text.contains(phrase), "\(phrase)")
        }
        // The materials and the assembly are on the tabs that need them
        for phrase in ["PETG", "TPU", "PLA", "Assembly:", "Test Fitting:", "Insert the first jaw"] {
            #expect(!text.contains(phrase), "\(phrase)")
        }
        // Nothing of the development tabs or of the hidden settings
        for phrase in ["spring grid", "Test plate", "Test: spring", "Test: guides", "Test: rear skin", "Set the size",
                       "the springs, the skin", "its connection"] {
            #expect(!text.contains(phrase), "\(phrase)")
        }
        #expect(!text.contains("\u{2014}") && !HelpCatalogTests.hasHistoryWord(text))
    }

    /// The short directions each model tab of the release page starts its description with.
    static let directions: [String: String] = [
        "Base": "Print in PETG, flat on the bed with no supports. With Multi-material on, the rear skin is a second part: print it in TPU.",
        "Jaw": "Print two: the same jaw fits both halves. Print the backbone in PLA or PETG and, with Multi-material on, the face in TPU.",
        "Assembly": "Insert the first jaw in the upper slots, face down. Squeeze the base and insert the second jaw facing the first.",
        "Labels": "Drop a label's tail into a slot from above and push it down until it clicks. Lift it by its plate to take it out.",
        "Test: slot sweep": "Print this plate and the Test: jaw piece, then push the jaw's tab into each hole. Set Slot clearance to the hole it slides into by hand and holds without rattling.",
        "Test: jaw": "Print it once and try its tab in each hole of the Test: slot sweep plate. Set Slot clearance to the hole it slides into by hand and holds without rattling.",
        "Test: label slots": "Print it, then push the test label into each slot from above. Set Label clearance to the slot it clicks into by hand and holds without rattling.",
    ]

    /// The description literal of the model `name` in `source`, from its `Metadata(description:`
    /// up to the end of the literal, with the continued lines joined, or nil when it has none.
    static func modelDescription(_ name: String, in source: String) -> String? {
        guard let range = modelRanges(in: source).first(where: { $0.name == name })?.range else { return nil }
        let utf16 = source.utf16
        let model = String(utf16[utf16.index(utf16.startIndex, offsetBy: range.lowerBound)..<utf16.index(utf16.startIndex, offsetBy: range.upperBound)])!
        guard let literal = model.range(of: "Metadata(description: \"\"\"\n"),
              let end = model.range(of: "\"\"\")", range: literal.upperBound..<model.endIndex)
        else { return nil }
        return String(model[literal.upperBound..<end.lowerBound])
            .replacingOccurrences(of: #"\\\n\s*"#, with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }

    @Test func `each model tab description begins with its short directions`() throws {
        let release = try Self.release()
        #expect(Set(Self.directions.keys) == Set(Self.deployedModels))
        for (model, direction) in Self.directions {
            #expect(direction.count <= 200 && (1...2).contains(HelpCatalogTests.sentenceCount(direction)), "\(model)")
            #expect(!direction.contains("\u{2014}") && !HelpCatalogTests.hasHistoryWord(direction), "\(model)")
        }
        // The descriptions written on the page
        for model in ["Jaw", "Assembly", "Test: slot sweep", "Test: jaw", "Test: label slots"] {
            let text = try #require(Self.modelDescription(model, in: release), "\(model)")
            #expect(text.hasPrefix(Self.directions[model]!), "\(model): \(text)")
            #expect(!text.contains("\u{2014}") && !HelpCatalogTests.hasHistoryWord(text), "\(model)")
        }
        // The descriptions the design writes, in each case they cover
        var off = SprueHolderInput.defaults
        off.labelSlots = false
        var narrow = SprueHolderInput.defaults
        narrow.spineThickness = 3.5
        let bases = [SprueHolderDesign(.defaults).baseDescription(labelSlotsRequested: true),
                     SprueHolderDesign(off).baseDescription(labelSlotsRequested: false),
                     SprueHolderDesign(narrow).baseDescription(labelSlotsRequested: true)]
        var labels: [String] = []
        for type in LabelType.allCases {
            for multiMaterial in [true, false] {
                var input = SprueHolderInput.defaults
                input.labelType = type
                input.multiMaterial = multiMaterial
                labels.append(LabelPlateLayout(input).description(requested: input))
            }
        }
        for (model, texts) in [("Base", bases), ("Labels", labels)] {
            for text in texts {
                #expect(text.hasPrefix(Self.directions[model]!), "\(model): \(text)")
                #expect(!text.contains("\u{2014}") && !HelpCatalogTests.hasHistoryWord(text), "\(model): \(text)")
            }
        }
        // Control: a description that starts with something else fails the check
        #expect(!"The base in print position.".hasPrefix(Self.directions["Base"]!))
    }

    // MARK: Development models

    static let developmentModels = ["Test plate", "Test: rear skin", "Test: spring", "Test: guides", "Test: spring grid"]
    static let deployedModels = ["Base", "Jaw", "Assembly", "Labels", "Test: slot sweep", "Test: jaw", "Test: label slots"]

    /// The `#if TEST_MODELS` block that holds the development models: the part of `source` between
    /// its `#if TEST_MODELS` and its `#endif`, or nil when there is none.
    static func testModelsBlock(in source: String) -> String? {
        var start = source.startIndex
        while let open = source.range(of: "#if TEST_MODELS\n", range: start..<source.endIndex),
              let close = source.range(of: "#endif", range: open.upperBound..<source.endIndex) {
            let block = String(source[open.upperBound..<close.lowerBound])
            if block.contains("await Model(") { return block }
            start = close.upperBound
        }
        return nil
    }

    @Test func `exactly the five development models and their pieces are behind TEST_MODELS`() throws {
        let source = try Self.mainSource()
        // Every block is closed, and only the block of the development models declares models
        #expect(source.components(separatedBy: "#if TEST_MODELS").count == source.components(separatedBy: "#endif").count)
        // One block for the development models, one for each of the 31 hidden parameters and two
        // for the development settings of the Labels tab. All but Arms per half and the Labels
        // blocks have an `#else`: the release branch of Width declares Spring sections and derives
        // the width and the arms per half from it, and a release build leaves the Labels settings
        // at their defaults.
        #expect(source.components(separatedBy: "#if TEST_MODELS").count == 1 + 1 + 31 + 2)
        #expect(source.components(separatedBy: "#else").count == 1 + 30)
        let block = try #require(Self.testModelsBlock(in: source))
        #expect(!block.contains("#else"))
        #expect(block.contains("let pieces = TestPieceDesign(input)"))
        #expect(Self.modelRanges(in: block).map(\.name) == Self.developmentModels)
        let outside = source.replacingOccurrences(of: block, with: "")
        #expect(Self.modelRanges(in: outside).map(\.name) == Self.deployedModels)
        #expect(!outside.contains("TestPieceDesign(input)"))
        // Each build has its own models
        #expect(Self.modelRanges(in: try Self.development()).map(\.name) == ["Base", "Jaw", "Assembly", "Labels"] + Self.developmentModels + ["Test: slot sweep", "Test: jaw", "Test: label slots"])
        #expect(Self.modelRanges(in: try Self.release()).map(\.name) == Self.deployedModels)
        // The spring grid parameters are inside the condition, the slot sweep ones outside
        for label in ["Label font weight", "Spring thickness minimum", "Base thickness variations"] {
            #expect(block.contains("@Parameter(\"\(label)\""), "\(label)")
        }
        for label in ["Slot sweep start", "Slot sweep step", "Slot sweep holes",
                      "Label slot sweep start", "Label slot sweep step", "Label slot sweep slots"] {
            #expect(outside.contains("@Parameter(\"\(label)\""), "\(label)")
        }
        // Control: the slot sweep, the jaw test and the label slots are not in the block
        #expect(!block.contains("Test: slot sweep") && !block.contains("Test: jaw") && !block.contains("Test: label slots"))
    }

    @Test func `the build reader keeps the branch of each build`() {
        let sample = "a\n#if TEST_MODELS\nb\n#else\nc\n#endif\nd\n#if TEST_MODELS\ne\n#endif\nf"
        #expect(Self.build(sample, testModels: true) == "a\nb\nd\ne\nf")
        #expect(Self.build(sample, testModels: false) == "a\nc\nd\nf")
    }

    @Test func `the Test jaw model shows the plain test jaw and the slot sweep has no jaws option`() throws {
        let source = try Self.mainSource()
        let range = try #require(Self.modelRanges(in: source).first { $0.name == "Test: jaw" }?.range)
        let model = String(source.utf16[source.utf16.index(source.utf16.startIndex, offsetBy: range.lowerBound)..<source.utf16.index(source.utf16.startIndex, offsetBy: range.upperBound)])!
        #expect(model.contains("SlotSweepDesign(projectInput).coloredJaw()"))
        #expect(model.contains("Metadata(description:"))
        #expect(model.contains("slides into by hand and holds without rattling"))
        #expect(!model.contains("@Parameter"))
        #expect(!source.contains("Slot sweep jaws") && !source.contains("slotSweepJaws"))
        #expect(!source.contains("colored(jaw:"))
        // Control: the sweep model shows the plate
        #expect(source.contains("let sweep = SlotSweepDesign(sweepInput)") && source.contains("sweep.colored()"))
    }

    @Test func `the Jaw model description explains the jaw code when it is on and says the back is plain when it is off`() throws {
        let source = try Self.mainSource()
        let range = try #require(Self.modelRanges(in: source).first { $0.name == "Jaw" }?.range)
        let model = String(source.utf16[source.utf16.index(source.utf16.startIndex, offsetBy: range.lowerBound)..<source.utf16.index(source.utf16.startIndex, offsetBy: range.upperBound)])!
            .replacingOccurrences(of: #"\\\n\s*"#, with: "", options: .regularExpression)
        #expect(model.contains("Metadata(description:"))
        #expect(model.contains("jawCode"))
        // On: the fields in their order, the height in tenths, and the code of the jaw on the page
        for phrase in ["The code on its back, \\(design.jaw.code), gives its pad style, its pad columns and rows (or pad diameter and rows), its pad height in tenths of a mm and its pad slope",
                       "so you can pair jaws of the same settings."] {
            #expect(model.contains(phrase), "\(phrase)")
        }
        // Off: the back face is plain
        #expect(model.contains("The back of the jaw is plain: the Jaw code setting is off."))
        #expect(!model.contains("—"))
        // Control: the description still says how to print the jaw
        #expect(model.contains("Print two: the same jaw fits both halves."))
    }

    @Test func `the package defines TEST_MODELS for debug builds and when SPRUE_TEST_MODELS is set`() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let package = try String(contentsOf: root.appendingPathComponent("Package.swift"), encoding: .utf8)
        #expect(package.contains(".define(\"TEST_MODELS\", .when(configuration: .debug))"))
        #expect(package.contains("ProcessInfo.processInfo.environment[\"SPRUE_TEST_MODELS\"]"))
        #expect(package.contains(".define(\"TEST_MODELS\")"))
        let makefile = try String(contentsOf: root.appendingPathComponent("Makefile"), encoding: .utf8)
        #expect(makefile.contains("export SPRUE_TEST_MODELS=1"))
        let workflow = try String(contentsOf: root.appendingPathComponent(".github/workflows/customizer.yml"), encoding: .utf8)
        #expect(!workflow.contains("SPRUE_TEST_MODELS"))
        let readme = try String(contentsOf: root.appendingPathComponent("README.md"), encoding: .utf8)
        #expect(readme.contains("SPRUE_TEST_MODELS=1"))
        #expect(makefile.contains("SPRUE_TEST_MODELS=1"))
    }

    @Test func `make serve-release builds without the test tabs and unsets the variable`() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let makefile = try String(contentsOf: root.appendingPathComponent("Makefile"), encoding: .utf8)
        #expect(makefile.contains("serve-release: customizer-release"))
        #expect(makefile.contains("env -u SPRUE_TEST_MODELS swift package"))
        // The release targets never export the variable
        #expect(!makefile.contains("customizer-release: export"))
        #expect(!makefile.contains("serve-release: export"))
        #expect(makefile.contains(".PHONY:") && makefile.contains("serve-release") && makefile.contains("customizer-release"))
        let readme = try String(contentsOf: root.appendingPathComponent("README.md"), encoding: .utf8)
        #expect(readme.contains("`make serve-release`"))
    }

    // Controls: the checker reports a broken assignment, so the tests above can fail

    static let tiny: [Section] = [("A", nil, ["One", "Two"]), ("B", nil, ["Three"])]

    static func source(_ lines: [(label: String, section: String?)]) -> String {
        lines.map { label, section in
            let sectionArgument = section.map { ", section: \"\($0)\"" } ?? ""
            return "    @Parameter(\"\(label)\", description: \"A description\"\(sectionArgument))\n    var value = 0\n"
        }.joined(separator: "\n")
    }

    @Test func `a correct synthetic source has no problems`() {
        let good = Self.source([("One", "A"), ("Two", "A"), ("Three", "B")])
        #expect(Self.declarations(in: good) == [
            Declaration(label: "One", section: "A", model: nil), Declaration(label: "Two", section: "A", model: nil),
            Declaration(label: "Three", section: "B", model: nil),
        ])
        #expect(Self.problems(in: good, expected: Self.tiny).isEmpty)
    }

    @Test func `a parameter without a section is reported`() {
        let bad = Self.source([("One", "A"), ("Two", nil), ("Three", "B")])
        #expect(Self.problems(in: bad, expected: Self.tiny).contains("\"Two\" has no section"))
    }

    @Test func `a section that comes back later is reported as not contiguous`() {
        let bad = Self.source([("One", "A"), ("Three", "B"), ("Two", "A")])
        #expect(Self.problems(in: bad, expected: Self.tiny).contains("section \"A\" is not contiguous"))
    }

    @Test func `a new unplaced parameter, a wrong section and a wrong order are reported`() {
        let extra = Self.source([("One", "A"), ("Two", "A"), ("Four", "A"), ("Three", "B")])
        #expect(!Self.problems(in: extra, expected: Self.tiny).isEmpty)
        let moved = Self.source([("One", "A"), ("Two", "B"), ("Three", "B")])
        #expect(!Self.problems(in: moved, expected: Self.tiny).isEmpty)
        let reordered = Self.source([("Three", "B"), ("One", "A"), ("Two", "A")])
        #expect(!Self.problems(in: reordered, expected: Self.tiny).isEmpty)
    }

    static let modelSections: [Section] = [("A", nil, ["One"]), ("B", "Page", ["Two"])]

    @Test func `a model-local section is checked against the model that declares it`() {
        let inModel = "    await Model(\"Page\") {\n" + Self.source([("Two", "B")]) + "    }\n"
        let good = Self.source([("One", "A")]) + inModel
        #expect(Self.declarations(in: good).map(\.model) == [nil, "Page"])
        #expect(Self.problems(in: good, expected: Self.modelSections).isEmpty)

        // Declared in the project body instead of the model
        let inBody = Self.source([("One", "A"), ("Two", "B")]) + "    await Model(\"Page\") {\n    }\n"
        #expect(Self.problems(in: inBody, expected: Self.modelSections)
            .contains("\"Two\" is declared in the project body, expected Page"))

        // Declared in the wrong model
        let wrongModel = Self.source([("One", "A")]) + "    await Model(\"Other\") {\n" + Self.source([("Two", "B")]) + "    }\n"
        #expect(!Self.problems(in: wrongModel, expected: Self.modelSections).isEmpty)

        // A section member that moved out of the model, splitting the section in two
        let twice = Self.source([("One", "A")]) + inModel + Self.source([("Two", "B")])
        #expect(!Self.problems(in: twice, expected: Self.modelSections).isEmpty)
    }
}
