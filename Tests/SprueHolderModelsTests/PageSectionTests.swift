import Foundation
import Testing

/// Every parameter on the customizer page belongs to a section, the sections are the ones below in
/// this order, and each section lists exactly its own parameters. The page follows the declaration
/// order in `Sources/sprue-holder/main.swift`, so each section is also one contiguous run there.
/// A new parameter fails these tests until it is placed in a section here.
struct PageSectionTests {
    static let expectedSections: [(name: String, labels: [String])] = [
        ("Base frame", ["Width", "Depth", "Height", "Arms per half", "Spine thickness", "Guide clearance",
                        "Relief clearance", "Thumbrest height", "Z clearance"]),
        ("Springs", ["Beam thickness", "Spring length", "Folds", "Spring edge margin", "Opening travel"]),
        ("Jaw head and insert", ["Insert thickness", "Preload", "Face width", "Jaw height", "Pocket depth",
                                 "Head wall thickness", "Face layer thickness"]),
        ("Jaw face grooves", ["Vertical grooves", "Horizontal grooves", "Groove width", "Groove depth"]),
        ("Snap fit", ["Neck thickness", "Hook depth", "Prong thickness", "Prong gap", "Ledge thickness",
                      "Hook length", "Hook clearance", "Prong relief depth", "Plug clearance",
                      "Pocket clearance"]),
        ("Printer", ["Nozzle size", "Line width"]),
        ("Test spring grid", ["Label font weight", "Spring thickness minimum", "Spring thickness maximum",
                              "Base thickness start", "Base thickness end", "Base thickness variations"]),
        ("Colors", ["Base color", "Backbone color", "Face color"]),
        ("Assembly preview", ["Assembly opening"]),
    ]

    struct Declaration: Equatable {
        let label: String
        let section: String?
    }

    /// The `@Parameter("label", ...)` declarations of `source`, in order, with the `section:`
    /// argument of each (nil if it has none). A declaration runs from `@Parameter(` to the
    /// `var` that it wraps.
    static func declarations(in source: String) -> [Declaration] {
        let pattern = #"@Parameter\(\s*"([^"]*)"(.*?)\n\s*var "#
        let regex = try! NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators])
        let whole = NSRange(source.startIndex..., in: source)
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
            return Declaration(label: label, section: section)
        }
    }

    /// Everything wrong with the section assignment in `source`, as readable lines. Empty when the
    /// source matches `expected`: every declaration has a section, the sections appear in the
    /// expected order, none appears in two separate runs, and each lists exactly its labels.
    static func problems(in source: String, expected: [(name: String, labels: [String])]) -> [String] {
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
        for (name, labels) in expected {
            let actual = runs.filter { $0.name == name }.flatMap(\.labels)
            if actual != labels {
                problems.append("section \"\(name)\" has \(actual), expected \(labels)")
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

    @Test func `the page parameters are in the nine sections, in order, with the agreed members`() throws {
        let source = try Self.mainSource()
        #expect(Self.declarations(in: source).count == 47)
        #expect(Self.problems(in: source, expected: Self.expectedSections) == [])
    }

    // Controls: the checker reports a broken assignment, so the test above can fail

    static let tiny = [("A", ["One", "Two"]), ("B", ["Three"])]

    static func source(_ lines: [(label: String, section: String?)]) -> String {
        lines.map { label, section in
            let sectionArgument = section.map { ", section: \"\($0)\"" } ?? ""
            return "    @Parameter(\"\(label)\", description: \"A description\"\(sectionArgument))\n    var value = 0\n"
        }.joined(separator: "\n")
    }

    @Test func `a correct synthetic source has no problems`() {
        let good = Self.source([("One", "A"), ("Two", "A"), ("Three", "B")])
        #expect(Self.declarations(in: good) == [
            Declaration(label: "One", section: "A"), Declaration(label: "Two", section: "A"),
            Declaration(label: "Three", section: "B"),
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
}
