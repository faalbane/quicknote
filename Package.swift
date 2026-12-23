// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "QuickNote",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "QuickNote", targets: ["QuickNote"])],
    targets: [
        .executableTarget(name: "QuickNote"),
        .testTarget(name: "QuickNoteTests", dependencies: ["QuickNote"]),
    ]
)
