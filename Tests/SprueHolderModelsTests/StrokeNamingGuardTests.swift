import Foundation
import Testing

/// The word "stroke" used to mean both the squeeze travel and one run of the serpentine. The squeeze
/// travel is now "opening travel" and a serpentine piece is a "run", so no source file uses the old
/// word as a name or in prose. The only uses that stay are the SVG attribute names (`"stroke"`,
/// `stroke-width`, `stroke-linejoin`, `stroke-dasharray`, ...) and Cadova's `stroked(...)`.
struct StrokeNamingGuardTests {
    /// The lines of `text` that still use "stroke" or "strokes" after the allowed uses are removed.
    static func offendingLines(in text: String) -> [String] {
        let allowed = [
            "\"stroke\"",            // an SVG attribute name in a Swift string
            "stroke-[A-Za-z]+",      // stroke-width, stroke-linejoin, stroke-opacity, ...
            "stroke=\"",             // an SVG attribute in markup
            "stroke:#",              // an SVG attribute in a style string
            "stroked",               // Cadova's stroked(...) and its past participle
        ]
        return text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init).filter { line in
            var rest = line
            for pattern in allowed {
                rest = rest.replacingOccurrences(of: pattern, with: " ", options: .regularExpression)
            }
            return rest.range(of: "stroke", options: [.regularExpression, .caseInsensitive]) != nil
        }
    }

    /// Every Swift file under `Sources` and `Tests`, except this one, which names the old word.
    static func sourceFiles() -> [URL] {
        let here = URL(fileURLWithPath: #filePath)
        let root = here.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        var files: [URL] = []
        for folder in ["Sources", "Tests"] {
            let enumerator = FileManager.default.enumerator(at: root.appendingPathComponent(folder), includingPropertiesForKeys: nil)
            while let url = enumerator?.nextObject() as? URL {
                guard url.pathExtension == "swift", url != here else { continue }
                files.append(url)
            }
        }
        return files
    }

    @Test func `no source file uses the word stroke except for SVG attributes and stroked`() throws {
        let files = Self.sourceFiles()
        #expect(files.count > 20)
        for file in files {
            let offending = Self.offendingLines(in: try String(contentsOf: file, encoding: .utf8))
            #expect(offending.isEmpty, "\(file.lastPathComponent): \(offending)")
        }
    }

    @Test func `the check flags the old uses and lets the SVG and Cadova names through`() {
        // Control: the old identifiers are flagged
        for line in ["input.stroke = 3", "var stroke = 6.0", "let stroke: Double", "static let stroke = 2.0...15.0",
                     "case .stroke:", "each stroke bends", "the strokes are thick", "func strokeY(_ i: Int)"] {
            #expect(!Self.offendingLines(in: line).isEmpty, "\(line)")
        }
        // The names that must stay are not flagged
        for line in ["[(\"stroke\", \"#FFFFFF\"), (\"stroke-width\", \"1\")]", "(\"stroke-linejoin\", \"round\")",
                     "<path stroke=\"#000\" stroke-width=\"2\"/>", "style=\"stroke:#222\"",
                     "BezierPath2D(linesBetween: points).stroked(width: 1)"] {
            #expect(Self.offendingLines(in: line).isEmpty, "\(line)")
        }
    }
}
