import Foundation
import Testing

/// Every parameter on the customizer page belongs to a section, the sections are the ones below in
/// this order, and each section lists exactly its own parameters. The page follows the declaration
/// order in `Sources/sprue-holder/main.swift`, so each section is also one contiguous run there.
/// The project-level sections come first. A section whose parameters only one model reads is
/// declared inside that model's closure, so it appears only on that model's tab; those sections
/// follow in the order of their models in the file. A new parameter fails these tests until it is
/// placed in a section here.
struct PageSectionTests {
    typealias Section = (name: String, model: String?, labels: [String])

    static let expectedSections: [Section] = [
        ("Base frame", nil, ["Width", "Depth", "Height", "Arms per half", "Spine thickness", "Guide clearance",
                             "Relief clearance", "Thumbrest height", "Z clearance", "End arm width", "Rear radius",
                             "Pocket corner radius", "Arm tip radius"]),
        ("Springs", nil, ["Beam lines", "Spring length", "Folds", "Spring edge margin", "Opening travel",
                          "Spring root fillet"]),
        ("Rear skin", nil, ["Skin thickness", "Skin keys", "Key depth"]),
        ("Jaw", nil, ["Insert thickness", "Preload", "Jaw height", "Jaw corner radius", "Face layer thickness",
                      "Vertical grooves", "Horizontal grooves", "Groove width", "Groove depth"]),
        ("Jaw connection", nil, ["Tab thickness", "Tab width", "Tab recess",
                                 "Slot clearance", "Slot wall"]),
        ("Printer", nil, ["Nozzle size", "Line width"]),
        ("Colors", nil, ["Core color", "Skin color", "Backbone color", "Face color"]),
        ("Assembly preview", "Assembly", ["Assembly opening"]),
        ("Test spring grid", "Test: spring grid",
         ["Label font weight", "Spring thickness minimum", "Spring thickness maximum",
          "Base thickness start", "Base thickness end", "Base thickness variations"]),
        ("Test slot sweep", "Test: slot sweep",
         ["Slot sweep start", "Slot sweep step", "Slot sweep columns", "Slot sweep rows"]),
    ]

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

    @Test func `the page parameters are in the ten sections, in order, with the agreed members`() throws {
        let source = try Self.mainSource()
        #expect(Self.declarations(in: source).count == 53)
        #expect(Self.problems(in: source, expected: Self.expectedSections) == [])
    }

    @Test func `only the spring grid and slot sweep settings and the assembly slider are declared inside a model`() throws {
        let declarations = Self.declarations(in: try Self.mainSource())
        let local = declarations.filter { $0.model != nil }
        #expect(local.map(\.label) == [
            "Assembly opening", "Label font weight", "Spring thickness minimum", "Spring thickness maximum",
            "Base thickness start", "Base thickness end", "Base thickness variations",
            "Slot sweep start", "Slot sweep step", "Slot sweep columns", "Slot sweep rows",
        ])
        #expect(local.filter { $0.section == "Test spring grid" }.allSatisfy { $0.model == "Test: spring grid" })
        #expect(local.filter { $0.section == "Test slot sweep" }.allSatisfy { $0.model == "Test: slot sweep" })
        #expect(local.filter { $0.section == "Assembly preview" }.allSatisfy { $0.model == "Assembly" })
        #expect(declarations.filter { $0.model == nil }.count == 42)
    }

    // MARK: Development models

    static let developmentModels = ["Test plate", "Test: rear skin", "Test: spring", "Test: guides", "Test: spring grid"]

    /// The part of `source` between `#if TEST_MODELS` and its `#endif`, or nil when there is none.
    static func testModelsBlock(in source: String) -> String? {
        guard let open = source.range(of: "#if TEST_MODELS\n"),
              let close = source.range(of: "#endif", range: open.upperBound..<source.endIndex) else { return nil }
        return String(source[open.upperBound..<close.lowerBound])
    }

    @Test func `exactly the five development models and their pieces are behind TEST_MODELS`() throws {
        let source = try Self.mainSource()
        #expect(source.components(separatedBy: "#if TEST_MODELS").count == 2)
        #expect(source.components(separatedBy: "#endif").count == 2)
        let block = try #require(Self.testModelsBlock(in: source))
        #expect(block.contains("let pieces = TestPieceDesign(input)"))
        #expect(Self.modelRanges(in: block).map(\.name) == Self.developmentModels)
        let outside = source.replacingOccurrences(of: block, with: "")
        #expect(Self.modelRanges(in: outside).map(\.name) == ["Base", "Jaw", "Assembly", "Test: slot sweep", "Test: jaw"])
        #expect(!outside.contains("TestPieceDesign(input)"))
        // The spring grid parameters are inside the condition, the slot sweep ones outside
        for label in ["Label font weight", "Spring thickness minimum", "Base thickness variations"] {
            #expect(block.contains("@Parameter(\"\(label)\""), "\(label)")
        }
        for label in ["Slot sweep start", "Slot sweep step", "Slot sweep columns", "Slot sweep rows"] {
            #expect(outside.contains("@Parameter(\"\(label)\""), "\(label)")
        }
        // Control: the slot sweep and the jaw test are not in the block
        #expect(!block.contains("Test: slot sweep") && !block.contains("Test: jaw"))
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
        #expect(source.contains("SlotSweepDesign(sweepInput).colored()"))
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
