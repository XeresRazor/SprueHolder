// swift-tools-version: 6.3
import PackageDescription

let package = Package(
    name: "SprueHolder",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "SprueHolderModels", targets: ["SprueHolderModels"]),
        .executable(name: "sprue-holder", targets: ["sprue-holder"]),
    ],
    dependencies: [
        .package(url: "https://github.com/tomasf/Cadova.git", from: "1.3.0"),
    ],
    targets: [
        .target(
            name: "SprueHolderModels",
            dependencies: ["Cadova"],
            exclude: ["SpaceMono-OFL.txt"],
            resources: [.copy("SpaceMono-Bold.ttf")],
            swiftSettings: [.interoperabilityMode(.Cxx)]
        ),
        .executableTarget(
            name: "sprue-holder",
            dependencies: ["SprueHolderModels", "Cadova"],
            swiftSettings: [.interoperabilityMode(.Cxx)]
        ),
        .testTarget(
            name: "SprueHolderModelsTests",
            dependencies: ["SprueHolderModels", "Cadova"],
            swiftSettings: [.interoperabilityMode(.Cxx)]
        ),
    ]
)
