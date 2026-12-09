import Foundation
import Cadova
import SprueHolderModels

// The web customizer's project. Built natively (`swift run sprue-holder`), every parameter has its
// default value, so this writes `Models/Sprue Holder.3mf` for the default holder.
//
// Every default comes from `SprueHolderInput.defaults`, and every range from `SprueHolderLimits`.

let defaults = SprueHolderInput.defaults

await Project(packageRelative: "Models") {
    @Parameter("Width", in: SprueHolderLimits.width, unit: "mm",
               description: "Holder size along X")
    var width = defaults.width

    @Parameter("Depth", in: SprueHolderLimits.depth, unit: "mm",
               description: "Holder size along Y")
    var depth = defaults.depth

    @Parameter("Height", in: SprueHolderLimits.height, unit: "mm",
               description: "Holder size along Z")
    var height = defaults.height

    @Parameter("Color", description: "The color of the holder in the downloaded 3MF. It does not change the geometry.")
    var color = defaults.color

    var input = defaults
    input.width = width
    input.depth = depth
    input.height = height

    let design = SprueHolderDesign(input)

    Metadata(
        title: "Model Kit Sprue Holder",
        description: "A holder for model kit sprues. Placeholder design.",
        author: "XeresRazor",
        license: "MIT"
    )

    await Model("Sprue Holder") {
        design.geometry()
            .inPart(name: "Sprue Holder", color: color)
    }
}
