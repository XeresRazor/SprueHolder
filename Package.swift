// swift-tools-version: 6.3
import PackageDescription
import Foundation

// The development test models of the web customizer (see Sources/sprue-holder/main.swift) are
// compiled in under TEST_MODELS: always in debug builds, and in any build when the environment
// variable SPRUE_TEST_MODELS is set (`make serve` sets it). The variable is optional.
var testModelSettings: [SwiftSetting] = [.define("TEST_MODELS", .when(configuration: .debug))]
if ProcessInfo.processInfo.environment["SPRUE_TEST_MODELS"] != nil {
    testModelSettings.append(.define("TEST_MODELS"))
}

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
                .copy("NotoSans-Bold.ttf"),
                .copy("NotoSans-OFL.txt"),
                .copy("Inter-Bold.ttf"),
                .copy("Inter-OFL.txt"),
                .copy("LiberationMono-Bold.ttf"),
                .copy("LiberationMono-License.txt"),
                .copy("help-width.svg"),
                .copy("help-depth.svg"),
                .copy("help-height.svg"),
                .copy("help-arms-per-half.svg"),
                .copy("help-spring-sections.svg"),
                .copy("help-spine-thickness.svg"),
                .copy("help-guide-clearance.svg"),
                .copy("help-relief-clearance.svg"),
                .copy("help-thumbrest-height.svg"),
                .copy("help-z-clearance.svg"),
                .copy("help-end-arm-width.svg"),
                .copy("help-rear-radius.svg"),
                .copy("help-arm-root-radius.svg"),
                .copy("help-arm-tip-radius.svg"),
                .copy("help-beam-lines.svg"),
                .copy("help-spring-length.svg"),
                .copy("help-folds.svg"),
                .copy("help-spring-edge-margin.svg"),
                .copy("help-opening-travel.svg"),
                .copy("help-spring-root-fillet.svg"),
                .copy("help-skin-thickness.svg"),
                .copy("help-skin-keys.svg"),
                .copy("help-key-depth.svg"),
                .copy("help-insert-thickness.svg"),
                .copy("help-preload.svg"),
                .copy("help-jaw-corner-radius.svg"),
                .copy("help-face-layer.svg"),
                .copy("help-pad-style.svg"),
                .copy("help-pad-slope.svg"),
                .copy("help-pad-rows.svg"),
                .copy("help-pad-columns.svg"),
                .copy("help-pad-length.svg"),
                .copy("help-pad-diameter.svg"),
                .copy("help-pad-arrangement.svg"),
                .copy("help-groove-width.svg"),
                .copy("help-pad-height.svg"),
                .copy("help-tab-thickness.svg"),
                .copy("help-tab-width.svg"),
                .copy("help-tab-recess.svg"),
                .copy("help-slot-clearance.svg"),
                .copy("help-slot-wall.svg"),
            ]
        ),
        .executableTarget(
            name: "sprue-holder",
            dependencies: ["SprueHolderModels", "Cadova"],
            swiftSettings: [.interoperabilityMode(.Cxx)] + testModelSettings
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
