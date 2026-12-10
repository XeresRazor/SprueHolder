import Foundation
import SprueHolderModels

// Writes the parts glossary and the overview diagram. The first argument is the output directory
// (default `docs`): `diagrams/overview.svg` and `glossary.md` are written under it.

let directory = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "docs", isDirectory: true)
do {
    for file in try DiagramFiles.write(to: directory) {
        print("Wrote \(file.path)")
    }
} catch {
    FileHandle.standardError.write(Data("sprue-holder-diagrams failed: \(error)\n".utf8))
    exit(1)
}
