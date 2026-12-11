import Foundation
import Testing
@testable import SprueHolderModels

/// The jaws are held by a plain clearance fit and by the squeeze pressure: the tab has no feature
/// on any face or edge. No source, test, help diagram, README or document names a retention
/// feature, the page has no retention parameter, and the code has no `Retention` type or rib
/// symbol. The implementation plans under `docs/superpowers/plans` are a record of the work and are
/// not scanned.
struct RetentionGuardTests {
    /// The words of the retention features the holder does not have, case-insensitive.
    static let bannedWords = "\\b(detents?|dimples?|bumps?|ribs?|ribbed|friction ribs?|frictionRibs|retention depth)\\b"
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
            let words = Self.matches(Self.bannedWords, in: text, caseInsensitive: true)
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
