// swift-tools-version: 6.3
import PackageDescription

let package = Package(
    name: "SprueHolder",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "SprueHolderModels", targets: ["SprueHolderModels"]),
        .executable(name: "sprue-holder", targets: ["sprue-holder"]),
        .executable(name: "sprue-holder-diagrams", targets: ["sprue-holder-diagrams"]),
    ],
    dependencies: [
        .package(url: "https://github.com/XeresRazor/Cadova.git", branch: "help-and-sections"),
    ],
    targets: [
        .target(
            name: "SprueHolderModels",
            dependencies: ["Cadova", "SprueHolderResources"],
            swiftSettings: [.interoperabilityMode(.Cxx)]
        ),
        .target(
            name: "SprueHolderResources",
            path: "Sources/Resources",
            exclude: ["Orbitron"],
            resources: [
                .copy("Orbitron-Regular.ttf"),
                .copy("Orbitron-Medium.ttf"),
                .copy("Orbitron-SemiBold.ttf"),
                .copy("Orbitron-Bold.ttf"),
                .copy("Orbitron-ExtraBold.ttf"),
                .copy("Orbitron-Black.ttf"),
                .copy("Orbitron-OFL.txt"),
                .copy("help-width.svg"),
                .copy("help-depth.svg"),
                .copy("help-height.svg"),
                .copy("help-arms-per-half.svg"),
                .copy("help-spine-thickness.svg"),
                .copy("help-guide-clearance.svg"),
                .copy("help-relief-clearance.svg"),
                .copy("help-thumbrest-height.svg"),
                .copy("help-z-clearance.svg"),
                .copy("help-beam-lines.svg"),
                .copy("help-spring-length.svg"),
                .copy("help-folds.svg"),
                .copy("help-spring-edge-margin.svg"),
                .copy("help-opening-travel.svg"),
                .copy("help-insert-thickness.svg"),
                .copy("help-preload.svg"),
                .copy("help-face-width.svg"),
                .copy("help-jaw-height.svg"),
                .copy("help-pocket-depth.svg"),
                .copy("help-head-wall.svg"),
                .copy("help-face-layer.svg"),
                .copy("help-vertical-grooves.svg"),
                .copy("help-horizontal-grooves.svg"),
                .copy("help-groove-width.svg"),
                .copy("help-groove-depth.svg"),
                .copy("help-neck-thickness.svg"),
                .copy("help-hook-depth.svg"),
                .copy("help-prong-thickness.svg"),
                .copy("help-prong-gap.svg"),
                .copy("help-ledge-thickness.svg"),
                .copy("help-hook-length.svg"),
                .copy("help-hook-clearance.svg"),
                .copy("help-relief-depth.svg"),
                .copy("help-plug-clearance.svg"),
                .copy("help-pocket-clearance.svg"),
            ]
        ),
        .executableTarget(
            name: "sprue-holder",
            dependencies: ["SprueHolderModels", "Cadova"],
            swiftSettings: [.interoperabilityMode(.Cxx)]
        ),
        .executableTarget(
            name: "sprue-holder-diagrams",
            dependencies: ["SprueHolderModels"],
            swiftSettings: [.interoperabilityMode(.Cxx)]
        ),
        .testTarget(
            name: "SprueHolderModelsTests",
            dependencies: ["SprueHolderModels", "Cadova"],
            swiftSettings: [.interoperabilityMode(.Cxx)]
        ),
    ]
)
