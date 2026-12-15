import Foundation
import Testing
@testable import SprueHolderModels

/// The jaws are held by a plain clearance fit and by the squeeze pressure: the tab has no feature
/// on any face or edge. No source, test, help diagram, README or document names a retention
/// feature of the jaw, the page has no retention parameter, and the code has no `Retention` type or
/// rib symbol. The sprue labels have a detent of their own (a bump on each tail flank in a dimple
/// in each groove flank, docs/superpowers/specs/2026-12-14-sprue-labels-design.md), so the files of
/// the labels may name it, and elsewhere a line may name it only together with a label
/// (`labelWords`). The implementation plans under `docs/superpowers/plans` are a record of the work
/// and are not scanned.
struct RetentionGuardTests {
    /// The words of the retention features the holder does not have, case-insensitive.
    static let bannedWords = "\\b(detents?|dimples?|bumps?|ribs?|ribbed|friction ribs?|frictionRibs|retention depth)\\b"
    /// The words of the detent of the sprue labels, case-insensitive.
    static let detentWords = "\\b(detents?|dimples?|bumps?)\\b"
    /// A line names a label when it has this, case-insensitive.
    static let labelWords = "label"

    /// Whether `file` is one of the files of the sprue labels: the labels spec, its diagrams and
    /// the label sources and tests.
    static func isLabelFile(_ file: URL) -> Bool {
        file.lastPathComponent == "2026-12-14-sprue-labels-design.md"
            || file.path.contains("/docs/diagrams/labels/")
            || (file.pathExtension == "swift" && file.lastPathComponent.hasPrefix("Label"))
    }

    /// The glossary names of the parts of the label slot and the label, such as Detent dimple and
    /// Detent bump, which name the label detent wherever they appear (the glossary and the
    /// overview sheet).
    static var labelPartNames: [String] {
        (HolderPart.parts(in: .labelSlot) + HolderPart.parts(in: .label)).map(\.name)
    }

    /// The lines of `text` that name a retention feature of the jaw: every banned word, but the
    /// label detent in a label file, on a line that names a label or in a label part's name.
    static func retentionLines(in text: String, labelFile: Bool) -> [String] {
        matches(bannedWords, in: text, caseInsensitive: true).filter { line in
            let unnamed = labelPartNames.reduce(line) { $0.replacingOccurrences(of: $1, with: " ", options: .caseInsensitive) }
            if unnamed.range(of: bannedWords, options: [.regularExpression, .caseInsensitive]) == nil { return false }
            let other = line.replacingOccurrences(of: detentWords, with: " ", options: [.regularExpression, .caseInsensitive])
            if other.range(of: bannedWords, options: [.regularExpression, .caseInsensitive]) != nil { return true }
            return !labelFile && line.range(of: labelWords, options: .caseInsensitive) == nil
        }
    }
    /// The symbols of the retention features in Swift, case-sensitive: a `Retention` type or
    /// parameter, and the rib and retention depth members.
    static let bannedSymbol = "\\bRetention\\b|\\.retention\\b|\\bretention:|\\bretentionDepth\\b|\\bribs?\\b|\\bribbed\\w*|\\brib[A-Z]\\w*|\\b[a-z]\\w*Ribs?\\b"

    static var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    /// The files to scan: every Swift and SVG file under `Sources` and `Tests` except this one, the
    /// README, and every Markdown and SVG file under `docs` outside the plans.
    static func files() -> [URL] {
        let here = URL(fileURLWithPath: #filePath)
        var files = [root.appendingPathComponent("README.md")]
        for folder in ["Sources", "Tests", "docs"] {
            let enumerator = FileManager.default.enumerator(at: root.appendingPathComponent(folder), includingPropertiesForKeys: nil)
            while let url = enumerator?.nextObject() as? URL {
                guard ["swift", "svg", "md"].contains(url.pathExtension), url.standardizedFileURL != here.standardizedFileURL else { continue }
                if url.path.contains("/docs/superpowers/plans/") { continue }
                files.append(url)
            }
        }
        return files
    }

    /// The lines of `text` that match `pattern`, case-insensitive or not.
    static func matches(_ pattern: String, in text: String, caseInsensitive: Bool) -> [String] {
        let options: String.CompareOptions = caseInsensitive ? [.regularExpression, .caseInsensitive] : [.regularExpression]
        return text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init).filter {
            $0.range(of: pattern, options: options) != nil
        }
    }

