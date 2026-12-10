import Foundation
import SprueHolderModels

// Writes the parts glossary, the overview diagram and the help diagrams.
//
//   swift run sprue-holder-diagrams [docs-directory [resource-directory]]
//
// The first argument is the output directory of the documents (default `docs`): `diagrams/overview.svg`
// and `glossary.md` are written under it. The second is the directory of the package resources of the
// models target (default `Sources/SprueHolderModels`): the `help-*.svg` images of the parameter help.

let arguments = Array(CommandLine.arguments.dropFirst())
let directory = URL(fileURLWithPath: arguments.first ?? "docs", isDirectory: true)
let resources = URL(fileURLWithPath: arguments.dropFirst().first ?? "Sources/SprueHolderModels", isDirectory: true)
do {
    for file in try DiagramFiles.write(to: directory) + DiagramFiles.writeHelp(to: resources) {
        print("Wrote \(file.path)")
    }
} catch {
    FileHandle.standardError.write(Data("sprue-holder-diagrams failed: \(error)\n".utf8))
    exit(1)
}
