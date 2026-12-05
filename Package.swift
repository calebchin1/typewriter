// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "BetterKeyboard",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "KeyboardCore"),
        .executableTarget(name: "BetterKeyboard", dependencies: ["KeyboardCore"]),
    ]
)