    @Test func `no source, test, README or document names a retention feature`() throws {
        let files = Self.files()
        #expect(files.count > 60)
        #expect(files.contains { $0.lastPathComponent == "2026-12-10-holder-redesign-design.md" })
        #expect(files.contains { $0.lastPathComponent == "2026-12-09-sprue-holder-design.md" })
        #expect(files.contains { $0.lastPathComponent == "glossary.md" })
        #expect(files.contains { $0.lastPathComponent == "overview.svg" })
        #expect(files.contains { $0.lastPathComponent == "HelpCatalog.swift" })
        #expect(!files.contains { $0.path.contains("/docs/superpowers/plans/") })
        #expect(!files.contains { $0.lastPathComponent == "RetentionGuardTests.swift" })
        for file in files {
            let text = try String(contentsOf: file, encoding: .utf8)
            let words = Self.retentionLines(in: text, labelFile: Self.isLabelFile(file))
            #expect(words.isEmpty, "\(file.lastPathComponent): \(words)")
            if file.pathExtension == "swift" {
                let symbols = Self.matches(Self.bannedSymbol, in: text, caseInsensitive: false)
                #expect(symbols.isEmpty, "\(file.lastPathComponent): \(symbols)")
            }
        }
    }

    @Test func `the checks flag the retention features and let other words through`() {
        for line in ["case detent", "a half-round Bump", "the dimples in the wall", "Detents hold it",
                     "a crush rib on each edge", "the Ribs press", "the ribbed jaw", "Friction rib (26)",
                     "JawDesign.frictionRibs()", "@Parameter(\"Retention depth\",", "the retention depth high",
                     "marked RIB"] {
            #expect(!Self.matches(Self.bannedWords, in: line, caseInsensitive: true).isEmpty, "\(line)")
        }
        for line in ["public enum Retention: String", "input.retention = .friction", "Retention.allCases",
                     "@Parameter(\"Retention\",", "func pieceLayout(retention: Bool)", "input.retentionDepth = 0.15",
                     "JawDesign.ribLength", "jaw.ribZ.center", "public var ribInterference: Double",
                     "jaw.frictionRibs(at: [0])", "func ribs(center c: Double)", "sweep.ribbedJaw()"] {
            #expect(!Self.matches(Self.bannedSymbol, in: line, caseInsensitive: false).isEmpty, "\(line)")
        }
        // The label detent passes in a label file and on a line that names a label, nowhere else
        #expect(Self.retentionLines(in: "the detent bump on each flank", labelFile: true).isEmpty)
        #expect(Self.retentionLines(in: "the label clicks into its dimples", labelFile: false).isEmpty)
        #expect(!Self.retentionLines(in: "the tab clicks into its dimples", labelFile: false).isEmpty)
        #expect(!Self.retentionLines(in: "a label with friction ribs", labelFile: true).isEmpty)
        // The glossary names of the label parts pass anywhere; the word alone does not
        #expect(Self.retentionLines(in: "<title>Detent dimple</title>", labelFile: false).isEmpty)
        #expect(Self.retentionLines(in: "36 Detent bump", labelFile: false).isEmpty)
        #expect(!Self.retentionLines(in: "a detent with a bump on the tab", labelFile: false).isEmpty)
        #expect(Self.isLabelFile(URL(fileURLWithPath: "/x/Sources/SprueHolderModels/LabelSlots.swift")))
        #expect(!Self.isLabelFile(URL(fileURLWithPath: "/x/Sources/SprueHolderModels/JawDesign.swift")))
        // Words that only contain the letters pass
        for line in ["the plain ribbon of the skin", "profile.plainRibbon", "var skinRibbon", "a fill attribute",
                     "distribute the arms", "describe the jaw", "the tab is held by the squeeze"] {
            #expect(Self.matches(Self.bannedSymbol, in: line, caseInsensitive: false).isEmpty, "\(line)")
            #expect(Self.matches(Self.bannedWords, in: line, caseInsensitive: true).isEmpty, "\(line)")
        }
    }

    @Test func `the page has no retention parameter and every parameter has help`() throws {
        let page = try String(contentsOf: Self.root.appendingPathComponent("Sources/sprue-holder/main.swift"), encoding: .utf8)
        #expect(!page.contains("@Parameter(\"Retention\","))
        #expect(!page.contains("@Parameter(\"Retention depth\","))
        let labels = page.matches(of: /@Parameter\("([^"]+)"/).map { String($0.1) }
        #expect(labels.count > 30)
        for label in labels {
            #expect(page.contains("help: HelpCatalog.help(for: \"\(label)\")"), "\(label)")
            #expect(HelpCatalog.help(for: label) != nil, "\(label)")
        }
        #expect(HelpCatalog.help(for: "Retention") == nil)
        #expect(HelpCatalog.help(for: "Retention depth") == nil)
        // Control: a kept parameter of the Jaw connection section is found
        #expect(page.contains("@Parameter(\"Slot clearance\","))
    }
}
