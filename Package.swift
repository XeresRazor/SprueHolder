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
            dependencies: ["Cadova"],
            exclude: ["Orbitron"],
            resources: [
                .copy("Orbitron-Regular.ttf"),
                .copy("Orbitron-Medium.ttf"),
                .copy("Orbitron-SemiBold.ttf"),
                .copy("Orbitron-Bold.ttf"),
                .copy("Orbitron-ExtraBold.ttf"),
                .copy("Orbitron-Black.ttf"),
                .copy("Orbitron-OFL.txt"),
                .copy("help-beam-thickness.svg"),
                .copy("help-spring-length.svg"),
                .copy("help-folds.svg"),
                .copy("help-spring-edge-margin.svg"),
                .copy("help-opening-travel.svg"),
            ],
            swiftSettings: [.interoperabilityMode(.Cxx)]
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
