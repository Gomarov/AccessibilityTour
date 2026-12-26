// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AccessibilityTour",
    // macOS is here only so that the unit tests run with `swift test`.
    // The part that drives XCUITest is compiled for iOS.
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "AccessibilityTour", targets: ["AccessibilityTour"]),
    ],
    targets: [
        .target(name: "AccessibilityTour"),
        .testTarget(name: "AccessibilityTourTests", dependencies: ["AccessibilityTour"]),
    ]
)
